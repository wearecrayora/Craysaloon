/// Who can sign in to the salon's own screens (0106): the owner, and the
/// managers and stylists the owner (or Crayora) has added.
enum LoginRole { owner, manager, staff }

class StaffLogin {
  const StaffLogin({
    required this.id,
    required this.role,
    required this.name,
    required this.phoneLast4,
    required this.active,
    required this.signedIn,
  });

  final String id;
  final LoginRole role;
  final String name;

  /// Only the last four digits - a number shown on a shared salon phone is a
  /// number anyone at the counter can read.
  final String phoneLast4;
  final bool active;

  /// Has signed in at least once.
  final bool signedIn;
}

/// Why an add or a switch did not happen. Each is a sentence the owner can act
/// on - none of them names another salon (RULES 4.4).
enum LoginRefusal {
  numberInUse,
  badPhone,
  nameRequired,
  ownerLogin,
  notFound,
  salonUnavailable,

  /// The plan's staff-login limit is reached (0125): 2 on Starter, 5 on Growth.
  planLimit,

  /// 0126: the code the staff member read out did not match.
  wrongCode,

  /// 0126: the code died, or five wrong tries ended it. Send a new one.
  codeExpired,

  /// 0126: too many codes to this number, or from this salon, for now.
  tooManyCodes,

  /// 0126: 2Factor could not send the SMS.
  sendFailed,
}

/// The first half of adding a login (0126): a code has gone to the staff
/// member's phone, or the add was refused before any SMS was spent.
class StaffCodeResult {
  const StaffCodeResult.sent(String this.challengeId, this.expiresIn) : refusal = null;
  const StaffCodeResult.refused(LoginRefusal this.refusal)
      : challengeId = null,
        expiresIn = 0;

  final String? challengeId;

  /// Seconds the code lives at 2Factor.
  final int expiresIn;
  final LoginRefusal? refusal;
  bool get sent => refusal == null;
}

class LoginOutcomeResult {
  const LoginOutcomeResult.ok() : refusal = null;
  const LoginOutcomeResult.refused(this.refusal);

  final LoginRefusal? refusal;
  bool get ok => refusal == null;
}

/// The owner's controls (0106). The database lets only the OWNER call these;
/// a manager or stylist is refused there, not just hidden here. Adding is two
/// steps since 0126: the number's holder proves it with a code.
abstract interface class StaffLoginsApi {
  Future<List<StaffLogin>> staffLogins();

  /// Sends a code to the staff member's number (0126). Nothing is created yet:
  /// a login exists only once [confirmStaffCode] is given the code.
  Future<StaffCodeResult> sendStaffCode({
    required String name,
    required String phone,
    required LoginRole role,
  });

  /// The code the staff member read out. Only a code 2Factor matches creates
  /// the login.
  Future<LoginOutcomeResult> confirmStaffCode({
    required String challengeId,
    required String code,
  });

  Future<LoginOutcomeResult> setStaffLoginActive(
    String id, {
    required bool active,
  });
}
