import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:sentry_flutter/sentry_flutter.dart' show Breadcrumb, Sentry;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../local/outbox.dart' show Outbox;
import '../../domain/app_config/app_config.dart';
import '../../domain/join/join_link.dart' show JoinLink;
import '../../domain/banners/banners.dart';
import '../../domain/customer/customer.dart';
import '../../domain/dashboard/dashboard.dart';
import '../../domain/dashboard/growth.dart';
import '../../domain/join/cray_api.dart';
import '../../domain/notifications/push_api.dart';
import '../../domain/privacy/privacy.dart';
import '../../domain/ratings/ratings.dart';
import '../../domain/referral/referral.dart';
import '../../domain/salon/salon_account.dart';
import '../../domain/records/records.dart';
import '../../domain/salon/staff_logins.dart';
import '../../domain/visit/visit.dart';
import '../../domain/wallet/wallet.dart';

/// The only file in the app that talks to Supabase (`RULES.md` 3.7 / GATE-1).
///
/// Two things it deliberately does not do:
///
/// * **It never sends the salon with a verification.** `otp-verify` reads both
///   the phone and the salon from the challenge the server issued, so editing a
///   request cannot move a login to a different salon (ADR-36).
/// * **It never logs a phone number, a code, a challenge id or a token.** The
///   error paths carry a kind, not a payload.
class SupabaseCrayApi
    implements CrayApi, SalonReads, SalonWrites, SalonBookings, PrivacyApi, WalletApi,
        PushApi, ReferralApi, DashboardApi, VisitApi, SalonAccountApi, CustomerApi,
        SalonHoursApi, StaffLoginsApi, SessionApi, AppConfigApi, BannersApi, GrowthApi, RatingApi {
  SupabaseCrayApi(this._client);

  final SupabaseClient _client;

  @override
  bool get hasSession => _client.auth.currentSession != null;

  /// Local scope: this device's refresh token is revoked and nothing else -
  /// a customer signing out of a shared phone does not sign their own phone out.
  @override
  Future<void> signOut() => _client.auth.signOut(scope: SignOutScope.local);

  @override
  Stream<void> get sessionChanges =>
      _client.auth.onAuthStateChange.map((_) {});

  @override
  AppSession? get session {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) return null;
    final claims = _claims(token);
    final role = claims?['app_role'] as String?;
    if (role == null) return null;
    return AppSession(appRole: role, salonId: claims?['salon_id'] as String?);
  }

  /// Reads the payload of a token this app received from our own Edge Function
  /// over TLS. It is NOT verified here, and must not be trusted for anything but
  /// choosing a screen: the signature is checked by the database on every call,
  /// which is where it matters.
  static Map<String, Object?>? _claims(String jwt) {
    try {
      final parts = jwt.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      return _asMap(jsonDecode(payload));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<SalonSummary?> resolveJoinCode(String code, {required String deviceKey}) async {
    try {
      final result = await _client.rpc<dynamic>(
        'resolve_join_code',
        params: {'p_code': code, 'p_device_key': deviceKey},
      );
      final row = _asMap(result);
      if (row == null) return null;

      final salonId = row['salon_id'] as String?;
      final displayName = row['display_name'] as String?;
      if (salonId == null || displayName == null) return null;

      return SalonSummary(
        salonId: salonId,
        displayName: displayName,
        brandingVersion: (row['branding_version'] as num?)?.toInt() ?? 0,
        branding: _asMap(row['branding']) ?? const {},
        grievance: GrievanceContact.fromJson(_asMap(row['grievance'])),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<SalonSummary?> myBranding() async {
    try {
      final row = _asMap(await _client.rpc<dynamic>('my_branding'));
      if (row == null) return null;

      final salonId = row['salon_id'] as String?;
      final displayName = row['display_name'] as String?;
      if (salonId == null || displayName == null) return null;

      return SalonSummary(
        salonId: salonId,
        displayName: displayName,
        brandingVersion: (row['version'] as num?)?.toInt() ?? 0,
        branding: _asMap(row['tokens']) ?? const {},
        grievance: GrievanceContact.fromJson(_asMap(row['grievance'])),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<void> startJoin({
    required String code,
    required String phone,
    required String deviceKey,
  }) async {
    try {
      await _client.rpc<dynamic>(
        'start_join',
        params: {'p_code': code, 'p_phone': phone, 'p_device_key': deviceKey},
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<OtpChallenge> sendOtp(String phone) async {
    final response = await _invoke('otp-send', {'phone': phone});
    final body = _asMap(response.data) ?? const {};
    final id = body['challenge_id'] as String?;
    if (response.status != 200 || id == null) {
      throw CrayApiException(_functionKind(response.status, body['error']));
    }
    return OtpChallenge(
      challengeId: id,
      expiresIn: (body['expires_in'] as num?)?.toInt() ?? 60,
    );
  }

  @override
  Future<LoginOutcome> verifyOtp({
    required String challengeId,
    required String code,
    bool promotional = false,
    bool whatsapp = false,
    AgeDeclaration? age,
    String? loginAs,
  }) async {
    final response = await _invoke('otp-verify', {
      'as': ?loginAs,
      'challenge_id': challengeId,
      'code': code,
      'consents': {'promotional': promotional, 'whatsapp': whatsapp},
      if (age != null) 'age': age.toJson(),
    });
    final body = _asMap(response.data) ?? const {};

    if (response.status != 200) {
      throw CrayApiException(
        _functionKind(response.status, body['error']),
        attemptsLeft: (body['attempts_left'] as num?)?.toInt(),
      );
    }

    // The Edge Function returns the session; supabase_flutter is what persists
    // and refreshes it, so hand it over rather than keeping tokens ourselves.
    final access = body['access_token'] as String?;
    final refresh = body['refresh_token'] as String?;
    if (access == null || refresh == null) {
      throw const CrayApiException(CrayErrorKind.server);
    }
    await _client.auth.setSession(refresh);

    return switch (body['outcome']) {
      'bound' => LoginOutcome.bound,
      'staff' => LoginOutcome.staff,
      _ => LoginOutcome.returning,
    };
  }

  Future<FunctionResponse> _invoke(String name, Map<String, Object?> body) async {
    // One id per call, sent as x-trace-id: the function logs it and puts it on
    // any alert, so this tap can be found in the server's logs (PHASES M12).
    final trace = Outbox.newActionId();
    try {
      return await _client.functions.invoke(name, body: body, headers: {'x-trace-id': trace});
    } on FunctionException catch (e) {
      // On the crash timeline: a report from this session names the call.
      Sentry.addBreadcrumb(Breadcrumb(
        category: 'edge',
        message: '$name -> ${e.status}',
        data: {'trace_id': trace},
      ));
      // A non-2xx from an Edge Function arrives as an exception, with the body
      // we deliberately shaped. Treat it as a response, not a crash.
      return FunctionResponse(status: e.status, data: e.details);
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  static CrayErrorKind _functionKind(int status, Object? error) {
    if (status == 429) return CrayErrorKind.rateLimited;
    return switch (error) {
      'salon_unavailable' => CrayErrorKind.salonUnavailable,
      'already_bound' => CrayErrorKind.alreadyBound,
      'account_conflict' => CrayErrorKind.accountConflict,
      'wrong_code' => CrayErrorKind.wrongCode,
      'expired' => CrayErrorKind.otpExpired,
      'too_many_attempts' => CrayErrorKind.rateLimited,
      'invalid_phone' => CrayErrorKind.invalidPhone,
      // The staff door, with a number the salon has not added (0121).
      'not_staff' => CrayErrorKind.forbidden,
      _ => CrayErrorKind.server,
    };
  }

  static CrayErrorKind _postgrestKind(PostgrestException e) {
    final text = e.message.toLowerCase();
    if (text.contains('rate')) return CrayErrorKind.rateLimited;
    // app.phone_hash raises on anything that is not an Indian mobile number.
    if (text.contains('phone_hash')) return CrayErrorKind.invalidPhone;
    if (text.contains('not active') || text.contains('unavailable')) {
      return CrayErrorKind.salonUnavailable;
    }
    return CrayErrorKind.server;
  }

  static Map<String, Object?>? _asMap(Object? value) =>
      value is Map ? value.cast<String, Object?>() : null;

  // -------------------------------------------------------------------------
  // SalonReads (M5). Every one of these is tenant-scoped by RLS, not by a
  // filter written here: a `.eq('salon_id', ...)` would be a courtesy the
  // database already enforces, and writing it invites the belief that it is
  // what protects the data.
  // -------------------------------------------------------------------------

  @override
  Future<List<Service>> services() async {
    final rows = await _rows(
      () => _client
          .from('services')
          .select('id,name,category,price_paise,duration_minutes,active')
          .order('active', ascending: false)
          .order('name', ascending: true),
    );
    return rows
        .map((r) => Service(
              id: r['id'] as String,
              name: r['name'] as String? ?? '',
              pricePaise: _int(r['price_paise']),
              durationMinutes: _int(r['duration_minutes']),
              active: r['active'] as bool? ?? true,
              category: r['category'] as String?,
            ))
        .toList();
  }

  @override
  Future<List<AddOn>> addOns() async {
    final rows = await _rows(
      () => _client
          .from('add_ons')
          // The services each add-on goes with: service_addons (0007), the same
          // links create_booking checks (0045).
          .select('id,name,price_paise,extra_duration_minutes,active,service_addons(service_id)')
          .order('active', ascending: false)
          .order('name', ascending: true),
    );
    return rows
        .map((r) => AddOn(
              id: r['id'] as String,
              name: r['name'] as String? ?? '',
              pricePaise: _int(r['price_paise']),
              extraDurationMinutes: _int(r['extra_duration_minutes']),
              active: r['active'] as bool? ?? true,
              serviceIds: [
                for (final l in (r['service_addons'] as List? ?? const []))
                  if (_asMap(l)?['service_id'] case final String s) s,
              ],
            ))
        .toList();
  }

  @override
  Future<List<StaffMember>> staff() async {
    final rows = await _rows(
      () => _client
          .from('staff')
          .select('id,name,active')
          .order('active', ascending: false)
          .order('name', ascending: true),
    );
    return rows
        .map((r) => StaffMember(
              id: r['id'] as String,
              name: r['name'] as String? ?? '',
              active: r['active'] as bool? ?? true,
            ))
        .toList();
  }

  @override
  Future<CustomerPage> customers({
    String? search,
    CustomerCursor? after,
    int limit = 20,
  }) async {
    // One call for the whole row - name, last visit, balance, visit count -
    // because twenty round trips on salon wi-fi is not a list, it is a wait.
    // The function is SECURITY INVOKER, so RLS still decides what comes back.
    final result = await _client.rpc<dynamic>('list_customers', params: {
      'p_search': (search?.trim().isEmpty ?? true) ? null : search!.trim(),
      'p_cursor_last_visit': after?.lastVisitAt?.toUtc().toIso8601String(),
      'p_cursor_id': after?.id,
      // One more than asked for, so "is there another page" needs no count.
      'p_limit': limit + 1,
    });

    final rows = (result is List ? result : const [])
        .whereType<Map<Object?, Object?>>()
        .map((r) => r.cast<String, Object?>())
        .toList();

    final hasMore = rows.length > limit;
    final page = hasMore ? rows.sublist(0, limit) : rows;

    final customers = page
        .map((r) => CustomerSummary(
              id: r['id'] as String,
              name: r['name'] as String?,
              phone: r['phone'] as String?,
              lastVisitAt: _time(r['last_visit_at']),
              balancePaise: _int(r['balance_paise']),
              visitCount: _int(r['visit_count']),
              loyaltyPoints: _int(r['loyalty_points']),
              tier: r['tier'] as String?,
            ))
        .toList();

    return CustomerPage(
      customers: customers,
      cursor: customers.isEmpty || !hasMore
          ? null
          : CustomerCursor(
              lastVisitAt: customers.last.lastVisitAt,
              id: customers.last.id,
            ),
      hasMore: hasMore,
    );
  }

  @override
  Future<List<Visit>> visits(String customerId, {int limit = 20}) async {
    final rows = await _rows(
      () => _client
          .from('visits')
          .select('id,customer_id,completed_at,final_amount_paise')
          .eq('customer_id', customerId)
          .order('completed_at', ascending: false)
          .order('id', ascending: false)
          .limit(limit),
    );
    return rows
        .map((r) => Visit(
              id: r['id'] as String,
              customerId: r['customer_id'] as String,
              completedAt: _time(r['completed_at']) ?? DateTime.now(),
              finalAmountPaise: _int(r['final_amount_paise']),
            ))
        .toList();
  }

  // -------------------------------------------------------------------------
  // CustomerApi (redesign, 30 Sep 2026). The customer's own rows. No filter
  // here names the customer: the restrictive customer_scope policy on every
  // one of these tables is what narrows them (RULES 3.8a).
  // -------------------------------------------------------------------------

  static const _bookingSelect =
      'id,starts_at,ends_at,status,total_paise,staff(name),booking_items(kind,name_snapshot)';

  @override
  Future<CustomerProfile?> me() async {
    final rows = await _rows(
        () => _client.from('customers').select('name,phone,is_minor,birthday,language,email').limit(1));
    if (rows.isEmpty) return null;
    // Stored in the year 2000 (0113); only the day and month mean anything.
    final birthday = DateTime.tryParse(rows.first['birthday'] as String? ?? '');
    return CustomerProfile(
      name: rows.first['name'] as String?,
      phone: rows.first['phone'] as String?,
      isMinor: rows.first['is_minor'] == true,
      birthdayMonth: birthday?.month,
      birthdayDay: birthday?.day,
      language: rows.first['language'] as String?,
      email: rows.first['email'] as String?,
    );
  }

  @override
  Future<NextDue?> nextDue() async {
    final rows = await _rows(
      () => _client
          .from('reminders')
          .select('scheduled_for,services(name)')
          .eq('status', 'scheduled')
          .gte('scheduled_for', DateTime.now().toUtc().toIso8601String())
          .order('scheduled_for', ascending: true)
          .limit(1),
    );
    if (rows.isEmpty) return null;
    final due = _time(rows.first['scheduled_for']);
    if (due == null) return null;
    return NextDue(dueOn: due, serviceName: _asMap(rows.first['services'])?['name'] as String?);
  }

  @override
  Future<List<UpcomingBooking>> upcoming() async {
    final rows = await _rows(
      () => _client
          .from('bookings')
          .select(_bookingSelect)
          .inFilter('status', ['pending', 'confirmed', 'in_progress'])
          .gte('ends_at', DateTime.now().toUtc().toIso8601String())
          .order('starts_at', ascending: true)
          .limit(10),
    );
    return rows.map(_upcoming).whereType<UpcomingBooking>().toList();
  }

  @override
  Future<String?> myStartCode(String bookingId) async {
    try {
      final code = await _client.rpc<dynamic>('my_start_code', params: {'p_booking_id': bookingId});
      return code is String ? code : null;
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<List<UpcomingBooking>> closedBookings({int limit = 30}) async {
    final rows = await _rows(
      () => _client
          .from('bookings')
          .select(_bookingSelect)
          .inFilter('status', ['cancelled', 'no_show'])
          .order('starts_at', ascending: false)
          .limit(limit),
    );
    return rows.map(_upcoming).whereType<UpcomingBooking>().toList();
  }

  @override
  Future<UpcomingBooking?> booking(String id) async {
    final rows = await _rows(
      () => _client.from('bookings').select(_bookingSelect).eq('id', id).limit(1),
    );
    return rows.isEmpty ? null : _upcoming(rows.first);
  }

  @override
  Future<List<PastVisit>> history({int limit = 30}) async {
    final rows = await _rows(
      () => _client
          .from('visits')
          .select('id,completed_at,final_amount_paise,payment_status,staff(name),'
              'bookings(booking_items(kind,name_snapshot))')
          .order('completed_at', ascending: false)
          .limit(limit),
    );
    return rows
        .map((r) => PastVisit(
              id: r['id'] as String,
              completedAt: _time(r['completed_at']) ?? DateTime.now(),
              amountPaise: _int(r['final_amount_paise']),
              paid: r['payment_status'] == 'paid',
              staffName: _asMap(r['staff'])?['name'] as String?,
              serviceNames: _itemNames(_asMap(r['bookings'])?['booking_items']),
            ))
        .toList();
  }

  @override
  Future<List<SalonDocument>> documents() async {
    final receipts = await _rows(
      () => _client
          .from('receipts')
          .select('number,issued_at,paid_paise,bonus_paise')
          .order('issued_at', ascending: false)
          .limit(50),
    );
    final invoices = await _rows(
      () => _client
          .from('invoices')
          .select('kind,number,issued_at,visit_id,lines,total_paise,taxable_paise,cgst_paise,'
              'sgst_paise,gst_rate_bp,gstin,sac,wallet_paid_paise,bonus_paise,other_paise')
          .order('issued_at', ascending: false)
          .limit(50),
    );

    final docs = <SalonDocument>[
      for (final r in receipts)
        SalonDocument(
          kind: DocumentKind.receipt,
          number: r['number'] as String? ?? '',
          issuedAt: _time(r['issued_at']) ?? DateTime.now(),
          totalPaise: _int(r['paid_paise']),
          bonusPaise: _int(r['bonus_paise']),
        ),
      for (final r in invoices)
        SalonDocument(
          kind: r['kind'] == 'tax_invoice' ? DocumentKind.taxInvoice : DocumentKind.billOfSupply,
          number: r['number'] as String? ?? '',
          issuedAt: _time(r['issued_at']) ?? DateTime.now(),
          visitId: r['visit_id'] as String?,
          totalPaise: _int(r['total_paise']),
          taxablePaise: _int(r['taxable_paise']),
          cgstPaise: _int(r['cgst_paise']),
          sgstPaise: _int(r['sgst_paise']),
          gstRateBp: (r['gst_rate_bp'] as num?)?.toInt(),
          gstin: r['gstin'] as String?,
          sac: r['sac'] as String?,
          walletPaidPaise: _int(r['wallet_paid_paise']),
          bonusPaise: _int(r['bonus_paise']),
          otherPaise: _int(r['other_paise']),
          lines: [
            for (final l in (r['lines'] is List ? r['lines'] as List : const []))
              if (l is Map)
                DocumentLine(
                  kind: l['kind'] as String? ?? 'service',
                  name: l['name'] as String?,
                  pricePaise: _int(l['price_paise']),
                ),
          ],
        ),
    ]..sort((a, b) => b.issuedAt.compareTo(a.issuedAt));
    return docs;
  }

  UpcomingBooking? _upcoming(Map<String, Object?> r) {
    final starts = _time(r['starts_at']);
    final ends = _time(r['ends_at']);
    if (starts == null || ends == null) return null;
    return UpcomingBooking(
      id: r['id'] as String,
      startsAt: starts,
      endsAt: ends,
      status: r['status'] as String? ?? 'confirmed',
      totalPaise: _int(r['total_paise']),
      staffName: _asMap(r['staff'])?['name'] as String?,
      serviceNames: _itemNames(r['booking_items']),
    );
  }

  /// "Haircut + Head massage": the service first, then add-ons, as the names
  /// were WHEN BOOKED (name_snapshot) - a renamed service does not rewrite
  /// somebody's history.
  static String _itemNames(Object? items) {
    final list = (items is List ? items : const [])
        .whereType<Map<Object?, Object?>>()
        .map((m) => m.cast<String, Object?>())
        .toList()
      ..sort((a, b) => (a['kind'] == 'service' ? 0 : 1).compareTo(b['kind'] == 'service' ? 0 : 1));
    return list.map((m) => m['name_snapshot'] as String? ?? '').where((n) => n.isNotEmpty).join(' + ');
  }

  /// Runs a read and turns transport failures into the app's own error kinds.
  /// A PostgREST refusal is NOT retried and NOT logged with its payload: it
  /// means a policy said no, and the payload would be the thing the policy
  /// protects.
  Future<List<Map<String, Object?>>> _rows(
    Future<List<Map<String, dynamic>>> Function() query,
  ) async {
    try {
      final rows = await query();
      return rows.map((r) => r.cast<String, Object?>()).toList();
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // SalonWrites (M5). The database decides whether these are allowed: the
  // catalogue tables carry a RESTRICTIVE policy admitting only owner and manager
  // (0041). A refusal arrives here as a PostgREST 42501 and is shown as "your
  // account cannot change the catalogue" - never retried, never queued.
  //
  // `salon_id` is not sent. The insert policy's WITH CHECK compares it to the
  // caller's own salon, and the column defaults to it, so naming it here would
  // add a value the client could get wrong and the database would then reject.
  // -------------------------------------------------------------------------

  @override
  Future<String> saveService({
    String? id,
    required String name,
    required int pricePaise,
    required int durationMinutes,
    required bool active,
  }) =>
      _save('services', id, {
        'name': name,
        'price_paise': pricePaise,
        'duration_minutes': durationMinutes,
        'active': active,
      });

  @override
  Future<String> saveAddOn({
    String? id,
    required String name,
    required int pricePaise,
    required int extraDurationMinutes,
    required bool active,
    List<String>? serviceIds,
  }) async {
    final saved = await _save('add_ons', id, {
      'name': name,
      'price_paise': pricePaise,
      'extra_duration_minutes': extraDurationMinutes,
      'active': active,
    });
    // Which services it goes with, as a whole set (0128). Null leaves the
    // links as they are.
    if (serviceIds != null) {
      try {
        final body = _asMap(await _client.rpc<dynamic>('set_add_on_services', params: {
              'p_add_on_id': saved,
              'p_service_ids': serviceIds,
            })) ??
            const {};
        if (body['ok'] != true) {
          throw CrayApiException(
            body['reason'] == 'salon_unavailable' ? CrayErrorKind.forbidden : CrayErrorKind.server,
          );
        }
      } on PostgrestException catch (e) {
        throw CrayApiException(
          e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
        );
      } on CrayApiException {
        rethrow;
      } catch (_) {
        throw const CrayApiException(CrayErrorKind.network);
      }
    }
    return saved;
  }

  @override
  Future<String> saveStaff({String? id, required String name, required bool active}) =>
      _save('staff', id, {'name': name, 'active': active});

  Future<String> _save(String table, String? id, Map<String, Object?> values) async {
    try {
      final row = id == null
          ? await _client.from(table).insert(values).select('id').single()
          : await _client.from(table).update(values).eq('id', id).select('id').single();
      return row['id'] as String;
    } on PostgrestException catch (e) {
      // 42501 is the policy saying no. It is not a bug to retry; it is an answer.
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // SalonBookings (M6). Every write is one RPC that decides everything: the
  // race, the snapshot, the idempotency. This layer only carries the
  // client_action_id through and turns a refusal into a kind the outbox can
  // tell apart from "no signal".
  // -------------------------------------------------------------------------

  @override
  Future<List<BookingRow>> bookingsOn(DateTime day) async {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));

    final rows = await _rows(
      () => _client
          .from('bookings')
          .select('id,customer_id,starts_at,ends_at,status,total_paise,'
              'customers(name,auth_user_id),staff(name),booking_items(name_snapshot,kind),'
              'visits(payment_status,counter_payment_requested_at)')
          .gte('starts_at', start.toUtc().toIso8601String())
          .lt('starts_at', end.toUtc().toIso8601String())
          .order('starts_at', ascending: true),
    );

    return rows.map((r) {
      final items = (r['booking_items'] as List?) ?? const [];
      final services = items
          .whereType<Map<Object?, Object?>>()
          .where((i) => i['kind'] == 'service')
          .map((i) => i['name_snapshot'] as String? ?? '')
          .where((n) => n.isNotEmpty)
          .join(', ');
      return BookingRow(
        id: r['id'] as String,
        customerId: r['customer_id'] as String,
        startsAt: _time(r['starts_at']) ?? DateTime.now(),
        endsAt: _time(r['ends_at']) ?? DateTime.now(),
        status: r['status'] as String? ?? 'confirmed',
        totalPaise: _int(r['total_paise']),
        customerName: _asMap(r['customers'])?['name'] as String?,
        staffName: _asMap(r['staff'])?['name'] as String?,
        serviceNames: services,
        paymentStatus: _visitOf(r)?['payment_status'] as String?,
        counterRequested: _visitOf(r)?['counter_payment_requested_at'] != null,
        // Only WHETHER they have the app. The id itself is never kept.
        customerHasApp: _asMap(r['customers'])?['auth_user_id'] != null,
      );
    }).toList();
  }

  @override
  Future<List<Slot>> slots({
    required String serviceId,
    required DateTime day,
    String? staffId,
    List<String> addOnIds = const [],
  }) async {
    try {
      final result = await _client.rpc<dynamic>('available_slots', params: {
        // The server ignores the salon we name and uses the token's, but the
        // signature keeps it so a mismatch is loud rather than silent.
        'p_salon_id': session?.salonId,
        'p_service_id': serviceId,
        'p_staff_id': staffId,
        'p_date': '${day.year.toString().padLeft(4, '0')}-'
            '${day.month.toString().padLeft(2, '0')}-'
            '${day.day.toString().padLeft(2, '0')}',
        'p_add_on_ids': addOnIds,
      });

      return (result is List ? result : const [])
          .whereType<Map<Object?, Object?>>()
          .map((r) => r.cast<String, Object?>())
          .map((r) => Slot(
                staffId: r['staff_id'] as String,
                startsAt: _time(r['starts_at']) ?? DateTime.now(),
                endsAt: _time(r['ends_at']) ?? DateTime.now(),
              ))
          .toList();
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<String> createBooking({
    required String clientActionId,
    required String serviceId,
    required DateTime startsAt,
    String? staffId,
    String? customerId,
    List<String> addOnIds = const [],
    String? notes,
  }) async {
    final body = await _call('create_booking', {
      'p_client_action_id': clientActionId,
      'p_service_id': serviceId,
      'p_starts_at': startsAt.toUtc().toIso8601String(),
      'p_staff_id': staffId,
      'p_customer_id': customerId,
      'p_add_on_ids': addOnIds,
      'p_notes': notes,
    });
    return body['booking_id'] as String;
  }

  @override
  Future<void> markComplete({
    required String clientActionId,
    required String bookingId,
    int? finalAmountPaise,
    int tipPaise = 0,
  }) async {
    await _call('mark_visit_complete', {
      'p_client_action_id': clientActionId,
      'p_booking_id': bookingId,
      'p_final_amount_paise': finalAmountPaise,
      'p_tip_paise': tipPaise,
    });
  }

  @override
  Future<void> cancelBooking({
    required String clientActionId,
    required String bookingId,
    String? reason,
  }) async {
    await _call('cancel_booking', {
      'p_client_action_id': clientActionId,
      'p_booking_id': bookingId,
      'p_reason': reason,
    });
  }

  /// One visit per booking; PostgREST returns the embed as a list.
  static Map<Object?, Object?>? _visitOf(Map<String, Object?> row) => switch (row['visits']) {
        [final Map<Object?, Object?> v, ...] => v,
        final Map<Object?, Object?> v => v,
        _ => null,
      };

  @override
  Future<StartResult> startService({
    required String clientActionId,
    required String bookingId,
    String? code,
  }) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('start_service', params: {
            'p_client_action_id': clientActionId,
            'p_booking_id': bookingId,
            'p_code': code,
          })) ??
          const {};
      if (body['ok'] == true) return const StartResult.started();
      // Refusals are ANSWERS, returned rather than thrown: the stylist needs to
      // read "wrong code, 3 left", not a failure.
      return StartResult.refused(
        switch (body['reason']) {
          'wrong_code' => StartRefusal.wrongCode,
          'code_locked' => StartRefusal.codeLocked,
          'no_code_issued' => StartRefusal.noCodeIssued,
          _ => StartRefusal.notStartable,
        },
        attemptsLeft: body['attempts_left'] == null ? null : _int(body['attempts_left']),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<CheckoutQuote> checkoutQuote(String bookingId) async {
    final body = await _call('checkout_quote', {'p_booking_id': bookingId});
    return CheckoutQuote(
      duePaise: _int(body['due_paise']),
      walletAvailablePaise: _int(body['wallet_available_paise']),
      fromWalletPaise: _int(body['from_wallet_paise']),
      fromCounterPaise: _int(body['from_counter_paise']),
    );
  }

  @override
  Future<void> checkout({
    required String clientActionId,
    required String bookingId,
    bool useWallet = true,
    String method = 'cash',
  }) async {
    // By BOOKING: offline, the app has no visit id - the mark-complete that
    // creates one is queued ahead of this in the same outbox (0079).
    await _call('checkout_booking', {
      'p_client_action_id': clientActionId,
      'p_booking_id': bookingId,
      'p_use_wallet': useWallet,
      'p_other_method': method,
    });
  }

  /// Calls one of the booking RPCs and turns `{ok:false, reason}` into an
  /// exception the outbox can classify. A reason is NOT a transport failure:
  /// retrying it would never help, and it belongs in "Needs attention".
  Future<Map<String, Object?>> _call(String fn, Map<String, Object?> params) async {
    try {
      final result = await _client.rpc<dynamic>(fn, params: params);
      final body = _asMap(result) ?? const {};
      if (body['ok'] == true) return body;
      throw CrayApiException(switch (body['reason']) {
        'slot_taken' => CrayErrorKind.slotTaken,
        'salon_unavailable' => CrayErrorKind.salonUnavailable,
        'already_completed' || 'not_completable' || 'not_completed' =>
          CrayErrorKind.notCompletable,
        _ => CrayErrorKind.server,
      });
    } on PostgrestException catch (e) {
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } on CrayApiException {
      rethrow;
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // PrivacyApi. The rights the DPDP Act gives the customer (0051/0052).
  //
  // All four go through the database's own functions, which check that the
  // caller IS the customer - the app is not trusted to have asked the right
  // person, and a stylist holding someone's phone gets a 42501.
  // -------------------------------------------------------------------------

  @override
  Future<List<ConsentState>> consents() async {
    final rows = await _rows(
      () async => (await _client.rpc<dynamic>('my_consents') as List)
          .cast<Map<String, dynamic>>(),
    );
    return [
      for (final row in rows)
        ConsentState(
          purpose: row['purpose'] as String? ?? '',
          granted: row['granted'] as bool? ?? false,
          occurredAt: _time(row['occurred_at']) ?? DateTime.now(),
        ),
    ];
  }

  @override
  Future<Nominee?> nominee() async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('my_nominee'));
      if (body == null || body['name'] == null) return null;
      return Nominee(
        name: body['name'] as String,
        phone: body['phone'] as String? ?? '',
        relationship: body['relationship'] as String?,
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<NomineeRefusal?> setNominee({
    required String name,
    required String phone,
    String? relationship,
  }) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>(
            'set_nominee',
            params: {'p_name': name, 'p_phone': phone, 'p_relationship': relationship},
          )) ??
          const {};
      if (body['ok'] == true) return null;
      return switch (body['reason']) {
        'invalid_phone' => NomineeRefusal.invalidPhone,
        'name_required' => NomineeRefusal.nameRequired,
        _ => throw const CrayApiException(CrayErrorKind.server),
      };
    } on PostgrestException catch (e) {
      throw CrayApiException(e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e));
    } on CrayApiException {
      rethrow;
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<void> clearNominee() async {
    try {
      await _client.rpc<dynamic>('clear_nominee');
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<ConsentRefusal?> setConsent(String purpose, bool granted) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>(
            'set_consent',
            params: {'p_purpose': purpose, 'p_granted': granted},
          )) ??
          const {};
      if (body['ok'] == true) return null;
      // One refusal exists, and it is an answer rather than a failure: service
      // messages are the service (RULES 11.6c).
      return body['reason'] == 'service_communication_required'
          ? ConsentRefusal.serviceRequired
          : throw const CrayApiException(CrayErrorKind.server);
    } on PostgrestException catch (e) {
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } on CrayApiException {
      rethrow;
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<DataRightRequest?> requestRight(String kind, {String? detail}) async {
    final body = await _call('request_data_right', {
      'p_kind': kind,
      'p_detail': detail,
    });
    final id = body['request_id'] as String?;
    if (id == null) return null;
    // The function returns the id; the row carries the dates the screen shows,
    // and reading it back is also a check that the customer can see their own
    // request - which is the whole point of the restrictive policy (0038).
    final mine = await myRequests();
    return mine.where((r) => r.id == id).firstOrNull;
  }

  @override
  Future<List<DataRightRequest>> myRequests() async {
    final rows = await _rows(
      () async => await _client
          .from('data_rights_requests')
          .select('id, kind, status, requested_at, due_at, outcome')
          .order('requested_at', ascending: false)
          .limit(20),
    );
    return [
      for (final row in rows)
        DataRightRequest(
          id: row['id'] as String? ?? '',
          kind: row['kind'] as String? ?? '',
          status: row['status'] as String? ?? 'open',
          requestedAt: _time(row['requested_at']) ?? DateTime.now(),
          dueAt: _time(row['due_at']) ?? DateTime.now(),
          outcome: row['outcome'] as String?,
        ),
    ];
  }

  // -------------------------------------------------------------------------
  // WalletApi (M7). Reads come from SECURITY DEFINER functions keyed on the
  // caller's own customer id (0057), so there is no salon filter written here
  // to get wrong - and no table read that a future policy change could widen.
  // -------------------------------------------------------------------------

  @override
  Future<WalletSummary> wallet() async {
    try {
      final row = _asMap(await _client.rpc<dynamic>('my_wallet')) ?? const {};
      return WalletSummary(
        balancePaise: _int(row['balance_paise']),
        paidPaise: _int(row['paid_paise']),
        bonusPaise: _int(row['bonus_paise']),
        nextBonusExpiry: _time(row['next_bonus_expiry']),
        nextBonusPaise: _int(row['next_bonus_paise']),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<List<WalletEntry>> walletHistory({int limit = 20, int? before}) async {
    final rows = await _rows(
      () async => (await _client.rpc<dynamic>(
        'my_wallet_history',
        params: {'p_limit': limit, 'p_before': before},
      ) as List)
          .cast<Map<String, dynamic>>(),
    );
    return [
      for (final row in rows)
        WalletEntry(
          id: _int(row['id']),
          kind: row['kind'] as String? ?? '',
          amountPaise: _int(row['amount_paise']),
          balanceAfter: _int(row['balance_after']),
          createdAt: _time(row['created_at']) ?? DateTime.now(),
          reason: row['reason'] as String?,
        ),
    ];
  }

  @override
  Future<TopupQuote> topupQuote(int amountPaise) async {
    try {
      final row = _asMap(await _client.rpc<dynamic>(
            'topup_quote',
            params: {'p_amount_paise': amountPaise},
          )) ??
          const {};
      return TopupQuote(
        amountPaise: _int(row['amount_paise']),
        bonusPaise: _int(row['bonus_paise']),
        minTopupPaise: _int(row['min_topup_paise']),
        bonusExpiresAt: _time(row['bonus_expires_at']),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<TopupOrder> startTopup({
    required String clientActionId,
    required int amountPaise,
  }) async {
    final response = await _invoke('create-payment-order', {
      'client_action_id': clientActionId,
      'amount_paise': amountPaise,
    });
    final body = _asMap(response.data) ?? const {};

    if (response.status != 200) {
      // Each of these is a different sentence to the customer. "Something went
      // wrong" in front of a pay button is how a salon loses a top-up and never
      // finds out why.
      throw switch (body['error']) {
        'below_minimum' => TopupException(
            TopupProblem.belowMinimum,
            minTopupPaise: _int(body['min_topup_paise']),
          ),
        'invalid_amount' || 'above_maximum' =>
          const TopupException(TopupProblem.invalidAmount),
        'payments_unavailable' =>
          const TopupException(TopupProblem.paymentsUnavailable),
        'salon_unavailable' => const TopupException(TopupProblem.salonUnavailable),
        _ => const TopupException(TopupProblem.network),
      };
    }

    return TopupOrder(
      paymentId: body['payment_id'] as String? ?? '',
      orderId: body['order_id'] as String? ?? '',
      keyId: body['key_id'] as String? ?? '',
      amountPaise: _int(body['amount_paise']),
    );
  }

  // -------------------------------------------------------------------------
  // VisitApi (29 Sep 2026). The customer's start code and their own bill.
  // Every call is keyed on the caller's own customer id in the database; the app
  // names a visit, never an amount (0084, 0085).
  // -------------------------------------------------------------------------

  @override
  Future<SalonBilling> myBilling() async {
    try {
      final row = _asMap(await _client.rpc<dynamic>('my_salon_billing')) ?? const {};
      return SalonBilling(
        state: row['state'] as String? ?? 'unbilled',
        readOnly: row['read_only'] == true,
        renewsAt: _time(row['renews_at']),
        graceEndsAt: _time(row['grace_ends_at']),
        plan: row['plan'] as String?,
        monthlyPricePaise: (row['monthly_price_paise'] as num?)?.toInt(),
        billingCycle: row['billing_cycle'] as String? ?? 'monthly',
        renewalPaise: (row['renewal_paise'] as num?)?.toInt(),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // StaffLoginsApi (0106). The owner adds and switches off manager and stylist
  // logins; the database refuses anyone else.
  // -------------------------------------------------------------------------

  @override
  Future<List<StaffLogin>> staffLogins() async {
    try {
      final rows = await _client.rpc<dynamic>('list_staff_logins');
      return [
        for (final r in (rows as List? ?? const []))
          if (_asMap(r) case final m?)
            StaffLogin(
              id: m['id'] as String,
              role: switch (m['role']) {
                'owner' => LoginRole.owner,
                'manager' => LoginRole.manager,
                _ => LoginRole.staff,
              },
              name: m['name'] as String? ?? '',
              phoneLast4: m['phone_last4'] as String? ?? '',
              active: m['active'] as bool? ?? false,
              signedIn: m['signed_in'] as bool? ?? false,
            ),
      ];
    } on PostgrestException catch (e) {
      throw CrayApiException(e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // 0126: the number's holder proves it. The staff-login Edge Function sends
  // the code (2Factor, Crayora's account) and creates the login only after
  // "OTP Matched"; the owner's session is the one that must finish it.
  @override
  Future<StaffCodeResult> sendStaffCode({
    required String name,
    required String phone,
    required LoginRole role,
  }) async {
    final response = await _invoke('staff-login', {
      'action': 'send',
      'name': name,
      'phone': phone,
      'role': role == LoginRole.manager ? 'manager' : 'staff',
    });
    final body = _asMap(response.data) ?? const {};
    final id = body['challenge_id'] as String?;
    if (response.status == 200 && id != null) {
      return StaffCodeResult.sent(id, (body['expires_in'] as num?)?.toInt() ?? 120);
    }
    if (response.status == 403 || response.status == 401) {
      throw const CrayApiException(CrayErrorKind.forbidden);
    }
    if (response.status >= 500 && body['error'] != 'send_failed') {
      throw const CrayApiException(CrayErrorKind.server);
    }
    return StaffCodeResult.refused(_loginRefusal(body['error']));
  }

  @override
  Future<LoginOutcomeResult> confirmStaffCode({
    required String challengeId,
    required String code,
  }) async {
    final response = await _invoke('staff-login', {
      'action': 'verify',
      'challenge_id': challengeId,
      'code': code,
    });
    final body = _asMap(response.data) ?? const {};
    if (response.status == 200 && body['ok'] == true) return const LoginOutcomeResult.ok();
    if (response.status == 401) throw const CrayApiException(CrayErrorKind.forbidden);
    if (response.status >= 500) throw const CrayApiException(CrayErrorKind.server);
    return LoginOutcomeResult.refused(_loginRefusal(body['error']));
  }

  static LoginRefusal _loginRefusal(Object? reason) => switch (reason) {
        'number_in_use' => LoginRefusal.numberInUse,
        'bad_phone' || 'invalid_phone' => LoginRefusal.badPhone,
        'name_required' || 'bad_role' => LoginRefusal.nameRequired,
        'owner_login' => LoginRefusal.ownerLogin,
        'salon_unavailable' => LoginRefusal.salonUnavailable,
        'plan_limit' => LoginRefusal.planLimit,
        'wrong_code' => LoginRefusal.wrongCode,
        'expired' || 'too_many_attempts' => LoginRefusal.codeExpired,
        'rate_limited' => LoginRefusal.tooManyCodes,
        'send_failed' => LoginRefusal.sendFailed,
        _ => LoginRefusal.notFound,
      };

  @override
  Future<LoginOutcomeResult> setStaffLoginActive(String id, {required bool active}) =>
      _loginCall('set_staff_login_active', {'p_user_id': id, 'p_active': active});

  Future<LoginOutcomeResult> _loginCall(String fn, Map<String, Object?> params) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>(fn, params: params)) ?? const {};
      if (body['ok'] == true) return const LoginOutcomeResult.ok();
      return LoginOutcomeResult.refused(_loginRefusal(body['reason']));
    } on PostgrestException catch (e) {
      throw CrayApiException(e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // SalonHoursApi (0098). Reads go through RLS (staff roles only); writes
  // through the three owner/manager functions, which validate and refuse.
  // -------------------------------------------------------------------------

  @override
  Future<List<Shift>> shifts() async {
    final rows = await _rows(
      () => _client
          .from('staff_schedules')
          .select('staff_id,day_of_week,starts_at,ends_at')
          .order('day_of_week', ascending: true)
          .order('starts_at', ascending: true),
    );
    String hm(Object? t) => (t as String? ?? '').length >= 5 ? (t as String).substring(0, 5) : '';
    return rows
        .map((r) => Shift(
              staffId: r['staff_id'] as String,
              day: _int(r['day_of_week']),
              starts: hm(r['starts_at']),
              ends: hm(r['ends_at']),
            ))
        .toList();
  }

  @override
  Future<List<TimeOff>> timeOff() async {
    final rows = await _rows(
      () => _client
          .from('staff_time_off')
          .select('id,staff_id,starts_at,ends_at,reason')
          .gte('ends_at', DateTime.now().toUtc().toIso8601String())
          .order('starts_at', ascending: true),
    );
    return rows
        .map((r) => TimeOff(
              id: r['id'] as String,
              staffId: r['staff_id'] as String?,
              startsAt: _time(r['starts_at']) ?? DateTime.now(),
              endsAt: _time(r['ends_at']) ?? DateTime.now(),
              reason: r['reason'] as String?,
            ))
        .toList();
  }

  @override
  Future<void> setStaffWeek(String staffId, List<Shift> week) async {
    await _call('set_staff_week', {
      'p_staff_id': staffId,
      'p_week': [
        for (final s in week) {'day': s.day, 'starts': s.starts, 'ends': s.ends},
      ],
    });
  }

  @override
  Future<void> addTimeOff({
    String? staffId,
    required DateTime startsAt,
    required DateTime endsAt,
    String? reason,
  }) async {
    await _call('add_time_off', {
      'p_staff_id': staffId,
      'p_starts': startsAt.toUtc().toIso8601String(),
      'p_ends': endsAt.toUtc().toIso8601String(),
      'p_reason': reason,
    });
  }

  @override
  Future<void> removeTimeOff(String id) async {
    await _call('remove_time_off', {'p_id': id});
  }

  @override
  Future<void> setBonusExpiry(int days) async {
    await _call('set_bonus_expiry', {'p_days': days});
  }

  @override
  Future<SalonProfile?> mySalon() async {
    // Only the columns 0096 grants: a select naming any other would be refused.
    final rows = await _rows(
      () => _client
          .from('salons')
          .select('display_name,legal_name,address,phone,email,gst_number,gst_rate_bp,'
              'working_hours,wallet_rule,reward_rule,cancellation_policy,'
              'default_reminder_cycle_days,grievance_name,grievance_email,grievance_phone,'
              'birthday_offer,win_back_offer,win_back_days')
          .limit(1),
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return SalonProfile(
      displayName: r['display_name'] as String? ?? '',
      legalName: r['legal_name'] as String?,
      address: r['address'] as String?,
      phone: r['phone'] as String?,
      email: r['email'] as String?,
      gstNumber: r['gst_number'] as String?,
      gstRateBp: (r['gst_rate_bp'] as num?)?.toInt(),
      workingHours: _asMap(r['working_hours']) ?? const {},
      walletRule: _asMap(r['wallet_rule']) ?? const {},
      rewardRule: _asMap(r['reward_rule']) ?? const {},
      cancellationPolicy: r['cancellation_policy'] as String?,
      reminderCycleDays: (r['default_reminder_cycle_days'] as num?)?.toInt(),
      grievanceName: r['grievance_name'] as String?,
      grievanceEmail: r['grievance_email'] as String?,
      grievancePhone: r['grievance_phone'] as String?,
      birthdayOffer: r['birthday_offer'] as String?,
      winBackOffer: r['win_back_offer'] as String?,
      winBackDays: (r['win_back_days'] as num?)?.toInt() ?? 60,
    );
  }

  @override
  Future<void> setBirthdayOffer(String? offer) async {
    await _call('set_birthday_offer', {'p_offer': offer});
  }

  @override
  Future<void> setMyBirthday(int? month, int? day) async {
    await _call('set_my_birthday', {'p_month': month, 'p_day': day});
  }

  @override
  Future<ProfileRefusal?> updateMyProfile({String? name, String? language}) async {
    final body = await _call('update_my_profile', {
      'p_name': name,
      'p_language': language,
    });
    if (body['ok'] == true) return null;
    return switch (body['reason']) {
      'name_length' => ProfileRefusal.nameLength,
      'name_invalid' => ProfileRefusal.nameInvalid,
      'erased' => ProfileRefusal.erased,
      _ => ProfileRefusal.language,
    };
  }

  @override
  Future<ProfileRefusal?> setMyEmail(String? email) async {
    final body = await _call('set_my_email', {'p_email': email});
    if (body['ok'] == true) return null;
    return ProfileRefusal.email;
  }

  @override
  Future<String?> myBirthdayOffer() async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('my_birthday_offer'));
      return body?['offer'] as String?;
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // ---------------------------------------------------------------------------
  // Banners (0121)
  // ---------------------------------------------------------------------------

  @override
  Future<List<SalonBanner>> banners() async {
    final rows = await _rows(
      () => _client
          .from('salon_banners')
          .select('id,image_url,title,action,active,starts_at,ends_at')
          .order('sort', ascending: true)
          .limit(10),
    );
    return [
      for (final r in rows)
        SalonBanner(
          id: r['id'] as String,
          imageUrl: r['image_url'] as String,
          title: r['title'] as String?,
          action: bannerActionFrom(r['action'] as String?),
          active: r['active'] != false,
          startsAt: _time(r['starts_at']),
          endsAt: _time(r['ends_at']),
        ),
    ];
  }

  /// To the join Worker, which writes the brand bucket: it reads the salon and
  /// the role from this session's signed token, so the image can only land in
  /// this salon's own folder (join/src/worker.ts).
  @override
  Future<String> uploadBannerImage(List<int> bytes) async {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) throw const CrayApiException(CrayErrorKind.forbidden);
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final request = await http.postUrl(
        Uri.https(JoinLink.host, '/brand/upload/banner'),
      );
      request.headers
        ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
        ..contentType = ContentType('application', 'octet-stream')
        ..contentLength = bytes.length;
      request.add(bytes);
      final response = await request.close().timeout(const Duration(seconds: 60));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) {
        final url = (jsonDecode(body) as Map)['url'];
        if (url is String) return url;
      }
      throw CrayApiException(switch (response.statusCode) {
        401 || 403 => CrayErrorKind.forbidden,
        _ => CrayErrorKind.server,
      });
    } on CrayApiException {
      rethrow;
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    } finally {
      http.close();
    }
  }

  @override
  Future<BannerRefusal?> saveBanner({
    String? id,
    required String imageUrl,
    String? title,
    BannerAction action = BannerAction.none,
    bool active = true,
    DateTime? startsAt,
    DateTime? endsAt,
  }) async {
    final body = await _call('save_salon_banner', {
      'p_id': id,
      'p_image_url': imageUrl,
      'p_title': title,
      'p_action': bannerActionCode(action),
      'p_active': active,
      'p_starts_at': startsAt?.toUtc().toIso8601String(),
      'p_ends_at': endsAt?.toUtc().toIso8601String(),
    });
    if (body['ok'] == true) return null;
    return switch (body['reason']) {
      'image' => BannerRefusal.image,
      'dates' => BannerRefusal.dates,
      'too_many' => BannerRefusal.tooMany,
      'read_only' => BannerRefusal.readOnly,
      _ => BannerRefusal.notFound,
    };
  }

  @override
  Future<void> deleteBanner(String id) async {
    await _call('delete_salon_banner', {'p_id': id});
  }

  @override
  Future<void> moveBanner(String id, int step) async {
    await _call('move_salon_banner', {'p_id': id, 'p_step': step});
  }

  @override
  Future<AppConfig?> myAppConfig() async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('my_app_config'));
      return body == null ? null : AppConfig.fromJson(body);
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<List<Announcement>> announcements() async {
    // RLS returns only what is live (0119); the order is the app's choice.
    final rows = await _rows(
      () => _client
          .from('salon_announcements')
          .select('id,title,body,title_hi,body_hi,icon,ends_at')
          .order('ends_at', ascending: true)
          .limit(5),
    );
    return [
      for (final r in rows)
        Announcement(
          id: r['id'] as String,
          title: r['title'] as String,
          body: r['body'] as String?,
          titleHi: r['title_hi'] as String?,
          bodyHi: r['body_hi'] as String?,
          icon: r['icon'] as String? ?? 'campaign',
          endsAt: _time(r['ends_at']) ?? DateTime.now(),
        ),
    ];
  }

  @override
  Stream<void> configChanges(String salonId) {
    late final RealtimeChannel channel;
    final controller = StreamController<void>.broadcast(
      onCancel: () => _client.removeChannel(channel),
    );
    channel = _client
        .channel('app-config-$salonId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'salon_app_config',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'salon_id',
            value: salonId,
          ),
          callback: (_) => controller.add(null),
        )
        .subscribe();
    return controller.stream;
  }

  @override
  Future<Set<String>> myFeatures() async {
    try {
      final list = await _client.rpc<dynamic>('my_features');
      return {for (final f in (list as List? ?? const [])) '$f'};
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<List<TodayVisit>> visitsToday() async {
    final list = await _jsonList('my_visits_today');
    return [
      for (final v in list)
        TodayVisit(
          bookingId: v['booking_id'] as String? ?? '',
          startsAt: _time(v['starts_at']) ?? DateTime.now(),
          status: v['status'] as String? ?? 'confirmed',
          services: v['services'] as String? ?? '',
          staff: v['staff'] as String?,
          startCode: v['start_code'] as String?,
        ),
    ];
  }

  @override
  Future<List<Bill>> bills() async {
    final list = await _jsonList('my_bills');
    return [
      for (final b in list)
        Bill(
          visitId: b['visit_id'] as String? ?? '',
          completedAt: _time(b['completed_at']) ?? DateTime.now(),
          services: b['services'] as String? ?? '',
          totalPaise: _int(b['total_paise']),
          duePaise: _int(b['due_paise']),
          counterRequested: b['counter_requested'] == true,
        ),
    ];
  }

  @override
  Future<int> payBillFromWallet({required String clientActionId, required String visitId}) async {
    final body = await _billCall('pay_bill_from_wallet', {
      'p_client_action_id': clientActionId,
      'p_visit_id': visitId,
    });
    return _int(body['remaining_paise']);
  }

  @override
  Future<void> requestCounterPayment(String visitId) async {
    await _billCall('request_counter_payment', {'p_visit_id': visitId});
  }

  @override
  Future<TopupOrder> startBillPayment({
    required String clientActionId,
    required String visitId,
  }) async {
    // A bill names the VISIT and never an amount: the server decides what is
    // left to pay (0085, create-payment-order).
    final response = await _invoke('create-payment-order', {
      'client_action_id': clientActionId,
      'visit_id': visitId,
    });
    final body = _asMap(response.data) ?? const {};

    if (response.status != 200) {
      throw BillException(switch (body['error']) {
        'already_paid' => BillProblem.alreadyPaid,
        'no_such_bill' => BillProblem.notFound,
        'payments_unavailable' => BillProblem.paymentsUnavailable,
        _ => BillProblem.network,
      });
    }

    return TopupOrder(
      paymentId: body['payment_id'] as String? ?? '',
      orderId: body['order_id'] as String? ?? '',
      keyId: body['key_id'] as String? ?? '',
      amountPaise: _int(body['amount_paise']),
    );
  }

  Future<List<Map<String, Object?>>> _jsonList(String fn) async {
    try {
      final result = await _client.rpc<dynamic>(fn);
      return [
        for (final item in (result as List? ?? const [])) ?_asMap(item),
      ];
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  Future<Map<String, Object?>> _billCall(String fn, Map<String, Object?> params) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>(fn, params: params)) ?? const {};
      if (body['ok'] == true) return body;
      throw BillException(switch (body['reason']) {
        'no_such_bill' => BillProblem.notFound,
        'already_paid' => BillProblem.alreadyPaid,
        _ => BillProblem.network,
      });
    } on BillException {
      rethrow;
    } catch (_) {
      throw const BillException(BillProblem.network);
    }
  }

  // -------------------------------------------------------------------------
  // PushApi (M8). The device's half of the ack protocol.
  // -------------------------------------------------------------------------

  @override
  Future<void> registerPushToken({required String token, required String platform}) async {
    try {
      await _client.rpc<dynamic>(
        'register_push_token',
        params: {'p_token': token, 'p_platform': platform},
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<void> ackNotification(String deliveryId) async {
    try {
      await _client.rpc<dynamic>('ack_notification', params: {'p_delivery_id': deliveryId});
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // ReferralApi (M9). Two RPCs, both keyed on the caller's own customer id:
  // the summary deliberately returns counts and no names (0074).
  // -------------------------------------------------------------------------

  @override
  Future<ReferralSummary> referralSummary() async {
    try {
      final code = _asMap(await _client.rpc<dynamic>('my_referral_code')) ?? const {};
      final mine = _asMap(await _client.rpc<dynamic>('my_referrals')) ?? const {};
      return ReferralSummary(
        code: code['code'] as String? ?? '',
        referrerPaise: _int(code['referrer_paise']),
        referredPaise: _int(code['referred_paise']),
        pending: _int(mine['pending']),
        rewarded: _int(mine['rewarded']),
        earnedPaise: _int(mine['earned_paise']),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<ClaimRefusal?> claimReferral(String code) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>(
            'claim_referral',
            params: {'p_code': code},
          )) ??
          const {};
      if (body['ok'] == true) return null;
      return switch (body['reason']) {
        'already_referred' => ClaimRefusal.alreadyReferred,
        'self_referral' => ClaimRefusal.selfReferral,
        'not_a_new_customer' => ClaimRefusal.notNewCustomer,
        _ => ClaimRefusal.unknownCode,
      };
    } on PostgrestException catch (e) {
      throw CrayApiException(_postgrestKind(e));
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // DashboardApi (M10). One call; today is computed from source on the server.
  // -------------------------------------------------------------------------

  @override
  Future<Dashboard> dashboard() async {
    try {
      final d = _asMap(await _client.rpc<dynamic>('owner_dashboard')) ?? const {};
      final today = _asMap(d['today']) ?? const {};
      final bookings = _asMap(d['bookings_today']) ?? const {};
      final month = _asMap(d['month']) ?? const {};
      final messaging = _asMap(d['messaging']) ?? const {};
      final spend = _asMap(messaging['spend_by_channel']) ?? const {};

      return Dashboard(
        revenuePaise: _int(today['revenue_paise']),
        completed: _int(today['completed']),
        avgBillPaise: today['avg_bill_paise'] == null ? null : _int(today['avg_bill_paise']),
        bookingsLive: _int(bookings['live']),
        cancelled: _int(bookings['cancelled']),
        noShow: _int(bookings['no_show']),
        newCustomers: _int(month['new_customers']),
        repeatCustomers: _int(month['repeat_customers']),
        walletCollectedPaise: _int(month['wallet_collected_paise']),
        outstandingCreditPaise: _int(d['outstanding_credit_paise']),
        reminderBookings: _int(messaging['reminder_bookings']),
        binds: _int(month['binds']),
        spendByChannel: {for (final e in spend.entries) e.key: _int(e.value)},
        remindersSent: _int(messaging['reminders_sent']),
        ackedPushes: _int(messaging['acked_pushes']),
        cohorts: [
          for (final raw in (d['cohorts'] as List? ?? const []))
            if (_asMap(raw) case final c?)
              CohortRow(
                month: DateTime.tryParse(c['month'] as String? ?? '') ?? DateTime(2000),
                segment: c['segment'] as String? ?? '',
                n: _int(c['n']),
                // null stays null: an unripe cohort has no rate, and 0 would
                // be a lie told in the most readable place on the screen.
                d30: (c['d30'] as num?)?.toDouble(),
                d60: (c['d60'] as num?)?.toDouble(),
                d90: (c['d90'] as num?)?.toDouble(),
              ),
        ],
        driftDays: [
          for (final raw in (d['drift_days'] as List? ?? const []))
            if (_asMap(raw)?['day'] case final String day) day,
        ],
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // GrowthApi (0127). Who is due (every plan), what earns and the win-back
  // offer (Growth, Pro) - the plan is the server's to enforce.
  // -------------------------------------------------------------------------

  @override
  Future<List<DueCustomer>> dueCustomers() async {
    try {
      final rows = await _client.rpc<dynamic>('due_customers', params: {'p_limit': 200});
      return [
        for (final raw in (rows as List? ?? const []))
          if (_asMap(raw) case final r?)
            DueCustomer(
              id: r['id'] as String? ?? '',
              name: r['name'] as String? ?? '',
              phone: r['phone'] as String?,
              lastVisitAt: _time(r['last_visit_at']),
              dueOn: DateTime.tryParse(r['due_on'] as String? ?? ''),
              daysOverdue: _int(r['days_overdue']),
              state: r['state'] as String? ?? 'due',
              visits: _int(r['visits']),
            ),
      ];
    } on PostgrestException catch (e) {
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<Insights> insights({int days = 30}) async {
    try {
      final d = _asMap(await _client.rpc<dynamic>('owner_insights', params: {'p_days': days})) ??
          const {};
      List<ItemRow> items(Object? list, {String count = 'count', String money = 'revenue_paise'}) => [
            for (final raw in (list as List? ?? const []))
              if (_asMap(raw) case final r?)
                ItemRow(
                  name: r['name'] as String? ?? '',
                  count: _int(r[count]),
                  revenuePaise: _int(r[money]),
                ),
          ];
      final takeUp = _asMap(d['add_on_take_up']) ?? const {};
      final winBack = _asMap(d['win_back']) ?? const {};
      return Insights(
        days: _int(d['days']),
        byStylist: [
          for (final raw in (d['by_stylist'] as List? ?? const []))
            if (_asMap(raw) case final r?)
              StylistRow(
                name: r['name'] as String? ?? '',
                visits: _int(r['visits']),
                revenuePaise: _int(r['revenue_paise']),
                tipsPaise: _int(r['tips_paise']),
              ),
        ],
        topServices: items(d['top_services']),
        topAddOns: items(d['top_add_ons']),
        visits: _int(takeUp['visits']),
        visitsWithAddOn: _int(takeUp['with_add_on']),
        topCustomers: items(d['top_customers'], count: 'visits', money: 'spend_paise'),
        winBackSent: _int(winBack['sent']),
        winBackReturned: _int(winBack['returned']),
      );
    } on PostgrestException catch (e) {
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  @override
  Future<WinBackRefusal?> setWinBack(String? offer, int days) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('set_win_back', params: {
            'p_offer': offer,
            'p_days': days,
          })) ??
          const {};
      if (body['ok'] == true) return null;
      return switch (body['reason']) {
        'length' => WinBackRefusal.length,
        'days' => WinBackRefusal.days,
        'not_in_plan' => WinBackRefusal.notInPlan,
        _ => WinBackRefusal.salonUnavailable,
      };
    } on PostgrestException catch (e) {
      throw CrayApiException(
        e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e),
      );
    } catch (_) {
      throw const CrayApiException(CrayErrorKind.network);
    }
  }

  // -------------------------------------------------------------------------
  // RatingApi (0128). Private stars after a visit; the public review link is
  // offered for every rating, never only the good ones.
  // -------------------------------------------------------------------------

  Never _ratingError(Object e) {
    if (e is PostgrestException) {
      throw CrayApiException(e.code == '42501' ? CrayErrorKind.forbidden : _postgrestKind(e));
    }
    throw const CrayApiException(CrayErrorKind.network);
  }

  @override
  Future<RatingPrompt?> myRatingPrompt() async {
    try {
      final r = _asMap(await _client.rpc<dynamic>('my_rating_prompt'));
      final id = r?['visit_id'] as String?;
      if (r == null || id == null) return null;
      return RatingPrompt(
        visitId: id,
        completedAt: _time(r['completed_at']),
        services: r['services'] as String? ?? '',
        staff: r['staff'] as String?,
      );
    } catch (e) {
      _ratingError(e);
    }
  }

  @override
  Future<RatingResult> rateVisit(String visitId, int stars, String? comment) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('rate_visit', params: {
            'p_visit_id': visitId,
            'p_stars': stars,
            'p_comment': comment,
          })) ??
          const {};
      if (body['ok'] == true) {
        return RatingResult(reviewUrl: body['review_url'] as String?);
      }
      return RatingResult(
        refusal: switch (body['reason']) {
          'stars' => RatingRefusal.stars,
          'length' => RatingRefusal.length,
          'too_late' => RatingRefusal.tooLate,
          'already_rated' => RatingRefusal.alreadyRated,
          _ => RatingRefusal.notFound,
        },
      );
    } catch (e) {
      _ratingError(e);
    }
  }

  @override
  Future<RatingSummary> ratingSummary({int days = 90}) async {
    try {
      final d = _asMap(await _client.rpc<dynamic>('rating_summary', params: {'p_days': days})) ??
          const {};
      final avg = d['average'];
      return RatingSummary(
        count: _int(d['count']),
        average: avg is num ? avg.toDouble() : (avg is String ? double.tryParse(avg) : null),
        low: _int(d['low']),
        reviewUrl: d['review_url'] as String?,
        recent: [
          for (final raw in (d['recent'] as List? ?? const []))
            if (_asMap(raw) case final r?)
              RecentRating(
                name: r['name'] as String? ?? '',
                stars: _int(r['stars']),
                comment: r['comment'] as String?,
                at: _time(r['at']),
              ),
        ],
      );
    } catch (e) {
      _ratingError(e);
    }
  }

  @override
  Future<String?> setReviewUrl(String? url) async {
    try {
      final body = _asMap(await _client.rpc<dynamic>('set_review_url', params: {'p_url': url})) ??
          const {};
      return body['ok'] == true ? null : (body['reason'] as String? ?? 'salon_unavailable');
    } catch (e) {
      _ratingError(e);
    }
  }

  static int _int(Object? value) => switch (value) {
        int v => v,
        num v => v.round(),
        String v => int.tryParse(v) ?? 0,
        _ => 0,
      };

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;
}
