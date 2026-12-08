import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/sign_out.dart' show SignOutButton;
import '../../core/ui/action_tile.dart';
import '../../core/ui/fine_print.dart';
import '../../core/ui/made_by.dart';
import '../../core/ui/load_failed.dart';
import '../../app/providers.dart';
import '../../core/format/money.dart';
import '../../core/theme/cray_glass.dart';
import '../../domain/join/cray_api.dart';
import '../../core/ui/glass.dart';
import '../../core/ui/menu.dart';
import '../../core/ui/salon_mark.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/notice.dart';
import '../../domain/dashboard/growth.dart';
import '../../domain/salon/salon_account.dart';
import '../dashboard/growth_widgets.dart' show growthApiProvider;
import '../../l10n/app_localizations.dart';
import '../salon/salon_account.dart';
import '../../core/theme/icon_palette.dart';
import '../../core/ui/appearance.dart';
import '../../main.dart' show themeModeProvider;

/// O-More: everything an owner reaches less often than the day (Claude Design
/// O7-O13). The catalogue and the team are edited here; the salon's rules,
/// hours, billing and profile are SHOWN here and changed by Crayora in the
/// console - there is no owner write path for them, and a form that looked
/// editable but was refused would be worse than a page that says who to ask.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final ownerOrManager = ref.watch(canEditCatalogueProvider);
    final owner = ref.watch(sessionProvider)?.appRole == 'owner';
    final dashboard = ownerOrManager && hasFeature(ref, 'dashboard');

    return Scaffold(
      appBar: AppBar(title: const SalonTitle()),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(l10n.moreTitle, style: text.headlineMedium),
          const SizedBox(height: 16),
          // The day's shortcuts, as tiles: the things done between customers.
          ActionGrid(
            tiles: [
              ActionTile(
                icon: Icons.person_add_alt_1_outlined,
                label: l10n.moreTileWalkIn,
                tone: IconTone.indigo,
                onTap: () => context.go('/day/walk-in'),
              ),
              ActionTile(
                icon: Icons.people_outline,
                label: l10n.customersTitle,
                tone: IconTone.blue,
                onTap: () => context.go('/customers'),
              ),
              ActionTile(
                icon: Icons.report_gmailerrorred_outlined,
                label: l10n.moreTileAttention,
                tone: IconTone.rose,
                onTap: () => context.go('/attention'),
              ),
              if (dashboard)
                ActionTile(
                  icon: Icons.insights_outlined,
                  label: l10n.dashTitle,
                  tone: IconTone.emerald,
                  onTap: () => context.go('/dashboard'),
                ),
            ],
          ),
          MenuSection(
            title: l10n.moreSectionMenu,
            children: [
              MenuRow(
                icon: Icons.content_cut,
                title: l10n.catalogueServices,
                tone: IconTone.pink,
                subtitle: l10n.moreServicesSub,
                onTap: () => context.push('/catalogue/services'),
              ),
              // Add-ons are Growth's and Pro's (0125).
              if (hasFeature(ref, 'add_ons'))
                MenuRow(
                  icon: Icons.add_circle_outline,
                  title: l10n.catalogueAddOns,
                  tone: IconTone.violet,
                  subtitle: l10n.moreAddOnsSub,
                  onTap: () => context.push('/catalogue/addons'),
                ),
              MenuRow(
                icon: Icons.badge_outlined,
                title: l10n.staffTitle,
                tone: IconTone.blue,
                subtitle: l10n.moreTeamSub,
                onTap: () => context.push('/staff'),
              ),
              // Who can sign in - the owner's alone; the database refuses others.
              if (owner)
                MenuRow(
                  icon: Icons.key_outlined,
                  title: l10n.moreLoginsTitle,
                  tone: IconTone.slate,
                  subtitle: l10n.moreLoginsSub,
                  onTap: () => context.push('/staff/logins'),
                ),
            ],
          ),
          MenuSection(
            title: l10n.moreSectionSalon,
            children: [
              // The owner's banners on their customers' home screen (0121).
              if (ownerOrManager && hasFeature(ref, 'banners'))
                MenuRow(
                  icon: Icons.view_carousel_outlined,
                  title: l10n.bannersTitle,
                  subtitle: l10n.bannersSub,
                  tone: IconTone.rose,
                  onTap: () => context.push('/more/banners'),
                ),
              MenuRow(
                icon: Icons.rule,
                title: l10n.rulesTitle,
                tone: IconTone.teal,
                subtitle: l10n.moreRulesSub,
                onTap: () => context.push('/more/rules'),
              ),
              MenuRow(
                icon: Icons.schedule,
                title: l10n.hoursTitle,
                tone: IconTone.amber,
                subtitle: l10n.moreHoursSub,
                onTap: () => context.push('/more/hours'),
              ),
              if (ownerOrManager)
                MenuRow(
                  icon: Icons.receipt_long_outlined,
                  title: l10n.billingTitle,
                  tone: IconTone.emerald,
                  subtitle: l10n.moreBillingSub,
                  onTap: () => context.push('/more/billing'),
                ),
              MenuRow(
                icon: Icons.storefront_outlined,
                title: l10n.profileTitle,
                tone: IconTone.orange,
                subtitle: l10n.moreProfileSub,
                onTap: () => context.push('/more/profile'),
              ),
            ],
          ),
          MenuSection(
            title: l10n.appearanceTitle,
            children: [
              MenuRow(
                icon: themeModeIcon(ref.watch(themeModeProvider)),
                title: l10n.appearanceTitle,
                tone: IconTone.indigo,
                subtitle: themeModeName(l10n, ref.watch(themeModeProvider)),
                onTap: () => pickAppearance(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const FinePrint(),
          const SizedBox(height: 24),
          const SignOutButton(),
          const SizedBox(height: 16),
          const MadeByCrayora(),
        ],
      ),
    );
  }
}

/// A read-only page: a title, label/value rows, and one line saying who
/// changes it.
class _ReadOnlyPage extends StatelessWidget {
  const _ReadOnlyPage({
    required this.title,
    required this.children,
    required this.footer,
  });

  final String title;
  final List<Widget> children;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const SalonTitle()),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(title, style: text.headlineMedium),
          const SizedBox(height: 12),
          ...children,
          const SizedBox(height: 20),
          Text(footer, style: text.bodyMedium),
        ],
      ),
    );
  }
}

/// Label and value on one line, the value ending on the right edge.
///
/// The value takes its own width, up to 60% of the row, and the label the
/// rest: two equal halves wrapped "To the customer who invites" onto two lines
/// beside a three-character "₹100". [_Field.stacked] puts the value under the
/// label, for text that is long by nature - an address, an email - which a
/// half-width column broke mid-word ("hello@studionine.ex / ample").
class _Field extends StatelessWidget {
  const _Field(this.label, this.value) : stacked = false;

  const _Field.stacked(this.label, this.value) : stacked = true;

  final String label;
  final String value;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final valueStyle = text.titleMedium?.copyWith(fontFeatures: moneyFeatures);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: text.bodyMedium),
                const SizedBox(height: 4),
                Text(value, style: valueStyle),
              ],
            )
          : LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(label, style: text.bodyMedium)),
                  const SizedBox(width: 16),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.6),
                    child: Text(value, textAlign: TextAlign.end, style: valueStyle),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Text(label, style: Theme.of(context).textTheme.titleLarge),
  );
}

/// Loads the salon profile and hands it to [builder]; says so plainly when it
/// cannot.
class _WithProfile extends ConsumerWidget {
  const _WithProfile({required this.builder});

  final Widget Function(BuildContext context, SalonProfile profile) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(salonProfileProvider);
    // An error is shown the moment there is one - not after Riverpod's
    // background retries run out, which offline is a spinner for ~40 seconds.
    return switch (profile) {
      AsyncData(:final value?) => builder(context, value),
      AsyncData() || AsyncValue(hasError: true) => Scaffold(
        appBar: AppBar(title: const SalonTitle()),
        body: LoadFailed(onRetry: () => ref.invalidate(salonProfileProvider)),
      ),
      _ => Scaffold(
        appBar: AppBar(title: const SalonTitle()),
        body: const SkeletonList(padding: EdgeInsets.all(16)),
      ),
    };
  }
}

int? _paise(Map<String, Object?> rule, String key) =>
    (rule[key] as num?)?.toInt();

/// 500 -> "5%", 1250 -> "12.5%".
String _percent(int bp) =>
    '${(bp / 100).toStringAsFixed(bp % 100 == 0 ? 0 : 1)}%';

/// How long bonus credit lasts: shown to everyone, CHANGED only by the owner
/// (0097). A change applies to bonus given from now on - credit already given
/// keeps the date it was issued with, and the sheet says so before saving.
class _BonusExpiryRow extends ConsumerStatefulWidget {
  const _BonusExpiryRow({required this.days});

  final int days;

  @override
  ConsumerState<_BonusExpiryRow> createState() => _BonusExpiryRowState();
}

class _BonusExpiryRowState extends ConsumerState<_BonusExpiryRow> {
  static const _choices = [30, 60, 90, 180, 365, 0];
  bool _saving = false;

  String _label(AppL10n l10n, int days) =>
      days == 0 ? l10n.rulesNever : l10n.rulesDays(days);

  Future<void> _change() async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.rulesExpiryAsk,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.rulesExpiryNote,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            for (final d in _choices)
              ListTile(
                minTileHeight: 56,
                title: Text(_label(l10n, d)),
                trailing: d == widget.days ? const Icon(Icons.check) : null,
                onTap: () => Navigator.of(context).pop(d),
              ),
          ],
        ),
      ),
    );
    if (picked == null || picked == widget.days || !mounted) return;
    final api = ref.read(salonAccountApiProvider);
    if (api == null) return;
    setState(() => _saving = true);
    try {
      await api.setBonusExpiry(picked);
      ref.invalidate(salonProfileProvider);
      messenger.notice(l10n.rulesExpirySaved(_label(l10n, picked)));
    } on CrayApiException catch (e) {
      messenger.notice(
        e.kind == CrayErrorKind.salonUnavailable
            ? l10n.billingReadOnlyOther
            : l10n.rulesSaveFailed,
        kind: NoticeKind.problem,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final owner = ref.watch(sessionProvider)?.appRole == 'owner';

    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(l10n.rulesBonusLasts, style: text.bodyMedium),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              _label(l10n, widget.days),
              textAlign: TextAlign.end,
              style: text.titleMedium,
            ),
          ),
          if (owner) ...[
            const SizedBox(width: 8),
            _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: CrayGlass.of(context).ink,
                  ),
          ],
        ],
      ),
    );

    if (!owner) return row;
    return Semantics(
      button: true,
      label: l10n.rulesExpiryAsk,
      child: Pressable(onTap: _saving ? null : _change, child: row),
    );
  }
}

/// O10 - the salon's rules, as the money and the reminders actually apply
/// them: the same keys the ledger and the referral release read.
class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final birthday = hasFeature(ref, 'birthday');
    final winBack = hasFeature(ref, 'win_back');
    return _WithProfile(
      builder: (context, p) {
        final every = _paise(p.walletRule, 'topup_paise');
        final bonus = _paise(p.walletRule, 'bonus_paise');
        final minimum = _paise(p.walletRule, 'min_topup_paise');
        final expiry = _paise(p.walletRule, 'bonus_expiry_days');
        final referrer = _paise(p.rewardRule, 'referrer_paise');
        final friend = _paise(p.rewardRule, 'referred_paise');
        // 0128: rewards one referrer earns in a month; 10 when never set, 0 = no cap.
        final cap = _paise(p.rewardRule, 'referrer_monthly_cap') ?? 10;

        return _ReadOnlyPage(
          title: l10n.rulesTitle,
          footer: l10n.rulesFooter,
          children: [
            _Heading(l10n.walletTitle),
            if (bonus != null && every != null && bonus > 0)
              _Field(
                l10n.rulesBonus,
                l10n.rulesBonusValue(rupees(bonus), rupees(every)),
              )
            else
              _Field(l10n.rulesBonus, l10n.rulesNone),
            if (minimum != null)
              _Field(l10n.rulesSmallestTopup, rupees(minimum)),
            // The one rule the OWNER sets, here (RULES 5.3.3). 180 days when
            // never set - the same default the ledger applies (wallet_bonus_for).
            _BonusExpiryRow(days: expiry ?? 180),
            // Paid credit never expires - there is no field for it (RULES 7).
            _Field(l10n.rulesPaidCredit, l10n.rulesNeverExpires),
            if (referrer != null || friend != null) ...[
              _Heading(l10n.referTitle),
              _Field(l10n.rulesReferrer, rupees(referrer ?? 0)),
              _Field(l10n.rulesFriend, rupees(friend ?? 0)),
              _Field(
                l10n.rulesReferralCap,
                cap == 0 ? l10n.rulesReferralCapNone : l10n.rulesReferralCapValue(cap),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.rulesReferralWhen,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
            // The owner words it; nothing reaches the wallet (0113).
            if (birthday) ...[
              _Heading(l10n.rulesBirthdayHeading),
              _BirthdayOfferRow(offer: p.birthdayOffer),
            ],
            // Win-back (0127): the owner words it, once per lapse, never credit.
            if (winBack) ...[
              _Heading(l10n.rulesWinBackHeading),
              _WinBackRow(offer: p.winBackOffer, days: p.winBackDays),
            ],
            if (p.reminderCycleDays != null) ...[
              _Heading(l10n.rulesReminders),
              _Field(
                l10n.rulesRemindAfter,
                l10n.rulesDays(p.reminderCycleDays!),
              ),
            ],
            if ((p.cancellationPolicy ?? '').trim().isNotEmpty) ...[
              _Heading(l10n.rulesCancellation),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  p.cancellationPolicy!,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// O12 - what the salon pays Crayora, and when. Owners and managers only; the
/// server does not send the price to anyone else (0087).
class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final ml = MaterialLocalizations.of(context);
    final billing = ref.watch(salonBillingProvider).value ?? SalonBilling.open;
    final state = switch (billing.state) {
      'active' => l10n.billingActive,
      'grace' => l10n.billingGrace,
      'suspended' => l10n.billingSuspended,
      'purge_due' => l10n.billingClosing,
      _ => l10n.billingUnbilled,
    };

    return _ReadOnlyPage(
      title: l10n.billingTitle,
      footer: l10n.billingFooter,
      children: [
        if (billing.plan != null) _Field(l10n.billingPlan, billing.plan!),
        _Field(l10n.billingStatus, state),
        if (billing.yearly && billing.renewalPaise != null)
          _Field(l10n.billingYearly, rupees(billing.renewalPaise!))
        else if (billing.monthlyPricePaise != null)
          _Field(l10n.billingMonthly, rupees(billing.monthlyPricePaise!)),
        if (billing.renewsAt != null)
          _Field(
            l10n.billingPaidUntil,
            ml.formatMediumDate(billing.renewsAt!.toLocal()),
          ),
      ],
    );
  }
}

/// O13 - the salon as its customers see it, and who answers privacy questions.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return _WithProfile(
      builder: (context, p) {
        final privacy = [
          p.grievanceName,
          p.grievanceEmail ?? p.grievancePhone,
        ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');
        return _ReadOnlyPage(
          title: l10n.profileTitle,
          footer: l10n.profileFooter,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: SalonMark(size: 56),
              ),
            ),
            _Field.stacked(l10n.meName, p.displayName),
            if ((p.legalName ?? '').isNotEmpty)
              _Field.stacked(l10n.profileLegalName, p.legalName!),
            if ((p.address ?? '').isNotEmpty)
              _Field.stacked(l10n.profileAddress, p.address!),
            if ((p.phone ?? '').isNotEmpty) _Field.stacked(l10n.mePhone, p.phone!),
            if ((p.email ?? '').isNotEmpty) _Field.stacked(l10n.profileEmail, p.email!),
            _Field.stacked(
              'GSTIN',
              p.gstNumber == null
                  ? l10n.profileNoGst
                  : p.gstRateBp == null
                  ? p.gstNumber!
                  : '${p.gstNumber} · ${_percent(p.gstRateBp!)}',
            ),
            if (privacy.isNotEmpty) _Field.stacked(l10n.profilePrivacyContact, privacy),
          ],
        );
      },
    );
  }
}

/// The birthday offer, in the owner's words (0113). Shown to everyone on the
/// team; changed by the owner only, as bonus expiry is.
class _BirthdayOfferRow extends ConsumerStatefulWidget {
  const _BirthdayOfferRow({required this.offer});

  final String? offer;

  @override
  ConsumerState<_BirthdayOfferRow> createState() => _BirthdayOfferRowState();
}

class _BirthdayOfferRowState extends ConsumerState<_BirthdayOfferRow> {
  bool _saving = false;

  Future<void> _change() async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // null = dismissed; '' = turn off; anything else = the new offer. The sheet
    // owns its text field: disposing it here, while the sheet is still
    // animating closed, crashed (found by the widget test).
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BirthdayOfferSheet(current: widget.offer),
    );
    if (picked == null || !mounted) return;
    final next = picked.isEmpty ? null : picked;
    if (next == widget.offer) return;
    final api = ref.read(salonAccountApiProvider);
    if (api == null) return;
    setState(() => _saving = true);
    try {
      await api.setBirthdayOffer(next);
      ref.invalidate(salonProfileProvider);
      messenger.notice(l10n.rulesBirthdaySaved);
    } on CrayApiException catch (e) {
      messenger.notice(
        e.kind == CrayErrorKind.salonUnavailable
            ? l10n.billingReadOnlyOther
            : l10n.rulesSaveFailed,
        kind: NoticeKind.problem,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final owner = ref.watch(sessionProvider)?.appRole == 'owner';

    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(l10n.rulesBirthdayOffer, style: text.bodyMedium),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              widget.offer ?? l10n.rulesBirthdayOff,
              textAlign: TextAlign.end,
              style: text.titleMedium,
            ),
          ),
          if (owner) ...[
            const SizedBox(width: 8),
            _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.edit_outlined, size: 20),
          ],
        ],
      ),
    );
    if (!owner) return row;
    return Semantics(
      button: true,
      label: l10n.rulesBirthdayOffer,
      child: InkWell(onTap: _saving ? null : _change, child: row),
    );
  }
}

class _BirthdayOfferSheet extends StatefulWidget {
  const _BirthdayOfferSheet({required this.current});

  final String? current;

  @override
  State<_BirthdayOfferSheet> createState() => _BirthdayOfferSheetState();
}

class _BirthdayOfferSheetState extends State<_BirthdayOfferSheet> {
  late final _controller = TextEditingController(text: widget.current ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return SafeArea(
      child: Padding(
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
            Text(
              l10n.rulesBirthdayAsk,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.rulesBirthdayNote,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: l10n.rulesBirthdayHint),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop(_controller.text.trim()),
              child: Text(l10n.rulesBirthdaySave),
            ),
            if (widget.current != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(''),
                child: Text(l10n.rulesBirthdayTurnOff),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The win-back offer (0127), in the owner's words, and how long since the
/// last visit counts as lapsed. Shown to the team; changed by the owner only.
class _WinBackRow extends ConsumerStatefulWidget {
  const _WinBackRow({required this.offer, required this.days});

  final String? offer;
  final int days;

  @override
  ConsumerState<_WinBackRow> createState() => _WinBackRowState();
}

class _WinBackRowState extends ConsumerState<_WinBackRow> {
  bool _saving = false;

  Future<void> _change() async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showModalBottomSheet<(String, int)>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _WinBackSheet(current: widget.offer, days: widget.days),
    );
    if (picked == null || !mounted) return;
    final (text, days) = picked;
    final next = text.isEmpty ? null : text;
    if (next == widget.offer && days == widget.days) return;
    final api = ref.read(growthApiProvider);
    if (api == null) return;
    setState(() => _saving = true);
    try {
      final refused = await api.setWinBack(next, days);
      if (refused == null) {
        ref.invalidate(salonProfileProvider);
        messenger.notice(l10n.rulesWinBackSaved);
      } else {
        messenger.notice(
          refused == WinBackRefusal.salonUnavailable
              ? l10n.billingReadOnlyOther
              : l10n.rulesSaveFailed,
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
    final text = Theme.of(context).textTheme;
    final owner = ref.watch(sessionProvider)?.appRole == 'owner';

    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(l10n.rulesWinBackOffer, style: text.bodyMedium),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              widget.offer == null
                  ? l10n.rulesBirthdayOff
                  : l10n.rulesWinBackValue(widget.offer!, widget.days),
              textAlign: TextAlign.end,
              style: text.titleMedium,
            ),
          ),
          if (owner) ...[
            const SizedBox(width: 8),
            _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.edit_outlined, size: 20),
          ],
        ],
      ),
    );
    if (!owner) return row;
    return Semantics(
      button: true,
      label: l10n.rulesWinBackOffer,
      child: InkWell(onTap: _saving ? null : _change, child: row),
    );
  }
}

class _WinBackSheet extends StatefulWidget {
  const _WinBackSheet({required this.current, required this.days});

  final String? current;
  final int days;

  @override
  State<_WinBackSheet> createState() => _WinBackSheetState();
}

class _WinBackSheetState extends State<_WinBackSheet> {
  static const _choices = [30, 45, 60, 90, 120];
  late final _controller = TextEditingController(text: widget.current ?? '');
  late int _days = _choices.contains(widget.days) ? widget.days : 60;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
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
            Text(l10n.rulesWinBackAsk, style: text.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.rulesWinBackNote, style: text.bodyMedium),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLength: 120,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: l10n.rulesWinBackHint),
            ),
            const SizedBox(height: 8),
            Text(l10n.rulesWinBackAfter, style: text.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final d in _choices)
                  ChoiceChip(
                    selected: d == _days,
                    onSelected: (_) => setState(() => _days = d),
                    label: Text(l10n.rulesDays(d)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).pop((_controller.text.trim(), _days)),
              child: Text(l10n.rulesBirthdaySave),
            ),
            if (widget.current != null) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(('', _days)),
                child: Text(l10n.rulesBirthdayTurnOff),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
