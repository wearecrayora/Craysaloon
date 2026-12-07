import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/branding_store.dart';
import '../../domain/customer/customer.dart' show CustomerApi;
import '../../domain/join/cray_api.dart';
import '../../domain/referral/referral.dart';
import '../../domain/join/join_code.dart';
import '../../main.dart' show localeCode, localeProvider;

/// Where the customer is in the join flow.
///
/// Salon code first, then login (`RULES.md` 4.1): there is no step here that
/// asks for a phone number before the salon is known, and binding is not a step
/// at all - the server does it inside verification, before it issues a session
/// (ADR-39). So there is no "bound?" state to recover from.
enum JoinStep { code, confirm, phone, otp, done }

/// A failure the customer can read. Deliberately not the exception: the UI must
/// never render a server message, and [alreadyBound] must never name a salon.
enum JoinProblem {
  none,
  codeNotFound,
  salonUnavailable,
  rateLimited,
  offline,
  invalidPhone,
  wrongCode,
  otpExpired,
  alreadyBound,
  accountConflict,
  // 0110: the age question is answered before a code is sent; under 18 needs
  // a parent or guardian.
  ageRequired,
  guardianRequired,
  // 27 Oct 2026: the notice is read to the end and agreed to before a code is
  // sent; and the staff door refuses a number the salon has not added.
  noticeRequired,
  notStaff,
  generic,
}

class JoinState {
  const JoinState({
    this.step = JoinStep.code,
    this.busy = false,
    this.problem = JoinProblem.none,
    this.salon,
    this.code = '',
    this.phone = '',
    this.challenge,
    this.attemptsLeft,
    this.outcome,
    this.promotional = false,
    this.whatsapp = false,
    this.adult,
    this.guardianName = '',
    this.guardianConfirms = false,
    this.referral,
    this.staff = false,
    this.noticeRead = false,
    this.noticeAccepted = false,
  });

  /// Came through "Sign in as salon owner / staff" (0121): a separate account,
  /// no customer notice or age question - this is the salon's own login.
  final bool staff;

  /// The notice was opened and scrolled to its end - only then can it be
  /// agreed to.
  final bool noticeRead;
  final bool noticeAccepted;

  final JoinStep step;
  final bool busy;
  final JoinProblem problem;
  final SalonSummary? salon;

  /// The code the customer typed, canonical. `start_join` takes a code, not a
  /// salon id: the server resolves it again rather than trusting our lookup.
  final String code;

  /// A friend's referral code, if the link that opened the app carried one.
  ///
  /// Claimed AFTER binding, never before: there is no customer to attach it to
  /// until then. A referral that fails to claim must never affect the join -
  /// the salon is the point, the referral is a bonus (RULES 10).
  final String? referral;

  /// Held only to show "sent to …" and to resend. Never persisted, never logged.
  final String phone;
  final OtpChallenge? challenge;
  final int? attemptsLeft;
  final LoginOutcome? outcome;

  /// Marketing consent, opt-in, starting false (`RULES.md` 11).
  final bool promotional;
  final bool whatsapp;

  /// Null until the person answers - nothing is pre-selected (0110).
  final bool? adult;
  final String guardianName;
  final bool guardianConfirms;

  JoinState copyWith({
    JoinStep? step,
    bool? busy,
    JoinProblem? problem,
    SalonSummary? salon,
    String? code,
    String? referral,
    String? phone,
    OtpChallenge? challenge,
    int? attemptsLeft,
    LoginOutcome? outcome,
    bool? promotional,
    bool? whatsapp,
    bool? adult,
    String? guardianName,
    bool? guardianConfirms,
    bool? staff,
    bool? noticeRead,
    bool? noticeAccepted,
  }) {
    return JoinState(
      step: step ?? this.step,
      busy: busy ?? this.busy,
      problem: problem ?? this.problem,
      salon: salon ?? this.salon,
      code: code ?? this.code,
      referral: referral ?? this.referral,
      phone: phone ?? this.phone,
      challenge: challenge ?? this.challenge,
      attemptsLeft: attemptsLeft ?? this.attemptsLeft,
      outcome: outcome ?? this.outcome,
      promotional: promotional ?? this.promotional,
      whatsapp: whatsapp ?? this.whatsapp,
      adult: adult ?? this.adult,
      guardianName: guardianName ?? this.guardianName,
      guardianConfirms: guardianConfirms ?? this.guardianConfirms,
      staff: staff ?? this.staff,
      noticeRead: noticeRead ?? this.noticeRead,
      noticeAccepted: noticeAccepted ?? this.noticeAccepted,
    );
  }
}

/// Injected, so the flow can be driven in tests without a network.
final crayApiProvider = Provider<CrayApi>((ref) {
  throw UnimplementedError('crayApiProvider must be overridden at startup');
});

final deviceKeyProvider = Provider<String>((ref) => 'unset');

final brandingStoreProvider = Provider<BrandingStore>((ref) => BrandingStore());

/// The branding cached on disk at startup, if any. Overridden in main();
/// null in tests, which is also what a fresh install looks like.
final initialBrandingProvider = Provider<CachedBranding?>((ref) => null);

/// The branding the app is currently wearing. Set the moment a code resolves, so
/// the login screen already carries the salon's brand (PHASES M3 done-when),
/// and restored from the cache at startup so that is true offline too.
class ResolvedBranding extends Notifier<CachedBranding?> {
  @override
  CachedBranding? build() => ref.watch(initialBrandingProvider);

  void wear(CachedBranding branding) => state = branding;

  /// Signed out: back to neutral, never still wearing the salon just left.
  void clear() => state = null;
}

final resolvedBrandingProvider =
    NotifierProvider<ResolvedBranding, CachedBranding?>(ResolvedBranding.new);

class JoinController extends Notifier<JoinState> {
  @override
  JoinState build() => const JoinState();

  CrayApi get _api => ref.read(crayApiProvider);

  /// U2. The code is normalised locally only to catch a typo early; the server
  /// decides what exists.
  Future<void> submitCode(String raw, {String? referral}) async {
    // The sixth box submits by itself; a tap on Continue in the same moment
    // must not spend a second lookup (they are rate-limited per device).
    if (state.busy) return;
    final code = JoinCode.tryParse(raw);
    if (code == null) {
      state = state.copyWith(problem: JoinProblem.codeNotFound);
      return;
    }

    state = state.copyWith(busy: true, problem: JoinProblem.none);
    try {
      final salon = await _api.resolveJoinCode(
        code.value,
        deviceKey: ref.read(deviceKeyProvider),
      );
      if (salon == null) {
        // A salon in setup and a code that does not exist are the same answer,
        // on purpose: a leaked QR must not confirm that a salon is coming.
        state = state.copyWith(busy: false, problem: JoinProblem.codeNotFound);
        return;
      }

      final branding = CachedBranding(
        salonId: salon.salonId,
        displayName: salon.displayName,
        version: salon.brandingVersion,
        document: salon.branding,
        grievance: salon.grievance,
      );
      // Theme now: from here on the customer is looking at their salon's app.
      ref.read(resolvedBrandingProvider.notifier).wear(branding);

      state = state.copyWith(
        busy: false,
        salon: salon,
        code: code.value,
        referral: referral,
        step: JoinStep.confirm,
      );
    } on CrayApiException catch (e) {
      state = state.copyWith(busy: false, problem: _problem(e));
    }
  }

  /// U3. The salon has been named and the customer said yes.
  void confirmSalon() => state = state.copyWith(step: JoinStep.phone, problem: JoinProblem.none);

  void backToCode() => state = JoinState(staff: state.staff);

  /// The other door: owner and staff sign in here, customers there. Switching
  /// starts over - the two never share a half-finished login.
  void useStaffDoor(bool staff) => state = JoinState(staff: staff);

  /// The customer opened the notice and reached its end.
  void markNoticeRead() {
    if (!state.noticeRead) state = state.copyWith(noticeRead: true);
  }

  void setNoticeAccepted(bool accepted) => state = state.copyWith(
        noticeAccepted: state.noticeRead && accepted,
        problem: JoinProblem.none,
      );

  /// One step back, for the app bar's back arrow: the number from the code
  /// screen, the salon from the number. Nothing typed so far is lost, and a
  /// code already sent simply expires.
  void back() => state = switch (state.step) {
        JoinStep.otp => state.copyWith(step: JoinStep.phone, problem: JoinProblem.none),
        JoinStep.phone => state.copyWith(step: JoinStep.confirm, problem: JoinProblem.none),
        JoinStep.confirm => JoinState(staff: state.staff),
        _ => state,
      };

  /// A child is never asked for marketing consent (DPDP s.9): the box is off
  /// and stays off. WhatsApp offers are offers, so they need this box first -
  /// and unticking it unticks them, rather than ticking it FOR the person.
  void setPromotional(bool value) => state = state.copyWith(
        promotional: value && state.adult != false,
        whatsapp: value ? state.whatsapp : false,
      );

  void setWhatsapp(bool value) =>
      state = state.copyWith(whatsapp: value && state.promotional && state.adult != false);

  /// 18 or older, or not (0110). Under 18 clears any marketing choice.
  void setAdult(bool adult) => state = state.copyWith(
        adult: adult,
        problem: JoinProblem.none,
        promotional: adult ? state.promotional : false,
        whatsapp: adult ? state.whatsapp : false,
      );

  void setGuardianName(String name) => state = state.copyWith(guardianName: name);

  void setGuardianConfirms(bool value) =>
      state = state.copyWith(guardianConfirms: value, problem: JoinProblem.none);

  AgeDeclaration? get _age => switch (state.adult) {
        true => const AgeDeclaration.adult(),
        false => AgeDeclaration.minor(
            guardianName: state.guardianName.trim(),
            guardianConfirms: state.guardianConfirms,
          ),
        null => null,
      };

  /// U4/U5. Records the intent - so this salon's account sends and pays for the
  /// OTP - and then asks for the code.
  Future<void> submitPhone(String phone) async {
    if (state.salon == null || state.code.isEmpty) return;
    // The customer's door only: the notice read and agreed to, and the age
    // question answered, before a code is sent. Staff sign in as the salon's
    // own people - neither applies (0121).
    if (!state.staff && !state.noticeAccepted) {
      state = state.copyWith(problem: JoinProblem.noticeRequired);
      return;
    }
    // Before a code is sent - a refused declaration should not spend an OTP.
    if (!state.staff && state.adult == null) {
      state = state.copyWith(problem: JoinProblem.ageRequired);
      return;
    }
    if (!state.staff && state.adult == false &&
        (state.guardianName.trim().length < 2 || !state.guardianConfirms)) {
      state = state.copyWith(problem: JoinProblem.guardianRequired);
      return;
    }

    state = state.copyWith(busy: true, problem: JoinProblem.none, phone: phone);
    try {
      await _api.startJoin(
        code: state.code,
        phone: phone,
        deviceKey: ref.read(deviceKeyProvider),
      );
      final challenge = await _api.sendOtp(phone);
      state = state.copyWith(busy: false, challenge: challenge, step: JoinStep.otp);
    } on CrayApiException catch (e) {
      state = state.copyWith(busy: false, problem: _problem(e));
    }
  }

  Future<void> resend() async {
    if (state.phone.isEmpty) return;
    state = state.copyWith(busy: true, problem: JoinProblem.none);
    try {
      final challenge = await _api.sendOtp(state.phone);
      state = state.copyWith(busy: false, challenge: challenge, attemptsLeft: null);
    } on CrayApiException catch (e) {
      state = state.copyWith(busy: false, problem: _problem(e));
    }
  }

  /// U6. Verification, binding and the session all happen server-side in one
  /// call. A refusal returns no session, so there is nothing to undo here.
  Future<void> submitOtp(String code) async {
    final challenge = state.challenge;
    if (challenge == null) return;

    state = state.copyWith(busy: true, problem: JoinProblem.none);
    try {
      final outcome = await _api.verifyOtp(
        challengeId: challenge.challengeId,
        code: code,
        promotional: state.promotional,
        whatsapp: state.whatsapp,
        age: state.staff ? null : _age,
        loginAs: state.staff ? 'staff' : 'customer',
      );

      // Bound: this salon's branding is now the app's, offline included.
      final branding = ref.read(resolvedBrandingProvider);
      if (branding != null) {
        await ref.read(brandingStoreProvider).save(
              salonId: branding.salonId,
              displayName: branding.displayName,
              version: branding.version,
              document: branding.document,
              grievance: branding.grievance,
            );
      }

      // Bound, so there is finally a customer to attach a referral to. It is
      // deliberately the LAST thing and its failure is swallowed: a friend's
      // code that cannot be claimed must never turn a successful join into a
      // failed one (RULES 10 - the salon is the point).
      final referral = state.referral;
      if (referral != null && outcome == LoginOutcome.bound) {
        final api = _api;
        if (api is ReferralApi) {
          try {
            await (api as ReferralApi).claimReferral(referral);
          } on CrayApiException {
            // Nothing to say and nothing to retry: the customer can enter the
            // code by hand on the Refer & Earn screen.
          }
        }
      }

      // The language they joined in is the language their messages use
      // (0118). Best effort, like the referral: it can be changed on Me.
      if (outcome != LoginOutcome.staff) {
        final api = _api;
        if (api is CustomerApi) {
          try {
            await (api as CustomerApi).updateMyProfile(
              language: localeCode(ref.read(localeProvider)),
            );
          } catch (_) {
            // Saved the next time they choose a language.
          }
        }
      }

      state = state.copyWith(busy: false, outcome: outcome, step: JoinStep.done);
    } on CrayApiException catch (e) {
      state = state.copyWith(
        busy: false,
        problem: _problem(e),
        attemptsLeft: e.attemptsLeft,
      );
    }
  }

  static JoinProblem _problem(CrayApiException e) => switch (e.kind) {
        CrayErrorKind.network => JoinProblem.offline,
        CrayErrorKind.rateLimited => JoinProblem.rateLimited,
        CrayErrorKind.salonUnavailable => JoinProblem.salonUnavailable,
        CrayErrorKind.invalidPhone => JoinProblem.invalidPhone,
        CrayErrorKind.wrongCode => JoinProblem.wrongCode,
        CrayErrorKind.otpExpired => JoinProblem.otpExpired,
        CrayErrorKind.alreadyBound => JoinProblem.alreadyBound,
        CrayErrorKind.accountConflict => JoinProblem.accountConflict,
        CrayErrorKind.server => JoinProblem.generic,
        // Nothing in the join flow is role-gated - there is no role yet - so a
        // refusal here would be a server fault, not a permission. The booking
        // kinds cannot reach this flow at all.
        // The staff door with a number the salon has not added (0121).
        CrayErrorKind.forbidden => JoinProblem.notStaff,
        CrayErrorKind.slotTaken ||
        CrayErrorKind.notCompletable =>
          JoinProblem.generic,
      };
}

final joinControllerProvider =
    NotifierProvider<JoinController, JoinState>(JoinController.new);
