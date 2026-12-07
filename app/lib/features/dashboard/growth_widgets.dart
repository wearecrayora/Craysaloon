import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/money.dart';
import '../../core/platform/external_link.dart';
import '../../core/theme/chart_palette.dart';
import '../../core/ui/load_failed.dart';
import '../../core/ui/notice.dart';
import '../../core/ui/skeleton.dart';
import '../../domain/dashboard/growth.dart';
import '../../domain/join/cray_api.dart';
import '../../l10n/app_localizations.dart';
import '../join/join_controller.dart';

/// Who is due, and what earns (0127). On the dashboard, beside today.
///
/// The due list is every plan's: it is the cheapest proof that the app knows
/// the salon's customers, and a phone call from the counter wins back more of
/// them than any push. The insights are Growth's and Pro's; the server refuses
/// them on Starter whatever is shown here.

final growthApiProvider = Provider<GrowthApi?>((ref) {
  final api = ref.watch(crayApiProvider);
  return api is GrowthApi ? api as GrowthApi : null;
});

final dueCustomersProvider = FutureProvider<List<DueCustomer>>((ref) async {
  final api = ref.watch(growthApiProvider);
  if (api == null) return const [];
  return api.dueCustomers();
});

final insightsProvider = FutureProvider.family<Insights, int>((ref, days) async {
  final api = ref.watch(growthApiProvider);
  if (api == null) throw const CrayApiException(CrayErrorKind.server);
  return api.insights(days: days);
});

/// The dashboard's door to the due list. Quiet when there is nothing to show:
/// the dashboard is the point, and a failed side-call must not cost it.
class DueCard extends ConsumerWidget {
  const DueCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(growthApiProvider) == null) return const SizedBox.shrink();
    final l10n = AppL10n.of(context);
    final due = ref.watch(dueCustomersProvider).value;
    if (due == null) return const SizedBox.shrink();

    int count(String s) => due.where((c) => c.state == s).length;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        minVerticalPadding: 12,
        leading: const Icon(Icons.event_repeat_outlined),
        title: Text(l10n.dashDueTitle),
        subtitle: Text(
          due.isEmpty
              ? l10n.dashDueEmpty
              : l10n.dashDueSummary(count('due'), count('soon'), count('lapsed')),
        ),
        trailing: due.isEmpty ? null : const Icon(Icons.chevron_right),
        onTap: due.isEmpty
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const DueScreen()),
                ),
      ),
    );
  }
}

class DueScreen extends ConsumerWidget {
  const DueScreen({super.key, this.link = const UrlLauncherExternalLink()});

  final ExternalLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final due = ref.watch(dueCustomersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dashDueTitle)),
      body: SafeArea(
        child: switch (due) {
          AsyncData(:final value) => RefreshIndicator(
            onRefresh: () async => ref.invalidate(dueCustomersProvider),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(l10n.dueIntro, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                if (value.isEmpty) Text(l10n.dashDueEmpty),
                for (final c in value) _DueRow(c, link: link),
              ],
            ),
          ),
          AsyncValue(hasError: true) => LoadFailed(
            onRetry: () => ref.invalidate(dueCustomersProvider),
          ),
          _ => const SkeletonList(padding: EdgeInsets.all(16)),
        },
      ),
    );
  }
}

class _DueRow extends StatelessWidget {
  const _DueRow(this.c, {required this.link});

  final DueCustomer c;
  final ExternalLink link;

  Future<void> _call(BuildContext context) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final phone = c.phone!;
    final dial = phone.startsWith('+') ? phone : '+91$phone';
    final ok = await link.open(Uri.parse('tel:$dial'));
    // Nothing can dial: leave the number on screen - it is the point.
    if (!ok) messenger.notice(l10n.dueCallFailed(phone), kind: NoticeKind.problem);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final ml = MaterialLocalizations.of(context);
    // Status colours are fixed, never themed - and never the colour alone.
    final (label, colour) = switch (c.state) {
      'soon' => (l10n.dueStateSoon, ChartPalette.success),
      'lapsed' => (l10n.dueStateLapsed, ChartPalette.danger),
      _ => (l10n.dueStateDue, ChartPalette.warning),
    };
    final last = c.lastVisitAt == null ? '-' : ml.formatMediumDate(c.lastVisitAt!);

    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: text.titleMedium),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.circle, size: 10, color: colour),
                    const SizedBox(width: 6),
                    Text(label, style: text.labelMedium),
                  ],
                ),
                const SizedBox(height: 2),
                Text(l10n.dueLastVisit(last, c.visits), style: text.bodySmall),
              ],
            ),
          ),
          if (c.phone != null)
            IconButton(
              tooltip: l10n.dueCall,
              icon: const Icon(Icons.call_outlined),
              onPressed: () => _call(context),
            ),
        ],
      ),
    );
  }
}

/// What earns (Growth, Pro). Stylist revenue and tips, what sells, who spends,
/// and the win-backs that brought someone back - the number that pays for the
/// plan.
class InsightsSection extends ConsumerStatefulWidget {
  const InsightsSection({super.key, required this.winBack});

  final bool winBack;

  @override
  ConsumerState<InsightsSection> createState() => _InsightsSectionState();
}

class _InsightsSectionState extends ConsumerState<InsightsSection> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final insights = ref.watch(insightsProvider(_days));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.dashInsightsTitle, style: text.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final d in const [7, 30, 90])
              ChoiceChip(
                selected: d == _days,
                onSelected: (_) => setState(() => _days = d),
                label: Text(l10n.rulesDays(d)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        switch (insights) {
          AsyncData(:final value) => _InsightsBody(value, winBack: widget.winBack),
          AsyncValue(hasError: true) => LoadFailed(
            inline: true,
            onRetry: () => ref.invalidate(insightsProvider(_days)),
          ),
          _ => const SkeletonList(rows: 3),
        },
      ],
    );
  }
}

class _InsightsBody extends StatelessWidget {
  const _InsightsBody(this.i, {required this.winBack});

  final Insights i;
  final bool winBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    if (i.visits == 0 && i.winBackSent == 0) {
      return Text(l10n.dashInsightsEmpty, style: Theme.of(context).textTheme.bodyMedium);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (i.byStylist.isNotEmpty)
          _Group(l10n.dashByStylist, [
            for (final s in i.byStylist)
              _Line(
                s.name.isEmpty ? l10n.dashUnassigned : s.name,
                rupees(s.revenuePaise),
                caption: l10n.dashStylistLine(s.visits, rupees(s.tipsPaise)),
              ),
          ]),
        if (i.topServices.isNotEmpty)
          _Group(l10n.dashTopServices, [
            for (final s in i.topServices)
              _Line(s.name, l10n.dashCountMoney(s.count, rupees(s.revenuePaise))),
          ]),
        _Group(l10n.dashTopAddOns, [
          _Line(
            l10n.dashAddOnTakeUp,
            l10n.dashAddOnTakeUpValue(i.visitsWithAddOn, i.visits),
          ),
          for (final s in i.topAddOns)
            _Line(s.name, l10n.dashCountMoney(s.count, rupees(s.revenuePaise))),
        ]),
        if (i.topCustomers.isNotEmpty)
          _Group(l10n.dashTopCustomers, [
            for (final c in i.topCustomers)
              _Line(c.name, l10n.dashCountMoney(c.count, rupees(c.revenuePaise))),
          ]),
        if (winBack)
          _Group(l10n.dashWinBack, [
            _Line(l10n.dashWinBack, l10n.dashWinBackValue(i.winBackSent, i.winBackReturned)),
          ]),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.lines);

  final String title;
  final List<_Line> lines;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            ...lines,
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, {this.caption});

  final String label;
  final String value;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.bodyMedium),
                if (caption != null) Text(caption!, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Tabular figures, never animated (DESIGN 6.1).
          Text(value, style: text.bodyMedium?.copyWith(fontFeatures: moneyFeatures)),
        ],
      ),
    );
  }
}
