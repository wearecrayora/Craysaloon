// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Cray Salon';

  @override
  String get joinTitle => 'Find your salon';

  @override
  String get joinScanQr => 'Scan the salon\'s QR code';

  @override
  String get joinEnterCode => 'Or enter the salon code';

  @override
  String get joinCodeHint => 'CRAY-XXXXXX';

  @override
  String joinConfirmTitle(String salonName) {
    return 'You\'re joining $salonName';
  }

  @override
  String get joinCodeInvalid =>
      'That code didn\'t match a salon. Check it and try again.';

  @override
  String get joinAlreadyBound =>
      'This number is already registered with a salon.';

  @override
  String get phoneTitle => 'Your mobile number';

  @override
  String get otpTitle => 'Enter the 6-digit code';

  @override
  String otpSentTo(String phone) {
    return 'Sent to $phone';
  }

  @override
  String get walletBalance => 'Available credit';

  @override
  String walletOnlyAtSalon(String salonName) {
    return 'Usable only at $salonName. Cannot be withdrawn as cash.';
  }

  @override
  String get addMoneyPaidNeverExpires => 'Money you pay never expires.';

  @override
  String addMoneyBonusExpires(String bonus, String date) {
    return 'Your $bonus bonus expires on $date.';
  }

  @override
  String get markComplete => 'Mark complete';

  @override
  String get needsAttention => 'Needs attention';

  @override
  String get offlineBanner =>
      'You\'re offline. Your changes are saved and will sync.';

  @override
  String get retry => 'Try again';

  @override
  String get joinContinue => 'Continue';

  @override
  String get joinNotThisSalon => 'Not this salon? Enter a different code';

  @override
  String get joinConfirmBody =>
      'You\'ll become this salon\'s customer. Credit you buy and visits you make stay with them, and cannot move to another salon.';

  @override
  String get joinSalonUnavailable =>
      'This salon can\'t take sign-ins right now. Please ask at the counter.';

  @override
  String get joinRateLimited =>
      'Too many attempts. Wait a few minutes and try again.';

  @override
  String get joinOffline => 'No connection. Check your internet and try again.';

  @override
  String get joinGenericError => 'That didn\'t work. Please try again.';

  @override
  String get phoneHint => '10-digit mobile number';

  @override
  String get phoneServiceNote =>
      'Booking, payment and reminder messages are part of the service.';

  @override
  String get phoneConsentPromotional =>
      'Also send me offers, and a reminder when I\'m due for a visit';

  @override
  String get phoneConsentWhatsapp => 'Offers on WhatsApp too';

  @override
  String get otpResend => 'Send a new code';

  @override
  String otpExpiresIn(int seconds) {
    return 'Expires in ${seconds}s';
  }

  @override
  String get otpExpired => 'That code has expired. Send a new one.';

  @override
  String otpWrongCode(String attempts) {
    return 'That code didn\'t match. $attempts left.';
  }

  @override
  String get otpAccountConflict =>
      'We could not sign you in. Please contact the salon.';

  @override
  String joinedTitle(String salonName) {
    return 'Welcome to $salonName';
  }

  @override
  String get joinedBody => 'You\'re now a customer of this salon.';

  @override
  String get joinedStaff => 'Signed in to your salon.';

  @override
  String get joinStart => 'Get my code';

  @override
  String get homeReady => 'Bookings, credit and reminders arrive here.';

  @override
  String shortcutTitle(String salonName) {
    return 'Add $salonName to your home screen';
  }

  @override
  String get shortcutBody =>
      'One tap to your salon. Your phone will ask you to confirm.';

  @override
  String get shortcutAdd => 'Add to home screen';

  @override
  String get shortcutNotNow => 'Not now';

  @override
  String get shortcutAdded => 'Added. Look for it on your home screen.';

  @override
  String get scanHint => 'Point the camera at the salon\'s QR code';

  @override
  String get scanCameraUnavailable =>
      'The camera isn\'t available. You can enter the salon code by hand instead.';

  @override
  String get joinScanButton => 'Scan the QR code';

  @override
  String get customersTitle => 'Customers';

  @override
  String get customersSearchHint => 'Name, or full mobile number';

  @override
  String get customersEmpty =>
      'No customers yet. They join by scanning your QR code.';

  @override
  String get customersNoMatch =>
      'Nobody matched that. Try the full number, or fewer letters.';

  @override
  String get customerNeverVisited => 'Not visited yet';

  @override
  String customerLastVisit(String date) {
    return 'Last visit $date';
  }

  @override
  String customerVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
      zero: 'No visits',
    );
    return '$_temp0';
  }

  @override
  String customerLoyalty(String points) {
    return '$points points';
  }

  @override
  String cachedAsOf(String time) {
    return 'Shown from this device, last updated $time.';
  }

  @override
  String get cachedNeverLoaded =>
      'Not loaded yet. Connect once to see your customers.';

  @override
  String get loadMore => 'Load more';

  @override
  String get catalogueServices => 'Services';

  @override
  String get catalogueAddOns => 'Add-ons';

  @override
  String get staffTitle => 'Team';

  @override
  String get catalogueEmpty =>
      'Nothing here yet. Crayora sets this up with you.';

  @override
  String get inactiveLabel => 'Hidden';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String addsMinutes(int minutes) {
    return 'adds $minutes min';
  }

  @override
  String get dayViewSoon => 'The day view arrives with bookings.';

  @override
  String get balanceReadOnly =>
      'Balance is set by top-ups and visits. It cannot be edited here.';

  @override
  String get catalogueAdd => 'Add';

  @override
  String get serviceFormTitle => 'Service';

  @override
  String get addOnFormTitle => 'Add-on';

  @override
  String get staffFormTitle => 'Team member';

  @override
  String get fieldName => 'Name';

  @override
  String get fieldPrice => 'Price (₹)';

  @override
  String get fieldDuration => 'Minutes';

  @override
  String get fieldExtraMinutes => 'Extra minutes';

  @override
  String get fieldVisible => 'Customers can see this';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get formNameRequired => 'A name is needed - customers see it.';

  @override
  String get formPriceInvalid =>
      'Enter the price in rupees, for example 400 or 400.50.';

  @override
  String get formDurationInvalid => 'Enter the minutes, between 5 and 600.';

  @override
  String get saveFailedOffline =>
      'Not saved. Catalogue changes need a connection.';

  @override
  String get saveFailedRefused =>
      'Your account cannot change the catalogue. Ask the owner.';

  @override
  String get saveFailed => 'Not saved. Please try again.';

  @override
  String get dayTitle => 'Today';

  @override
  String get dayDone => 'Done';

  @override
  String get dayCancelled => 'Cancelled';

  @override
  String daySyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to sync',
      one: '1 change waiting to sync',
    );
    return '$_temp0';
  }

  @override
  String get dayCancelBooking => 'Cancel appointment';

  @override
  String get attentionEmpty => 'Nothing needs attention.';

  @override
  String get attentionDiscard => 'Discard';

  @override
  String get attentionOpComplete => 'Mark complete';

  @override
  String get attentionOpBooking => 'New booking';

  @override
  String get attentionOpCancel => 'Cancellation';

  @override
  String get reasonSlotTaken =>
      'That time was taken by someone else. Pick another and try again.';

  @override
  String get reasonForbidden => 'Your account cannot do this. Ask the owner.';

  @override
  String get reasonNotCompletable =>
      'That appointment was already finished or cancelled.';

  @override
  String get reasonSalonUnavailable =>
      'The salon cannot accept changes right now.';

  @override
  String get reasonSalonChanged =>
      'This was for a salon this phone is no longer signed in to.';

  @override
  String get reasonGeneric => 'The server could not accept this.';

  @override
  String get walkInTitle => 'Walk-in';

  @override
  String get walkInCustomer => 'Customer';

  @override
  String get walkInService => 'Service';

  @override
  String get walkInAddOns => 'Add-ons (optional)';

  @override
  String get walkInStaff => 'With';

  @override
  String get walkInAnyStaff => 'Anyone';

  @override
  String get walkInTime => 'Time';

  @override
  String get walkInNoSlots => 'No free times left for that day.';

  @override
  String get walkInBook => 'Book';

  @override
  String get walkInBooked => 'Booked.';

  @override
  String get walkInQueuedOffline =>
      'Saved. It will book when you are back online.';

  @override
  String noticeHeading(String salonName) {
    return 'What $salonName will know about you';
  }

  @override
  String get noticeItemPhone =>
      'Your mobile number, to send your login code and to reach you about a booking.';

  @override
  String get noticeItemVisits =>
      'Your name and your visits, so your history, balance and points stay right.';

  @override
  String get noticeItemOptional =>
      'Your email (for receipts), birthday and photos are optional: kept only if you add them or say yes, and removable any time.';

  @override
  String noticeFiduciary(String salonName) {
    return '$salonName decides what it keeps and why. Crayora makes the app and stores it for them.';
  }

  @override
  String get noticeControl =>
      'You can withdraw any of this, ask for a copy of your data, or ask to be deleted — any time, under Your data.';

  @override
  String get noticeContactHeading => 'Questions or complaints';

  @override
  String get noticeContactNone =>
      'Ask at the salon counter. If nobody answers, write to Crayora.';

  @override
  String get noticePolicyLink => 'Read the full privacy policy';

  @override
  String get noticeLinkFailed =>
      'Nothing on this phone can open that. The address is above.';

  @override
  String get yourDataTitle => 'Your data';

  @override
  String get yourDataConsentsHeading => 'What you have agreed to';

  @override
  String get yourDataRightsHeading => 'Your rights';

  @override
  String get yourDataFiduciaryHeading => 'Who holds your data';

  @override
  String get consentServiceTitle => 'Booking and payment messages';

  @override
  String get consentServiceLocked =>
      'Part of the service. To stop these, ask for your account to be deleted.';

  @override
  String get consentPromotionalTitle => 'Offers and visit reminders';

  @override
  String get consentWhatsappTitle => 'Offers on WhatsApp';

  @override
  String get consentPhotosTitle => 'Before and after photos';

  @override
  String get consentPhotosSubtitle =>
      'So the salon can show you what was done last time.';

  @override
  String get consentSaveFailed =>
      'That did not save. Check your connection and try again.';

  @override
  String get rightAccessTitle => 'Ask for a copy of my data';

  @override
  String get rightErasureTitle => 'Ask for my account to be deleted';

  @override
  String get rightGrievanceTitle => 'Raise a complaint about my data';

  @override
  String rightAsked(String asked, String due) {
    return 'Asked $asked. Answer due by $due.';
  }

  @override
  String rightAnswered(String outcome) {
    return 'Answered: $outcome';
  }

  @override
  String get rightAskedThanks => 'Asked. The salon has 30 days to answer.';

  @override
  String get erasureConfirmTitle => 'Ask to be deleted?';

  @override
  String get erasureConfirmBody =>
      'Your name, number and birthday are removed, and you are logged out. Payments and wallet records stay without your name — the salon has to keep its books by law. Any wallet credit left can no longer be used, and is not paid out as cash, so spend it first. This cannot be undone.';

  @override
  String get erasureConfirmAction => 'Yes, ask for deletion';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get walletPaidLabel => 'Paid credit';

  @override
  String get walletBonusLabel => 'Bonus credit';

  @override
  String walletBonusExpiryNote(String amount, String date) {
    return '$amount of bonus expires on $date.';
  }

  @override
  String get walletAddMoney => 'Add money';

  @override
  String get walletHistoryHeading => 'Recent activity';

  @override
  String get walletHistoryEmpty =>
      'Nothing yet. Money you add, and money you use here, shows up in this list.';

  @override
  String get entryTopUp => 'Money added';

  @override
  String get entryBonus => 'Bonus';

  @override
  String get entrySpend => 'Used at the salon';

  @override
  String get entryExpiry => 'Bonus expired';

  @override
  String get entryReversal => 'Reversed';

  @override
  String get entryReferral => 'Referral reward';

  @override
  String get entryCorrection => 'Correction';

  @override
  String get addMoneyTitle => 'Add money';

  @override
  String get addMoneyAmount => 'Amount';

  @override
  String addMoneyBonusYouGet(String bonus) {
    return 'You get $bonus extra.';
  }

  @override
  String get addMoneyNoBonus => 'No bonus on this amount.';

  @override
  String get addMoneyNotRefundable =>
      'A top-up cannot be refunded or taken out as cash.';

  @override
  String get addMoneyDisclosureHeading => 'Before you pay';

  @override
  String addMoneyPay(String amount) {
    return 'Pay $amount';
  }

  @override
  String addMoneyBelowMinimum(String min) {
    return 'The smallest top-up here is $min.';
  }

  @override
  String get addMoneyInvalid => 'Enter an amount to add.';

  @override
  String get addMoneyUnavailable =>
      'This salon cannot take payments yet. Ask at the counter.';

  @override
  String get addMoneyCheckoutNotReady =>
      'Paying from the app is not switched on in this version yet. Your money has not moved.';

  @override
  String get addMoneySubmitted =>
      'Payment sent. Your credit appears as soon as the bank confirms it.';

  @override
  String get addMoneyCancelled => 'Payment cancelled. Nothing was charged.';

  @override
  String get addMoneyFailed =>
      'That payment did not go through. Nothing was charged.';

  @override
  String get referTitle => 'Refer & Earn';

  @override
  String referHeadline(String referred, String referrer) {
    return 'Give $referred, get $referrer';
  }

  @override
  String referHowItWorks(String salonName) {
    return 'Share your code. When your friend joins $salonName and finishes their first paid visit, you both get credit in your wallets.';
  }

  @override
  String get referYourCode => 'Your code';

  @override
  String get referCopy => 'Copy';

  @override
  String get referCopied => 'Copied';

  @override
  String get referShare => 'Share';

  @override
  String referWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends have joined and not visited yet',
      one: '1 friend has joined and not visited yet',
      zero: 'No one is waiting on a first visit',
    );
    return '$_temp0';
  }

  @override
  String get referEarnedNone => 'Nothing earned yet.';

  @override
  String referEarned(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends have visited. You have earned $amount.',
      one: '1 friend has visited. You have earned $amount.',
    );
    return '$_temp0';
  }

  @override
  String referNotCash(String salonName) {
    return 'Referral credit is usable only at $salonName and cannot be taken out as cash.';
  }

  @override
  String get referClaimTitle => 'Were you invited?';

  @override
  String get referClaimHint => 'Enter your friend\'s code';

  @override
  String get referClaimAction => 'Apply code';

  @override
  String get referClaimed =>
      'Code applied. You both get credit after your first paid visit.';

  @override
  String get referClaimUnknown => 'That code does not belong to this salon.';

  @override
  String get referClaimSelf => 'That is your own code.';

  @override
  String get referClaimAlready =>
      'A friend\'s code has already been applied to your account.';

  @override
  String get referClaimNotNew =>
      'Referral codes are for a first visit, and you have already been in.';

  @override
  String get dashTitle => 'Dashboard';

  @override
  String get dashToday => 'Today';

  @override
  String get dashRevenue => 'Revenue';

  @override
  String get dashCompleted => 'Visits done';

  @override
  String get dashAvgBill => 'Average bill';

  @override
  String get dashNoAverage => '—';

  @override
  String get dashBookings => 'Bookings';

  @override
  String dashCancelledNoShow(int cancelled, int noShow) {
    return '$cancelled cancelled · $noShow no-show';
  }

  @override
  String get dashThisMonth => 'This month';

  @override
  String get dashNewRepeat => 'New / returning';

  @override
  String get dashWalletCollected => 'Wallet top-ups';

  @override
  String get dashOutstanding => 'Credit customers hold';

  @override
  String get dashOutstandingNote =>
      'Shown, not adjustable. Balances change only through top-ups and visits.';

  @override
  String get dashBinds => 'New customers joined';

  @override
  String get dashMessagingTitle =>
      'Reminders: what they cost and what they brought';

  @override
  String get dashSpend => 'Spent on messages';

  @override
  String dashRemindersSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders sent',
      one: '1 reminder sent',
    );
    return '$_temp0';
  }

  @override
  String dashReminderBookings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bookings from reminders',
      one: '1 booking from reminders',
    );
    return '$_temp0';
  }

  @override
  String dashPushSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages went free by app notification',
      one: '1 message went free by app notification',
    );
    return '$_temp0';
  }

  @override
  String get dashCohortTitle => 'Do customers come back?';

  @override
  String get dashCohortAxis => '% who returned';

  @override
  String get dashCohortWallet => 'Use the wallet';

  @override
  String get dashCohortNoWallet => 'No wallet';

  @override
  String dashCohortWithin(int days) {
    return 'Within $days days';
  }

  @override
  String get dashCohortNotYet => 'not yet';

  @override
  String dashCohortN(int n) {
    return 'n = $n';
  }

  @override
  String get dashCohortEmpty =>
      'Cohorts appear once customers have had their first visit.';

  @override
  String get dashCohortTable => 'The same numbers';

  @override
  String get dashCohortMonth => 'Joined';

  @override
  String get dashCohortGroup => 'Group';

  @override
  String get dashDrift =>
      'Some past figures disagree with the records and are being checked.';

  @override
  String get payTake => 'Take payment';

  @override
  String get payPaid => 'Paid';

  @override
  String get payPartial => 'Part paid';

  @override
  String get paySheetTitle => 'Take payment';

  @override
  String get payUseWallet => 'Use the customer\'s wallet first';

  @override
  String paySplit(String wallet, String counter) {
    return 'Wallet pays $wallet. Collect $counter.';
  }

  @override
  String payCollectAll(String amount) {
    return 'Collect $amount.';
  }

  @override
  String get payNoQuote =>
      'No connection, so the wallet balance cannot be checked. Collect the full amount, or wait until you are online to use the wallet.';

  @override
  String get payMethod => 'The rest by';

  @override
  String get payCash => 'Cash';

  @override
  String get payUpi => 'UPI';

  @override
  String get payCard => 'Card';

  @override
  String get payRecord => 'Record payment';

  @override
  String get payQueued =>
      'Payment recorded. It will show as paid once it reaches the server.';

  @override
  String get startTitle => 'Start';

  @override
  String get startAskForCode =>
      'Ask the customer for the 4-digit code in their app.';

  @override
  String get startWithCode => 'Start with this code';

  @override
  String startWrongCode(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'That is not their code. $count tries left.',
      one: 'That is not their code. 1 try left.',
    );
    return '$_temp0';
  }

  @override
  String get startLocked =>
      'Too many wrong tries, so this code is locked. Start without it - the owner will see why.';

  @override
  String get startNoCodeIssued =>
      'They have not opened this booking in the app yet, so there is no code. Ask them to open it, or start without one.';

  @override
  String get startNotStartable =>
      'This booking cannot be started - it has been completed or cancelled.';

  @override
  String get startOffline =>
      'No connection, so the code cannot be checked. You can start without it - the owner will see why.';

  @override
  String get startNoAppExplained =>
      'This customer does not have the app, so there is no code. Start without one - the owner will see it was started this way.';

  @override
  String get startWithoutExplained =>
      'Starting without the code is allowed. It is recorded, with the reason, for the owner.';

  @override
  String get startWithoutCode => 'Start without the code';

  @override
  String get dayInProgress => 'In progress';

  @override
  String get payCounterRequested => 'Paying at the counter';

  @override
  String get visitToday => 'Your visit today';

  @override
  String get visitInProgress => 'Your service is in progress.';

  @override
  String get visitShowCode =>
      'Show this code to your stylist when you sit down.';

  @override
  String visitCodeSemantics(String digits) {
    return 'Your start code: $digits';
  }

  @override
  String get billReady => 'Your bill is ready';

  @override
  String get billCounterSaid => 'You said you will pay at the counter.';

  @override
  String get billPay => 'Pay your bill';

  @override
  String billToPay(String amount) {
    return 'To pay: $amount';
  }

  @override
  String get payHowTitle => 'How would you like to pay?';

  @override
  String get payOptWallet => 'Wallet';

  @override
  String payOptWalletAll(String amount, String balance) {
    return 'Pay $amount from your balance of $balance.';
  }

  @override
  String payOptWalletPart(String wallet, String rest) {
    return 'Use all $wallet in your wallet, then pay the other $rest by UPI or at the counter.';
  }

  @override
  String payWalletBreakdown(String paid, String bonus) {
    return 'That is $paid you paid in and $bonus bonus.';
  }

  @override
  String get payOptUpi => 'UPI';

  @override
  String payOptUpiBody(String amount) {
    return 'Pay $amount with any UPI app.';
  }

  @override
  String get payOptCounter => 'At the counter';

  @override
  String payOptCounterBody(String amount) {
    return 'Pay $amount in cash or by card at reception.';
  }

  @override
  String payRestTitle(String amount) {
    return '$amount left to pay';
  }

  @override
  String get payRestHow =>
      'Your wallet has been used. How would you like to pay the rest?';

  @override
  String get billingReadOnlyTitle => 'Read-only for now';

  @override
  String billingReadOnlyGrace(String date) {
    return 'Your subscription payment is overdue, so nothing new can be recorded - bookings, starts or payments. Everything is still here to see. Pay Crayora before $date to avoid suspension.';
  }

  @override
  String get billingReadOnlySuspended =>
      'Your subscription is suspended, so nothing new can be recorded. Nothing has been deleted. Contact Crayora to pay and carry on.';

  @override
  String get billingReadOnlyStaff =>
      'The salon can\'t record anything new for now - bookings, starts or payments. The owner is sorting it out.';

  @override
  String get billingReadOnlyOther =>
      'This salon can\'t record changes right now. Contact Crayora.';

  @override
  String get billAlreadyPaid => 'This bill is already paid.';

  @override
  String get billPaidFromWallet => 'Paid from your wallet.';

  @override
  String get billUpiSent =>
      'Payment sent. Your bill will show as paid once the bank confirms it.';

  @override
  String get billCounterTold =>
      'The counter knows. Your bill shows as paid once they take the money.';

  @override
  String get navHome => 'Home';

  @override
  String get navBook => 'Book';

  @override
  String get navMe => 'Me';

  @override
  String get homeGreetingNoName => 'Welcome back';

  @override
  String homeNextDueService(String service, String date) {
    return 'Your next $service is due around $date';
  }

  @override
  String homeNextDue(String date) {
    return 'Your next visit is due around $date';
  }

  @override
  String get homeBookNow => 'Book now';

  @override
  String get homeNextBooking => 'Your next booking';

  @override
  String get homeWalletUnavailable =>
      'Your balance could not be loaded. Pull down to try again.';

  @override
  String get walletView => 'View wallet';

  @override
  String get referSubtitle => 'Invite a friend, both earn credit';

  @override
  String bookStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get bookChooseService => 'Choose a service';

  @override
  String get bookOther => 'Other';

  @override
  String get bookNoServices => 'No services are open for booking right now.';

  @override
  String get bookAddOnsTitle => 'Anything to add?';

  @override
  String get bookAddOnsHint => 'Optional. Nothing is added unless you tick it.';

  @override
  String get bookStylistTime => 'Stylist and time';

  @override
  String get bookStylist => 'Stylist';

  @override
  String get bookAnyone => 'Anyone';

  @override
  String get bookDate => 'Date';

  @override
  String get bookNoTimes => 'No free times on this day.';

  @override
  String get bookTimesFailed =>
      'Free times could not be loaded. Check your connection.';

  @override
  String get bookTotal => 'Total';

  @override
  String bookMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get bookContinue => 'Continue';

  @override
  String get bookReview => 'Review your booking';

  @override
  String get bookService => 'Service';

  @override
  String get bookAddOns => 'Add-ons';

  @override
  String get bookNone => 'None';

  @override
  String get bookDateTime => 'Date and time';

  @override
  String get bookTakesAbout => 'Takes about';

  @override
  String get bookPayAfter =>
      'You pay after your visit - from your wallet, by UPI or at the counter.';

  @override
  String get bookChangeHint =>
      'You can cancel this booking in the app until it starts.';

  @override
  String get bookConfirm => 'Confirm booking';

  @override
  String get bookSlotTaken => 'That time was just taken. Please pick another.';

  @override
  String get bookFailed =>
      'Could not book. Check your connection and try again.';

  @override
  String bookDone(String date) {
    return 'Booked. See you on $date.';
  }

  @override
  String get bookingTitle => 'Your booking';

  @override
  String get bookingBooked => 'Booked';

  @override
  String get bookingInProgress => 'In the chair';

  @override
  String get bookingCancelledStatus => 'Cancelled';

  @override
  String get bookingCancel => 'Cancel booking';

  @override
  String get bookingCancelAsk => 'Cancel this booking?';

  @override
  String get bookingCancelBody =>
      'The time goes back to the salon. Nothing has been paid, so nothing is refunded.';

  @override
  String get bookingKeep => 'Keep it';

  @override
  String get bookingCancelled => 'Booking cancelled.';

  @override
  String get bookingCancelFailed =>
      'Could not cancel. Check your connection and try again.';

  @override
  String get bookingNotFound => 'This booking could not be found.';

  @override
  String withStylist(String name) {
    return 'with $name';
  }

  @override
  String get historyPaid => 'Paid';

  @override
  String get historyUnpaid => 'Not paid yet';

  @override
  String get meTitle => 'Me';

  @override
  String get meName => 'Name';

  @override
  String get mePhone => 'Phone';

  @override
  String get meLanguage => 'Language';

  @override
  String get meYourDataSub => 'Copy, erase, and who to ask';

  @override
  String get meAppBy => 'App by Crayora';

  @override
  String get developedByCrayora => 'Developed by Crayora';

  @override
  String get developedByBefore => 'Developed by';

  @override
  String get developedByAfter => '';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get languageHinglish => 'Hinglish';

  @override
  String get bookingMissed => 'Missed';

  @override
  String get homeFirstVisit => 'Book your first visit';

  @override
  String get joinIntro =>
      'Your salon\'s app opens once you join. The code is on the card at the counter.';

  @override
  String get homeBookAgain => 'Book your next visit';

  @override
  String get docsTitle => 'Receipts and invoices';

  @override
  String get docsSub => 'For every top-up and every paid visit';

  @override
  String get docsEmpty =>
      'Nothing yet. A receipt appears when you add money, and a bill when you pay for a visit.';

  @override
  String get docsFailed => 'Your receipts and invoices could not be loaded.';

  @override
  String get docReceipt => 'Receipt';

  @override
  String get docReceiptNote =>
      'This is a receipt for credit added to your wallet. It is not a tax invoice.';

  @override
  String get docTaxInvoice => 'Tax invoice';

  @override
  String get docBillOfSupply => 'Bill of supply';

  @override
  String get docNumber => 'Number';

  @override
  String get docDate => 'Date';

  @override
  String get docAmountPaid => 'Amount paid';

  @override
  String get docBonusAdded => 'Bonus credit added';

  @override
  String get docAdjustment => 'Adjustment';

  @override
  String get docTaxable => 'Taxable value';

  @override
  String docCgst(String rate) {
    return 'CGST $rate';
  }

  @override
  String docSgst(String rate) {
    return 'SGST $rate';
  }

  @override
  String get docTotal => 'Total';

  @override
  String docGstin(String gstin) {
    return 'GSTIN $gstin';
  }

  @override
  String get docPaidWith => 'Paid with';

  @override
  String get docPaidWallet => 'Wallet';

  @override
  String get docPaidBonus => 'Bonus credit';

  @override
  String get docPaidOther => 'UPI or at the counter';

  @override
  String get docNoGst => 'No GST charged.';

  @override
  String get moreTitle => 'More';

  @override
  String get moreServicesSub => 'Prices, times, and what is on the menu';

  @override
  String get moreAddOnsSub => 'Extras customers can choose - never pre-ticked';

  @override
  String get moreTeamSub => 'Who works here';

  @override
  String get rulesTitle => 'Rules';

  @override
  String get moreRulesSub => 'Wallet bonus, Refer & Earn, reminders';

  @override
  String get hoursTitle => 'Hours';

  @override
  String get moreHoursSub => 'When the salon is open';

  @override
  String get billingTitle => 'Billing';

  @override
  String get moreBillingSub => 'Your plan with Crayora';

  @override
  String get profileTitle => 'Salon profile';

  @override
  String get moreProfileSub => 'Name, contact, GST and privacy contact';

  @override
  String get rulesFooter =>
      'You set how long bonus credit lasts. Crayora sets the other rules with you - ask your Crayora contact to change them.';

  @override
  String get rulesBonus => 'Bonus';

  @override
  String rulesBonusValue(String bonus, String every) {
    return '$bonus for every $every';
  }

  @override
  String get rulesNone => 'None';

  @override
  String get rulesSmallestTopup => 'Smallest top-up';

  @override
  String get rulesBonusLasts => 'Bonus lasts';

  @override
  String rulesDays(int days) {
    return '$days days';
  }

  @override
  String get rulesPaidCredit => 'Paid credit';

  @override
  String get rulesNeverExpires => 'Never expires';

  @override
  String get rulesReferrer => 'To the customer who invites';

  @override
  String get rulesFriend => 'To the friend who joins';

  @override
  String get rulesReferralWhen =>
      'Released only after the friend\'s first visit is completed and paid.';

  @override
  String get rulesReminders => 'Reminders';

  @override
  String get rulesRemindAfter => 'Remind customers after';

  @override
  String get rulesCancellation => 'Cancellation policy';

  @override
  String get hoursFooter =>
      'Customers can book only inside a stylist\'s working hours, and never on a holiday.';

  @override
  String get hoursNotSet => 'Your hours are not recorded yet.';

  @override
  String get hoursClosed => 'Closed';

  @override
  String get billingActive => 'Active';

  @override
  String get billingGrace => 'Payment overdue - read-only';

  @override
  String get billingSuspended => 'Suspended';

  @override
  String get billingClosing => 'Closing';

  @override
  String get billingUnbilled => 'Not billed yet';

  @override
  String get billingFooter =>
      'Crayora bills you for the app. Your customers\' payments go to your own account, never to Crayora.';

  @override
  String get billingPlan => 'Plan';

  @override
  String get billingStatus => 'Status';

  @override
  String get billingMonthly => 'Monthly';

  @override
  String get billingYearly => 'Yearly';

  @override
  String get billingPaidUntil => 'Paid until';

  @override
  String get profileFooter =>
      'Your logo, colours and fonts are set with Crayora. Ask your Crayora contact to change them.';

  @override
  String get profileLegalName => 'Legal name';

  @override
  String get profileAddress => 'Address';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileNoGst => 'Not registered';

  @override
  String get profilePrivacyContact => 'Privacy contact';

  @override
  String get rulesNever => 'Never expires';

  @override
  String get rulesExpiryAsk => 'How long should bonus credit last?';

  @override
  String get rulesExpiryNote =>
      'This applies to bonus given from now on. Bonus already given keeps the date it came with. Paid credit never expires.';

  @override
  String rulesExpirySaved(String lasts) {
    return 'Saved. New bonus: $lasts.';
  }

  @override
  String get rulesSaveFailed =>
      'Could not save. Check your connection and try again.';

  @override
  String get hoursBookable => 'When customers can book';

  @override
  String get hoursNoneSet =>
      'No stylist has working hours yet, so customers cannot book. Set each stylist\'s week under Team.';

  @override
  String get hoursSetUnderTeam => 'Set hours in Team';

  @override
  String get hoursHolidays => 'Holidays and time off';

  @override
  String get hoursNoHolidays => 'No holidays or time off coming up.';

  @override
  String get hoursAddHoliday => 'Add a holiday';

  @override
  String get hoursSalonClosed => 'Salon closed';

  @override
  String get hoursRemove => 'Remove';

  @override
  String get hoursHolidayReason => 'Reason (optional)';

  @override
  String get hoursHolidayAdd => 'Close the salon';

  @override
  String get hoursHolidayAdded =>
      'Holiday added. No bookings will be offered then.';

  @override
  String get hoursSaveFailed =>
      'Could not save. Check your connection and try again.';

  @override
  String get staffHoursTitle => 'Working hours';

  @override
  String get staffHoursNone => 'No hours set - cannot be booked';

  @override
  String staffHoursFor(String name) {
    return '$name\'s week';
  }

  @override
  String get staffHoursNote =>
      'Customers can book this stylist only in these hours.';

  @override
  String get staffHoursDayOff => 'Day off';

  @override
  String get staffHoursSave => 'Save hours';

  @override
  String staffHoursSaved(String name) {
    return 'Saved. Customers can book $name in these hours.';
  }

  @override
  String staffHoursInvalid(String day) {
    return 'On $day the end must come after the start.';
  }

  @override
  String get loginsTitle => 'Who can sign in';

  @override
  String get loginsIntro =>
      'Managers and stylists sign in like you do: the salon code, then their own number and its one-time code.';

  @override
  String get loginsAdd => 'Add a login';

  @override
  String get loginsName => 'Name';

  @override
  String get loginsPhone => 'Their mobile number';

  @override
  String get loginsRoleOwner => 'Owner';

  @override
  String get loginsRoleManager => 'Manager';

  @override
  String get loginsRoleStylist => 'Stylist';

  @override
  String get loginsManagerHint => 'Runs the day, the menu and the team';

  @override
  String get loginsStylistHint =>
      'Sees the day and starts and finishes services';

  @override
  String get loginsSave => 'Add';

  @override
  String loginsAdded(String name) {
    return '$name can now sign in';
  }

  @override
  String get loginsCanSignIn => 'Can sign in';

  @override
  String get loginsNotYet => 'Not signed in yet';

  @override
  String get loginsSwitchedOff => 'Switched off';

  @override
  String get loginsSwitchOff => 'Switch off';

  @override
  String get loginsSwitchOn => 'Switch on';

  @override
  String get loginsNumberInUse =>
      'That number already signs in to a salon. They need that login switched off first.';

  @override
  String get loginsPlanLimit =>
      'Your plan has room for no more staff logins. Switch one off, or ask Crayora to move you to a bigger plan.';

  @override
  String get loginsBadPhone => 'That is not a valid mobile number.';

  @override
  String get loginsNameRequired => 'Enter their name.';

  @override
  String get loginsOwnLogin => 'Your own login cannot be switched off.';

  @override
  String get loginsFailed =>
      'That did not work. Check your connection and try again.';

  @override
  String get loginsSendCode => 'Send them a code';

  @override
  String loginsCodeIntro(String last4, String name) {
    return 'We sent a code to ••••$last4. Ask $name to read it out, and type it here.';
  }

  @override
  String get loginsCode => 'Their code';

  @override
  String get loginsWrongCode =>
      'That code didn\'t match. Ask them to read it again.';

  @override
  String get loginsTooManyCodes =>
      'Too many codes for this number. Wait a few minutes and try again.';

  @override
  String get loginsSendFailed =>
      'The code could not be sent. Try again in a minute.';

  @override
  String get loginsWhyCode =>
      'A login is added only for a number its owner has with them - so nobody can be signed up with someone else\'s number.';

  @override
  String homeGreetingMorning(String name) {
    return 'Good morning, $name';
  }

  @override
  String homeGreetingAfternoon(String name) {
    return 'Good afternoon, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'Good evening, $name';
  }

  @override
  String homeWithStylist(String name) {
    return 'with $name';
  }

  @override
  String dayHeaderSummary(int booked, int done) {
    return '$booked booked · $done done';
  }

  @override
  String get dayEmptyTitle => 'A quiet day so far';

  @override
  String get dayEmptyBody =>
      'Bookings and walk-ins appear here as they come in.';

  @override
  String get yourDataLoadFailed =>
      'We could not load your choices. Check your connection and try again.';

  @override
  String get addMoneyOtherAmount => 'Or type an amount';

  @override
  String get walkInChooseCustomer => 'Choose a customer';

  @override
  String get walkInChooseService => 'Choose a service';

  @override
  String get walkInPickServiceFirst =>
      'Choose a service to see the free times.';

  @override
  String get walkInNoCustomers =>
      'No customers yet. A walk-in joins first by scanning your QR code.';

  @override
  String get catalogueEmptyCanAdd =>
      'Nothing here yet. Tap Add to put the first one on the menu.';

  @override
  String get joinAgeQuestion => 'How old are you?';

  @override
  String get joinAgeAdult => '18 or older';

  @override
  String get joinAgeMinor => 'Under 18';

  @override
  String get joinGuardianIntro =>
      'Someone under 18 needs a parent or guardian to agree. Please hand the phone to them.';

  @override
  String get joinGuardianName => 'Parent or guardian\'s full name';

  @override
  String joinGuardianConfirm(String salon) {
    return 'I am this person\'s parent or guardian, and I agree to $salon keeping their details as described above.';
  }

  @override
  String get joinMinorNoOffers =>
      'Offers and visit reminders are never sent to anyone under 18.';

  @override
  String get joinAgeRequired => 'Please say whether you are 18 or older.';

  @override
  String get joinGuardianRequired =>
      'A parent or guardian must give their name and tick the box.';

  @override
  String get joinTermsLine =>
      'By continuing, you agree to the terms of service.';

  @override
  String get linkTerms => 'Terms of service';

  @override
  String get linkPrivacy => 'Privacy policy';

  @override
  String get linkRefunds => 'Refunds and cancellations';

  @override
  String get linkAbout => 'About Crayora';

  @override
  String get meLegalHeading => 'The fine print';

  @override
  String get consoleOnlyMessage =>
      'This account is a Crayora operator account. Salons are managed in the console.';

  @override
  String get consentMinorLocked => 'Not available under 18';

  @override
  String get linkLicences => 'Open-source licences';

  @override
  String get nomineeHeading => 'Someone to act for you';

  @override
  String get nomineeExplain =>
      'If you die or cannot act for yourself, the person you name here can use your rights over your data - see it, correct it or have it deleted.';

  @override
  String get nomineeNone => 'Nobody named yet.';

  @override
  String get nomineeAdd => 'Name someone';

  @override
  String get nomineeChange => 'Change';

  @override
  String get nomineeRemove => 'Remove';

  @override
  String get nomineeName => 'Their full name';

  @override
  String get nomineePhone => 'Their mobile number';

  @override
  String get nomineeRelation => 'How they are related to you (optional)';

  @override
  String get nomineeSave => 'Save';

  @override
  String get nomineeNameRequired => 'Enter their name.';

  @override
  String get nomineeInvalidPhone => 'Enter a 10-digit mobile number.';

  @override
  String get rulesBirthdayHeading => 'Birthday';

  @override
  String get rulesBirthdayOffer => 'Birthday offer';

  @override
  String get rulesBirthdayOff => 'Off';

  @override
  String get rulesBirthdayAsk => 'What do customers get on their birthday?';

  @override
  String get rulesBirthdayNote =>
      'In your words, like \"a free head massage\". Customers who added their birthday and said yes to offers get it on the day, and see it all month. You honour it at the counter - nothing is added to their wallet.';

  @override
  String get rulesBirthdayHint => 'a free head massage';

  @override
  String get rulesBirthdaySave => 'Save';

  @override
  String get rulesBirthdayTurnOff => 'Turn off';

  @override
  String get rulesBirthdaySaved => 'Birthday offer saved.';

  @override
  String get meBirthday => 'Your birthday';

  @override
  String meBirthdayAdd(String salon) {
    return 'Add it for a birthday treat from $salon';
  }

  @override
  String meBirthdayExplain(String salon) {
    return 'Only the day and month - never the year. $salon uses it for a birthday wish and offer, if you said yes to offers. Remove it any time.';
  }

  @override
  String get meBirthdayMonth => 'Month';

  @override
  String get meBirthdayDay => 'Day';

  @override
  String get meBirthdaySave => 'Save';

  @override
  String get meBirthdayRemove => 'Remove';

  @override
  String get homeBirthdayTitle => 'Happy birthday month!';

  @override
  String homeBirthdayBody(String offer) {
    return '$offer - show this at the counter.';
  }

  @override
  String get joinStepSalon => 'Salon';

  @override
  String get joinStepNumber => 'Number';

  @override
  String get joinStepCode => 'Code';

  @override
  String get joinScanSub =>
      'Fastest. It\'s on the poster or card at the counter.';

  @override
  String get joinCodeGuide =>
      'Starts with CRAY-. Ask at the counter if you can\'t find it.';

  @override
  String get joinPerkBook => 'Book your visit in a few taps';

  @override
  String get joinPerkWallet => 'Your wallet, bills and receipts in one place';

  @override
  String get joinPerkRemind => 'A reminder when you\'re due for a visit';

  @override
  String get phoneSub => 'We\'ll send a 6-digit code to this number by SMS.';

  @override
  String get phoneGuide => '10 digits, without 0 or +91 in front.';

  @override
  String get otpVerify => 'Verify';

  @override
  String get otpChangeNumber => 'Change';

  @override
  String get otpWaitingForSms =>
      'Waiting for the SMS. Your phone will ask before the app reads it.';

  @override
  String get otpFilledFromSms => 'Code filled in from your SMS.';

  @override
  String get joinedContinue => 'Let\'s go';

  @override
  String get meTileBills => 'Bills';

  @override
  String get meSectionDetails => 'Your details';

  @override
  String get meSectionActivity => 'Your activity';

  @override
  String get meSectionPrivacy => 'Privacy';

  @override
  String get meEditProfile => 'Edit profile';

  @override
  String get meEditProfileSub => 'Your name, number and language';

  @override
  String get meNoName => 'Add your name';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Sign out of this phone?';

  @override
  String get signOutBody =>
      'Your visits, wallet and bills stay safe with the salon. To come back, enter the salon code and your number again.';

  @override
  String get signOutUnsent =>
      'Some changes on this phone haven\'t been sent yet. Connect to the internet, let them send, then sign out.';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileLoadFailed =>
      'Couldn\'t load your profile. Check your connection and try again.';

  @override
  String get profileNameLabel => 'Full name';

  @override
  String get profileNameHint => 'e.g. Asha Rao';

  @override
  String profileNameHelp(String salon) {
    return 'How $salon greets you and writes your bills.';
  }

  @override
  String get profileEmailLabel => 'Email (optional)';

  @override
  String profileEmailHelp(String salon) {
    return '$salon emails your receipts and bills here. Leave it empty if you do not want them.';
  }

  @override
  String get profileEmailInvalid => 'That does not look like an email address.';

  @override
  String get profileNameLength => 'A name needs 2 to 60 characters.';

  @override
  String get profileNameInvalid =>
      'That doesn\'t look like a name. Use letters.';

  @override
  String get profileErased =>
      'Your details were erased at your request, so there is nothing to edit.';

  @override
  String get profileLanguageHelp =>
      'The app, and the salon\'s messages to you, will use it.';

  @override
  String get profileBirthdayAdd => 'Add your birthday';

  @override
  String get profileSave => 'Save changes';

  @override
  String get profileChangeNumber => 'Change';

  @override
  String get profileChangeNumberTitle => 'Change your number';

  @override
  String profileChangeNumberBody(String salon) {
    return 'Your number is how $salon knows it\'s you, so it can\'t be changed in the app. Ask for the change here: the salon will confirm it\'s you, then your account, wallet and visits move to the new number.';
  }

  @override
  String get profileOtherCorrection =>
      'Something else wrong? Ask for a correction';

  @override
  String profileCorrectionBody(String salon) {
    return 'Tell $salon what is wrong in what they hold about you. They must answer within 30 days.';
  }

  @override
  String get profileCorrectionDetail => 'What should change? (optional)';

  @override
  String get profileCorrectionDetailHint =>
      'e.g. my birthday is wrong on my bill';

  @override
  String get profileNumberDetailHint => 'e.g. a good time to call me';

  @override
  String get profileNumberRequestPrefix => 'Change of phone number';

  @override
  String get profileCorrectionSend => 'Ask for the change';

  @override
  String get homeQuickTitle => 'What would you like to do?';

  @override
  String get homeTileBirthday => 'Birthday';

  @override
  String get homeServicesTitle => 'Services';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get searchHint => 'Search haircut, facial, spa…';

  @override
  String searchNothing(String query) {
    return 'Nothing called \"$query\" here. Try another word, or see everything.';
  }

  @override
  String searchAll(int count) {
    return 'All $count services';
  }

  @override
  String searchFound(int count) {
    return '$count found';
  }

  @override
  String get moreTileWalkIn => 'Walk-in';

  @override
  String get moreTileAttention => 'Needs attention';

  @override
  String get moreSectionMenu => 'Menu and team';

  @override
  String get moreSectionSalon => 'Your salon';

  @override
  String get moreLoginsTitle => 'Who can sign in';

  @override
  String get moreLoginsSub => 'Phone numbers your team signs in with';

  @override
  String get navBookings => 'Bookings';

  @override
  String get bookingsTitle => 'My bookings';

  @override
  String get bookingsSub => 'Coming up, done and cancelled - all in one place';

  @override
  String get bookingsAll => 'All';

  @override
  String get bookingsUpcoming => 'Upcoming';

  @override
  String get bookingsDone => 'Completed';

  @override
  String get bookingsCancelled => 'Cancelled';

  @override
  String get bookingsToday => 'Today';

  @override
  String get bookingsTomorrow => 'Tomorrow';

  @override
  String bookingsInDays(int days) {
    return 'In $days days';
  }

  @override
  String get bookingsPayNow => 'Pay now';

  @override
  String get bookingsBookAgain => 'Book again';

  @override
  String get bookingsNone =>
      'No bookings yet. Your first one will show here, with everything after it.';

  @override
  String get bookingsNoneDone => 'No completed visits yet.';

  @override
  String get bookingsNoneCancelled => 'Nothing cancelled or missed.';

  @override
  String get bookingStepBooked => 'Booked';

  @override
  String get bookingStepDay => 'Your visit day';

  @override
  String get bookingStepDone => 'Done';

  @override
  String get bookingBookedTitle => 'You\'re booked!';

  @override
  String bookingBookedBody(String date, String time) {
    return 'See you on $date at $time.';
  }

  @override
  String searchFor(String name) {
    return 'Search \"$name\"';
  }

  @override
  String get homeTileSearch => 'Search';

  @override
  String get homeCategoriesTitle => 'What are you looking for?';

  @override
  String get updateAvailable => 'A new version of the app is ready.';

  @override
  String get updateNow => 'Update';

  @override
  String get updateRequiredTitle => 'Please update the app';

  @override
  String get updateRequiredBody =>
      'This version no longer works with the salon. Updating takes a minute, and your bookings, wallet and bills are all kept.';

  @override
  String get walletTopupPaused =>
      'Adding money in the app is paused for now. You can still pay at the counter.';

  @override
  String get kindHair => 'Hair';

  @override
  String get kindBeard => 'Beard';

  @override
  String get kindNails => 'Nails';

  @override
  String get kindFacial => 'Facial';

  @override
  String get kindSpa => 'Spa';

  @override
  String get kindMakeup => 'Makeup';

  @override
  String get kindColour => 'Colour';

  @override
  String get kindWax => 'Waxing';

  @override
  String get kindOther => 'More';

  @override
  String get staffDoorLink => 'Salon owner or staff? Sign in here';

  @override
  String get staffDoorBack => 'Not staff? Sign in as a customer';

  @override
  String get staffDoorTitle => 'Staff sign-in';

  @override
  String get staffDoorIntro =>
      'For the salon\'s owner, managers and stylists. Enter your salon\'s code, then the number the owner added for you.';

  @override
  String get staffPhoneTitle => 'Your work number';

  @override
  String staffPhoneSub(String salon) {
    return 'The number $salon added for your login. We\'ll text you a 6-digit code.';
  }

  @override
  String staffConfirmTitle(String salon) {
    return 'Sign in to $salon';
  }

  @override
  String get staffConfirmBody =>
      'You\'ll sign in with your staff login. If you\'re also a customer here, that is a separate account - use the customer sign-in for it.';

  @override
  String get staffNotAdded =>
      'This number isn\'t a login at this salon. Ask the owner to add it in the app, or sign in as a customer.';

  @override
  String get noticeGateTitle => 'Privacy notice and terms';

  @override
  String get noticeGateSub => 'Required - tap to open and read it to the end';

  @override
  String get noticeGateDone => 'Read and agreed';

  @override
  String get noticeEnd => 'End of the notice';

  @override
  String get noticeScrollHint => 'Scroll to the end of the notice to continue.';

  @override
  String get noticeReadAll => 'You\'ve read it all. You can tick the box now.';

  @override
  String get noticeAgree =>
      'I have read the notice and agree to the Terms of Service';

  @override
  String get noticeAgreeLocked => 'Read the notice to the end first';

  @override
  String get noticeRequired =>
      'Please open the privacy notice, read it to the end and tick the box.';

  @override
  String get startCodeTitle => 'Your start code';

  @override
  String get startCodeHow =>
      'Read it to your stylist when you sit down - they type it in to start. Only you can see it.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSystem => 'As the phone is set';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get bannersTitle => 'Banners';

  @override
  String get bannersSub => 'Pictures on your customers\' home screen';

  @override
  String get bannersAdd => 'Add banner';

  @override
  String get bannersNone =>
      'No banners yet. Add one to greet your customers with a picture.';

  @override
  String get bannersMax =>
      'You have 5 banners, the most there can be. Delete one to add another.';

  @override
  String bannersSizeTitle(int width, int height) {
    return 'Upload $width × $height pixels';
  }

  @override
  String get bannersSizeBody =>
      'A wide picture, 12:5. JPG, PNG or WebP, under 1.5 MB. Keep words and faces away from the edges.';

  @override
  String get bannersLive => 'Showing';

  @override
  String get bannersNotLive => 'Not showing';

  @override
  String get bannersEdit => 'Edit';

  @override
  String get bannersMoveUp => 'Move up';

  @override
  String get bannersMoveDown => 'Move down';

  @override
  String get bannersDelete => 'Delete';

  @override
  String get bannersDeleteAsk => 'Delete this banner?';

  @override
  String get bannersKeep => 'Keep it';

  @override
  String get bannersDeleted => 'Banner deleted';

  @override
  String get bannersTooBig =>
      'That picture is over 1.5 MB. Choose a smaller one.';

  @override
  String bannersShapeNote(int width, int height) {
    return 'This picture is $width × $height. It will be cropped to fit, as the preview shows - for a perfect fit use 1200 × 500.';
  }

  @override
  String get bannersPickFirst => 'Choose a picture first.';

  @override
  String get bannersBadDates => 'The end date must be after the start date.';

  @override
  String get bannersSaved => 'Banner saved. Customers see it within seconds.';

  @override
  String get bannersChoose => 'Tap to choose a picture';

  @override
  String get bannersChange => 'Change picture';

  @override
  String get bannersTitleLabel => 'Description (optional)';

  @override
  String get bannersTitleHint => 'e.g. Diwali makeovers';

  @override
  String get bannersTitleHelp =>
      'Read out to customers who use a screen reader.';

  @override
  String get bannersActionLabel => 'When tapped, open';

  @override
  String get bannersShow => 'Show it';

  @override
  String get bannersFromNow => 'From now';

  @override
  String bannersFrom(String date) {
    return 'From $date';
  }

  @override
  String get bannersNoEnd => 'No end date';

  @override
  String bannersUntil(String date) {
    return 'Until $date';
  }

  @override
  String get bannersClearDates => 'Clear dates';

  @override
  String get bannersSave => 'Save banner';

  @override
  String get bannerActionNone => 'Nothing';

  @override
  String get bannerActionBook => 'Book';

  @override
  String get bannerActionBookings => 'My bookings';

  @override
  String get bannerActionWallet => 'Add money';

  @override
  String get bannerActionRefer => 'Refer & Earn';

  @override
  String get bannerActionSearch => 'Search';

  @override
  String get rulesWinBackHeading => 'Win-back';

  @override
  String get rulesWinBackOffer => 'Win-back offer';

  @override
  String rulesWinBackValue(String offer, int days) {
    return '$offer · after $days days';
  }

  @override
  String get rulesWinBackAsk => 'What brings a customer back?';

  @override
  String get rulesWinBackNote =>
      'In your words, like \"20% off your next visit\". A customer who has not come back for this long - or twice their usual gap, if that is longer - gets it once, by push, if they said yes to offers. Anyone who has already booked is left alone. You honour it at the counter - nothing is added to their wallet.';

  @override
  String get rulesWinBackHint => '20% off your next visit';

  @override
  String get rulesWinBackAfter => 'Send after';

  @override
  String get rulesWinBackSaved => 'Win-back offer saved.';

  @override
  String get dashDueTitle => 'Due for a visit';

  @override
  String dashDueSummary(int due, int soon, int lapsed) {
    return '$due due · $soon this week · $lapsed lapsed';
  }

  @override
  String get dashDueEmpty => 'Nobody is due right now.';

  @override
  String get dueIntro =>
      'Customers whose usual gap is up, or nearly. A call wins more of them back than any message. Anyone who has already booked is not here.';

  @override
  String get dueStateDue => 'Due';

  @override
  String get dueStateSoon => 'This week';

  @override
  String get dueStateLapsed => 'Lapsed';

  @override
  String dueLastVisit(String date, int visits) {
    return 'Last visit $date · $visits visits';
  }

  @override
  String get dueCall => 'Call';

  @override
  String dueCallFailed(String phone) {
    return 'This phone cannot make calls. The number is $phone.';
  }

  @override
  String get dashInsightsTitle => 'What earns';

  @override
  String get dashByStylist => 'By stylist';

  @override
  String dashStylistLine(int visits, String tips) {
    return '$visits visits · tips $tips';
  }

  @override
  String get dashUnassigned => 'Not assigned';

  @override
  String get dashTopServices => 'Top services';

  @override
  String get dashTopAddOns => 'Top add-ons';

  @override
  String dashCountMoney(int count, String money) {
    return '$count · $money';
  }

  @override
  String get dashAddOnTakeUp => 'Visits with an add-on';

  @override
  String dashAddOnTakeUpValue(int part, int whole) {
    return '$part of $whole';
  }

  @override
  String get dashTopCustomers => 'Top customers';

  @override
  String get dashWinBack => 'Win-back';

  @override
  String dashWinBackValue(int sent, int returned) {
    return '$sent sent · $returned came back';
  }

  @override
  String get dashInsightsEmpty => 'Nothing completed in this period yet.';

  @override
  String get addOnGoesWith => 'Goes with';

  @override
  String get addOnGoesWithHint =>
      'Offered with the services you tick, and only those.';

  @override
  String get rateTitle => 'How was your visit?';

  @override
  String get rateBody => 'Tap a star to rate it.';

  @override
  String rateWith(String name) {
    return 'with $name';
  }

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get ratePrivate => 'Your rating goes only to the salon.';

  @override
  String get rateWhatWrong => 'What could have been better? (optional)';

  @override
  String get rateComment => 'Anything to add? (optional)';

  @override
  String get rateSend => 'Send rating';

  @override
  String get rateFailed => 'Could not send your rating. Please try again.';

  @override
  String get rateTooLate => 'This visit is too old to rate now.';

  @override
  String get rateThanksTitle => 'Thank you';

  @override
  String get rateThanksBody => 'The salon will read what you said.';

  @override
  String get rateThanksAskReview =>
      'The salon will read what you said. If you like, you can also leave a public review.';

  @override
  String get rateLeaveReview => 'Leave a public review';

  @override
  String get ratingsTitle => 'Ratings';

  @override
  String get ratingsEmpty =>
      'No ratings yet. Customers are asked after each visit.';

  @override
  String ratingsSummary(String average, int count, int low) {
    return '$average average · $count ratings · $low need a look';
  }

  @override
  String get ratingsAverage => 'Average';

  @override
  String get ratingsCount => 'Ratings';

  @override
  String get ratingsLow => '3 stars or fewer';

  @override
  String get ratingsPeriod =>
      'Last 90 days. Every customer who rates is offered your public review link, whatever they gave.';

  @override
  String get reviewLinkTitle => 'Public review link';

  @override
  String get reviewLinkNote =>
      'Your Google review link, usually. It is offered to every customer after they rate - happy or not. Leave it empty to offer none.';

  @override
  String get reviewLinkField => 'Link (https://...)';

  @override
  String get reviewLinkSaved => 'Review link saved.';

  @override
  String get reviewLinkBad => 'That does not look like an https:// link.';

  @override
  String get reviewLinkUnset => 'Not set';

  @override
  String get rulesReferralCap => 'Rewards per referrer a month';

  @override
  String get rulesReferralCapNone => 'No limit';

  @override
  String rulesReferralCapValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rewards',
      one: '1 reward',
    );
    return '$_temp0';
  }

  @override
  String get addOnPickService =>
      'Tick at least one service, or no one can book this add-on.';
}
