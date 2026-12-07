import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/load_failed.dart';
import '../../app/providers.dart';
import '../../core/ui/salon_mark.dart';
import '../../core/ui/skeleton.dart';
import '../../core/ui/notice.dart';
import '../../domain/join/cray_api.dart';
import '../../domain/salon/staff_logins.dart';
import '../../l10n/app_localizations.dart';
import '../join/join_controller.dart';
import '../../core/ui/code_boxes.dart';

/// The owner's controls for who can sign in (0106). Null when the signed-in
/// API offers none - a test, or a build without it - and the screen says less.
final staffLoginsApiProvider = Provider<StaffLoginsApi?>((ref) {
  final api = ref.watch(crayApiProvider);
  return api is StaffLoginsApi ? api as StaffLoginsApi : null;
});

final staffLoginsProvider = FutureProvider<List<StaffLogin>>((ref) async {
  final api = ref.watch(staffLoginsApiProvider);
  return await api?.staffLogins() ?? const [];
});

/// Only the OWNER manages logins - the database refuses anyone else (0106);
/// the entry is hidden from them too, so nobody meets a button that fails.
final canManageLoginsProvider = Provider<bool>(
  (ref) => ref.watch(sessionProvider)?.appRole == 'owner',
);

String loginRefusalText(AppL10n l10n, LoginRefusal r) => switch (r) {
  LoginRefusal.numberInUse => l10n.loginsNumberInUse,
  LoginRefusal.badPhone => l10n.loginsBadPhone,
  LoginRefusal.nameRequired => l10n.loginsNameRequired,
  LoginRefusal.ownerLogin => l10n.loginsOwnLogin,
  LoginRefusal.planLimit => l10n.loginsPlanLimit,
  LoginRefusal.wrongCode => l10n.loginsWrongCode,
  LoginRefusal.codeExpired => l10n.otpExpired,
  LoginRefusal.tooManyCodes => l10n.loginsTooManyCodes,
  LoginRefusal.sendFailed => l10n.loginsSendFailed,
  LoginRefusal.salonUnavailable || LoginRefusal.notFound => l10n.loginsFailed,
};

class LoginsScreen extends ConsumerWidget {
  const LoginsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final logins = ref.watch(staffLoginsProvider);

    return Scaffold(
      appBar: AppBar(title: const SalonTitle()),
      // Owner only, as the database is (0106) - a manager or stylist who
      // reaches this screen by a link meets no button that would fail.
      floatingActionButton: ref.watch(canManageLoginsProvider)
          ? FloatingActionButton.extended(
              onPressed: () => _add(context, ref),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l10n.loginsAdd),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(staffLoginsProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Text(l10n.loginsTitle, style: text.headlineMedium),
            const SizedBox(height: 8),
            Text(l10n.loginsIntro, style: text.bodyMedium),
            const SizedBox(height: 16),
            switch (logins) {
              AsyncData(:final value) => Column(
                children: [
                  for (final (i, l) in value.indexed) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _LoginTile(login: l),
                  ],
                ],
              ),
              AsyncValue(hasError: true) => LoadFailed(
                inline: true,
                onRetry: () => ref.invalidate(staffLoginsProvider),
              ),
              _ => const SkeletonList(rows: 3, padding: EdgeInsets.all(24)),
            },
          ],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final api = ref.read(staffLoginsApiProvider);
    if (api == null) return;
    // The sheet does both steps itself (0126): the details, then the code the
    // staff member reads out. It returns the name only once the login exists.
    final added = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _AddLoginSheet(api: api),
    );
    if (added == null) return;
    messenger.notice(l10n.loginsAdded(added), kind: NoticeKind.done);
    ref.invalidate(staffLoginsProvider);
  }
}

class _LoginTile extends ConsumerWidget {
  const _LoginTile({required this.login});

  final StaffLogin login;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final role = switch (login.role) {
      LoginRole.owner => l10n.loginsRoleOwner,
      LoginRole.manager => l10n.loginsRoleManager,
      LoginRole.staff => l10n.loginsRoleStylist,
    };
    final status = !login.active
        ? l10n.loginsSwitchedOff
        : (login.signedIn ? l10n.loginsCanSignIn : l10n.loginsNotYet);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(login.name, style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    '$role · ••••${login.phoneLast4}',
                    style: text.bodyMedium,
                  ),
                  Text(status, style: text.bodySmall),
                ],
              ),
            ),
            if (login.role != LoginRole.owner)
              Semantics(
                label: login.active
                    ? l10n.loginsSwitchOff
                    : l10n.loginsSwitchOn,
                child: Switch(
                  value: login.active,
                  onChanged: ref.watch(canManageLoginsProvider)
                      ? (on) => _set(context, ref, on)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _set(BuildContext context, WidgetRef ref, bool on) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final api = ref.read(staffLoginsApiProvider);
    if (api == null) return;
    try {
      final r = await api.setStaffLoginActive(login.id, active: on);
      if (!r.ok) {
        messenger.notice(loginRefusalText(l10n, r.refusal!), kind: NoticeKind.problem);
      }
      ref.invalidate(staffLoginsProvider);
    } on CrayApiException {
      messenger.notice(l10n.loginsFailed, kind: NoticeKind.problem);
    }
  }
}

class _AddLoginSheet extends StatefulWidget {
  const _AddLoginSheet({required this.api});

  final StaffLoginsApi api;

  @override
  State<_AddLoginSheet> createState() => _AddLoginSheetState();
}

class _AddLoginSheetState extends State<_AddLoginSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  LoginRole _role = LoginRole.staff;

  /// Set once a code has gone out: the sheet is on its second step.
  String? _challengeId;
  int _secondsLeft = 0;
  Timer? _timer;
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String get _last4 {
    final digits = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.length >= 4 ? digits.substring(digits.length - 4) : digits;
  }

  Future<void> _send() async {
    final l10n = AppL10n.of(context);
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty) return setState(() => _problem = l10n.loginsNameRequired);
    if (phone.isEmpty) return setState(() => _problem = l10n.loginsBadPhone);
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final r = await widget.api.sendStaffCode(name: name, phone: phone, role: _role);
      if (!mounted) return;
      if (!r.sent) return setState(() => _problem = loginRefusalText(l10n, r.refusal!));
      _code.clear();
      _challengeId = r.challengeId;
      _countdown(r.expiresIn);
    } on CrayApiException {
      if (mounted) setState(() => _problem = l10n.loginsFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _countdown(int seconds) {
    _timer?.cancel();
    setState(() => _secondsLeft = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _secondsLeft = _secondsLeft > 0 ? _secondsLeft - 1 : 0);
      if (_secondsLeft == 0) t.cancel();
    });
  }

  Future<void> _confirm() async {
    final l10n = AppL10n.of(context);
    final code = _code.text.trim();
    final id = _challengeId;
    if (id == null || code.length < 4) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final r = await widget.api.confirmStaffCode(challengeId: id, code: code);
      if (!mounted) return;
      if (r.ok) return Navigator.of(context).pop(_name.text.trim());
      setState(() {
        _problem = loginRefusalText(l10n, r.refusal!);
        // A dead code cannot be retried; only a new one can.
        if (r.refusal == LoginRefusal.codeExpired) _secondsLeft = 0;
        // Refusals about the person, not the code, send the owner back a step.
        if (r.refusal != LoginRefusal.wrongCode && r.refusal != LoginRefusal.codeExpired) {
          _challengeId = null;
        }
      });
    } on CrayApiException {
      if (mounted) setState(() => _problem = l10n.loginsFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final onCode = _challengeId != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.loginsAdd, style: text.titleLarge),
          const SizedBox(height: 16),
          if (!onCode) ...[
            TextField(
              controller: _name,
              enabled: !_busy,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.loginsName),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: !_busy,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.loginsPhone),
            ),
            const SizedBox(height: 16),
            RadioGroup<LoginRole>(
              groupValue: _role,
              onChanged: (r) => setState(() => _role = r ?? _role),
              child: Column(
                children: [
                  RadioListTile<LoginRole>(
                    value: LoginRole.staff,
                    title: Text(l10n.loginsRoleStylist),
                    subtitle: Text(l10n.loginsStylistHint),
                  ),
                  RadioListTile<LoginRole>(
                    value: LoginRole.manager,
                    title: Text(l10n.loginsRoleManager),
                    subtitle: Text(l10n.loginsManagerHint),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(l10n.loginsWhyCode, style: text.bodySmall),
          ] else ...[
            Text(
              l10n.loginsCodeIntro(_last4, _name.text.trim()),
              style: text.bodyMedium,
            ),
            const SizedBox(height: 12),
            CodeBoxes(
              controller: _code,
              label: l10n.loginsCode,
              enabled: !_busy,
              autofocus: true,
              onComplete: (_) => _confirm(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (_secondsLeft > 0)
                  Text(l10n.otpExpiresIn(_secondsLeft), style: text.bodySmall)
                else
                  TextButton(
                    onPressed: _busy ? null : _send,
                    child: Text(l10n.otpResend),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: _busy ? null : () => setState(() {
                    _challengeId = null;
                    _problem = null;
                    _timer?.cancel();
                  }),
                  child: Text(l10n.otpChangeNumber),
                ),
              ],
            ),
          ],
          if (_problem case final p?) ...[
            const SizedBox(height: 8),
            Text(p, style: text.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _busy ? null : (onCode ? _confirm : _send),
            child: Text(onCode ? l10n.otpVerify : l10n.loginsSendCode),
          ),
        ],
      ),
    );
  }
}
