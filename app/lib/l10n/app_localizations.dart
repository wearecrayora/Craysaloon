import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppL10n
/// returned by `AppL10n.of(context)`.
///
/// Applications need to include `AppL10n.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppL10n.localizationsDelegates,
///   supportedLocales: AppL10n.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppL10n.supportedLocales
/// property.
abstract class AppL10n {
  AppL10n(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppL10n of(BuildContext context) {
    return Localizations.of<AppL10n>(context, AppL10n)!;
  }

  static const LocalizationsDelegate<AppL10n> delegate = _AppL10nDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale.fromSubtags(languageCode: 'hi', scriptCode: 'Latn'),
  ];

  /// Fallback app title. Once a customer is bound, the salon's displayName replaces this everywhere (DESIGN.md 2.1).
  ///
  /// In en, this message translates to:
  /// **'Cray Salon'**
  String get appTitle;

  /// U2 - salon code entry. Shown BEFORE login (RULES.md 4.1).
  ///
  /// In en, this message translates to:
  /// **'Find your salon'**
  String get joinTitle;

  /// No description provided for @joinScanQr.
  ///
  /// In en, this message translates to:
  /// **'Scan the salon\'s QR code'**
  String get joinScanQr;

  /// No description provided for @joinEnterCode.
  ///
  /// In en, this message translates to:
  /// **'Or enter the salon code'**
  String get joinEnterCode;

  /// No description provided for @joinCodeHint.
  ///
  /// In en, this message translates to:
  /// **'CRAY-XXXXXX'**
  String get joinCodeHint;

  /// U3 - the salon is named before binding. Never translate salonName.
  ///
  /// In en, this message translates to:
  /// **'You\'re joining {salonName}'**
  String joinConfirmTitle(String salonName);

  /// Never blame the user (DESIGN.md 8).
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t match a salon. Check it and try again.'**
  String get joinCodeInvalid;

  /// MUST NOT name the other salon - that is a cross-tenant leak (RULES.md 4.4).
  ///
  /// In en, this message translates to:
  /// **'This number is already registered with a salon.'**
  String get joinAlreadyBound;

  /// No description provided for @phoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your mobile number'**
  String get phoneTitle;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @walletBalance.
  ///
  /// In en, this message translates to:
  /// **'Available credit'**
  String get walletBalance;

  /// Shown with every balance. Never show a balance alone (DESIGN.md 6.1).
  ///
  /// In en, this message translates to:
  /// **'Usable only at {salonName}. Cannot be withdrawn as cash.'**
  String walletOnlyAtSalon(String salonName);

  /// Disclosure block, above the pay button (RULES.md 5.3.6).
  ///
  /// In en, this message translates to:
  /// **'Money you pay never expires.'**
  String get addMoneyPaidNeverExpires;

  /// No description provided for @addMoneyBonusExpires.
  ///
  /// In en, this message translates to:
  /// **'Your {bonus} bonus expires on {date}.'**
  String addMoneyBonusExpires(String bonus, String date);

  /// One tap, no confirm dialog (DESIGN.md 6.4).
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get markComplete;

  /// O3 - rejected offline actions. Never dropped silently.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get needsAttention;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Your changes are saved and will sync.'**
  String get offlineBanner;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @joinContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get joinContinue;

  /// No description provided for @joinNotThisSalon.
  ///
  /// In en, this message translates to:
  /// **'Not this salon? Enter a different code'**
  String get joinNotThisSalon;

  /// DPDP + licensing: credit is redeemable only at the issuing salon (RULES 2).
  ///
  /// In en, this message translates to:
  /// **'You\'ll become this salon\'s customer. Credit you buy and visits you make stay with them, and cannot move to another salon.'**
  String get joinConfirmBody;

  /// Shown for a suspended or messaging-blocked salon (0033). Never blames the customer, never names a reason that is the salon’s business.
  ///
  /// In en, this message translates to:
  /// **'This salon can\'t take sign-ins right now. Please ask at the counter.'**
  String get joinSalonUnavailable;

  /// No description provided for @joinRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Wait a few minutes and try again.'**
  String get joinRateLimited;

  /// No description provided for @joinOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get joinOffline;

  /// No description provided for @joinGenericError.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Please try again.'**
  String get joinGenericError;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile number'**
  String get phoneHint;

  /// No description provided for @phoneServiceNote.
  ///
  /// In en, this message translates to:
  /// **'Booking, payment and reminder messages are part of the service.'**
  String get phoneServiceNote;

  /// Reminders that a customer is due are PROMOTIONAL (0066) and ride on this consent, so the label must say so - consent to something unnamed is not informed consent (DPDP s.6).
  ///
  /// In en, this message translates to:
  /// **'Also send me offers, and a reminder when I\'m due for a visit'**
  String get phoneConsentPromotional;

  /// No description provided for @phoneConsentWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'Offers on WhatsApp too'**
  String get phoneConsentWhatsapp;

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get otpResend;

  /// No description provided for @otpExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires in {seconds}s'**
  String otpExpiresIn(int seconds);

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Send a new one.'**
  String get otpExpired;

  /// No description provided for @otpWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t match. {attempts} left.'**
  String otpWrongCode(String attempts);

  /// No description provided for @otpAccountConflict.
  ///
  /// In en, this message translates to:
  /// **'We could not sign you in. Please contact the salon.'**
  String get otpAccountConflict;

  /// No description provided for @joinedTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {salonName}'**
  String joinedTitle(String salonName);

  /// No description provided for @joinedBody.
  ///
  /// In en, this message translates to:
  /// **'You\'re now a customer of this salon.'**
  String get joinedBody;

  /// No description provided for @joinedStaff.
  ///
  /// In en, this message translates to:
  /// **'Signed in to your salon.'**
  String get joinedStaff;

  /// No description provided for @joinStart.
  ///
  /// In en, this message translates to:
  /// **'Get my code'**
  String get joinStart;

  /// No description provided for @homeReady.
  ///
  /// In en, this message translates to:
  /// **'Bookings, credit and reminders arrive here.'**
  String get homeReady;

  /// No description provided for @shortcutTitle.
  ///
  /// In en, this message translates to:
  /// **'Add {salonName} to your home screen'**
  String shortcutTitle(String salonName);

  /// An OFFER, never a promise: Android shows its own confirmation and can refuse (ARCHITECTURE 7.3). Never shown on iOS, which has no such API.
  ///
  /// In en, this message translates to:
  /// **'One tap to your salon. Your phone will ask you to confirm.'**
  String get shortcutBody;

  /// No description provided for @shortcutAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to home screen'**
  String get shortcutAdd;

  /// No description provided for @shortcutNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get shortcutNotNow;

  /// No description provided for @shortcutAdded.
  ///
  /// In en, this message translates to:
  /// **'Added. Look for it on your home screen.'**
  String get shortcutAdded;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the salon\'s QR code'**
  String get scanHint;

  /// A refused camera is a supported path, not an error: manual entry always works (IMPLEMENTATION U2).
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t available. You can enter the salon code by hand instead.'**
  String get scanCameraUnavailable;

  /// No description provided for @joinScanButton.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code'**
  String get joinScanButton;

  /// No description provided for @customersTitle.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customersTitle;

  /// No description provided for @customersSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, or full mobile number'**
  String get customersSearchHint;

  /// No description provided for @customersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No customers yet. They join by scanning your QR code.'**
  String get customersEmpty;

  /// No description provided for @customersNoMatch.
  ///
  /// In en, this message translates to:
  /// **'Nobody matched that. Try the full number, or fewer letters.'**
  String get customersNoMatch;

  /// No description provided for @customerNeverVisited.
  ///
  /// In en, this message translates to:
  /// **'Not visited yet'**
  String get customerNeverVisited;

  /// No description provided for @customerLastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit {date}'**
  String customerLastVisit(String date);

  /// No description provided for @customerVisits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No visits} =1{1 visit} other{{count} visits}}'**
  String customerVisits(int count);

  /// No description provided for @customerLoyalty.
  ///
  /// In en, this message translates to:
  /// **'{points} points'**
  String customerLoyalty(String points);

  /// Cached data is LABELLED, never passed off as live (ARCHITECTURE 10.2).
  ///
  /// In en, this message translates to:
  /// **'Shown from this device, last updated {time}.'**
  String cachedAsOf(String time);

  /// No description provided for @cachedNeverLoaded.
  ///
  /// In en, this message translates to:
  /// **'Not loaded yet. Connect once to see your customers.'**
  String get cachedNeverLoaded;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @catalogueServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get catalogueServices;

  /// No description provided for @catalogueAddOns.
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get catalogueAddOns;

  /// No description provided for @staffTitle.
  ///
  /// In en, this message translates to:
  /// **'Team'**
  String get staffTitle;

  /// No description provided for @catalogueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Crayora sets this up with you.'**
  String get catalogueEmpty;

  /// No description provided for @inactiveLabel.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get inactiveLabel;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort(int minutes);

  /// No description provided for @addsMinutes.
  ///
  /// In en, this message translates to:
  /// **'adds {minutes} min'**
  String addsMinutes(int minutes);

  /// No description provided for @dayViewSoon.
  ///
  /// In en, this message translates to:
  /// **'The day view arrives with bookings.'**
  String get dayViewSoon;

  /// O5 shows a balance and cannot change it: no control, no endpoint, no permission (RULES 2, 5.2).
  ///
  /// In en, this message translates to:
  /// **'Balance is set by top-ups and visits. It cannot be edited here.'**
  String get balanceReadOnly;

  /// No description provided for @catalogueAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get catalogueAdd;

  /// No description provided for @serviceFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get serviceFormTitle;

  /// No description provided for @addOnFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Add-on'**
  String get addOnFormTitle;

  /// No description provided for @staffFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Team member'**
  String get staffFormTitle;

  /// No description provided for @fieldName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get fieldName;

  /// No description provided for @fieldPrice.
  ///
  /// In en, this message translates to:
  /// **'Price (₹)'**
  String get fieldPrice;

  /// No description provided for @fieldDuration.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get fieldDuration;

  /// No description provided for @fieldExtraMinutes.
  ///
  /// In en, this message translates to:
  /// **'Extra minutes'**
  String get fieldExtraMinutes;

  /// Hiding a service does not delete it: history keeps its own snapshot (ARCHITECTURE 6.2).
  ///
  /// In en, this message translates to:
  /// **'Customers can see this'**
  String get fieldVisible;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @formNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A name is needed - customers see it.'**
  String get formNameRequired;

  /// No description provided for @formPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the price in rupees, for example 400 or 400.50.'**
  String get formPriceInvalid;

  /// No description provided for @formDurationInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the minutes, between 5 and 600.'**
  String get formDurationInvalid;

  /// No description provided for @saveFailedOffline.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Catalogue changes need a connection.'**
  String get saveFailedOffline;

  /// Shown when the DATABASE refuses the write - only owner/manager may change the catalogue (0041).
  ///
  /// In en, this message translates to:
  /// **'Your account cannot change the catalogue. Ask the owner.'**
  String get saveFailedRefused;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Not saved. Please try again.'**
  String get saveFailed;

  /// O1, the day view. The tab is the DAY; mark-complete is an action on it, not its name.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dayTitle;

  /// No description provided for @dayDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get dayDone;

  /// No description provided for @dayCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get dayCancelled;

  /// Shown when work is queued: the owner must never wonder whether a tap was lost (RULES 9.6).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to sync} other{{count} changes waiting to sync}}'**
  String daySyncPending(int count);

  /// No description provided for @dayCancelBooking.
  ///
  /// In en, this message translates to:
  /// **'Cancel appointment'**
  String get dayCancelBooking;

  /// No description provided for @attentionEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs attention.'**
  String get attentionEmpty;

  /// No description provided for @attentionDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get attentionDiscard;

  /// No description provided for @attentionOpComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark complete'**
  String get attentionOpComplete;

  /// No description provided for @attentionOpBooking.
  ///
  /// In en, this message translates to:
  /// **'New booking'**
  String get attentionOpBooking;

  /// No description provided for @attentionOpCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancellation'**
  String get attentionOpCancel;

  /// No description provided for @reasonSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'That time was taken by someone else. Pick another and try again.'**
  String get reasonSlotTaken;

  /// No description provided for @reasonForbidden.
  ///
  /// In en, this message translates to:
  /// **'Your account cannot do this. Ask the owner.'**
  String get reasonForbidden;

  /// No description provided for @reasonNotCompletable.
  ///
  /// In en, this message translates to:
  /// **'That appointment was already finished or cancelled.'**
  String get reasonNotCompletable;

  /// No description provided for @reasonSalonUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The salon cannot accept changes right now.'**
  String get reasonSalonUnavailable;

  /// No description provided for @reasonSalonChanged.
  ///
  /// In en, this message translates to:
  /// **'This was for a salon this phone is no longer signed in to.'**
  String get reasonSalonChanged;

  /// No description provided for @reasonGeneric.
  ///
  /// In en, this message translates to:
  /// **'The server could not accept this.'**
  String get reasonGeneric;

  /// No description provided for @walkInTitle.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get walkInTitle;

  /// No description provided for @walkInCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get walkInCustomer;

  /// No description provided for @walkInService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get walkInService;

  /// NEVER pre-selected (RULES 9). The label says optional and every box starts empty.
  ///
  /// In en, this message translates to:
  /// **'Add-ons (optional)'**
  String get walkInAddOns;

  /// No description provided for @walkInStaff.
  ///
  /// In en, this message translates to:
  /// **'With'**
  String get walkInStaff;

  /// No description provided for @walkInAnyStaff.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get walkInAnyStaff;

  /// No description provided for @walkInTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get walkInTime;

  /// No description provided for @walkInNoSlots.
  ///
  /// In en, this message translates to:
  /// **'No free times left for that day.'**
  String get walkInNoSlots;

  /// No description provided for @walkInBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get walkInBook;

  /// No description provided for @walkInBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked.'**
  String get walkInBooked;

  /// Capture works offline (RULES 9.1); money and binding never do (9.2).
  ///
  /// In en, this message translates to:
  /// **'Saved. It will book when you are back online.'**
  String get walkInQueuedOffline;

  /// DPDP s.5: the notice is shown WITH the consent request, never behind a link.
  ///
  /// In en, this message translates to:
  /// **'What {salonName} will know about you'**
  String noticeHeading(String salonName);

  /// No description provided for @noticeItemPhone.
  ///
  /// In en, this message translates to:
  /// **'Your mobile number, to send your login code and to reach you about a booking.'**
  String get noticeItemPhone;

  /// No description provided for @noticeItemVisits.
  ///
  /// In en, this message translates to:
  /// **'Your name and your visits, so your history, balance and points stay right.'**
  String get noticeItemVisits;

  /// No description provided for @noticeItemOptional.
  ///
  /// In en, this message translates to:
  /// **'Your email (for receipts), birthday and photos are optional: kept only if you add them or say yes, and removable any time.'**
  String get noticeItemOptional;

  /// No description provided for @noticeFiduciary.
  ///
  /// In en, this message translates to:
  /// **'{salonName} decides what it keeps and why. Crayora makes the app and stores it for them.'**
  String noticeFiduciary(String salonName);

  /// No description provided for @noticeControl.
  ///
  /// In en, this message translates to:
  /// **'You can withdraw any of this, ask for a copy of your data, or ask to be deleted — any time, under Your data.'**
  String get noticeControl;

  /// No description provided for @noticeContactHeading.
  ///
  /// In en, this message translates to:
  /// **'Questions or complaints'**
  String get noticeContactHeading;

  /// No description provided for @noticeContactNone.
  ///
  /// In en, this message translates to:
  /// **'Ask at the salon counter. If nobody answers, write to Crayora.'**
  String get noticeContactNone;

  /// No description provided for @noticePolicyLink.
  ///
  /// In en, this message translates to:
  /// **'Read the full privacy policy'**
  String get noticePolicyLink;

  /// No description provided for @noticeLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this phone can open that. The address is above.'**
  String get noticeLinkFailed;

  /// No description provided for @yourDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get yourDataTitle;

  /// No description provided for @yourDataConsentsHeading.
  ///
  /// In en, this message translates to:
  /// **'What you have agreed to'**
  String get yourDataConsentsHeading;

  /// No description provided for @yourDataRightsHeading.
  ///
  /// In en, this message translates to:
  /// **'Your rights'**
  String get yourDataRightsHeading;

  /// No description provided for @yourDataFiduciaryHeading.
  ///
  /// In en, this message translates to:
  /// **'Who holds your data'**
  String get yourDataFiduciaryHeading;

  /// No description provided for @consentServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking and payment messages'**
  String get consentServiceTitle;

  /// No description provided for @consentServiceLocked.
  ///
  /// In en, this message translates to:
  /// **'Part of the service. To stop these, ask for your account to be deleted.'**
  String get consentServiceLocked;

  /// No description provided for @consentPromotionalTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers and visit reminders'**
  String get consentPromotionalTitle;

  /// No description provided for @consentWhatsappTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers on WhatsApp'**
  String get consentWhatsappTitle;

  /// No description provided for @consentPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Before and after photos'**
  String get consentPhotosTitle;

  /// No description provided for @consentPhotosSubtitle.
  ///
  /// In en, this message translates to:
  /// **'So the salon can show you what was done last time.'**
  String get consentPhotosSubtitle;

  /// No description provided for @consentSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not save. Check your connection and try again.'**
  String get consentSaveFailed;

  /// No description provided for @rightAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for a copy of my data'**
  String get rightAccessTitle;

  /// No description provided for @rightErasureTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for my account to be deleted'**
  String get rightErasureTitle;

  /// No description provided for @rightGrievanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Raise a complaint about my data'**
  String get rightGrievanceTitle;

  /// The due date is the point: the obligation is visible, not remembered (RULES 11.11).
  ///
  /// In en, this message translates to:
  /// **'Asked {asked}. Answer due by {due}.'**
  String rightAsked(String asked, String due);

  /// No description provided for @rightAnswered.
  ///
  /// In en, this message translates to:
  /// **'Answered: {outcome}'**
  String rightAnswered(String outcome);

  /// No description provided for @rightAskedThanks.
  ///
  /// In en, this message translates to:
  /// **'Asked. The salon has 30 days to answer.'**
  String get rightAskedThanks;

  /// No description provided for @erasureConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask to be deleted?'**
  String get erasureConfirmTitle;

  /// Erasure is anonymisation, and the app says so BEFORE rather than letting it be discovered after (RULES 11.8).
  ///
  /// In en, this message translates to:
  /// **'Your name, number and birthday are removed, and you are logged out. Payments and wallet records stay without your name — the salon has to keep its books by law. Any wallet credit left can no longer be used, and is not paid out as cash, so spend it first. This cannot be undone.'**
  String get erasureConfirmBody;

  /// No description provided for @erasureConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Yes, ask for deletion'**
  String get erasureConfirmAction;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get walletTitle;

  /// No description provided for @walletPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid credit'**
  String get walletPaidLabel;

  /// No description provided for @walletBonusLabel.
  ///
  /// In en, this message translates to:
  /// **'Bonus credit'**
  String get walletBonusLabel;

  /// A bonus total with no date attached tells a customer nothing they can act on.
  ///
  /// In en, this message translates to:
  /// **'{amount} of bonus expires on {date}.'**
  String walletBonusExpiryNote(String amount, String date);

  /// No description provided for @walletAddMoney.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get walletAddMoney;

  /// No description provided for @walletHistoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get walletHistoryHeading;

  /// No description provided for @walletHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet. Money you add, and money you use here, shows up in this list.'**
  String get walletHistoryEmpty;

  /// No description provided for @entryTopUp.
  ///
  /// In en, this message translates to:
  /// **'Money added'**
  String get entryTopUp;

  /// No description provided for @entryBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get entryBonus;

  /// No description provided for @entrySpend.
  ///
  /// In en, this message translates to:
  /// **'Used at the salon'**
  String get entrySpend;

  /// No description provided for @entryExpiry.
  ///
  /// In en, this message translates to:
  /// **'Bonus expired'**
  String get entryExpiry;

  /// No description provided for @entryReversal.
  ///
  /// In en, this message translates to:
  /// **'Reversed'**
  String get entryReversal;

  /// No description provided for @entryReferral.
  ///
  /// In en, this message translates to:
  /// **'Referral reward'**
  String get entryReferral;

  /// No description provided for @entryCorrection.
  ///
  /// In en, this message translates to:
  /// **'Correction'**
  String get entryCorrection;

  /// No description provided for @addMoneyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get addMoneyTitle;

  /// No description provided for @addMoneyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get addMoneyAmount;

  /// No description provided for @addMoneyBonusYouGet.
  ///
  /// In en, this message translates to:
  /// **'You get {bonus} extra.'**
  String addMoneyBonusYouGet(String bonus);

  /// No description provided for @addMoneyNoBonus.
  ///
  /// In en, this message translates to:
  /// **'No bonus on this amount.'**
  String get addMoneyNoBonus;

  /// Disclosure block, above the pay button (RULES 5.3.6). Body size, not caption.
  ///
  /// In en, this message translates to:
  /// **'A top-up cannot be refunded or taken out as cash.'**
  String get addMoneyNotRefundable;

  /// No description provided for @addMoneyDisclosureHeading.
  ///
  /// In en, this message translates to:
  /// **'Before you pay'**
  String get addMoneyDisclosureHeading;

  /// No description provided for @addMoneyPay.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String addMoneyPay(String amount);

  /// No description provided for @addMoneyBelowMinimum.
  ///
  /// In en, this message translates to:
  /// **'The smallest top-up here is {min}.'**
  String addMoneyBelowMinimum(String min);

  /// No description provided for @addMoneyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount to add.'**
  String get addMoneyInvalid;

  /// The salon has no usable Razorpay account, and there is no Crayora account to fall back on.
  ///
  /// In en, this message translates to:
  /// **'This salon cannot take payments yet. Ask at the counter.'**
  String get addMoneyUnavailable;

  /// The order is real; the checkout hand-off is not wired. Say so rather than showing a dead button.
  ///
  /// In en, this message translates to:
  /// **'Paying from the app is not switched on in this version yet. Your money has not moved.'**
  String get addMoneyCheckoutNotReady;

  /// Never say "paid": the credit follows the webhook, not the sheet.
  ///
  /// In en, this message translates to:
  /// **'Payment sent. Your credit appears as soon as the bank confirms it.'**
  String get addMoneySubmitted;

  /// No description provided for @addMoneyCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled. Nothing was charged.'**
  String get addMoneyCancelled;

  /// No description provided for @addMoneyFailed.
  ///
  /// In en, this message translates to:
  /// **'That payment did not go through. Nothing was charged.'**
  String get addMoneyFailed;

  /// No description provided for @referTitle.
  ///
  /// In en, this message translates to:
  /// **'Refer & Earn'**
  String get referTitle;

  /// No description provided for @referHeadline.
  ///
  /// In en, this message translates to:
  /// **'Give {referred}, get {referrer}'**
  String referHeadline(String referred, String referrer);

  /// States the condition plainly. A screen that implies the reward arrives on sign-up produces a complaint the moment somebody shares and gets nothing (RULES 10).
  ///
  /// In en, this message translates to:
  /// **'Share your code. When your friend joins {salonName} and finishes their first paid visit, you both get credit in your wallets.'**
  String referHowItWorks(String salonName);

  /// No description provided for @referYourCode.
  ///
  /// In en, this message translates to:
  /// **'Your code'**
  String get referYourCode;

  /// No description provided for @referCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get referCopy;

  /// No description provided for @referCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get referCopied;

  /// No description provided for @referShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get referShare;

  /// No description provided for @referWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No one is waiting on a first visit} =1{1 friend has joined and not visited yet} other{{count} friends have joined and not visited yet}}'**
  String referWaiting(int count);

  /// No description provided for @referEarnedNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing earned yet.'**
  String get referEarnedNone;

  /// No description provided for @referEarned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 friend has visited. You have earned {amount}.} other{{count} friends have visited. You have earned {amount}.}}'**
  String referEarned(int count, String amount);

  /// A balance is never shown alone (DESIGN 6.1), and credit somebody did not pay for is no exception.
  ///
  /// In en, this message translates to:
  /// **'Referral credit is usable only at {salonName} and cannot be taken out as cash.'**
  String referNotCash(String salonName);

  /// No description provided for @referClaimTitle.
  ///
  /// In en, this message translates to:
  /// **'Were you invited?'**
  String get referClaimTitle;

  /// No description provided for @referClaimHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your friend\'s code'**
  String get referClaimHint;

  /// No description provided for @referClaimAction.
  ///
  /// In en, this message translates to:
  /// **'Apply code'**
  String get referClaimAction;

  /// No description provided for @referClaimed.
  ///
  /// In en, this message translates to:
  /// **'Code applied. You both get credit after your first paid visit.'**
  String get referClaimed;

  /// No description provided for @referClaimUnknown.
  ///
  /// In en, this message translates to:
  /// **'That code does not belong to this salon.'**
  String get referClaimUnknown;

  /// No description provided for @referClaimSelf.
  ///
  /// In en, this message translates to:
  /// **'That is your own code.'**
  String get referClaimSelf;

  /// No description provided for @referClaimAlready.
  ///
  /// In en, this message translates to:
  /// **'A friend\'s code has already been applied to your account.'**
  String get referClaimAlready;

  /// No description provided for @referClaimNotNew.
  ///
  /// In en, this message translates to:
  /// **'Referral codes are for a first visit, and you have already been in.'**
  String get referClaimNotNew;

  /// No description provided for @dashTitle.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashTitle;

  /// No description provided for @dashToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dashToday;

  /// No description provided for @dashRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get dashRevenue;

  /// No description provided for @dashCompleted.
  ///
  /// In en, this message translates to:
  /// **'Visits done'**
  String get dashCompleted;

  /// No description provided for @dashAvgBill.
  ///
  /// In en, this message translates to:
  /// **'Average bill'**
  String get dashAvgBill;

  /// No visits yet today: an average of nothing is not zero.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get dashNoAverage;

  /// No description provided for @dashBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get dashBookings;

  /// No description provided for @dashCancelledNoShow.
  ///
  /// In en, this message translates to:
  /// **'{cancelled} cancelled · {noShow} no-show'**
  String dashCancelledNoShow(int cancelled, int noShow);

  /// No description provided for @dashThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get dashThisMonth;

  /// No description provided for @dashNewRepeat.
  ///
  /// In en, this message translates to:
  /// **'New / returning'**
  String get dashNewRepeat;

  /// No description provided for @dashWalletCollected.
  ///
  /// In en, this message translates to:
  /// **'Wallet top-ups'**
  String get dashWalletCollected;

  /// No description provided for @dashOutstanding.
  ///
  /// In en, this message translates to:
  /// **'Credit customers hold'**
  String get dashOutstanding;

  /// PRD 9.5: the adjust-wallet action was removed. There is no control, API or permission.
  ///
  /// In en, this message translates to:
  /// **'Shown, not adjustable. Balances change only through top-ups and visits.'**
  String get dashOutstandingNote;

  /// No description provided for @dashBinds.
  ///
  /// In en, this message translates to:
  /// **'New customers joined'**
  String get dashBinds;

  /// Cost and conversion are shown TOGETHER, never apart (PRD 9.5).
  ///
  /// In en, this message translates to:
  /// **'Reminders: what they cost and what they brought'**
  String get dashMessagingTitle;

  /// No description provided for @dashSpend.
  ///
  /// In en, this message translates to:
  /// **'Spent on messages'**
  String get dashSpend;

  /// No description provided for @dashRemindersSent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reminder sent} other{{count} reminders sent}}'**
  String dashRemindersSent(int count);

  /// No description provided for @dashReminderBookings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 booking from reminders} other{{count} bookings from reminders}}'**
  String dashReminderBookings(int count);

  /// No description provided for @dashPushSaved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message went free by app notification} other{{count} messages went free by app notification}}'**
  String dashPushSaved(int count);

  /// No description provided for @dashCohortTitle.
  ///
  /// In en, this message translates to:
  /// **'Do customers come back?'**
  String get dashCohortTitle;

  /// DESIGN 9.4: the Y axis is a percentage and says so.
  ///
  /// In en, this message translates to:
  /// **'% who returned'**
  String get dashCohortAxis;

  /// No description provided for @dashCohortWallet.
  ///
  /// In en, this message translates to:
  /// **'Use the wallet'**
  String get dashCohortWallet;

  /// No description provided for @dashCohortNoWallet.
  ///
  /// In en, this message translates to:
  /// **'No wallet'**
  String get dashCohortNoWallet;

  /// No description provided for @dashCohortWithin.
  ///
  /// In en, this message translates to:
  /// **'Within {days} days'**
  String dashCohortWithin(int days);

  /// A cohort that has not had the full window has no rate. Never drawn as zero.
  ///
  /// In en, this message translates to:
  /// **'not yet'**
  String get dashCohortNotYet;

  /// A rate without an n is a claim without evidence (DESIGN 9.4).
  ///
  /// In en, this message translates to:
  /// **'n = {n}'**
  String dashCohortN(int n);

  /// No description provided for @dashCohortEmpty.
  ///
  /// In en, this message translates to:
  /// **'Cohorts appear once customers have had their first visit.'**
  String get dashCohortEmpty;

  /// No description provided for @dashCohortTable.
  ///
  /// In en, this message translates to:
  /// **'The same numbers'**
  String get dashCohortTable;

  /// No description provided for @dashCohortMonth.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get dashCohortMonth;

  /// No description provided for @dashCohortGroup.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get dashCohortGroup;

  /// Drift is SHOWN to the owner, not hidden (PRD 9.5).
  ///
  /// In en, this message translates to:
  /// **'Some past figures disagree with the records and are being checked.'**
  String get dashDrift;

  /// No description provided for @payTake.
  ///
  /// In en, this message translates to:
  /// **'Take payment'**
  String get payTake;

  /// No description provided for @payPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get payPaid;

  /// No description provided for @payPartial.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get payPartial;

  /// No description provided for @paySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Take payment'**
  String get paySheetTitle;

  /// No description provided for @payUseWallet.
  ///
  /// In en, this message translates to:
  /// **'Use the customer\'s wallet first'**
  String get payUseWallet;

  /// Online only: the split comes from the server (0080).
  ///
  /// In en, this message translates to:
  /// **'Wallet pays {wallet}. Collect {counter}.'**
  String paySplit(String wallet, String counter);

  /// No description provided for @payCollectAll.
  ///
  /// In en, this message translates to:
  /// **'Collect {amount}.'**
  String payCollectAll(String amount);

  /// Offline the app does not guess a split: a wrong guess records cash that was never collected.
  ///
  /// In en, this message translates to:
  /// **'No connection, so the wallet balance cannot be checked. Collect the full amount, or wait until you are online to use the wallet.'**
  String get payNoQuote;

  /// No description provided for @payMethod.
  ///
  /// In en, this message translates to:
  /// **'The rest by'**
  String get payMethod;

  /// No description provided for @payCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// No description provided for @payUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get payUpi;

  /// No description provided for @payCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get payCard;

  /// No description provided for @payRecord.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get payRecord;

  /// Never say paid before the server does.
  ///
  /// In en, this message translates to:
  /// **'Payment recorded. It will show as paid once it reaches the server.'**
  String get payQueued;

  /// No description provided for @startTitle.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startTitle;

  /// The code is shown only in the CUSTOMER's app. Staff can never read it (0084).
  ///
  /// In en, this message translates to:
  /// **'Ask the customer for the 4-digit code in their app.'**
  String get startAskForCode;

  /// No description provided for @startWithCode.
  ///
  /// In en, this message translates to:
  /// **'Start with this code'**
  String get startWithCode;

  /// No description provided for @startWrongCode.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{That is not their code. 1 try left.} other{That is not their code. {count} tries left.}}'**
  String startWrongCode(int count);

  /// No description provided for @startLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries, so this code is locked. Start without it - the owner will see why.'**
  String get startLocked;

  /// No description provided for @startNoCodeIssued.
  ///
  /// In en, this message translates to:
  /// **'They have not opened this booking in the app yet, so there is no code. Ask them to open it, or start without one.'**
  String get startNoCodeIssued;

  /// No description provided for @startNotStartable.
  ///
  /// In en, this message translates to:
  /// **'This booking cannot be started - it has been completed or cancelled.'**
  String get startNotStartable;

  /// No description provided for @startOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection, so the code cannot be checked. You can start without it - the owner will see why.'**
  String get startOffline;

  /// No description provided for @startNoAppExplained.
  ///
  /// In en, this message translates to:
  /// **'This customer does not have the app, so there is no code. Start without one - the owner will see it was started this way.'**
  String get startNoAppExplained;

  /// Decision of 29 Sep 2026: nobody is turned away, and every exception is visible.
  ///
  /// In en, this message translates to:
  /// **'Starting without the code is allowed. It is recorded, with the reason, for the owner.'**
  String get startWithoutExplained;

  /// No description provided for @startWithoutCode.
  ///
  /// In en, this message translates to:
  /// **'Start without the code'**
  String get startWithoutCode;

  /// No description provided for @dayInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get dayInProgress;

  /// The customer said so in their app. It settles nothing - Take payment still does.
  ///
  /// In en, this message translates to:
  /// **'Paying at the counter'**
  String get payCounterRequested;

  /// No description provided for @visitToday.
  ///
  /// In en, this message translates to:
  /// **'Your visit today'**
  String get visitToday;

  /// No description provided for @visitInProgress.
  ///
  /// In en, this message translates to:
  /// **'Your service is in progress.'**
  String get visitInProgress;

  /// No description provided for @visitShowCode.
  ///
  /// In en, this message translates to:
  /// **'Show this code to your stylist when you sit down.'**
  String get visitShowCode;

  /// No description provided for @visitCodeSemantics.
  ///
  /// In en, this message translates to:
  /// **'Your start code: {digits}'**
  String visitCodeSemantics(String digits);

  /// No description provided for @billReady.
  ///
  /// In en, this message translates to:
  /// **'Your bill is ready'**
  String get billReady;

  /// No description provided for @billCounterSaid.
  ///
  /// In en, this message translates to:
  /// **'You said you will pay at the counter.'**
  String get billCounterSaid;

  /// No description provided for @billPay.
  ///
  /// In en, this message translates to:
  /// **'Pay your bill'**
  String get billPay;

  /// No description provided for @billToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay: {amount}'**
  String billToPay(String amount);

  /// Asked when the work is finished (change of 29 Sep 2026). No option is pre-selected.
  ///
  /// In en, this message translates to:
  /// **'How would you like to pay?'**
  String get payHowTitle;

  /// No description provided for @payOptWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get payOptWallet;

  /// No description provided for @payOptWalletAll.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} from your balance of {balance}.'**
  String payOptWalletAll(String amount, String balance);

  /// No description provided for @payOptWalletPart.
  ///
  /// In en, this message translates to:
  /// **'Use all {wallet} in your wallet, then pay the other {rest} by UPI or at the counter.'**
  String payOptWalletPart(String wallet, String rest);

  /// Bonus is spent first, because it expires.
  ///
  /// In en, this message translates to:
  /// **'That is {paid} you paid in and {bonus} bonus.'**
  String payWalletBreakdown(String paid, String bonus);

  /// No description provided for @payOptUpi.
  ///
  /// In en, this message translates to:
  /// **'UPI'**
  String get payOptUpi;

  /// No description provided for @payOptUpiBody.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} with any UPI app.'**
  String payOptUpiBody(String amount);

  /// No description provided for @payOptCounter.
  ///
  /// In en, this message translates to:
  /// **'At the counter'**
  String get payOptCounter;

  /// No description provided for @payOptCounterBody.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} in cash or by card at reception.'**
  String payOptCounterBody(String amount);

  /// No description provided for @payRestTitle.
  ///
  /// In en, this message translates to:
  /// **'{amount} left to pay'**
  String payRestTitle(String amount);

  /// No description provided for @payRestHow.
  ///
  /// In en, this message translates to:
  /// **'Your wallet has been used. How would you like to pay the rest?'**
  String get payRestHow;

  /// No description provided for @billingReadOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Read-only for now'**
  String get billingReadOnlyTitle;

  /// Owner and manager only. The salon's vendor is named because the owner pays them; customers never see this.
  ///
  /// In en, this message translates to:
  /// **'Your subscription payment is overdue, so nothing new can be recorded - bookings, starts or payments. Everything is still here to see. Pay Crayora before {date} to avoid suspension.'**
  String billingReadOnlyGrace(String date);

  /// No description provided for @billingReadOnlySuspended.
  ///
  /// In en, this message translates to:
  /// **'Your subscription is suspended, so nothing new can be recorded. Nothing has been deleted. Contact Crayora to pay and carry on.'**
  String get billingReadOnlySuspended;

  /// No description provided for @billingReadOnlyStaff.
  ///
  /// In en, this message translates to:
  /// **'The salon can\'t record anything new for now - bookings, starts or payments. The owner is sorting it out.'**
  String get billingReadOnlyStaff;

  /// No description provided for @billingReadOnlyOther.
  ///
  /// In en, this message translates to:
  /// **'This salon can\'t record changes right now. Contact Crayora.'**
  String get billingReadOnlyOther;

  /// No description provided for @billAlreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'This bill is already paid.'**
  String get billAlreadyPaid;

  /// No description provided for @billPaidFromWallet.
  ///
  /// In en, this message translates to:
  /// **'Paid from your wallet.'**
  String get billPaidFromWallet;

  /// Never say paid before the webhook does.
  ///
  /// In en, this message translates to:
  /// **'Payment sent. Your bill will show as paid once the bank confirms it.'**
  String get billUpiSent;

  /// Cash is confirmed by staff, never by the customer (decision of 29 Sep 2026).
  ///
  /// In en, this message translates to:
  /// **'The counter knows. Your bill shows as paid once they take the money.'**
  String get billCounterTold;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get navBook;

  /// No description provided for @navMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get navMe;

  /// No description provided for @homeGreetingNoName.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get homeGreetingNoName;

  /// From the salon's own reminder schedule - the same date the reminder goes out.
  ///
  /// In en, this message translates to:
  /// **'Your next {service} is due around {date}'**
  String homeNextDueService(String service, String date);

  /// No description provided for @homeNextDue.
  ///
  /// In en, this message translates to:
  /// **'Your next visit is due around {date}'**
  String homeNextDue(String date);

  /// No description provided for @homeBookNow.
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get homeBookNow;

  /// No description provided for @homeNextBooking.
  ///
  /// In en, this message translates to:
  /// **'Your next booking'**
  String get homeNextBooking;

  /// Money is never shown stale; offline, the home screen says so instead.
  ///
  /// In en, this message translates to:
  /// **'Your balance could not be loaded. Pull down to try again.'**
  String get homeWalletUnavailable;

  /// No description provided for @walletView.
  ///
  /// In en, this message translates to:
  /// **'View wallet'**
  String get walletView;

  /// No description provided for @referSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend, both earn credit'**
  String get referSubtitle;

  /// No description provided for @bookStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String bookStep(int step, int total);

  /// No description provided for @bookChooseService.
  ///
  /// In en, this message translates to:
  /// **'Choose a service'**
  String get bookChooseService;

  /// No description provided for @bookOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get bookOther;

  /// No description provided for @bookNoServices.
  ///
  /// In en, this message translates to:
  /// **'No services are open for booking right now.'**
  String get bookNoServices;

  /// No description provided for @bookAddOnsTitle.
  ///
  /// In en, this message translates to:
  /// **'Anything to add?'**
  String get bookAddOnsTitle;

  /// Add-ons are never pre-selected (RULES).
  ///
  /// In en, this message translates to:
  /// **'Optional. Nothing is added unless you tick it.'**
  String get bookAddOnsHint;

  /// No description provided for @bookStylistTime.
  ///
  /// In en, this message translates to:
  /// **'Stylist and time'**
  String get bookStylistTime;

  /// No description provided for @bookStylist.
  ///
  /// In en, this message translates to:
  /// **'Stylist'**
  String get bookStylist;

  /// No description provided for @bookAnyone.
  ///
  /// In en, this message translates to:
  /// **'Anyone'**
  String get bookAnyone;

  /// No description provided for @bookDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get bookDate;

  /// No description provided for @bookNoTimes.
  ///
  /// In en, this message translates to:
  /// **'No free times on this day.'**
  String get bookNoTimes;

  /// No description provided for @bookTimesFailed.
  ///
  /// In en, this message translates to:
  /// **'Free times could not be loaded. Check your connection.'**
  String get bookTimesFailed;

  /// No description provided for @bookTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get bookTotal;

  /// No description provided for @bookMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String bookMinutes(int minutes);

  /// No description provided for @bookContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get bookContinue;

  /// No description provided for @bookReview.
  ///
  /// In en, this message translates to:
  /// **'Review your booking'**
  String get bookReview;

  /// No description provided for @bookService.
  ///
  /// In en, this message translates to:
  /// **'Service'**
  String get bookService;

  /// No description provided for @bookAddOns.
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get bookAddOns;

  /// No description provided for @bookNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get bookNone;

  /// No description provided for @bookDateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get bookDateTime;

  /// No description provided for @bookTakesAbout.
  ///
  /// In en, this message translates to:
  /// **'Takes about'**
  String get bookTakesAbout;

  /// True to the product: nothing is paid before a visit.
  ///
  /// In en, this message translates to:
  /// **'You pay after your visit - from your wallet, by UPI or at the counter.'**
  String get bookPayAfter;

  /// No description provided for @bookChangeHint.
  ///
  /// In en, this message translates to:
  /// **'You can cancel this booking in the app until it starts.'**
  String get bookChangeHint;

  /// No description provided for @bookConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get bookConfirm;

  /// No description provided for @bookSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'That time was just taken. Please pick another.'**
  String get bookSlotTaken;

  /// No description provided for @bookFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not book. Check your connection and try again.'**
  String get bookFailed;

  /// No description provided for @bookDone.
  ///
  /// In en, this message translates to:
  /// **'Booked. See you on {date}.'**
  String bookDone(String date);

  /// No description provided for @bookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your booking'**
  String get bookingTitle;

  /// No description provided for @bookingBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get bookingBooked;

  /// No description provided for @bookingInProgress.
  ///
  /// In en, this message translates to:
  /// **'In the chair'**
  String get bookingInProgress;

  /// No description provided for @bookingCancelledStatus.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingCancelledStatus;

  /// No description provided for @bookingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get bookingCancel;

  /// No description provided for @bookingCancelAsk.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get bookingCancelAsk;

  /// No description provided for @bookingCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The time goes back to the salon. Nothing has been paid, so nothing is refunded.'**
  String get bookingCancelBody;

  /// No description provided for @bookingKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get bookingKeep;

  /// No description provided for @bookingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled.'**
  String get bookingCancelled;

  /// No description provided for @bookingCancelFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel. Check your connection and try again.'**
  String get bookingCancelFailed;

  /// No description provided for @bookingNotFound.
  ///
  /// In en, this message translates to:
  /// **'This booking could not be found.'**
  String get bookingNotFound;

  /// No description provided for @withStylist.
  ///
  /// In en, this message translates to:
  /// **'with {name}'**
  String withStylist(String name);

  /// No description provided for @historyPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get historyPaid;

  /// No description provided for @historyUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet'**
  String get historyUnpaid;

  /// No description provided for @meTitle.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get meTitle;

  /// No description provided for @meName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get meName;

  /// No description provided for @mePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get mePhone;

  /// No description provided for @meLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get meLanguage;

  /// No description provided for @meYourDataSub.
  ///
  /// In en, this message translates to:
  /// **'Copy, erase, and who to ask'**
  String get meYourDataSub;

  /// The app's name on the open-source licences page.
  ///
  /// In en, this message translates to:
  /// **'App by Crayora'**
  String get meAppBy;

  /// The maker credit at the foot of the join screen, Me and More. Opens www.crayoratech.com. Crayora is a name: never translated.
  ///
  /// In en, this message translates to:
  /// **'Developed by Crayora'**
  String get developedByCrayora;

  /// Words shown BEFORE the Crayora logo in the maker credit. Empty where the language puts them after (Hindi).
  ///
  /// In en, this message translates to:
  /// **'Developed by'**
  String get developedByBefore;

  /// Words shown AFTER the Crayora logo in the maker credit (Hindi: द्वारा विकसित). Empty in English.
  ///
  /// In en, this message translates to:
  /// **''**
  String get developedByAfter;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageHindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get languageHindi;

  /// No description provided for @languageHinglish.
  ///
  /// In en, this message translates to:
  /// **'Hinglish'**
  String get languageHinglish;

  /// A booking marked no-show. Not "cancelled": nobody cancelled it.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get bookingMissed;

  /// No description provided for @homeFirstVisit.
  ///
  /// In en, this message translates to:
  /// **'Book your first visit'**
  String get homeFirstVisit;

  /// No description provided for @joinIntro.
  ///
  /// In en, this message translates to:
  /// **'Your salon\'s app opens once you join. The code is on the card at the counter.'**
  String get joinIntro;

  /// No description provided for @homeBookAgain.
  ///
  /// In en, this message translates to:
  /// **'Book your next visit'**
  String get homeBookAgain;

  /// No description provided for @docsTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipts and invoices'**
  String get docsTitle;

  /// No description provided for @docsSub.
  ///
  /// In en, this message translates to:
  /// **'For every top-up and every paid visit'**
  String get docsSub;

  /// No description provided for @docsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing yet. A receipt appears when you add money, and a bill when you pay for a visit.'**
  String get docsEmpty;

  /// No description provided for @docsFailed.
  ///
  /// In en, this message translates to:
  /// **'Your receipts and invoices could not be loaded.'**
  String get docsFailed;

  /// No description provided for @docReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get docReceipt;

  /// RULES 11.12: a top-up receipt is never labelled a tax invoice.
  ///
  /// In en, this message translates to:
  /// **'This is a receipt for credit added to your wallet. It is not a tax invoice.'**
  String get docReceiptNote;

  /// No description provided for @docTaxInvoice.
  ///
  /// In en, this message translates to:
  /// **'Tax invoice'**
  String get docTaxInvoice;

  /// No description provided for @docBillOfSupply.
  ///
  /// In en, this message translates to:
  /// **'Bill of supply'**
  String get docBillOfSupply;

  /// No description provided for @docNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get docNumber;

  /// No description provided for @docDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get docDate;

  /// No description provided for @docAmountPaid.
  ///
  /// In en, this message translates to:
  /// **'Amount paid'**
  String get docAmountPaid;

  /// No description provided for @docBonusAdded.
  ///
  /// In en, this message translates to:
  /// **'Bonus credit added'**
  String get docBonusAdded;

  /// No description provided for @docAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get docAdjustment;

  /// No description provided for @docTaxable.
  ///
  /// In en, this message translates to:
  /// **'Taxable value'**
  String get docTaxable;

  /// No description provided for @docCgst.
  ///
  /// In en, this message translates to:
  /// **'CGST {rate}'**
  String docCgst(String rate);

  /// No description provided for @docSgst.
  ///
  /// In en, this message translates to:
  /// **'SGST {rate}'**
  String docSgst(String rate);

  /// No description provided for @docTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get docTotal;

  /// No description provided for @docGstin.
  ///
  /// In en, this message translates to:
  /// **'GSTIN {gstin}'**
  String docGstin(String gstin);

  /// No description provided for @docPaidWith.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get docPaidWith;

  /// No description provided for @docPaidWallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get docPaidWallet;

  /// No description provided for @docPaidBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus credit'**
  String get docPaidBonus;

  /// No description provided for @docPaidOther.
  ///
  /// In en, this message translates to:
  /// **'UPI or at the counter'**
  String get docPaidOther;

  /// No description provided for @docNoGst.
  ///
  /// In en, this message translates to:
  /// **'No GST charged.'**
  String get docNoGst;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @moreServicesSub.
  ///
  /// In en, this message translates to:
  /// **'Prices, times, and what is on the menu'**
  String get moreServicesSub;

  /// No description provided for @moreAddOnsSub.
  ///
  /// In en, this message translates to:
  /// **'Extras customers can choose - never pre-ticked'**
  String get moreAddOnsSub;

  /// No description provided for @moreTeamSub.
  ///
  /// In en, this message translates to:
  /// **'Who works here'**
  String get moreTeamSub;

  /// No description provided for @rulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get rulesTitle;

  /// No description provided for @moreRulesSub.
  ///
  /// In en, this message translates to:
  /// **'Wallet bonus, Refer & Earn, reminders'**
  String get moreRulesSub;

  /// No description provided for @hoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hoursTitle;

  /// No description provided for @moreHoursSub.
  ///
  /// In en, this message translates to:
  /// **'When the salon is open'**
  String get moreHoursSub;

  /// No description provided for @billingTitle.
  ///
  /// In en, this message translates to:
  /// **'Billing'**
  String get billingTitle;

  /// No description provided for @moreBillingSub.
  ///
  /// In en, this message translates to:
  /// **'Your plan with Crayora'**
  String get moreBillingSub;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Salon profile'**
  String get profileTitle;

  /// No description provided for @moreProfileSub.
  ///
  /// In en, this message translates to:
  /// **'Name, contact, GST and privacy contact'**
  String get moreProfileSub;

  /// No description provided for @rulesFooter.
  ///
  /// In en, this message translates to:
  /// **'You set how long bonus credit lasts. Crayora sets the other rules with you - ask your Crayora contact to change them.'**
  String get rulesFooter;

  /// No description provided for @rulesBonus.
  ///
  /// In en, this message translates to:
  /// **'Bonus'**
  String get rulesBonus;

  /// No description provided for @rulesBonusValue.
  ///
  /// In en, this message translates to:
  /// **'{bonus} for every {every}'**
  String rulesBonusValue(String bonus, String every);

  /// No description provided for @rulesNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get rulesNone;

  /// No description provided for @rulesSmallestTopup.
  ///
  /// In en, this message translates to:
  /// **'Smallest top-up'**
  String get rulesSmallestTopup;

  /// No description provided for @rulesBonusLasts.
  ///
  /// In en, this message translates to:
  /// **'Bonus lasts'**
  String get rulesBonusLasts;

  /// No description provided for @rulesDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String rulesDays(int days);

  /// No description provided for @rulesPaidCredit.
  ///
  /// In en, this message translates to:
  /// **'Paid credit'**
  String get rulesPaidCredit;

  /// No description provided for @rulesNeverExpires.
  ///
  /// In en, this message translates to:
  /// **'Never expires'**
  String get rulesNeverExpires;

  /// No description provided for @rulesReferrer.
  ///
  /// In en, this message translates to:
  /// **'To the customer who invites'**
  String get rulesReferrer;

  /// No description provided for @rulesFriend.
  ///
  /// In en, this message translates to:
  /// **'To the friend who joins'**
  String get rulesFriend;

  /// No description provided for @rulesReferralWhen.
  ///
  /// In en, this message translates to:
  /// **'Released only after the friend\'s first visit is completed and paid.'**
  String get rulesReferralWhen;

  /// No description provided for @rulesReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get rulesReminders;

  /// No description provided for @rulesRemindAfter.
  ///
  /// In en, this message translates to:
  /// **'Remind customers after'**
  String get rulesRemindAfter;

  /// No description provided for @rulesCancellation.
  ///
  /// In en, this message translates to:
  /// **'Cancellation policy'**
  String get rulesCancellation;

  /// No description provided for @hoursFooter.
  ///
  /// In en, this message translates to:
  /// **'Customers can book only inside a stylist\'s working hours, and never on a holiday.'**
  String get hoursFooter;

  /// No description provided for @hoursNotSet.
  ///
  /// In en, this message translates to:
  /// **'Your hours are not recorded yet.'**
  String get hoursNotSet;

  /// No description provided for @hoursClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get hoursClosed;

  /// No description provided for @billingActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get billingActive;

  /// No description provided for @billingGrace.
  ///
  /// In en, this message translates to:
  /// **'Payment overdue - read-only'**
  String get billingGrace;

  /// No description provided for @billingSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get billingSuspended;

  /// No description provided for @billingClosing.
  ///
  /// In en, this message translates to:
  /// **'Closing'**
  String get billingClosing;

  /// No description provided for @billingUnbilled.
  ///
  /// In en, this message translates to:
  /// **'Not billed yet'**
  String get billingUnbilled;

  /// No description provided for @billingFooter.
  ///
  /// In en, this message translates to:
  /// **'Crayora bills you for the app. Your customers\' payments go to your own account, never to Crayora.'**
  String get billingFooter;

  /// No description provided for @billingPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get billingPlan;

  /// No description provided for @billingStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get billingStatus;

  /// No description provided for @billingMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get billingMonthly;

  /// No description provided for @billingYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get billingYearly;

  /// No description provided for @billingPaidUntil.
  ///
  /// In en, this message translates to:
  /// **'Paid until'**
  String get billingPaidUntil;

  /// No description provided for @profileFooter.
  ///
  /// In en, this message translates to:
  /// **'Your logo, colours and fonts are set with Crayora. Ask your Crayora contact to change them.'**
  String get profileFooter;

  /// No description provided for @profileLegalName.
  ///
  /// In en, this message translates to:
  /// **'Legal name'**
  String get profileLegalName;

  /// No description provided for @profileAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get profileAddress;

  /// No description provided for @profileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profileNoGst.
  ///
  /// In en, this message translates to:
  /// **'Not registered'**
  String get profileNoGst;

  /// No description provided for @profilePrivacyContact.
  ///
  /// In en, this message translates to:
  /// **'Privacy contact'**
  String get profilePrivacyContact;

  /// No description provided for @rulesNever.
  ///
  /// In en, this message translates to:
  /// **'Never expires'**
  String get rulesNever;

  /// No description provided for @rulesExpiryAsk.
  ///
  /// In en, this message translates to:
  /// **'How long should bonus credit last?'**
  String get rulesExpiryAsk;

  /// RULES 5.3.4: captured at issue, so a change never touches credit already given.
  ///
  /// In en, this message translates to:
  /// **'This applies to bonus given from now on. Bonus already given keeps the date it came with. Paid credit never expires.'**
  String get rulesExpiryNote;

  /// No description provided for @rulesExpirySaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. New bonus: {lasts}.'**
  String rulesExpirySaved(String lasts);

  /// No description provided for @rulesSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check your connection and try again.'**
  String get rulesSaveFailed;

  /// No description provided for @hoursBookable.
  ///
  /// In en, this message translates to:
  /// **'When customers can book'**
  String get hoursBookable;

  /// The state every salon was in before 0098: with no stylist hours, available_slots offers nothing.
  ///
  /// In en, this message translates to:
  /// **'No stylist has working hours yet, so customers cannot book. Set each stylist\'s week under Team.'**
  String get hoursNoneSet;

  /// No description provided for @hoursSetUnderTeam.
  ///
  /// In en, this message translates to:
  /// **'Set hours in Team'**
  String get hoursSetUnderTeam;

  /// No description provided for @hoursHolidays.
  ///
  /// In en, this message translates to:
  /// **'Holidays and time off'**
  String get hoursHolidays;

  /// No description provided for @hoursNoHolidays.
  ///
  /// In en, this message translates to:
  /// **'No holidays or time off coming up.'**
  String get hoursNoHolidays;

  /// No description provided for @hoursAddHoliday.
  ///
  /// In en, this message translates to:
  /// **'Add a holiday'**
  String get hoursAddHoliday;

  /// No description provided for @hoursSalonClosed.
  ///
  /// In en, this message translates to:
  /// **'Salon closed'**
  String get hoursSalonClosed;

  /// No description provided for @hoursRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get hoursRemove;

  /// No description provided for @hoursHolidayReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get hoursHolidayReason;

  /// No description provided for @hoursHolidayAdd.
  ///
  /// In en, this message translates to:
  /// **'Close the salon'**
  String get hoursHolidayAdd;

  /// No description provided for @hoursHolidayAdded.
  ///
  /// In en, this message translates to:
  /// **'Holiday added. No bookings will be offered then.'**
  String get hoursHolidayAdded;

  /// No description provided for @hoursSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check your connection and try again.'**
  String get hoursSaveFailed;

  /// No description provided for @staffHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Working hours'**
  String get staffHoursTitle;

  /// No description provided for @staffHoursNone.
  ///
  /// In en, this message translates to:
  /// **'No hours set - cannot be booked'**
  String get staffHoursNone;

  /// No description provided for @staffHoursFor.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s week'**
  String staffHoursFor(String name);

  /// No description provided for @staffHoursNote.
  ///
  /// In en, this message translates to:
  /// **'Customers can book this stylist only in these hours.'**
  String get staffHoursNote;

  /// No description provided for @staffHoursDayOff.
  ///
  /// In en, this message translates to:
  /// **'Day off'**
  String get staffHoursDayOff;

  /// No description provided for @staffHoursSave.
  ///
  /// In en, this message translates to:
  /// **'Save hours'**
  String get staffHoursSave;

  /// No description provided for @staffHoursSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Customers can book {name} in these hours.'**
  String staffHoursSaved(String name);

  /// No description provided for @staffHoursInvalid.
  ///
  /// In en, this message translates to:
  /// **'On {day} the end must come after the start.'**
  String staffHoursInvalid(String day);

  /// No description provided for @loginsTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can sign in'**
  String get loginsTitle;

  /// No description provided for @loginsIntro.
  ///
  /// In en, this message translates to:
  /// **'Managers and stylists sign in like you do: the salon code, then their own number and its one-time code.'**
  String get loginsIntro;

  /// No description provided for @loginsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a login'**
  String get loginsAdd;

  /// No description provided for @loginsName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get loginsName;

  /// No description provided for @loginsPhone.
  ///
  /// In en, this message translates to:
  /// **'Their mobile number'**
  String get loginsPhone;

  /// No description provided for @loginsRoleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get loginsRoleOwner;

  /// No description provided for @loginsRoleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get loginsRoleManager;

  /// No description provided for @loginsRoleStylist.
  ///
  /// In en, this message translates to:
  /// **'Stylist'**
  String get loginsRoleStylist;

  /// No description provided for @loginsManagerHint.
  ///
  /// In en, this message translates to:
  /// **'Runs the day, the menu and the team'**
  String get loginsManagerHint;

  /// No description provided for @loginsStylistHint.
  ///
  /// In en, this message translates to:
  /// **'Sees the day and starts and finishes services'**
  String get loginsStylistHint;

  /// No description provided for @loginsSave.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get loginsSave;

  /// No description provided for @loginsAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} can now sign in'**
  String loginsAdded(String name);

  /// No description provided for @loginsCanSignIn.
  ///
  /// In en, this message translates to:
  /// **'Can sign in'**
  String get loginsCanSignIn;

  /// No description provided for @loginsNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not signed in yet'**
  String get loginsNotYet;

  /// No description provided for @loginsSwitchedOff.
  ///
  /// In en, this message translates to:
  /// **'Switched off'**
  String get loginsSwitchedOff;

  /// No description provided for @loginsSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Switch off'**
  String get loginsSwitchOff;

  /// No description provided for @loginsSwitchOn.
  ///
  /// In en, this message translates to:
  /// **'Switch on'**
  String get loginsSwitchOn;

  /// No description provided for @loginsNumberInUse.
  ///
  /// In en, this message translates to:
  /// **'That number already signs in to a salon. They need that login switched off first.'**
  String get loginsNumberInUse;

  /// No description provided for @loginsPlanLimit.
  ///
  /// In en, this message translates to:
  /// **'Your plan has room for no more staff logins. Switch one off, or ask Crayora to move you to a bigger plan.'**
  String get loginsPlanLimit;

  /// No description provided for @loginsBadPhone.
  ///
  /// In en, this message translates to:
  /// **'That is not a valid mobile number.'**
  String get loginsBadPhone;

  /// No description provided for @loginsNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter their name.'**
  String get loginsNameRequired;

  /// No description provided for @loginsOwnLogin.
  ///
  /// In en, this message translates to:
  /// **'Your own login cannot be switched off.'**
  String get loginsOwnLogin;

  /// No description provided for @loginsFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Check your connection and try again.'**
  String get loginsFailed;

  /// No description provided for @loginsSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send them a code'**
  String get loginsSendCode;

  /// No description provided for @loginsCodeIntro.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to ••••{last4}. Ask {name} to read it out, and type it here.'**
  String loginsCodeIntro(String last4, String name);

  /// No description provided for @loginsCode.
  ///
  /// In en, this message translates to:
  /// **'Their code'**
  String get loginsCode;

  /// No description provided for @loginsWrongCode.
  ///
  /// In en, this message translates to:
  /// **'That code didn\'t match. Ask them to read it again.'**
  String get loginsWrongCode;

  /// No description provided for @loginsTooManyCodes.
  ///
  /// In en, this message translates to:
  /// **'Too many codes for this number. Wait a few minutes and try again.'**
  String get loginsTooManyCodes;

  /// No description provided for @loginsSendFailed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be sent. Try again in a minute.'**
  String get loginsSendFailed;

  /// No description provided for @loginsWhyCode.
  ///
  /// In en, this message translates to:
  /// **'A login is added only for a number its owner has with them - so nobody can be signed up with someone else\'s number.'**
  String get loginsWhyCode;

  /// No description provided for @homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String homeGreetingMorning(String name);

  /// No description provided for @homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon, {name}'**
  String homeGreetingAfternoon(String name);

  /// No description provided for @homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening, {name}'**
  String homeGreetingEvening(String name);

  /// No description provided for @homeWithStylist.
  ///
  /// In en, this message translates to:
  /// **'with {name}'**
  String homeWithStylist(String name);

  /// No description provided for @dayHeaderSummary.
  ///
  /// In en, this message translates to:
  /// **'{booked} booked · {done} done'**
  String dayHeaderSummary(int booked, int done);

  /// No description provided for @dayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'A quiet day so far'**
  String get dayEmptyTitle;

  /// No description provided for @dayEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Bookings and walk-ins appear here as they come in.'**
  String get dayEmptyBody;

  /// No description provided for @yourDataLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We could not load your choices. Check your connection and try again.'**
  String get yourDataLoadFailed;

  /// No description provided for @addMoneyOtherAmount.
  ///
  /// In en, this message translates to:
  /// **'Or type an amount'**
  String get addMoneyOtherAmount;

  /// No description provided for @walkInChooseCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get walkInChooseCustomer;

  /// No description provided for @walkInChooseService.
  ///
  /// In en, this message translates to:
  /// **'Choose a service'**
  String get walkInChooseService;

  /// No description provided for @walkInPickServiceFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a service to see the free times.'**
  String get walkInPickServiceFirst;

  /// No description provided for @walkInNoCustomers.
  ///
  /// In en, this message translates to:
  /// **'No customers yet. A walk-in joins first by scanning your QR code.'**
  String get walkInNoCustomers;

  /// No description provided for @catalogueEmptyCanAdd.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet. Tap Add to put the first one on the menu.'**
  String get catalogueEmptyCanAdd;

  /// No description provided for @joinAgeQuestion.
  ///
  /// In en, this message translates to:
  /// **'How old are you?'**
  String get joinAgeQuestion;

  /// No description provided for @joinAgeAdult.
  ///
  /// In en, this message translates to:
  /// **'18 or older'**
  String get joinAgeAdult;

  /// No description provided for @joinAgeMinor.
  ///
  /// In en, this message translates to:
  /// **'Under 18'**
  String get joinAgeMinor;

  /// No description provided for @joinGuardianIntro.
  ///
  /// In en, this message translates to:
  /// **'Someone under 18 needs a parent or guardian to agree. Please hand the phone to them.'**
  String get joinGuardianIntro;

  /// No description provided for @joinGuardianName.
  ///
  /// In en, this message translates to:
  /// **'Parent or guardian\'s full name'**
  String get joinGuardianName;

  /// No description provided for @joinGuardianConfirm.
  ///
  /// In en, this message translates to:
  /// **'I am this person\'s parent or guardian, and I agree to {salon} keeping their details as described above.'**
  String joinGuardianConfirm(String salon);

  /// No description provided for @joinMinorNoOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers and visit reminders are never sent to anyone under 18.'**
  String get joinMinorNoOffers;

  /// No description provided for @joinAgeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please say whether you are 18 or older.'**
  String get joinAgeRequired;

  /// No description provided for @joinGuardianRequired.
  ///
  /// In en, this message translates to:
  /// **'A parent or guardian must give their name and tick the box.'**
  String get joinGuardianRequired;

  /// No description provided for @joinTermsLine.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to the terms of service.'**
  String get joinTermsLine;

  /// No description provided for @linkTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get linkTerms;

  /// No description provided for @linkPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get linkPrivacy;

  /// No description provided for @linkRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds and cancellations'**
  String get linkRefunds;

  /// No description provided for @linkAbout.
  ///
  /// In en, this message translates to:
  /// **'About Crayora'**
  String get linkAbout;

  /// No description provided for @meLegalHeading.
  ///
  /// In en, this message translates to:
  /// **'The fine print'**
  String get meLegalHeading;

  /// No description provided for @consoleOnlyMessage.
  ///
  /// In en, this message translates to:
  /// **'This account is a Crayora operator account. Salons are managed in the console.'**
  String get consoleOnlyMessage;

  /// No description provided for @consentMinorLocked.
  ///
  /// In en, this message translates to:
  /// **'Not available under 18'**
  String get consentMinorLocked;

  /// No description provided for @linkLicences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get linkLicences;

  /// No description provided for @nomineeHeading.
  ///
  /// In en, this message translates to:
  /// **'Someone to act for you'**
  String get nomineeHeading;

  /// No description provided for @nomineeExplain.
  ///
  /// In en, this message translates to:
  /// **'If you die or cannot act for yourself, the person you name here can use your rights over your data - see it, correct it or have it deleted.'**
  String get nomineeExplain;

  /// No description provided for @nomineeNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody named yet.'**
  String get nomineeNone;

  /// No description provided for @nomineeAdd.
  ///
  /// In en, this message translates to:
  /// **'Name someone'**
  String get nomineeAdd;

  /// No description provided for @nomineeChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get nomineeChange;

  /// No description provided for @nomineeRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get nomineeRemove;

  /// No description provided for @nomineeName.
  ///
  /// In en, this message translates to:
  /// **'Their full name'**
  String get nomineeName;

  /// No description provided for @nomineePhone.
  ///
  /// In en, this message translates to:
  /// **'Their mobile number'**
  String get nomineePhone;

  /// No description provided for @nomineeRelation.
  ///
  /// In en, this message translates to:
  /// **'How they are related to you (optional)'**
  String get nomineeRelation;

  /// No description provided for @nomineeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get nomineeSave;

  /// No description provided for @nomineeNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter their name.'**
  String get nomineeNameRequired;

  /// No description provided for @nomineeInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a 10-digit mobile number.'**
  String get nomineeInvalidPhone;

  /// No description provided for @rulesBirthdayHeading.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get rulesBirthdayHeading;

  /// No description provided for @rulesBirthdayOffer.
  ///
  /// In en, this message translates to:
  /// **'Birthday offer'**
  String get rulesBirthdayOffer;

  /// No description provided for @rulesBirthdayOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get rulesBirthdayOff;

  /// No description provided for @rulesBirthdayAsk.
  ///
  /// In en, this message translates to:
  /// **'What do customers get on their birthday?'**
  String get rulesBirthdayAsk;

  /// No description provided for @rulesBirthdayNote.
  ///
  /// In en, this message translates to:
  /// **'In your words, like \"a free head massage\". Customers who added their birthday and said yes to offers get it on the day, and see it all month. You honour it at the counter - nothing is added to their wallet.'**
  String get rulesBirthdayNote;

  /// No description provided for @rulesBirthdayHint.
  ///
  /// In en, this message translates to:
  /// **'a free head massage'**
  String get rulesBirthdayHint;

  /// No description provided for @rulesBirthdaySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get rulesBirthdaySave;

  /// No description provided for @rulesBirthdayTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get rulesBirthdayTurnOff;

  /// No description provided for @rulesBirthdaySaved.
  ///
  /// In en, this message translates to:
  /// **'Birthday offer saved.'**
  String get rulesBirthdaySaved;

  /// No description provided for @meBirthday.
  ///
  /// In en, this message translates to:
  /// **'Your birthday'**
  String get meBirthday;

  /// No description provided for @meBirthdayAdd.
  ///
  /// In en, this message translates to:
  /// **'Add it for a birthday treat from {salon}'**
  String meBirthdayAdd(String salon);

  /// No description provided for @meBirthdayExplain.
  ///
  /// In en, this message translates to:
  /// **'Only the day and month - never the year. {salon} uses it for a birthday wish and offer, if you said yes to offers. Remove it any time.'**
  String meBirthdayExplain(String salon);

  /// No description provided for @meBirthdayMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get meBirthdayMonth;

  /// No description provided for @meBirthdayDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get meBirthdayDay;

  /// No description provided for @meBirthdaySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get meBirthdaySave;

  /// No description provided for @meBirthdayRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get meBirthdayRemove;

  /// No description provided for @homeBirthdayTitle.
  ///
  /// In en, this message translates to:
  /// **'Happy birthday month!'**
  String get homeBirthdayTitle;

  /// No description provided for @homeBirthdayBody.
  ///
  /// In en, this message translates to:
  /// **'{offer} - show this at the counter.'**
  String homeBirthdayBody(String offer);

  /// No description provided for @joinStepSalon.
  ///
  /// In en, this message translates to:
  /// **'Salon'**
  String get joinStepSalon;

  /// No description provided for @joinStepNumber.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get joinStepNumber;

  /// No description provided for @joinStepCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get joinStepCode;

  /// No description provided for @joinScanSub.
  ///
  /// In en, this message translates to:
  /// **'Fastest. It\'s on the poster or card at the counter.'**
  String get joinScanSub;

  /// No description provided for @joinCodeGuide.
  ///
  /// In en, this message translates to:
  /// **'Starts with CRAY-. Ask at the counter if you can\'t find it.'**
  String get joinCodeGuide;

  /// No description provided for @joinPerkBook.
  ///
  /// In en, this message translates to:
  /// **'Book your visit in a few taps'**
  String get joinPerkBook;

  /// No description provided for @joinPerkWallet.
  ///
  /// In en, this message translates to:
  /// **'Your wallet, bills and receipts in one place'**
  String get joinPerkWallet;

  /// No description provided for @joinPerkRemind.
  ///
  /// In en, this message translates to:
  /// **'A reminder when you\'re due for a visit'**
  String get joinPerkRemind;

  /// No description provided for @phoneSub.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a 6-digit code to this number by SMS.'**
  String get phoneSub;

  /// No description provided for @phoneGuide.
  ///
  /// In en, this message translates to:
  /// **'10 digits, without 0 or +91 in front.'**
  String get phoneGuide;

  /// No description provided for @otpVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get otpVerify;

  /// No description provided for @otpChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get otpChangeNumber;

  /// No description provided for @otpWaitingForSms.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the SMS. Your phone will ask before the app reads it.'**
  String get otpWaitingForSms;

  /// No description provided for @otpFilledFromSms.
  ///
  /// In en, this message translates to:
  /// **'Code filled in from your SMS.'**
  String get otpFilledFromSms;

  /// No description provided for @joinedContinue.
  ///
  /// In en, this message translates to:
  /// **'Let\'s go'**
  String get joinedContinue;

  /// No description provided for @meTileBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get meTileBills;

  /// No description provided for @meSectionDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get meSectionDetails;

  /// No description provided for @meSectionActivity.
  ///
  /// In en, this message translates to:
  /// **'Your activity'**
  String get meSectionActivity;

  /// No description provided for @meSectionPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get meSectionPrivacy;

  /// No description provided for @meEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get meEditProfile;

  /// No description provided for @meEditProfileSub.
  ///
  /// In en, this message translates to:
  /// **'Your name, number and language'**
  String get meEditProfileSub;

  /// No description provided for @meNoName.
  ///
  /// In en, this message translates to:
  /// **'Add your name'**
  String get meNoName;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out of this phone?'**
  String get signOutTitle;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your visits, wallet and bills stay safe with the salon. To come back, enter the salon code and your number again.'**
  String get signOutBody;

  /// No description provided for @signOutUnsent.
  ///
  /// In en, this message translates to:
  /// **'Some changes on this phone haven\'t been sent yet. Connect to the internet, let them send, then sign out.'**
  String get signOutUnsent;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @profileLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your profile. Check your connection and try again.'**
  String get profileLoadFailed;

  /// No description provided for @profileNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get profileNameLabel;

  /// No description provided for @profileNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Asha Rao'**
  String get profileNameHint;

  /// No description provided for @profileNameHelp.
  ///
  /// In en, this message translates to:
  /// **'How {salon} greets you and writes your bills.'**
  String profileNameHelp(String salon);

  /// No description provided for @profileEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get profileEmailLabel;

  /// No description provided for @profileEmailHelp.
  ///
  /// In en, this message translates to:
  /// **'{salon} emails your receipts and bills here. Leave it empty if you do not want them.'**
  String profileEmailHelp(String salon);

  /// No description provided for @profileEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'That does not look like an email address.'**
  String get profileEmailInvalid;

  /// No description provided for @profileNameLength.
  ///
  /// In en, this message translates to:
  /// **'A name needs 2 to 60 characters.'**
  String get profileNameLength;

  /// No description provided for @profileNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like a name. Use letters.'**
  String get profileNameInvalid;

  /// No description provided for @profileErased.
  ///
  /// In en, this message translates to:
  /// **'Your details were erased at your request, so there is nothing to edit.'**
  String get profileErased;

  /// No description provided for @profileLanguageHelp.
  ///
  /// In en, this message translates to:
  /// **'The app, and the salon\'s messages to you, will use it.'**
  String get profileLanguageHelp;

  /// No description provided for @profileBirthdayAdd.
  ///
  /// In en, this message translates to:
  /// **'Add your birthday'**
  String get profileBirthdayAdd;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get profileSave;

  /// No description provided for @profileChangeNumber.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get profileChangeNumber;

  /// No description provided for @profileChangeNumberTitle.
  ///
  /// In en, this message translates to:
  /// **'Change your number'**
  String get profileChangeNumberTitle;

  /// No description provided for @profileChangeNumberBody.
  ///
  /// In en, this message translates to:
  /// **'Your number is how {salon} knows it\'s you, so it can\'t be changed in the app. Ask for the change here: the salon will confirm it\'s you, then your account, wallet and visits move to the new number.'**
  String profileChangeNumberBody(String salon);

  /// No description provided for @profileOtherCorrection.
  ///
  /// In en, this message translates to:
  /// **'Something else wrong? Ask for a correction'**
  String get profileOtherCorrection;

  /// No description provided for @profileCorrectionBody.
  ///
  /// In en, this message translates to:
  /// **'Tell {salon} what is wrong in what they hold about you. They must answer within 30 days.'**
  String profileCorrectionBody(String salon);

  /// No description provided for @profileCorrectionDetail.
  ///
  /// In en, this message translates to:
  /// **'What should change? (optional)'**
  String get profileCorrectionDetail;

  /// No description provided for @profileCorrectionDetailHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. my birthday is wrong on my bill'**
  String get profileCorrectionDetailHint;

  /// No description provided for @profileNumberDetailHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. a good time to call me'**
  String get profileNumberDetailHint;

  /// No description provided for @profileNumberRequestPrefix.
  ///
  /// In en, this message translates to:
  /// **'Change of phone number'**
  String get profileNumberRequestPrefix;

  /// No description provided for @profileCorrectionSend.
  ///
  /// In en, this message translates to:
  /// **'Ask for the change'**
  String get profileCorrectionSend;

  /// No description provided for @homeQuickTitle.
  ///
  /// In en, this message translates to:
  /// **'What would you like to do?'**
  String get homeQuickTitle;

  /// No description provided for @homeTileBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get homeTileBirthday;

  /// No description provided for @homeServicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get homeServicesTitle;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search haircut, facial, spa…'**
  String get searchHint;

  /// No description provided for @searchNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing called \"{query}\" here. Try another word, or see everything.'**
  String searchNothing(String query);

  /// No description provided for @searchAll.
  ///
  /// In en, this message translates to:
  /// **'All {count} services'**
  String searchAll(int count);

  /// No description provided for @searchFound.
  ///
  /// In en, this message translates to:
  /// **'{count} found'**
  String searchFound(int count);

  /// No description provided for @moreTileWalkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get moreTileWalkIn;

  /// No description provided for @moreTileAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get moreTileAttention;

  /// No description provided for @moreSectionMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu and team'**
  String get moreSectionMenu;

  /// No description provided for @moreSectionSalon.
  ///
  /// In en, this message translates to:
  /// **'Your salon'**
  String get moreSectionSalon;

  /// No description provided for @moreLoginsTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can sign in'**
  String get moreLoginsTitle;

  /// No description provided for @moreLoginsSub.
  ///
  /// In en, this message translates to:
  /// **'Phone numbers your team signs in with'**
  String get moreLoginsSub;

  /// No description provided for @navBookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get navBookings;

  /// No description provided for @bookingsTitle.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get bookingsTitle;

  /// No description provided for @bookingsSub.
  ///
  /// In en, this message translates to:
  /// **'Coming up, done and cancelled - all in one place'**
  String get bookingsSub;

  /// No description provided for @bookingsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get bookingsAll;

  /// No description provided for @bookingsUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get bookingsUpcoming;

  /// No description provided for @bookingsDone.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookingsDone;

  /// No description provided for @bookingsCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingsCancelled;

  /// No description provided for @bookingsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get bookingsToday;

  /// No description provided for @bookingsTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get bookingsTomorrow;

  /// No description provided for @bookingsInDays.
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String bookingsInDays(int days);

  /// No description provided for @bookingsPayNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get bookingsPayNow;

  /// No description provided for @bookingsBookAgain.
  ///
  /// In en, this message translates to:
  /// **'Book again'**
  String get bookingsBookAgain;

  /// No description provided for @bookingsNone.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet. Your first one will show here, with everything after it.'**
  String get bookingsNone;

  /// No description provided for @bookingsNoneDone.
  ///
  /// In en, this message translates to:
  /// **'No completed visits yet.'**
  String get bookingsNoneDone;

  /// No description provided for @bookingsNoneCancelled.
  ///
  /// In en, this message translates to:
  /// **'Nothing cancelled or missed.'**
  String get bookingsNoneCancelled;

  /// No description provided for @bookingStepBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get bookingStepBooked;

  /// No description provided for @bookingStepDay.
  ///
  /// In en, this message translates to:
  /// **'Your visit day'**
  String get bookingStepDay;

  /// No description provided for @bookingStepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get bookingStepDone;

  /// No description provided for @bookingBookedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re booked!'**
  String get bookingBookedTitle;

  /// No description provided for @bookingBookedBody.
  ///
  /// In en, this message translates to:
  /// **'See you on {date} at {time}.'**
  String bookingBookedBody(String date, String time);

  /// No description provided for @searchFor.
  ///
  /// In en, this message translates to:
  /// **'Search \"{name}\"'**
  String searchFor(String name);

  /// No description provided for @homeTileSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get homeTileSearch;

  /// No description provided for @homeCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get homeCategoriesTitle;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'A new version of the app is ready.'**
  String get updateAvailable;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateNow;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Please update the app'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In en, this message translates to:
  /// **'This version no longer works with the salon. Updating takes a minute, and your bookings, wallet and bills are all kept.'**
  String get updateRequiredBody;

  /// No description provided for @walletTopupPaused.
  ///
  /// In en, this message translates to:
  /// **'Adding money in the app is paused for now. You can still pay at the counter.'**
  String get walletTopupPaused;

  /// No description provided for @kindHair.
  ///
  /// In en, this message translates to:
  /// **'Hair'**
  String get kindHair;

  /// No description provided for @kindBeard.
  ///
  /// In en, this message translates to:
  /// **'Beard'**
  String get kindBeard;

  /// No description provided for @kindNails.
  ///
  /// In en, this message translates to:
  /// **'Nails'**
  String get kindNails;

  /// No description provided for @kindFacial.
  ///
  /// In en, this message translates to:
  /// **'Facial'**
  String get kindFacial;

  /// No description provided for @kindSpa.
  ///
  /// In en, this message translates to:
  /// **'Spa'**
  String get kindSpa;

  /// No description provided for @kindMakeup.
  ///
  /// In en, this message translates to:
  /// **'Makeup'**
  String get kindMakeup;

  /// No description provided for @kindColour.
  ///
  /// In en, this message translates to:
  /// **'Colour'**
  String get kindColour;

  /// No description provided for @kindWax.
  ///
  /// In en, this message translates to:
  /// **'Waxing'**
  String get kindWax;

  /// No description provided for @kindOther.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get kindOther;

  /// No description provided for @staffDoorLink.
  ///
  /// In en, this message translates to:
  /// **'Salon owner or staff? Sign in here'**
  String get staffDoorLink;

  /// No description provided for @staffDoorBack.
  ///
  /// In en, this message translates to:
  /// **'Not staff? Sign in as a customer'**
  String get staffDoorBack;

  /// No description provided for @staffDoorTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff sign-in'**
  String get staffDoorTitle;

  /// No description provided for @staffDoorIntro.
  ///
  /// In en, this message translates to:
  /// **'For the salon\'s owner, managers and stylists. Enter your salon\'s code, then the number the owner added for you.'**
  String get staffDoorIntro;

  /// No description provided for @staffPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Your work number'**
  String get staffPhoneTitle;

  /// No description provided for @staffPhoneSub.
  ///
  /// In en, this message translates to:
  /// **'The number {salon} added for your login. We\'ll text you a 6-digit code.'**
  String staffPhoneSub(String salon);

  /// No description provided for @staffConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {salon}'**
  String staffConfirmTitle(String salon);

  /// No description provided for @staffConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'You\'ll sign in with your staff login. If you\'re also a customer here, that is a separate account - use the customer sign-in for it.'**
  String get staffConfirmBody;

  /// No description provided for @staffNotAdded.
  ///
  /// In en, this message translates to:
  /// **'This number isn\'t a login at this salon. Ask the owner to add it in the app, or sign in as a customer.'**
  String get staffNotAdded;

  /// No description provided for @noticeGateTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy notice and terms'**
  String get noticeGateTitle;

  /// No description provided for @noticeGateSub.
  ///
  /// In en, this message translates to:
  /// **'Required - tap to open and read it to the end'**
  String get noticeGateSub;

  /// No description provided for @noticeGateDone.
  ///
  /// In en, this message translates to:
  /// **'Read and agreed'**
  String get noticeGateDone;

  /// No description provided for @noticeEnd.
  ///
  /// In en, this message translates to:
  /// **'End of the notice'**
  String get noticeEnd;

  /// No description provided for @noticeScrollHint.
  ///
  /// In en, this message translates to:
  /// **'Scroll to the end of the notice to continue.'**
  String get noticeScrollHint;

  /// No description provided for @noticeReadAll.
  ///
  /// In en, this message translates to:
  /// **'You\'ve read it all. You can tick the box now.'**
  String get noticeReadAll;

  /// No description provided for @noticeAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read the notice and agree to the Terms of Service'**
  String get noticeAgree;

  /// No description provided for @noticeAgreeLocked.
  ///
  /// In en, this message translates to:
  /// **'Read the notice to the end first'**
  String get noticeAgreeLocked;

  /// No description provided for @noticeRequired.
  ///
  /// In en, this message translates to:
  /// **'Please open the privacy notice, read it to the end and tick the box.'**
  String get noticeRequired;

  /// No description provided for @startCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your start code'**
  String get startCodeTitle;

  /// No description provided for @startCodeHow.
  ///
  /// In en, this message translates to:
  /// **'Read it to your stylist when you sit down - they type it in to start. Only you can see it.'**
  String get startCodeHow;

  /// No description provided for @appearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// No description provided for @appearanceSystem.
  ///
  /// In en, this message translates to:
  /// **'As the phone is set'**
  String get appearanceSystem;

  /// No description provided for @appearanceLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// No description provided for @appearanceDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// No description provided for @bannersTitle.
  ///
  /// In en, this message translates to:
  /// **'Banners'**
  String get bannersTitle;

  /// No description provided for @bannersSub.
  ///
  /// In en, this message translates to:
  /// **'Pictures on your customers\' home screen'**
  String get bannersSub;

  /// No description provided for @bannersAdd.
  ///
  /// In en, this message translates to:
  /// **'Add banner'**
  String get bannersAdd;

  /// No description provided for @bannersNone.
  ///
  /// In en, this message translates to:
  /// **'No banners yet. Add one to greet your customers with a picture.'**
  String get bannersNone;

  /// No description provided for @bannersMax.
  ///
  /// In en, this message translates to:
  /// **'You have 5 banners, the most there can be. Delete one to add another.'**
  String get bannersMax;

  /// No description provided for @bannersSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload {width} × {height} pixels'**
  String bannersSizeTitle(int width, int height);

  /// No description provided for @bannersSizeBody.
  ///
  /// In en, this message translates to:
  /// **'A wide picture, 12:5. JPG, PNG or WebP, under 1.5 MB. Keep words and faces away from the edges.'**
  String get bannersSizeBody;

  /// No description provided for @bannersLive.
  ///
  /// In en, this message translates to:
  /// **'Showing'**
  String get bannersLive;

  /// No description provided for @bannersNotLive.
  ///
  /// In en, this message translates to:
  /// **'Not showing'**
  String get bannersNotLive;

  /// No description provided for @bannersEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get bannersEdit;

  /// No description provided for @bannersMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get bannersMoveUp;

  /// No description provided for @bannersMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get bannersMoveDown;

  /// No description provided for @bannersDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get bannersDelete;

  /// No description provided for @bannersDeleteAsk.
  ///
  /// In en, this message translates to:
  /// **'Delete this banner?'**
  String get bannersDeleteAsk;

  /// No description provided for @bannersKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get bannersKeep;

  /// No description provided for @bannersDeleted.
  ///
  /// In en, this message translates to:
  /// **'Banner deleted'**
  String get bannersDeleted;

  /// No description provided for @bannersTooBig.
  ///
  /// In en, this message translates to:
  /// **'That picture is over 1.5 MB. Choose a smaller one.'**
  String get bannersTooBig;

  /// No description provided for @bannersShapeNote.
  ///
  /// In en, this message translates to:
  /// **'This picture is {width} × {height}. It will be cropped to fit, as the preview shows - for a perfect fit use 1200 × 500.'**
  String bannersShapeNote(int width, int height);

  /// No description provided for @bannersPickFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture first.'**
  String get bannersPickFirst;

  /// No description provided for @bannersBadDates.
  ///
  /// In en, this message translates to:
  /// **'The end date must be after the start date.'**
  String get bannersBadDates;

  /// No description provided for @bannersSaved.
  ///
  /// In en, this message translates to:
  /// **'Banner saved. Customers see it within seconds.'**
  String get bannersSaved;

  /// No description provided for @bannersChoose.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose a picture'**
  String get bannersChoose;

  /// No description provided for @bannersChange.
  ///
  /// In en, this message translates to:
  /// **'Change picture'**
  String get bannersChange;

  /// No description provided for @bannersTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get bannersTitleLabel;

  /// No description provided for @bannersTitleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Diwali makeovers'**
  String get bannersTitleHint;

  /// No description provided for @bannersTitleHelp.
  ///
  /// In en, this message translates to:
  /// **'Read out to customers who use a screen reader.'**
  String get bannersTitleHelp;

  /// No description provided for @bannersActionLabel.
  ///
  /// In en, this message translates to:
  /// **'When tapped, open'**
  String get bannersActionLabel;

  /// No description provided for @bannersShow.
  ///
  /// In en, this message translates to:
  /// **'Show it'**
  String get bannersShow;

  /// No description provided for @bannersFromNow.
  ///
  /// In en, this message translates to:
  /// **'From now'**
  String get bannersFromNow;

  /// No description provided for @bannersFrom.
  ///
  /// In en, this message translates to:
  /// **'From {date}'**
  String bannersFrom(String date);

  /// No description provided for @bannersNoEnd.
  ///
  /// In en, this message translates to:
  /// **'No end date'**
  String get bannersNoEnd;

  /// No description provided for @bannersUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {date}'**
  String bannersUntil(String date);

  /// No description provided for @bannersClearDates.
  ///
  /// In en, this message translates to:
  /// **'Clear dates'**
  String get bannersClearDates;

  /// No description provided for @bannersSave.
  ///
  /// In en, this message translates to:
  /// **'Save banner'**
  String get bannersSave;

  /// No description provided for @bannerActionNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing'**
  String get bannerActionNone;

  /// No description provided for @bannerActionBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get bannerActionBook;

  /// No description provided for @bannerActionBookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get bannerActionBookings;

  /// No description provided for @bannerActionWallet.
  ///
  /// In en, this message translates to:
  /// **'Add money'**
  String get bannerActionWallet;

  /// No description provided for @bannerActionRefer.
  ///
  /// In en, this message translates to:
  /// **'Refer & Earn'**
  String get bannerActionRefer;

  /// No description provided for @bannerActionSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get bannerActionSearch;

  /// No description provided for @rulesWinBackHeading.
  ///
  /// In en, this message translates to:
  /// **'Win-back'**
  String get rulesWinBackHeading;

  /// No description provided for @rulesWinBackOffer.
  ///
  /// In en, this message translates to:
  /// **'Win-back offer'**
  String get rulesWinBackOffer;

  /// No description provided for @rulesWinBackValue.
  ///
  /// In en, this message translates to:
  /// **'{offer} · after {days} days'**
  String rulesWinBackValue(String offer, int days);

  /// No description provided for @rulesWinBackAsk.
  ///
  /// In en, this message translates to:
  /// **'What brings a customer back?'**
  String get rulesWinBackAsk;

  /// No description provided for @rulesWinBackNote.
  ///
  /// In en, this message translates to:
  /// **'In your words, like \"20% off your next visit\". A customer who has not come back for this long - or twice their usual gap, if that is longer - gets it once, by push, if they said yes to offers. Anyone who has already booked is left alone. You honour it at the counter - nothing is added to their wallet.'**
  String get rulesWinBackNote;

  /// No description provided for @rulesWinBackHint.
  ///
  /// In en, this message translates to:
  /// **'20% off your next visit'**
  String get rulesWinBackHint;

  /// No description provided for @rulesWinBackAfter.
  ///
  /// In en, this message translates to:
  /// **'Send after'**
  String get rulesWinBackAfter;

  /// No description provided for @rulesWinBackSaved.
  ///
  /// In en, this message translates to:
  /// **'Win-back offer saved.'**
  String get rulesWinBackSaved;

  /// No description provided for @dashDueTitle.
  ///
  /// In en, this message translates to:
  /// **'Due for a visit'**
  String get dashDueTitle;

  /// No description provided for @dashDueSummary.
  ///
  /// In en, this message translates to:
  /// **'{due} due · {soon} this week · {lapsed} lapsed'**
  String dashDueSummary(int due, int soon, int lapsed);

  /// No description provided for @dashDueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nobody is due right now.'**
  String get dashDueEmpty;

  /// No description provided for @dueIntro.
  ///
  /// In en, this message translates to:
  /// **'Customers whose usual gap is up, or nearly. A call wins more of them back than any message. Anyone who has already booked is not here.'**
  String get dueIntro;

  /// No description provided for @dueStateDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get dueStateDue;

  /// No description provided for @dueStateSoon.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get dueStateSoon;

  /// No description provided for @dueStateLapsed.
  ///
  /// In en, this message translates to:
  /// **'Lapsed'**
  String get dueStateLapsed;

  /// No description provided for @dueLastVisit.
  ///
  /// In en, this message translates to:
  /// **'Last visit {date} · {visits} visits'**
  String dueLastVisit(String date, int visits);

  /// No description provided for @dueCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get dueCall;

  /// No description provided for @dueCallFailed.
  ///
  /// In en, this message translates to:
  /// **'This phone cannot make calls. The number is {phone}.'**
  String dueCallFailed(String phone);

  /// No description provided for @dashInsightsTitle.
  ///
  /// In en, this message translates to:
  /// **'What earns'**
  String get dashInsightsTitle;

  /// No description provided for @dashByStylist.
  ///
  /// In en, this message translates to:
  /// **'By stylist'**
  String get dashByStylist;

  /// No description provided for @dashStylistLine.
  ///
  /// In en, this message translates to:
  /// **'{visits} visits · tips {tips}'**
  String dashStylistLine(int visits, String tips);

  /// No description provided for @dashUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Not assigned'**
  String get dashUnassigned;

  /// No description provided for @dashTopServices.
  ///
  /// In en, this message translates to:
  /// **'Top services'**
  String get dashTopServices;

  /// No description provided for @dashTopAddOns.
  ///
  /// In en, this message translates to:
  /// **'Top add-ons'**
  String get dashTopAddOns;

  /// No description provided for @dashCountMoney.
  ///
  /// In en, this message translates to:
  /// **'{count} · {money}'**
  String dashCountMoney(int count, String money);

  /// No description provided for @dashAddOnTakeUp.
  ///
  /// In en, this message translates to:
  /// **'Visits with an add-on'**
  String get dashAddOnTakeUp;

  /// No description provided for @dashAddOnTakeUpValue.
  ///
  /// In en, this message translates to:
  /// **'{part} of {whole}'**
  String dashAddOnTakeUpValue(int part, int whole);

  /// No description provided for @dashTopCustomers.
  ///
  /// In en, this message translates to:
  /// **'Top customers'**
  String get dashTopCustomers;

  /// No description provided for @dashWinBack.
  ///
  /// In en, this message translates to:
  /// **'Win-back'**
  String get dashWinBack;

  /// No description provided for @dashWinBackValue.
  ///
  /// In en, this message translates to:
  /// **'{sent} sent · {returned} came back'**
  String dashWinBackValue(int sent, int returned);

  /// No description provided for @dashInsightsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing completed in this period yet.'**
  String get dashInsightsEmpty;

  /// No description provided for @addOnGoesWith.
  ///
  /// In en, this message translates to:
  /// **'Goes with'**
  String get addOnGoesWith;

  /// No description provided for @addOnGoesWithHint.
  ///
  /// In en, this message translates to:
  /// **'Offered with the services you tick, and only those.'**
  String get addOnGoesWithHint;

  /// No description provided for @rateTitle.
  ///
  /// In en, this message translates to:
  /// **'How was your visit?'**
  String get rateTitle;

  /// No description provided for @rateBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a star to rate it.'**
  String get rateBody;

  /// No description provided for @rateWith.
  ///
  /// In en, this message translates to:
  /// **'with {name}'**
  String rateWith(String name);

  /// No description provided for @rateStars.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 star} other{{count} stars}}'**
  String rateStars(int count);

  /// No description provided for @ratePrivate.
  ///
  /// In en, this message translates to:
  /// **'Your rating goes only to the salon.'**
  String get ratePrivate;

  /// No description provided for @rateWhatWrong.
  ///
  /// In en, this message translates to:
  /// **'What could have been better? (optional)'**
  String get rateWhatWrong;

  /// No description provided for @rateComment.
  ///
  /// In en, this message translates to:
  /// **'Anything to add? (optional)'**
  String get rateComment;

  /// No description provided for @rateSend.
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get rateSend;

  /// No description provided for @rateFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send your rating. Please try again.'**
  String get rateFailed;

  /// No description provided for @rateTooLate.
  ///
  /// In en, this message translates to:
  /// **'This visit is too old to rate now.'**
  String get rateTooLate;

  /// No description provided for @rateThanksTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you'**
  String get rateThanksTitle;

  /// No description provided for @rateThanksBody.
  ///
  /// In en, this message translates to:
  /// **'The salon will read what you said.'**
  String get rateThanksBody;

  /// No description provided for @rateThanksAskReview.
  ///
  /// In en, this message translates to:
  /// **'The salon will read what you said. If you like, you can also leave a public review.'**
  String get rateThanksAskReview;

  /// No description provided for @rateLeaveReview.
  ///
  /// In en, this message translates to:
  /// **'Leave a public review'**
  String get rateLeaveReview;

  /// No description provided for @ratingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get ratingsTitle;

  /// No description provided for @ratingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet. Customers are asked after each visit.'**
  String get ratingsEmpty;

  /// No description provided for @ratingsSummary.
  ///
  /// In en, this message translates to:
  /// **'{average} average · {count} ratings · {low} need a look'**
  String ratingsSummary(String average, int count, int low);

  /// No description provided for @ratingsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get ratingsAverage;

  /// No description provided for @ratingsCount.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get ratingsCount;

  /// No description provided for @ratingsLow.
  ///
  /// In en, this message translates to:
  /// **'3 stars or fewer'**
  String get ratingsLow;

  /// No description provided for @ratingsPeriod.
  ///
  /// In en, this message translates to:
  /// **'Last 90 days. Every customer who rates is offered your public review link, whatever they gave.'**
  String get ratingsPeriod;

  /// No description provided for @reviewLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Public review link'**
  String get reviewLinkTitle;

  /// No description provided for @reviewLinkNote.
  ///
  /// In en, this message translates to:
  /// **'Your Google review link, usually. It is offered to every customer after they rate - happy or not. Leave it empty to offer none.'**
  String get reviewLinkNote;

  /// No description provided for @reviewLinkField.
  ///
  /// In en, this message translates to:
  /// **'Link (https://...)'**
  String get reviewLinkField;

  /// No description provided for @reviewLinkSaved.
  ///
  /// In en, this message translates to:
  /// **'Review link saved.'**
  String get reviewLinkSaved;

  /// No description provided for @reviewLinkBad.
  ///
  /// In en, this message translates to:
  /// **'That does not look like an https:// link.'**
  String get reviewLinkBad;

  /// No description provided for @reviewLinkUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get reviewLinkUnset;

  /// No description provided for @rulesReferralCap.
  ///
  /// In en, this message translates to:
  /// **'Rewards per referrer a month'**
  String get rulesReferralCap;

  /// No description provided for @rulesReferralCapNone.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get rulesReferralCapNone;

  /// No description provided for @rulesReferralCapValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 reward} other{{count} rewards}}'**
  String rulesReferralCapValue(int count);

  /// No description provided for @addOnPickService.
  ///
  /// In en, this message translates to:
  /// **'Tick at least one service, or no one can book this add-on.'**
  String get addOnPickService;
}

class _AppL10nDelegate extends LocalizationsDelegate<AppL10n> {
  const _AppL10nDelegate();

  @override
  Future<AppL10n> load(Locale locale) {
    return SynchronousFuture<AppL10n>(lookupAppL10n(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppL10nDelegate old) => false;
}

AppL10n lookupAppL10n(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'hi':
      {
        switch (locale.scriptCode) {
          case 'Latn':
            return AppL10nHiLatn();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppL10nEn();
    case 'hi':
      return AppL10nHi();
  }

  throw FlutterError(
    'AppL10n.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
