/// What the app needs from the server to get someone into their salon.
///
/// An interface, in `domain/`, so the join flow can be tested without a network
/// and without Supabase (`ARCHITECTURE.md` 9.1 - domain imports no transport).
/// The Supabase implementation lives in `data/remote`, the only place allowed to
/// call `.rpc(` or `.from(` at all (GATE-1).
library;

/// An active salon, as the pre-auth lookup returns it. This is the only thing
/// the server will say before anyone logs in, and it is deliberately thin:
/// a name and a look, never a customer, a phone number or a count.
class SalonSummary {
  const SalonSummary({
    required this.salonId,
    required this.displayName,
    required this.brandingVersion,
    required this.branding,
    this.grievance,
  });

  final String salonId;
  final String displayName;
  final int brandingVersion;

  /// The published branding document, carrying its resolved token sets.
  final Map<String, Object?> branding;

  /// Who at this salon answers a question about the customer's data.
  ///
  /// Published before login on purpose (0053/0055): the consent notice must say
  /// who to ask and how to complain, and the only moment that matters is the
  /// moment consent is asked for - which is before anyone has an account.
  ///
  /// Null only for a salon activated before the contact became mandatory. The
  /// notice degrades to the Crayora escalation rather than inventing a name.
  final GrievanceContact? grievance;
}

/// A named human at the salon, with at least one way to reach them
/// (DPDP ss.5, 13). A business contact - never a data principal's details.
class GrievanceContact {
  const GrievanceContact({required this.name, this.email, this.phone});

  final String name;
  final String? email;
  final String? phone;

  /// A name with no channel is not a contact, and the database refuses to store
  /// one. This guards against a row written before that rule existed.
  bool get isReachable =>
      name.trim().isNotEmpty &&
      ((email?.trim().isNotEmpty ?? false) || (phone?.trim().isNotEmpty ?? false));

  static GrievanceContact? fromJson(Map<String, Object?>? json) {
    if (json == null) return null;
    final name = (json['name'] as String?)?.trim();
    if (name == null || name.isEmpty) return null;
    final contact = GrievanceContact(
      name: name,
      email: (json['email'] as String?)?.trim(),
      phone: (json['phone'] as String?)?.trim(),
    );
    return contact.isReachable ? contact : null;
  }

  @override
  bool operator ==(Object other) =>
      other is GrievanceContact &&
      other.name == name &&
      other.email == email &&
      other.phone == phone;

  @override
  int get hashCode => Object.hash(name, email, phone);
}

class OtpChallenge {
  const OtpChallenge({required this.challengeId, required this.expiresIn});

  final String challengeId;

  /// Message Central's own validity, in seconds - about a minute. The app shows
  /// a countdown from this rather than assuming a number (ADR-36).
  final int expiresIn;
}

/// What happened at the end of a successful login.
enum LoginOutcome {
  /// First login at this salon: the customer is now bound to it.
  bound,

  /// A returning customer of this salon.
  returning,

  /// Staff - the owner or a team member the console provisioned.
  staff,
}

enum CrayErrorKind {
  network,
  rateLimited,

  /// The salon cannot take this login: suspended, or blocked because its
  /// messaging was never set up (migration 0033). Not the customer's fault, and
  /// the app says so plainly.
  salonUnavailable,
  invalidPhone,
  wrongCode,

  /// Message Central's code has expired. Offer a resend, never ask someone to
  /// retype a code that was right.
  otpExpired,

  /// The number belongs to another salon. **The app must not name it**
  /// (`RULES.md` 4.4) - and the server never tells it which.
  alreadyBound,

  /// An account exists for this number that the server did not create. Support
  /// territory, not something to retry.
  accountConflict,

  /// A policy said no. The caller's ROLE is not allowed to do this - a customer
  /// or a stylist trying to change the catalogue, say (0041). Never retried:
  /// the answer will not change.
  forbidden,

  /// Someone else has that chair at that time. Not a fault and not a refusal of
  /// the account: the exclusion constraint decided a race, and the answer is to
  /// pick another slot (ARCHITECTURE 6.5).
  slotTaken,

  /// The booking cannot move to that state - already completed, already
  /// cancelled. Asking again will not change it.
  notCompletable,
  server,
}

class CrayApiException implements Exception {
  const CrayApiException(this.kind, {this.attemptsLeft});

  final CrayErrorKind kind;
  final int? attemptsLeft;

  @override
  String toString() => 'CrayApiException($kind)';
}

/// Who is signed in, as the token says.
///
/// The claims are a CACHE of the database, never the source of truth
/// (`ARCHITECTURE.md` 5.2): they decide which shell the app shows, and nothing
/// else. Every read is still authorised in the database.
class AppSession {
  const AppSession({required this.appRole, required this.salonId});

  /// owner | manager | staff | customer | customer_unbound | platform_admin
  final String appRole;

  /// Absent for an unbound customer, and for a platform admin (RULES 6.7).
  final String? salonId;

  bool get isStaff => appRole == 'owner' || appRole == 'manager' || appRole == 'staff';
  bool get isBoundCustomer => appRole == 'customer' && salonId != null;
}

abstract interface class CrayApi {
  /// Pre-auth, `anon`-callable, rate-limited. Null when the code matches no
  /// ACTIVE salon - a salon still in setup looks exactly like a code that does
  /// not exist, so a leaked QR reveals nothing.
  Future<SalonSummary?> resolveJoinCode(String code, {required String deviceKey});

  /// Records the intent, so the OTP is sent from THIS salon's account.
  Future<void> startJoin({
    required String code,
    required String phone,
    required String deviceKey,
  });

  Future<OtpChallenge> sendOtp(String phone);

  /// Verifies with Message Central, binds, and only then returns a session.
  /// [promotional] and [whatsapp] are the customer's marketing choices; service
  /// messages are the service itself and are not asked for here.
  Future<LoginOutcome> verifyOtp({
    required String challengeId,
    required String code,
    bool promotional = false,
    bool whatsapp = false,
    AgeDeclaration? age,
    /// 'customer' or 'staff' - which door, so which account (0121). Null is
    /// an older caller: the server keeps the old rule, staff first.
    String? loginAs,
  });

  /// The signed-in caller's OWN salon, as currently published: name, branding
  /// and privacy contact (0093). Takes no salon - the server reads it from the
  /// token - so it cannot describe anyone else's. Null when bound to nothing.
  Future<SalonSummary?> myBranding();

  /// The stored session, or null when nobody is signed in.
  AppSession? get session;

  /// True when a session is already stored on the device.
  bool get hasSession;
}

/// Signing out of this device (21 Oct 2026). Ends THIS device's session only:
/// the binding stays, so signing back in is the salon code and an OTP, and it
/// lands in the same salon (RULES 4 - there is no switch path, and this is not
/// one: the server still refuses a number bound elsewhere).
abstract interface class SessionApi {
  Future<void> signOut();

  /// Fires when the stored session changes - signed in, refreshed, ended
  /// server-side by a transfer or an unbind. Listeners re-read [CrayApi.session].
  Stream<void> get sessionChanges;
}

/// What the person joining said about their age (0110, DPDP s.9). Under 18
/// needs a parent or guardian, named, who confirmed on the spot.
class AgeDeclaration {
  const AgeDeclaration.adult()
      : adult = true,
        guardianName = null,
        guardianConfirms = false;

  const AgeDeclaration.minor({required String this.guardianName, required this.guardianConfirms})
      : adult = false;

  final bool adult;
  final String? guardianName;
  final bool guardianConfirms;

  Map<String, Object?> toJson() => {
        'adult': adult,
        if (!adult) 'guardian_name': guardianName,
        if (!adult) 'guardian_confirms': guardianConfirms,
      };
}
