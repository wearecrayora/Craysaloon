import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart' show sessionProvider;
import '../../core/platform/external_link.dart';
import '../../core/ui/glass.dart' show Appear;
import '../../core/ui/load_failed.dart';
import '../../core/ui/notice.dart';
import '../../core/ui/skeleton.dart';
import '../../domain/join/cray_api.dart';
import '../../domain/ratings/ratings.dart';
import '../../l10n/app_localizations.dart';
import '../join/join_controller.dart';

/// Visit ratings (0128).
///
/// The customer rates privately; a low rating goes straight to the owner, who
/// can put it right. EVERY customer who rates is then offered the salon's
/// public review link - one star or five. Asking only the happy ones is review
/// gating: Google forbids it, and it is the fake-review pattern BIS IS
/// 19000:2022 is written against (PRD 10.6). The negative control proves the
/// server keeps it that way.

final ratingApiProvider = Provider<RatingApi?>((ref) {
  final api = ref.watch(crayApiProvider);
  return api is RatingApi ? api as RatingApi : null;
});

final myRatingPromptProvider = FutureProvider<RatingPrompt?>((ref) async {
  final api = ref.watch(ratingApiProvider);
  if (api == null) return null;
  try {
    return await api.myRatingPrompt();
  } on CrayApiException {
    // A side card: a failure here must never cost the home screen.
    return null;
  }
});

final ratingSummaryProvider = FutureProvider<RatingSummary>((ref) async {
  final api = ref.watch(ratingApiProvider);
  if (api == null) throw const CrayApiException(CrayErrorKind.server);
  return api.ratingSummary();
});

// ---------------------------------------------------------------------------
// Customer: "How was your visit?"
// ---------------------------------------------------------------------------

class RatingCard extends ConsumerStatefulWidget {
  const RatingCard({super.key, this.link = const UrlLauncherExternalLink()});

  final ExternalLink link;

  @override
  ConsumerState<RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends ConsumerState<RatingCard> {
  /// Set once the rating is in: the thank-you replaces the question.
  RatingResult? _done;

  Future<void> _rate(RatingPrompt prompt, int stars) async {
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<RatingResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _RateSheet(prompt: prompt, stars: stars),
    );
    if (result == null || !mounted) return;
    setState(() => _done = result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final done = _done;

    if (done != null) {
      final url = done.reviewUrl;
      return _Shell(
        icon: Icons.favorite_outline,
        title: l10n.rateThanksTitle,
        body: url == null ? l10n.rateThanksBody : l10n.rateThanksAskReview,
        children: [
          if (url != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.open_in_new, size: 18),
              label: Text(l10n.rateLeaveReview),
              onPressed: () => widget.link.open(Uri.parse(url)),
            ),
          ],
        ],
      );
    }

    final prompt = ref.watch(myRatingPromptProvider).value;
    if (prompt == null) return const SizedBox.shrink();
    final what = [
      if (prompt.services.isNotEmpty) prompt.services,
      if (prompt.staff != null && prompt.staff!.isNotEmpty) l10n.rateWith(prompt.staff!),
    ].join(' · ');
    return _Shell(
      icon: Icons.star_outline,
      title: l10n.rateTitle,
      body: what.isEmpty ? l10n.rateBody : what,
      children: [
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: l10n.rateStars(i),
                iconSize: 32,
                icon: const Icon(Icons.star_border_rounded),
                onPressed: () => _rate(prompt, i),
              ),
          ],
        ),
        Text(l10n.ratePrivate, style: text.bodySmall),
      ],
    );
  }
}

class _Shell extends StatelessWidget {
  const _Shell({
    required this.icon,
    required this.title,
    required this.body,
    this.children = const [],
  });

  final IconData icon;
  final String title;
  final String body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Appear(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: text.titleMedium),
                          const SizedBox(height: 2),
                          Text(body, style: text.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RateSheet extends ConsumerStatefulWidget {
  const _RateSheet({required this.prompt, required this.stars});

  final RatingPrompt prompt;
  final int stars;

  @override
  ConsumerState<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends ConsumerState<_RateSheet> {
  late int _stars = widget.stars;
  final _comment = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppL10n.of(context);
    final api = ref.read(ratingApiProvider);
    if (api == null) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final comment = _comment.text.trim();
      final result = await api.rateVisit(
        widget.prompt.visitId,
        _stars,
        comment.isEmpty ? null : comment,
      );
      if (!mounted) return;
      if (result.ok || result.refusal == RatingRefusal.alreadyRated) {
        ref.invalidate(myRatingPromptProvider);
        Navigator.of(context).pop(result);
        return;
      }
      setState(() {
        _busy = false;
        _problem = result.refusal == RatingRefusal.tooLate
            ? l10n.rateTooLate
            : l10n.rateFailed;
      });
    } on CrayApiException {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = l10n.rateFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.rateTitle, style: text.titleLarge),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    tooltip: l10n.rateStars(i),
                    iconSize: 40,
                    // Stars use the text colour, never the brand colour or a
                    // status colour: a rating is not a warning.
                    color: scheme.onSurface,
                    icon: Icon(
                      i <= _stars ? Icons.star_rounded : Icons.star_border_rounded,
                    ),
                    onPressed: _busy ? null : () => setState(() => _stars = i),
                  ),
              ],
            ),
            Text(
              l10n.rateStars(_stars),
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _comment,
              maxLength: 500,
              maxLines: 3,
              minLines: 2,
              enabled: !_busy,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: _stars <= 3 ? l10n.rateWhatWrong : l10n.rateComment,
              ),
            ),
            Text(l10n.ratePrivate, style: text.bodySmall),
            if (_problem != null) ...[
              const SizedBox(height: 8),
              Text(_problem!, style: text.bodyMedium?.copyWith(color: scheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _send,
              child: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.rateSend),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Owner and manager: what customers said.
// ---------------------------------------------------------------------------

/// The dashboard's door to the ratings. Quiet until somebody has rated or
/// failed to load - the dashboard is the point.
class RatingsCard extends ConsumerWidget {
  const RatingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(ratingApiProvider) == null) return const SizedBox.shrink();
    final l10n = AppL10n.of(context);
    final s = ref.watch(ratingSummaryProvider).value;
    if (s == null) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        minVerticalPadding: 12,
        leading: const Icon(Icons.star_outline),
        title: Text(l10n.ratingsTitle),
        subtitle: Text(
          s.count == 0
              ? l10n.ratingsEmpty
              : l10n.ratingsSummary(s.average?.toStringAsFixed(1) ?? '-', s.count, s.low),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RatingsScreen()),
        ),
      ),
    );
  }
}

class RatingsScreen extends ConsumerWidget {
  const RatingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final ml = MaterialLocalizations.of(context);
    final summary = ref.watch(ratingSummaryProvider);
    final owner = ref.watch(sessionProvider)?.appRole == 'owner';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ratingsTitle)),
      body: summary.when(
        loading: () => const SkeletonList(),
        error: (_, _) => LoadFailed(onRetry: () => ref.invalidate(ratingSummaryProvider)),
        data: (s) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(ratingSummaryProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _Figure(
                      label: l10n.ratingsAverage,
                      value: s.average?.toStringAsFixed(1) ?? '-',
                    ),
                  ),
                  Expanded(child: _Figure(label: l10n.ratingsCount, value: '${s.count}')),
                  Expanded(child: _Figure(label: l10n.ratingsLow, value: '${s.low}')),
                ],
              ),
              const SizedBox(height: 8),
              Text(l10n.ratingsPeriod, style: text.bodySmall),
              const SizedBox(height: 16),
              _ReviewLinkTile(url: s.reviewUrl, editable: owner),
              const SizedBox(height: 16),
              if (s.recent.isEmpty)
                Text(l10n.ratingsEmpty, style: text.bodyMedium)
              else
                for (final r in s.recent)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r.name),
                    subtitle: (r.comment ?? '').isEmpty ? null : Text(r.comment!),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${'★' * r.stars}${'☆' * (5 - r.stars)}',
                          semanticsLabel: l10n.rateStars(r.stars),
                          style: text.titleSmall,
                        ),
                        if (r.at != null)
                          Text(ml.formatShortMonthDay(r.at!), style: text.bodySmall),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          value,
          style: text.headlineSmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(label, style: text.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}

/// The salon's public review link (Google, usually). The owner sets it; it is
/// offered to everyone who rates.
class _ReviewLinkTile extends ConsumerStatefulWidget {
  const _ReviewLinkTile({required this.url, required this.editable});

  final String? url;
  final bool editable;

  @override
  ConsumerState<_ReviewLinkTile> createState() => _ReviewLinkTileState();
}

class _ReviewLinkTileState extends ConsumerState<_ReviewLinkTile> {
  bool _saving = false;

  Future<void> _edit() async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController(text: widget.url ?? '');
    final next = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            20 + MediaQuery.viewInsetsOf(sheet).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.reviewLinkTitle, style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(l10n.reviewLinkNote, style: Theme.of(sheet).textTheme.bodyMedium),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: l10n.reviewLinkField,
                  hintText: 'https://g.page/r/...',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(sheet).pop(controller.text.trim()),
                child: Text(l10n.actionSave),
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();
    if (next == null || !mounted) return;
    if (next == (widget.url ?? '')) return;
    final api = ref.read(ratingApiProvider);
    if (api == null) return;
    setState(() => _saving = true);
    try {
      final refused = await api.setReviewUrl(next.isEmpty ? null : next);
      if (refused == null) {
        ref.invalidate(ratingSummaryProvider);
        messenger.notice(l10n.reviewLinkSaved);
      } else {
        messenger.notice(
          refused == 'bad_url' ? l10n.reviewLinkBad : l10n.rulesSaveFailed,
          kind: NoticeKind.problem,
        );
      }
    } on CrayApiException {
      messenger.notice(l10n.rulesSaveFailed, kind: NoticeKind.problem);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(Icons.public),
        title: Text(l10n.reviewLinkTitle),
        subtitle: Text(widget.url ?? l10n.reviewLinkUnset),
        trailing: !widget.editable
            ? null
            : _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.edit_outlined),
        onTap: widget.editable && !_saving ? _edit : null,
      ),
    );
  }
}
