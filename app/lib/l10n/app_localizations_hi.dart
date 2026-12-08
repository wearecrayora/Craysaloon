// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppL10nHi extends AppL10n {
  AppL10nHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'क्रे सैलॉन';

  @override
  String get joinTitle => 'अपना सैलॉन खोजें';

  @override
  String get joinScanQr => 'सैलॉन का QR कोड स्कैन करें';

  @override
  String get joinEnterCode => 'या सैलॉन कोड डालें';

  @override
  String get joinCodeHint => 'CRAY-XXXXXX';

  @override
  String joinConfirmTitle(String salonName) {
    return 'आप $salonName से जुड़ रहे हैं';
  }

  @override
  String get joinCodeInvalid =>
      'यह कोड किसी सैलॉन से मेल नहीं खाया। जाँच कर दोबारा कोशिश करें।';

  @override
  String get joinAlreadyBound => 'यह नंबर पहले से एक सैलॉन में रजिस्टर्ड है।';

  @override
  String get phoneTitle => 'आपका मोबाइल नंबर';

  @override
  String get otpTitle => '6 अंकों का कोड डालें';

  @override
  String otpSentTo(String phone) {
    return '$phone पर भेजा गया';
  }

  @override
  String get walletBalance => 'उपलब्ध क्रेडिट';

  @override
  String walletOnlyAtSalon(String salonName) {
    return 'केवल $salonName में उपयोग योग्य। नकद नहीं निकाला जा सकता।';
  }

  @override
  String get addMoneyPaidNeverExpires =>
      'आपके द्वारा भुगतान किया गया पैसा कभी समाप्त नहीं होता।';

  @override
  String addMoneyBonusExpires(String bonus, String date) {
    return 'आपका $bonus बोनस $date को समाप्त होगा।';
  }

  @override
  String get markComplete => 'पूरा हुआ';

  @override
  String get needsAttention => 'ध्यान देने की ज़रूरत';

  @override
  String get offlineBanner =>
      'आप ऑफ़लाइन हैं। आपके बदलाव सहेज लिए गए हैं और सिंक हो जाएंगे।';

  @override
  String get retry => 'दोबारा कोशिश करें';

  @override
  String get joinContinue => 'आगे बढ़ें';

  @override
  String get joinNotThisSalon => 'यह सैलून नहीं? दूसरा कोड डालें';

  @override
  String get joinConfirmBody =>
      'आप इसी सैलून के ग्राहक बनेंगे। आपका खरीदा हुआ क्रेडिट और विज़िट इसी सैलून के साथ रहते हैं, किसी दूसरे सैलून में नहीं जाते।';

  @override
  String get joinSalonUnavailable =>
      'यह सैलून अभी साइन-इन नहीं ले पा रहा है। कृपया काउंटर पर पूछें।';

  @override
  String get joinRateLimited =>
      'बहुत बार कोशिश हो गई। कुछ मिनट रुककर दोबारा कोशिश करें।';

  @override
  String get joinOffline => 'कनेक्शन नहीं है। इंटरनेट देखकर दोबारा कोशिश करें।';

  @override
  String get joinGenericError => 'यह नहीं हो सका। कृपया दोबारा कोशिश करें।';

  @override
  String get phoneHint => '10 अंकों का मोबाइल नंबर';

  @override
  String get phoneServiceNote =>
      'बुकिंग, पेमेंट और रिमाइंडर के मैसेज सेवा का हिस्सा हैं।';

  @override
  String get phoneConsentPromotional =>
      'इस सैलून के ऑफ़र, और विज़िट का समय होने पर रिमाइंडर भी भेजें';

  @override
  String get phoneConsentWhatsapp => 'ऑफ़र WhatsApp पर भी';

  @override
  String get otpResend => 'नया कोड भेजें';

  @override
  String otpExpiresIn(int seconds) {
    return '$seconds सेकंड में खत्म';
  }

  @override
  String get otpExpired => 'यह कोड खत्म हो गया। नया कोड भेजें।';

  @override
  String otpWrongCode(String attempts) {
    return 'यह कोड मैच नहीं हुआ। $attempts बची हैं।';
  }

  @override
  String get otpAccountConflict =>
      'हम आपको साइन इन नहीं कर सके। कृपया सैलून से संपर्क करें।';

  @override
  String joinedTitle(String salonName) {
    return '$salonName में आपका स्वागत है';
  }

  @override
  String get joinedBody => 'अब आप इस सैलून के ग्राहक हैं।';

  @override
  String get joinedStaff => 'आप अपने सैलून में साइन इन हैं।';

  @override
  String get joinStart => 'मेरा कोड भेजें';

  @override
  String get homeReady => 'बुकिंग, क्रेडिट और रिमाइंडर यहीं आएंगे।';

  @override
  String shortcutTitle(String salonName) {
    return '$salonName को होम स्क्रीन पर जोड़ें';
  }

  @override
  String get shortcutBody =>
      'एक टैप में अपना सैलून खोलें। आपका फ़ोन पुष्टि करने के लिए पूछेगा।';

  @override
  String get shortcutAdd => 'होम स्क्रीन पर जोड़ें';

  @override
  String get shortcutNotNow => 'अभी नहीं';

  @override
  String get shortcutAdded => 'जुड़ गया। होम स्क्रीन पर देखिए।';

  @override
  String get scanHint => 'कैमरे को सैलॉन के QR कोड पर रखें';

  @override
  String get scanCameraUnavailable =>
      'कैमरा उपलब्ध नहीं है। आप सैलॉन कोड हाथ से भी डाल सकते हैं।';

  @override
  String get joinScanButton => 'QR कोड स्कैन करें';

  @override
  String get customersTitle => 'ग्राहक';

  @override
  String get customersSearchHint => 'नाम, या पूरा मोबाइल नंबर';

  @override
  String get customersEmpty =>
      'अभी कोई ग्राहक नहीं। वे आपका QR कोड स्कैन करके जुड़ते हैं।';

  @override
  String get customersNoMatch =>
      'कोई मैच नहीं मिला। पूरा नंबर डालें, या कम अक्षर।';

  @override
  String get customerNeverVisited => 'अभी तक नहीं आए';

  @override
  String customerLastVisit(String date) {
    return 'पिछली विज़िट $date';
  }

  @override
  String customerVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count विज़िट',
      one: '1 विज़िट',
      zero: 'कोई विज़िट नहीं',
    );
    return '$_temp0';
  }

  @override
  String customerLoyalty(String points) {
    return '$points पॉइंट';
  }

  @override
  String cachedAsOf(String time) {
    return 'इस डिवाइस से दिखाया गया, आखिरी अपडेट $time।';
  }

  @override
  String get cachedNeverLoaded =>
      'अभी लोड नहीं हुआ। एक बार कनेक्ट करके अपने ग्राहक देखें।';

  @override
  String get loadMore => 'और दिखाएं';

  @override
  String get catalogueServices => 'सेवाएं';

  @override
  String get catalogueAddOns => 'ऐड-ऑन';

  @override
  String get staffTitle => 'टीम';

  @override
  String get catalogueEmpty =>
      'अभी यहां कुछ नहीं। Crayora आपके साथ इसे सेट करता है।';

  @override
  String get inactiveLabel => 'छिपा हुआ';

  @override
  String minutesShort(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String addsMinutes(int minutes) {
    return '$minutes मिनट बढ़ाता है';
  }

  @override
  String get dayViewSoon => 'दिन का व्यू बुकिंग के साथ आएगा।';

  @override
  String get balanceReadOnly =>
      'बैलेंस टॉप-अप और विज़िट से बनता है। इसे यहां बदला नहीं जा सकता।';

  @override
  String get catalogueAdd => 'जोड़ें';

  @override
  String get serviceFormTitle => 'सेवा';

  @override
  String get addOnFormTitle => 'ऐड-ऑन';

  @override
  String get staffFormTitle => 'टीम सदस्य';

  @override
  String get fieldName => 'नाम';

  @override
  String get fieldPrice => 'दाम (₹)';

  @override
  String get fieldDuration => 'मिनट';

  @override
  String get fieldExtraMinutes => 'अतिरिक्त मिनट';

  @override
  String get fieldVisible => 'ग्राहक इसे देख सकते हैं';

  @override
  String get actionSave => 'सेव करें';

  @override
  String get actionCancel => 'रद्द करें';

  @override
  String get formNameRequired => 'नाम ज़रूरी है - ग्राहक इसे देखते हैं।';

  @override
  String get formPriceInvalid => 'दाम रुपये में डालें, जैसे 400 या 400.50।';

  @override
  String get formDurationInvalid => 'मिनट 5 से 600 के बीच डालें।';

  @override
  String get saveFailedOffline =>
      'सेव नहीं हुआ। कैटलॉग बदलने के लिए कनेक्शन ज़रूरी है।';

  @override
  String get saveFailedRefused =>
      'आपका अकाउंट कैटलॉग नहीं बदल सकता। मालिक से कहें।';

  @override
  String get saveFailed => 'सेव नहीं हुआ। दोबारा कोशिश करें।';

  @override
  String get dayTitle => 'आज';

  @override
  String get dayDone => 'हो गया';

  @override
  String get dayCancelled => 'रद्द';

  @override
  String daySyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count बदलाव सिंक होने बाकी',
      one: '1 बदलाव सिंक होना बाकी',
    );
    return '$_temp0';
  }

  @override
  String get dayCancelBooking => 'अपॉइंटमेंट रद्द करें';

  @override
  String get attentionEmpty => 'कुछ भी ध्यान देने लायक नहीं।';

  @override
  String get attentionDiscard => 'हटा दें';

  @override
  String get attentionOpComplete => 'पूरा करें';

  @override
  String get attentionOpBooking => 'नई बुकिंग';

  @override
  String get attentionOpCancel => 'रद्दीकरण';

  @override
  String get reasonSlotTaken =>
      'वह समय किसी और ने ले लिया। दूसरा समय चुनकर कोशिश करें।';

  @override
  String get reasonForbidden => 'आपका अकाउंट यह नहीं कर सकता। मालिक से कहें।';

  @override
  String get reasonNotCompletable =>
      'वह अपॉइंटमेंट पहले ही पूरा या रद्द हो चुका है।';

  @override
  String get reasonSalonUnavailable => 'सैलॉन अभी बदलाव नहीं ले पा रहा है।';

  @override
  String get reasonSalonChanged =>
      'यह उस सैलॉन के लिए था जिसमें यह फ़ोन अब साइन इन नहीं है।';

  @override
  String get reasonGeneric => 'सर्वर इसे स्वीकार नहीं कर सका।';

  @override
  String get walkInTitle => 'वॉक-इन';

  @override
  String get walkInCustomer => 'ग्राहक';

  @override
  String get walkInService => 'सेवा';

  @override
  String get walkInAddOns => 'ऐड-ऑन (वैकल्पिक)';

  @override
  String get walkInStaff => 'किसके साथ';

  @override
  String get walkInAnyStaff => 'कोई भी';

  @override
  String get walkInTime => 'समय';

  @override
  String get walkInNoSlots => 'उस दिन के लिए कोई खाली समय नहीं।';

  @override
  String get walkInBook => 'बुक करें';

  @override
  String get walkInBooked => 'बुक हो गया।';

  @override
  String get walkInQueuedOffline => 'सेव हो गया। ऑनलाइन आते ही बुक हो जाएगा।';

  @override
  String noticeHeading(String salonName) {
    return '$salonName आपके बारे में क्या जानेगा';
  }

  @override
  String get noticeItemPhone =>
      'आपका मोबाइल नंबर — लॉगिन कोड भेजने के लिए, और बुकिंग के बारे में संपर्क करने के लिए।';

  @override
  String get noticeItemVisits =>
      'आपका नाम और आपकी विज़िट — ताकि आपका इतिहास, बैलेंस और पॉइंट सही रहें।';

  @override
  String get noticeItemOptional =>
      'ईमेल (रसीदों के लिए), जन्मदिन और फ़ोटो वैकल्पिक हैं: तभी रखे जाते हैं जब आप जोड़ें या हाँ कहें, और कभी भी हटाए जा सकते हैं।';

  @override
  String noticeFiduciary(String salonName) {
    return '$salonName तय करता है कि क्या रखा जाए और क्यों। Crayora ऐप बनाता है और उनके लिए डेटा रखता है।';
  }

  @override
  String get noticeControl =>
      'आप कभी भी सहमति वापस ले सकते हैं, अपने डेटा की कॉपी माँग सकते हैं, या मिटाने के लिए कह सकते हैं — “आपका डेटा” में।';

  @override
  String get noticeContactHeading => 'सवाल या शिकायत';

  @override
  String get noticeContactNone =>
      'सैलून के काउंटर पर पूछें। जवाब न मिले तो Crayora को लिखें।';

  @override
  String get noticePolicyLink => 'पूरी प्राइवेसी पॉलिसी पढ़ें';

  @override
  String get noticeLinkFailed =>
      'इस फ़ोन में इसे खोलने वाला कुछ नहीं है। पता ऊपर लिखा है।';

  @override
  String get yourDataTitle => 'आपका डेटा';

  @override
  String get yourDataConsentsHeading => 'आपने किन बातों के लिए हाँ कहा है';

  @override
  String get yourDataRightsHeading => 'आपके अधिकार';

  @override
  String get yourDataFiduciaryHeading => 'आपका डेटा किसके पास है';

  @override
  String get consentServiceTitle => 'बुकिंग और पेमेंट के मैसेज';

  @override
  String get consentServiceLocked =>
      'यह सेवा का हिस्सा है। इन्हें रोकने के लिए अपना खाता मिटाने के लिए कहें।';

  @override
  String get consentPromotionalTitle => 'ऑफ़र और विज़िट रिमाइंडर';

  @override
  String get consentWhatsappTitle => 'WhatsApp पर ऑफ़र';

  @override
  String get consentPhotosTitle => 'पहले और बाद की फ़ोटो';

  @override
  String get consentPhotosSubtitle =>
      'ताकि सैलून आपको दिखा सके कि पिछली बार क्या किया गया था।';

  @override
  String get consentSaveFailed =>
      'यह सेव नहीं हुआ। कनेक्शन देखकर फिर कोशिश करें।';

  @override
  String get rightAccessTitle => 'मेरे डेटा की कॉपी माँगें';

  @override
  String get rightErasureTitle => 'मेरा खाता मिटाने के लिए कहें';

  @override
  String get rightGrievanceTitle => 'अपने डेटा को लेकर शिकायत दर्ज करें';

  @override
  String rightAsked(String asked, String due) {
    return '$asked को माँगा। जवाब $due तक आना चाहिए।';
  }

  @override
  String rightAnswered(String outcome) {
    return 'जवाब: $outcome';
  }

  @override
  String get rightAskedThanks =>
      'माँग दर्ज हो गई। सैलून के पास जवाब देने के लिए 30 दिन हैं।';

  @override
  String get erasureConfirmTitle => 'खाता मिटाने के लिए कहें?';

  @override
  String get erasureConfirmBody =>
      'आपका नाम, नंबर और जन्मदिन हटा दिए जाएंगे और आप लॉग आउट हो जाएंगे। पेमेंट और वॉलेट के रिकॉर्ड आपके नाम के बिना रहेंगे — सैलून को कानूनन अपने हिसाब-किताब रखने होते हैं। वॉलेट में बचा क्रेडिट इसके बाद इस्तेमाल नहीं हो सकेगा और नकद नहीं मिलेगा, इसलिए पहले उसे इस्तेमाल कर लें। यह वापस नहीं हो सकता।';

  @override
  String get erasureConfirmAction => 'हाँ, मिटाने के लिए कहें';

  @override
  String get walletTitle => 'वॉलेट';

  @override
  String get walletPaidLabel => 'भुगतान किया हुआ बैलेंस';

  @override
  String get walletBonusLabel => 'बोनस बैलेंस';

  @override
  String walletBonusExpiryNote(String amount, String date) {
    return '$amount बोनस $date को समाप्त हो जाएगा।';
  }

  @override
  String get walletAddMoney => 'पैसे जोड़ें';

  @override
  String get walletHistoryHeading => 'हाल की गतिविधि';

  @override
  String get walletHistoryEmpty =>
      'अभी कुछ नहीं। आप जो पैसे जोड़ेंगे और यहाँ खर्च करेंगे, वह इस सूची में दिखेगा।';

  @override
  String get entryTopUp => 'पैसे जोड़े गए';

  @override
  String get entryBonus => 'बोनस';

  @override
  String get entrySpend => 'सैलून में उपयोग हुआ';

  @override
  String get entryExpiry => 'बोनस समाप्त हुआ';

  @override
  String get entryReversal => 'वापस किया गया';

  @override
  String get entryReferral => 'रेफरल इनाम';

  @override
  String get entryCorrection => 'सुधार';

  @override
  String get addMoneyTitle => 'पैसे जोड़ें';

  @override
  String get addMoneyAmount => 'राशि';

  @override
  String addMoneyBonusYouGet(String bonus) {
    return 'आपको $bonus अतिरिक्त मिलेंगे।';
  }

  @override
  String get addMoneyNoBonus => 'इस राशि पर कोई बोनस नहीं।';

  @override
  String get addMoneyNotRefundable =>
      'जोड़े गए पैसे वापस नहीं होते और नकद नहीं निकाले जा सकते।';

  @override
  String get addMoneyDisclosureHeading => 'भुगतान से पहले';

  @override
  String addMoneyPay(String amount) {
    return '$amount का भुगतान करें';
  }

  @override
  String addMoneyBelowMinimum(String min) {
    return 'यहाँ कम से कम $min जोड़े जा सकते हैं।';
  }

  @override
  String get addMoneyInvalid => 'जोड़ने के लिए राशि डालें।';

  @override
  String get addMoneyUnavailable =>
      'यह सैलून अभी भुगतान नहीं ले सकता। काउंटर पर पूछें।';

  @override
  String get addMoneyCheckoutNotReady =>
      'इस वर्ज़н में ऐप से भुगतान अभी चालू नहीं है। आपके पैसे नहीं कटे हैं।';

  @override
  String get addMoneySubmitted =>
      'भुगतान भेज दिया गया। बैंक की पुष्टि होते ही आपका बैलेंस दिखेगा।';

  @override
  String get addMoneyCancelled => 'भुगतान रद्द हुआ। कुछ नहीं कटा।';

  @override
  String get addMoneyFailed => 'यह भुगतान पूरा नहीं हुआ। कुछ नहीं कटा।';

  @override
  String get referTitle => 'रेफ़र करें, कमाएँ';

  @override
  String referHeadline(String referred, String referrer) {
    return '$referred दिलाएँ, $referrer पाएँ';
  }

  @override
  String referHowItWorks(String salonName) {
    return 'अपना कोड शेयर करें। जब आपका दोस्त $salonName से जुड़कर अपनी पहली विज़िट का भुगतान कर लेगा, तब दोनों को वॉलेट में क्रेडिट मिलेगा।';
  }

  @override
  String get referYourCode => 'आपका कोड';

  @override
  String get referCopy => 'कॉपी करें';

  @override
  String get referCopied => 'कॉपी हो गया';

  @override
  String get referShare => 'शेयर करें';

  @override
  String referWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दोस्त जुड़े हैं, अभी आए नहीं',
      one: '1 दोस्त जुड़ा है, अभी आया नहीं',
      zero: 'कोई पहली विज़िट के इंतज़ार में नहीं',
    );
    return '$_temp0';
  }

  @override
  String get referEarnedNone => 'अभी कुछ नहीं कमाया।';

  @override
  String referEarned(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दोस्त आ चुके हैं। आपने $amount कमाए।',
      one: '1 दोस्त आ चुका है। आपने $amount कमाए।',
    );
    return '$_temp0';
  }

  @override
  String referNotCash(String salonName) {
    return 'रेफ़रल क्रेडिट केवल $salonName में उपयोग होता है और नकद नहीं निकाला जा सकता।';
  }

  @override
  String get referClaimTitle => 'क्या आपको किसी ने बुलाया है?';

  @override
  String get referClaimHint => 'दोस्त का कोड डालें';

  @override
  String get referClaimAction => 'कोड लगाएँ';

  @override
  String get referClaimed =>
      'कोड लग गया। पहली भुगतान की गई विज़िट के बाद दोनों को क्रेडिट मिलेगा।';

  @override
  String get referClaimUnknown => 'यह कोड इस सैलून का नहीं है।';

  @override
  String get referClaimSelf => 'यह आपका अपना कोड है।';

  @override
  String get referClaimAlready =>
      'आपके खाते पर पहले से एक दोस्त का कोड लगा है।';

  @override
  String get referClaimNotNew =>
      'रेफ़रल कोड पहली विज़िट के लिए होते हैं, और आप पहले आ चुके हैं।';

  @override
  String get dashTitle => 'डैशबोर्ड';

  @override
  String get dashToday => 'आज';

  @override
  String get dashRevenue => 'कमाई';

  @override
  String get dashCompleted => 'पूरी विज़िट';

  @override
  String get dashAvgBill => 'औसत बिल';

  @override
  String get dashNoAverage => '—';

  @override
  String get dashBookings => 'बुकिंग';

  @override
  String dashCancelledNoShow(int cancelled, int noShow) {
    return '$cancelled रद्द · $noShow नहीं आए';
  }

  @override
  String get dashThisMonth => 'इस महीने';

  @override
  String get dashNewRepeat => 'नए / लौटे';

  @override
  String get dashWalletCollected => 'वॉलेट टॉप-अप';

  @override
  String get dashOutstanding => 'ग्राहकों के पास क्रेडिट';

  @override
  String get dashOutstandingNote =>
      'केवल दिखाया जाता है, बदला नहीं जा सकता। बैलेंस केवल टॉप-अप और विज़िट से बदलता है।';

  @override
  String get dashBinds => 'नए ग्राहक जुड़े';

  @override
  String get dashMessagingTitle => 'रिमाइंडर: खर्च और नतीजा';

  @override
  String get dashSpend => 'मैसेज पर खर्च';

  @override
  String dashRemindersSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count रिमाइंडर भेजे',
      one: '1 रिमाइंडर भेजा',
    );
    return '$_temp0';
  }

  @override
  String dashReminderBookings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'रिमाइंडर से $count बुकिंग',
      one: 'रिमाइंडर से 1 बुकिंग',
    );
    return '$_temp0';
  }

  @override
  String dashPushSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मैसेज ऐप नोटिफिकेशन से मुफ़्त गए',
      one: '1 मैसेज ऐप नोटिफिकेशन से मुफ़्त गया',
    );
    return '$_temp0';
  }

  @override
  String get dashCohortTitle => 'क्या ग्राहक लौटते हैं?';

  @override
  String get dashCohortAxis => '% जो लौटे';

  @override
  String get dashCohortWallet => 'वॉलेट वाले';

  @override
  String get dashCohortNoWallet => 'बिना वॉलेट';

  @override
  String dashCohortWithin(int days) {
    return '$days दिन में';
  }

  @override
  String get dashCohortNotYet => 'अभी नहीं';

  @override
  String dashCohortN(int n) {
    return 'n = $n';
  }

  @override
  String get dashCohortEmpty => 'पहली विज़िट के बाद यहाँ समूह दिखेंगे।';

  @override
  String get dashCohortTable => 'यही आँकड़े';

  @override
  String get dashCohortMonth => 'जुड़े';

  @override
  String get dashCohortGroup => 'समूह';

  @override
  String get dashDrift =>
      'कुछ पुराने आँकड़े रिकॉर्ड से मेल नहीं खाते और उनकी जाँच हो रही है।';

  @override
  String get payTake => 'भुगतान लें';

  @override
  String get payPaid => 'भुगतान हो गया';

  @override
  String get payPartial => 'आंशिक भुगतान';

  @override
  String get paySheetTitle => 'भुगतान लें';

  @override
  String get payUseWallet => 'पहले ग्राहक का वॉलेट इस्तेमाल करें';

  @override
  String paySplit(String wallet, String counter) {
    return 'वॉलेट से $wallet। $counter लें।';
  }

  @override
  String payCollectAll(String amount) {
    return '$amount लें।';
  }

  @override
  String get payNoQuote =>
      'कनेक्शन नहीं है, इसलिए वॉलेट बैलेंस जाँचा नहीं जा सकता। पूरी राशि लें, या वॉलेट के लिए ऑनलाइन होने तक रुकें।';

  @override
  String get payMethod => 'बाकी भुगतान';

  @override
  String get payCash => 'नकद';

  @override
  String get payUpi => 'UPI';

  @override
  String get payCard => 'कार्ड';

  @override
  String get payRecord => 'भुगतान दर्ज करें';

  @override
  String get payQueued =>
      'भुगतान दर्ज हो गया। सर्वर तक पहुँचने पर यह भुगतान हुआ दिखेगा।';

  @override
  String get startTitle => 'शुरू करें';

  @override
  String get startAskForCode => 'ग्राहक से उनके ऐप का 4 अंकों वाला कोड माँगें।';

  @override
  String get startWithCode => 'इस कोड से शुरू करें';

  @override
  String startWrongCode(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'यह उनका कोड नहीं है। $count कोशिशें बाकी।',
      one: 'यह उनका कोड नहीं है। 1 कोशिश बाकी।',
    );
    return '$_temp0';
  }

  @override
  String get startLocked =>
      'बहुत गलत कोशिशें हुईं, इसलिए कोड बंद है। बिना कोड शुरू करें - मालिक को कारण दिखेगा।';

  @override
  String get startNoCodeIssued =>
      'उन्होंने ऐप में यह बुकिंग अभी नहीं खोली, इसलिए कोड नहीं है। खोलने को कहें, या बिना कोड शुरू करें।';

  @override
  String get startNotStartable =>
      'यह बुकिंग शुरू नहीं हो सकती - यह पूरी या रद्द हो चुकी है।';

  @override
  String get startOffline =>
      'कनेक्शन नहीं है, इसलिए कोड जाँचा नहीं जा सकता। बिना कोड शुरू कर सकते हैं - मालिक को कारण दिखेगा।';

  @override
  String get startNoAppExplained =>
      'इस ग्राहक के पास ऐप नहीं है, इसलिए कोड नहीं है। बिना कोड शुरू करें - मालिक को दिखेगा।';

  @override
  String get startWithoutExplained =>
      'बिना कोड शुरू करना ठीक है। यह कारण के साथ मालिक के लिए दर्ज होता है।';

  @override
  String get startWithoutCode => 'बिना कोड शुरू करें';

  @override
  String get dayInProgress => 'चल रहा है';

  @override
  String get payCounterRequested => 'काउंटर पर भुगतान';

  @override
  String get visitToday => 'आज की आपकी विज़िट';

  @override
  String get visitInProgress => 'आपकी सर्विस चल रही है।';

  @override
  String get visitShowCode => 'बैठने पर यह कोड अपने स्टाइलिस्ट को दिखाएँ।';

  @override
  String visitCodeSemantics(String digits) {
    return 'आपका शुरुआती कोड: $digits';
  }

  @override
  String get billReady => 'आपका बिल तैयार है';

  @override
  String get billCounterSaid => 'आपने काउंटर पर भुगतान करने को कहा है।';

  @override
  String get billPay => 'बिल भरें';

  @override
  String billToPay(String amount) {
    return 'भुगतान: $amount';
  }

  @override
  String get payHowTitle => 'आप भुगतान कैसे करना चाहेंगे?';

  @override
  String get payOptWallet => 'वॉलेट';

  @override
  String payOptWalletAll(String amount, String balance) {
    return 'अपने $balance के बैलेंस से $amount भरें।';
  }

  @override
  String payOptWalletPart(String wallet, String rest) {
    return 'वॉलेट के पूरे $wallet इस्तेमाल करें, फिर बाकी $rest UPI से या काउंटर पर भरें।';
  }

  @override
  String payWalletBreakdown(String paid, String bonus) {
    return 'इसमें $paid आपके जमा किए हुए और $bonus बोनस है।';
  }

  @override
  String get payOptUpi => 'UPI';

  @override
  String payOptUpiBody(String amount) {
    return 'किसी भी UPI ऐप से $amount भरें।';
  }

  @override
  String get payOptCounter => 'काउंटर पर';

  @override
  String payOptCounterBody(String amount) {
    return 'रिसेप्शन पर नकद या कार्ड से $amount भरें।';
  }

  @override
  String payRestTitle(String amount) {
    return '$amount भरना बाकी है';
  }

  @override
  String get payRestHow =>
      'आपका वॉलेट इस्तेमाल हो गया। बाकी का भुगतान कैसे करना चाहेंगे?';

  @override
  String get billingReadOnlyTitle => 'अभी सिर्फ़ देखा जा सकता है';

  @override
  String billingReadOnlyGrace(String date) {
    return 'आपकी सदस्यता का भुगतान बाकी है, इसलिए अभी कुछ नया दर्ज नहीं हो सकता - न बुकिंग, न शुरुआत, न भुगतान। सब कुछ देखा जा सकता है। निलंबन से बचने के लिए $date से पहले Crayora को भुगतान करें।';
  }

  @override
  String get billingReadOnlySuspended =>
      'आपकी सदस्यता निलंबित है, इसलिए कुछ नया दर्ज नहीं हो सकता। कुछ भी मिटाया नहीं गया है। भुगतान करके आगे बढ़ने के लिए Crayora से संपर्क करें।';

  @override
  String get billingReadOnlyStaff =>
      'सैलून अभी कुछ नया दर्ज नहीं कर सकता - न बुकिंग, न शुरुआत, न भुगतान। मालिक इसे सुलझा रहे हैं।';

  @override
  String get billingReadOnlyOther =>
      'यह सैलून अभी बदलाव दर्ज नहीं कर सकता। Crayora से संपर्क करें।';

  @override
  String get billAlreadyPaid => 'यह बिल पहले से भरा है।';

  @override
  String get billPaidFromWallet => 'वॉलेट से भुगतान हो गया।';

  @override
  String get billUpiSent =>
      'भुगतान भेज दिया गया। बैंक की पुष्टि होते ही बिल भरा हुआ दिखेगा।';

  @override
  String get billCounterTold =>
      'काउंटर को पता है। पैसे लेने पर आपका बिल भरा हुआ दिखेगा।';

  @override
  String get navHome => 'होम';

  @override
  String get navBook => 'बुक करें';

  @override
  String get navMe => 'मैं';

  @override
  String get homeGreetingNoName => 'फिर से स्वागत है';

  @override
  String homeNextDueService(String service, String date) {
    return 'आपकी अगली $service लगभग $date को होनी है';
  }

  @override
  String homeNextDue(String date) {
    return 'आपकी अगली विज़िट लगभग $date को है';
  }

  @override
  String get homeBookNow => 'अभी बुक करें';

  @override
  String get homeNextBooking => 'आपकी अगली बुकिंग';

  @override
  String get homeWalletUnavailable =>
      'आपका बैलेंस लोड नहीं हो सका। दोबारा कोशिश के लिए नीचे खींचें।';

  @override
  String get walletView => 'वॉलेट देखें';

  @override
  String get referSubtitle => 'दोस्त को बुलाएँ, दोनों को क्रेडिट';

  @override
  String bookStep(int step, int total) {
    return 'चरण $step / $total';
  }

  @override
  String get bookChooseService => 'सेवा चुनें';

  @override
  String get bookOther => 'अन्य';

  @override
  String get bookNoServices => 'अभी बुकिंग के लिए कोई सेवा उपलब्ध नहीं है।';

  @override
  String get bookAddOnsTitle => 'कुछ और जोड़ें?';

  @override
  String get bookAddOnsHint => 'वैकल्पिक। जब तक आप न चुनें, कुछ नहीं जुड़ता।';

  @override
  String get bookStylistTime => 'स्टाइलिस्ट और समय';

  @override
  String get bookStylist => 'स्टाइलिस्ट';

  @override
  String get bookAnyone => 'कोई भी';

  @override
  String get bookDate => 'तारीख';

  @override
  String get bookNoTimes => 'इस दिन कोई समय खाली नहीं है।';

  @override
  String get bookTimesFailed =>
      'खाली समय लोड नहीं हो सके। अपना कनेक्शन जाँचें।';

  @override
  String get bookTotal => 'कुल';

  @override
  String bookMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String get bookContinue => 'आगे बढ़ें';

  @override
  String get bookReview => 'अपनी बुकिंग जाँचें';

  @override
  String get bookService => 'सेवा';

  @override
  String get bookAddOns => 'ऐड-ऑन';

  @override
  String get bookNone => 'कोई नहीं';

  @override
  String get bookDateTime => 'तारीख और समय';

  @override
  String get bookTakesAbout => 'लगभग समय';

  @override
  String get bookPayAfter => 'भुगतान विज़िट के बाद - वॉलेट, UPI या काउंटर पर।';

  @override
  String get bookChangeHint =>
      'शुरू होने तक आप यह बुकिंग ऐप में रद्द कर सकते हैं।';

  @override
  String get bookConfirm => 'बुकिंग पक्की करें';

  @override
  String get bookSlotTaken =>
      'यह समय अभी-अभी किसी और ने ले लिया। कृपया दूसरा चुनें।';

  @override
  String get bookFailed => 'बुकिंग नहीं हो सकी। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String bookDone(String date) {
    return 'बुक हो गया। $date को मिलते हैं।';
  }

  @override
  String get bookingTitle => 'आपकी बुकिंग';

  @override
  String get bookingBooked => 'बुक है';

  @override
  String get bookingInProgress => 'सेवा जारी है';

  @override
  String get bookingCancelledStatus => 'रद्द';

  @override
  String get bookingCancel => 'बुकिंग रद्द करें';

  @override
  String get bookingCancelAsk => 'यह बुकिंग रद्द करें?';

  @override
  String get bookingCancelBody =>
      'समय सैलून को वापस मिल जाएगा। कुछ भुगतान नहीं हुआ है, इसलिए कुछ लौटाना नहीं है।';

  @override
  String get bookingKeep => 'रहने दें';

  @override
  String get bookingCancelled => 'बुकिंग रद्द हो गई।';

  @override
  String get bookingCancelFailed =>
      'रद्द नहीं हो सकी। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String get bookingNotFound => 'यह बुकिंग नहीं मिली।';

  @override
  String withStylist(String name) {
    return '$name के साथ';
  }

  @override
  String get historyPaid => 'भुगतान हो गया';

  @override
  String get historyUnpaid => 'अभी भुगतान नहीं हुआ';

  @override
  String get meTitle => 'मैं';

  @override
  String get meName => 'नाम';

  @override
  String get mePhone => 'फ़ोन';

  @override
  String get meLanguage => 'भाषा';

  @override
  String get meYourDataSub => 'कॉपी, मिटाना, और किससे पूछें';

  @override
  String get meAppBy => 'ऐप: Crayora';

  @override
  String get developedByCrayora => 'Crayora द्वारा विकसित';

  @override
  String get developedByBefore => '';

  @override
  String get developedByAfter => 'द्वारा विकसित';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageHindi => 'हिन्दी';

  @override
  String get languageHinglish => 'Hinglish';

  @override
  String get bookingMissed => 'छूट गई';

  @override
  String get homeFirstVisit => 'अपनी पहली विज़िट बुक करें';

  @override
  String get joinIntro =>
      'जुड़ते ही आपके सैलून का ऐप खुल जाएगा। कोड काउंटर पर रखे कार्ड पर है।';

  @override
  String get homeBookAgain => 'अपनी अगली विज़िट बुक करें';

  @override
  String get docsTitle => 'रसीदें और बिल';

  @override
  String get docsSub => 'हर टॉप-अप और हर भुगतान की गई विज़िट के लिए';

  @override
  String get docsEmpty =>
      'अभी कुछ नहीं। पैसे जोड़ने पर रसीद और विज़िट का भुगतान करने पर बिल यहाँ दिखेगा।';

  @override
  String get docsFailed => 'आपकी रसीदें और बिल लोड नहीं हो सके।';

  @override
  String get docReceipt => 'रसीद';

  @override
  String get docReceiptNote =>
      'यह आपके वॉलेट में जोड़े गए क्रेडिट की रसीद है। यह टैक्स इनवॉइस नहीं है।';

  @override
  String get docTaxInvoice => 'टैक्स इनवॉइस';

  @override
  String get docBillOfSupply => 'बिल ऑफ़ सप्लाई';

  @override
  String get docNumber => 'संख्या';

  @override
  String get docDate => 'तारीख';

  @override
  String get docAmountPaid => 'भुगतान की गई राशि';

  @override
  String get docBonusAdded => 'जोड़ा गया बोनस क्रेडिट';

  @override
  String get docAdjustment => 'समायोजन';

  @override
  String get docTaxable => 'कर योग्य मूल्य';

  @override
  String docCgst(String rate) {
    return 'CGST $rate';
  }

  @override
  String docSgst(String rate) {
    return 'SGST $rate';
  }

  @override
  String get docTotal => 'कुल';

  @override
  String docGstin(String gstin) {
    return 'GSTIN $gstin';
  }

  @override
  String get docPaidWith => 'भुगतान का तरीका';

  @override
  String get docPaidWallet => 'वॉलेट';

  @override
  String get docPaidBonus => 'बोनस क्रेडिट';

  @override
  String get docPaidOther => 'UPI या काउंटर पर';

  @override
  String get docNoGst => 'कोई GST नहीं लगा।';

  @override
  String get moreTitle => 'और';

  @override
  String get moreServicesSub => 'कीमतें, समय, और मेन्यू में क्या है';

  @override
  String get moreAddOnsSub =>
      'ग्राहक जो अतिरिक्त चुन सकते हैं - कभी पहले से चुने नहीं';

  @override
  String get moreTeamSub => 'यहाँ कौन काम करता है';

  @override
  String get rulesTitle => 'नियम';

  @override
  String get moreRulesSub => 'वॉलेट बोनस, रेफ़र करें, रिमाइंडर';

  @override
  String get hoursTitle => 'समय';

  @override
  String get moreHoursSub => 'सैलून कब खुला है';

  @override
  String get billingTitle => 'बिलिंग';

  @override
  String get moreBillingSub => 'Crayora के साथ आपका प्लान';

  @override
  String get profileTitle => 'सैलून प्रोफ़ाइल';

  @override
  String get moreProfileSub => 'नाम, संपर्क, GST और प्राइवेसी संपर्क';

  @override
  String get rulesFooter =>
      'बोनस क्रेडिट कितने दिन चले, यह आप तय करते हैं। बाकी नियम Crayora आपके साथ तय करता है - बदलने के लिए अपने Crayora संपर्क से कहें।';

  @override
  String get rulesBonus => 'बोनस';

  @override
  String rulesBonusValue(String bonus, String every) {
    return 'हर $every पर $bonus';
  }

  @override
  String get rulesNone => 'कोई नहीं';

  @override
  String get rulesSmallestTopup => 'सबसे छोटा टॉप-अप';

  @override
  String get rulesBonusLasts => 'बोनस कितने दिन चलता है';

  @override
  String rulesDays(int days) {
    return '$days दिन';
  }

  @override
  String get rulesPaidCredit => 'भुगतान किया गया क्रेडिट';

  @override
  String get rulesNeverExpires => 'कभी ख़त्म नहीं होता';

  @override
  String get rulesReferrer => 'बुलाने वाले ग्राहक को';

  @override
  String get rulesFriend => 'जुड़ने वाले दोस्त को';

  @override
  String get rulesReferralWhen =>
      'दोस्त की पहली विज़िट पूरी होने और भुगतान होने के बाद ही मिलता है।';

  @override
  String get rulesReminders => 'रिमाइंडर';

  @override
  String get rulesRemindAfter => 'ग्राहकों को याद दिलाएँ';

  @override
  String get rulesCancellation => 'रद्द करने की नीति';

  @override
  String get hoursFooter =>
      'ग्राहक सिर्फ़ किसी स्टाइलिस्ट के काम के समय में बुक कर सकते हैं, छुट्टी के दिन कभी नहीं।';

  @override
  String get hoursNotSet => 'आपका समय अभी दर्ज नहीं है।';

  @override
  String get hoursClosed => 'बंद';

  @override
  String get billingActive => 'सक्रिय';

  @override
  String get billingGrace => 'भुगतान बकाया - केवल देखने के लिए';

  @override
  String get billingSuspended => 'निलंबित';

  @override
  String get billingClosing => 'बंद हो रहा है';

  @override
  String get billingUnbilled => 'अभी बिल नहीं हुआ';

  @override
  String get billingFooter =>
      'Crayora आपसे ऐप का बिल लेता है। आपके ग्राहकों का भुगतान आपके अपने खाते में जाता है, Crayora को कभी नहीं।';

  @override
  String get billingPlan => 'प्लान';

  @override
  String get billingStatus => 'स्थिति';

  @override
  String get billingMonthly => 'मासिक';

  @override
  String get billingYearly => 'वार्षिक';

  @override
  String get billingPaidUntil => 'कब तक भुगतान है';

  @override
  String get profileFooter =>
      'आपका लोगो, रंग और फ़ॉन्ट Crayora के साथ तय होते हैं। बदलने के लिए अपने Crayora संपर्क से कहें।';

  @override
  String get profileLegalName => 'कानूनी नाम';

  @override
  String get profileAddress => 'पता';

  @override
  String get profileEmail => 'ईमेल';

  @override
  String get profileNoGst => 'पंजीकृत नहीं';

  @override
  String get profilePrivacyContact => 'प्राइवेसी संपर्क';

  @override
  String get rulesNever => 'कभी ख़त्म नहीं होता';

  @override
  String get rulesExpiryAsk => 'बोनस क्रेडिट कितने दिन चले?';

  @override
  String get rulesExpiryNote =>
      'यह अब से दिए जाने वाले बोनस पर लागू होगा। पहले दिया गया बोनस अपनी तारीख़ रखेगा। भुगतान किया गया क्रेडिट कभी ख़त्म नहीं होता।';

  @override
  String rulesExpirySaved(String lasts) {
    return 'सहेजा गया। नया बोनस: $lasts।';
  }

  @override
  String get rulesSaveFailed =>
      'सहेजा नहीं जा सका। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String get hoursBookable => 'ग्राहक कब बुक कर सकते हैं';

  @override
  String get hoursNoneSet =>
      'अभी किसी स्टाइलिस्ट का काम का समय तय नहीं है, इसलिए ग्राहक बुक नहीं कर सकते। टीम में हर स्टाइलिस्ट का हफ़्ता तय करें।';

  @override
  String get hoursSetUnderTeam => 'टीम में समय तय करें';

  @override
  String get hoursHolidays => 'छुट्टियाँ और अवकाश';

  @override
  String get hoursNoHolidays => 'आगे कोई छुट्टी या अवकाश नहीं है।';

  @override
  String get hoursAddHoliday => 'छुट्टी जोड़ें';

  @override
  String get hoursSalonClosed => 'सैलून बंद';

  @override
  String get hoursRemove => 'हटाएँ';

  @override
  String get hoursHolidayReason => 'कारण (वैकल्पिक)';

  @override
  String get hoursHolidayAdd => 'सैलून बंद करें';

  @override
  String get hoursHolidayAdded =>
      'छुट्टी जुड़ गई। उस समय कोई बुकिंग नहीं दिखाई जाएगी।';

  @override
  String get hoursSaveFailed =>
      'सहेजा नहीं जा सका। कनेक्शन जाँचकर फिर कोशिश करें।';

  @override
  String get staffHoursTitle => 'काम का समय';

  @override
  String get staffHoursNone => 'समय तय नहीं - बुक नहीं हो सकते';

  @override
  String staffHoursFor(String name) {
    return '$name का हफ़्ता';
  }

  @override
  String get staffHoursNote =>
      'ग्राहक इस स्टाइलिस्ट को सिर्फ़ इसी समय में बुक कर सकते हैं।';

  @override
  String get staffHoursDayOff => 'छुट्टी';

  @override
  String get staffHoursSave => 'समय सहेजें';

  @override
  String staffHoursSaved(String name) {
    return 'सहेजा गया। ग्राहक $name को इस समय में बुक कर सकते हैं।';
  }

  @override
  String staffHoursInvalid(String day) {
    return '$day को समाप्ति का समय शुरुआत के बाद होना चाहिए।';
  }

  @override
  String get loginsTitle => 'कौन साइन इन कर सकता है';

  @override
  String get loginsIntro =>
      'मैनेजर और स्टाइलिस्ट आपकी तरह साइन इन करते हैं: सैलून कोड, फिर अपना नंबर और उस पर आया कोड।';

  @override
  String get loginsAdd => 'लॉगिन जोड़ें';

  @override
  String get loginsName => 'नाम';

  @override
  String get loginsPhone => 'उनका मोबाइल नंबर';

  @override
  String get loginsRoleOwner => 'मालिक';

  @override
  String get loginsRoleManager => 'मैनेजर';

  @override
  String get loginsRoleStylist => 'स्टाइलिस्ट';

  @override
  String get loginsManagerHint => 'दिन का काम, मेन्यू और टीम संभालते हैं';

  @override
  String get loginsStylistHint =>
      'दिन देखते हैं और सर्विस शुरू और पूरी करते हैं';

  @override
  String get loginsSave => 'जोड़ें';

  @override
  String loginsAdded(String name) {
    return '$name अब साइन इन कर सकते हैं';
  }

  @override
  String get loginsCanSignIn => 'साइन इन कर सकते हैं';

  @override
  String get loginsNotYet => 'अभी साइन इन नहीं किया';

  @override
  String get loginsSwitchedOff => 'बंद है';

  @override
  String get loginsSwitchOff => 'बंद करें';

  @override
  String get loginsSwitchOn => 'चालू करें';

  @override
  String get loginsNumberInUse =>
      'यह नंबर पहले से किसी सैलून में साइन इन करता है। पहले वह लॉगिन बंद करवाना होगा।';

  @override
  String get loginsPlanLimit =>
      'आपके प्लान में और स्टाफ़ लॉगिन की जगह नहीं है। कोई एक लॉगिन बंद करें, या बड़े प्लान के लिए Crayora से कहें।';

  @override
  String get loginsBadPhone => 'यह सही मोबाइल नंबर नहीं है।';

  @override
  String get loginsNameRequired => 'उनका नाम लिखें।';

  @override
  String get loginsOwnLogin => 'आपका अपना लॉगिन बंद नहीं किया जा सकता।';

  @override
  String get loginsFailed => 'यह नहीं हुआ। इंटरनेट देखें और फिर से कोशिश करें।';

  @override
  String get loginsSendCode => 'उन्हें कोड भेजें';

  @override
  String loginsCodeIntro(String last4, String name) {
    return 'हमने ••••$last4 पर कोड भेजा है। $name से कोड पढ़कर बताने को कहें, और यहाँ लिखें।';
  }

  @override
  String get loginsCode => 'उनका कोड';

  @override
  String get loginsWrongCode =>
      'यह कोड मैच नहीं हुआ। उनसे फिर से पढ़कर बताने को कहें।';

  @override
  String get loginsTooManyCodes =>
      'इस नंबर पर बहुत सारे कोड भेजे जा चुके हैं। कुछ मिनट रुककर फिर कोशिश करें।';

  @override
  String get loginsSendFailed =>
      'कोड नहीं भेजा जा सका। एक मिनट बाद फिर कोशिश करें।';

  @override
  String get loginsWhyCode =>
      'लॉगिन सिर्फ़ उसी नंबर के लिए जुड़ता है जो उस व्यक्ति के पास है - ताकि कोई किसी और के नंबर से न जोड़ा जाए।';

  @override
  String homeGreetingMorning(String name) {
    return 'सुप्रभात, $name';
  }

  @override
  String homeGreetingAfternoon(String name) {
    return 'शुभ दोपहर, $name';
  }

  @override
  String homeGreetingEvening(String name) {
    return 'शुभ संध्या, $name';
  }

  @override
  String homeWithStylist(String name) {
    return '$name के साथ';
  }

  @override
  String dayHeaderSummary(int booked, int done) {
    return '$booked बुक · $done पूरे';
  }

  @override
  String get dayEmptyTitle => 'अभी तक दिन शांत है';

  @override
  String get dayEmptyBody => 'बुकिंग और वॉक-इन आते ही यहाँ दिखेंगे।';

  @override
  String get yourDataLoadFailed =>
      'आपकी पसंद लोड नहीं हो सकी। इंटरनेट जाँचें और फिर कोशिश करें।';

  @override
  String get addMoneyOtherAmount => 'या रकम लिखें';

  @override
  String get walkInChooseCustomer => 'ग्राहक चुनें';

  @override
  String get walkInChooseService => 'सेवा चुनें';

  @override
  String get walkInPickServiceFirst => 'खाली समय देखने के लिए सेवा चुनें।';

  @override
  String get walkInNoCustomers =>
      'अभी कोई ग्राहक नहीं। वॉक-इन ग्राहक पहले आपका QR कोड स्कैन करके जुड़ें।';

  @override
  String get catalogueEmptyCanAdd =>
      'अभी यहां कुछ नहीं। मेन्यू में पहला जोड़ने के लिए Add दबाएँ।';

  @override
  String get joinAgeQuestion => 'आपकी उम्र क्या है?';

  @override
  String get joinAgeAdult => '18 या उससे ज़्यादा';

  @override
  String get joinAgeMinor => '18 से कम';

  @override
  String get joinGuardianIntro =>
      '18 से कम उम्र वालों के लिए माता-पिता या अभिभावक की सहमति ज़रूरी है। कृपया फ़ोन उन्हें दें।';

  @override
  String get joinGuardianName => 'माता-पिता या अभिभावक का पूरा नाम';

  @override
  String joinGuardianConfirm(String salon) {
    return 'मैं इनका माता-पिता या अभिभावक हूँ, और मैं सहमत हूँ कि $salon ऊपर बताए अनुसार इनकी जानकारी रखे।';
  }

  @override
  String get joinMinorNoOffers =>
      '18 से कम उम्र वालों को ऑफ़र और विज़िट रिमाइंडर कभी नहीं भेजे जाते।';

  @override
  String get joinAgeRequired =>
      'कृपया बताएँ कि आपकी उम्र 18 या उससे ज़्यादा है या नहीं।';

  @override
  String get joinGuardianRequired =>
      'माता-पिता या अभिभावक अपना नाम लिखें और बॉक्स पर टिक करें।';

  @override
  String get joinTermsLine => 'आगे बढ़कर आप सेवा की शर्तों से सहमत होते हैं।';

  @override
  String get linkTerms => 'सेवा की शर्तें';

  @override
  String get linkPrivacy => 'गोपनीयता नीति';

  @override
  String get linkRefunds => 'रिफ़ंड और रद्द करना';

  @override
  String get linkAbout => 'Crayora के बारे में';

  @override
  String get meLegalHeading => 'नियम और नीतियाँ';

  @override
  String get consoleOnlyMessage =>
      'यह Crayora ऑपरेटर खाता है। सैलून कंसोल में संभाले जाते हैं।';

  @override
  String get consentMinorLocked => '18 से कम उम्र के लिए उपलब्ध नहीं';

  @override
  String get linkLicences => 'ओपन-सोर्स लाइसेंस';

  @override
  String get nomineeHeading => 'आपकी ओर से काम करने वाला व्यक्ति';

  @override
  String get nomineeExplain =>
      'अगर आपकी मृत्यु हो जाए या आप ख़ुद कुछ न कर सकें, तो यहाँ जिसका नाम आप देंगे, वह आपके डेटा पर आपके अधिकारों का इस्तेमाल कर सकता है - उसे देखना, सुधारना या मिटवाना।';

  @override
  String get nomineeNone => 'अभी किसी का नाम नहीं दिया।';

  @override
  String get nomineeAdd => 'किसी का नाम दें';

  @override
  String get nomineeChange => 'बदलें';

  @override
  String get nomineeRemove => 'हटाएँ';

  @override
  String get nomineeName => 'उनका पूरा नाम';

  @override
  String get nomineePhone => 'उनका मोबाइल नंबर';

  @override
  String get nomineeRelation => 'आपसे उनका रिश्ता (वैकल्पिक)';

  @override
  String get nomineeSave => 'सहेजें';

  @override
  String get nomineeNameRequired => 'उनका नाम लिखें।';

  @override
  String get nomineeInvalidPhone => '10 अंकों का मोबाइल नंबर लिखें।';

  @override
  String get rulesBirthdayHeading => 'जन्मदिन';

  @override
  String get rulesBirthdayOffer => 'जन्मदिन ऑफ़र';

  @override
  String get rulesBirthdayOff => 'बंद';

  @override
  String get rulesBirthdayAsk => 'ग्राहकों को उनके जन्मदिन पर क्या मिलता है?';

  @override
  String get rulesBirthdayNote =>
      'अपने शब्दों में, जैसे \"मुफ़्त हेड मसाज\"। जिन ग्राहकों ने अपना जन्मदिन जोड़ा है और ऑफ़र के लिए हाँ कहा है, उन्हें यह उस दिन मिलता है, और पूरे महीने दिखता है। आप इसे काउंटर पर देते हैं - उनके वॉलेट में कुछ नहीं जुड़ता।';

  @override
  String get rulesBirthdayHint => 'मुफ़्त हेड मसाज';

  @override
  String get rulesBirthdaySave => 'सहेजें';

  @override
  String get rulesBirthdayTurnOff => 'बंद करें';

  @override
  String get rulesBirthdaySaved => 'जन्मदिन ऑफ़र सहेजा गया।';

  @override
  String get meBirthday => 'आपका जन्मदिन';

  @override
  String meBirthdayAdd(String salon) {
    return '$salon से जन्मदिन का तोहफ़ा पाने के लिए जोड़ें';
  }

  @override
  String meBirthdayExplain(String salon) {
    return 'सिर्फ़ दिन और महीना - साल कभी नहीं। $salon इसे जन्मदिन की शुभकामना और ऑफ़र के लिए इस्तेमाल करता है, अगर आपने ऑफ़र के लिए हाँ कहा है। इसे कभी भी हटा सकते हैं।';
  }

  @override
  String get meBirthdayMonth => 'महीना';

  @override
  String get meBirthdayDay => 'दिन';

  @override
  String get meBirthdaySave => 'सहेजें';

  @override
  String get meBirthdayRemove => 'हटाएँ';

  @override
  String get homeBirthdayTitle => 'जन्मदिन का महीना मुबारक!';

  @override
  String homeBirthdayBody(String offer) {
    return '$offer - इसे काउंटर पर दिखाएँ।';
  }

  @override
  String get joinStepSalon => 'सैलून';

  @override
  String get joinStepNumber => 'नंबर';

  @override
  String get joinStepCode => 'कोड';

  @override
  String get joinScanSub => 'सबसे तेज़। यह काउंटर पर पोस्टर या कार्ड पर है।';

  @override
  String get joinCodeGuide =>
      'CRAY- से शुरू होता है। न मिले तो काउंटर पर पूछें।';

  @override
  String get joinPerkBook => 'कुछ टैप में अपनी विज़िट बुक करें';

  @override
  String get joinPerkWallet => 'आपका वॉलेट, बिल और रसीदें एक जगह';

  @override
  String get joinPerkRemind => 'विज़िट का समय होने पर याद दिलाना';

  @override
  String get phoneSub => 'हम इस नंबर पर SMS से 6 अंकों का कोड भेजेंगे।';

  @override
  String get phoneGuide => '10 अंक, आगे 0 या +91 के बिना।';

  @override
  String get otpVerify => 'जाँचें';

  @override
  String get otpChangeNumber => 'बदलें';

  @override
  String get otpWaitingForSms =>
      'SMS का इंतज़ार है। ऐप के पढ़ने से पहले आपका फ़ोन आपसे पूछेगा।';

  @override
  String get otpFilledFromSms => 'कोड आपके SMS से भरा गया।';

  @override
  String get joinedContinue => 'चलिए शुरू करें';

  @override
  String get meTileBills => 'बिल';

  @override
  String get meSectionDetails => 'आपकी जानकारी';

  @override
  String get meSectionActivity => 'आपकी गतिविधि';

  @override
  String get meSectionPrivacy => 'निजता';

  @override
  String get meEditProfile => 'प्रोफ़ाइल बदलें';

  @override
  String get meEditProfileSub => 'आपका नाम, नंबर और भाषा';

  @override
  String get meNoName => 'अपना नाम जोड़ें';

  @override
  String get signOut => 'साइन आउट';

  @override
  String get signOutTitle => 'इस फ़ोन से साइन आउट करें?';

  @override
  String get signOutBody =>
      'आपकी विज़िट, वॉलेट और बिल सैलून के पास सुरक्षित रहते हैं। वापस आने के लिए सैलून कोड और अपना नंबर फिर से डालें।';

  @override
  String get signOutUnsent =>
      'इस फ़ोन के कुछ बदलाव अभी भेजे नहीं गए हैं। इंटरनेट से जुड़ें, उन्हें जाने दें, फिर साइन आउट करें।';

  @override
  String get profileSaved => 'प्रोफ़ाइल सहेजी गई';

  @override
  String get profileLoadFailed =>
      'आपकी प्रोफ़ाइल लोड नहीं हो सकी। कनेक्शन जाँचें और फिर कोशिश करें।';

  @override
  String get profileNameLabel => 'पूरा नाम';

  @override
  String get profileNameHint => 'जैसे आशा राव';

  @override
  String profileNameHelp(String salon) {
    return '$salon आपको इसी नाम से बुलाएगा और बिल पर लिखेगा।';
  }

  @override
  String get profileEmailLabel => 'ईमेल (ज़रूरी नहीं)';

  @override
  String profileEmailHelp(String salon) {
    return '$salon आपकी रसीदें और बिल इसी ईमेल पर भेजेगा। न चाहिए तो खाली छोड़ दें।';
  }

  @override
  String get profileEmailInvalid => 'यह ईमेल पता सही नहीं लग रहा।';

  @override
  String get profileNameLength => 'नाम में 2 से 60 अक्षर होने चाहिए।';

  @override
  String get profileNameInvalid =>
      'यह नाम जैसा नहीं लगता। अक्षरों का उपयोग करें।';

  @override
  String get profileErased =>
      'आपके अनुरोध पर आपकी जानकारी मिटा दी गई थी, इसलिए बदलने को कुछ नहीं है।';

  @override
  String get profileLanguageHelp =>
      'ऐप और सैलून के आपके संदेश इसी भाषा में होंगे।';

  @override
  String get profileBirthdayAdd => 'अपना जन्मदिन जोड़ें';

  @override
  String get profileSave => 'बदलाव सहेजें';

  @override
  String get profileChangeNumber => 'बदलें';

  @override
  String get profileChangeNumberTitle => 'अपना नंबर बदलें';

  @override
  String profileChangeNumberBody(String salon) {
    return 'आपका नंबर ही $salon की पहचान है कि यह आप हैं, इसलिए इसे ऐप में नहीं बदला जा सकता। यहाँ बदलाव माँगें: सैलून पुष्टि करेगा कि यह आप हैं, फिर आपका खाता, वॉलेट और विज़िट नए नंबर पर आ जाएँगे।';
  }

  @override
  String get profileOtherCorrection => 'कुछ और गलत है? सुधार माँगें';

  @override
  String profileCorrectionBody(String salon) {
    return '$salon को बताएँ कि आपकी जानकारी में क्या गलत है। उन्हें 30 दिनों में जवाब देना होगा।';
  }

  @override
  String get profileCorrectionDetail => 'क्या बदलना चाहिए? (वैकल्पिक)';

  @override
  String get profileCorrectionDetailHint => 'जैसे मेरे बिल पर जन्मदिन गलत है';

  @override
  String get profileNumberDetailHint => 'जैसे मुझे कॉल करने का सही समय';

  @override
  String get profileNumberRequestPrefix => 'फ़ोन नंबर बदलना';

  @override
  String get profileCorrectionSend => 'बदलाव माँगें';

  @override
  String get homeQuickTitle => 'आप क्या करना चाहेंगे?';

  @override
  String get homeTileBirthday => 'जन्मदिन';

  @override
  String get homeServicesTitle => 'सेवाएँ';

  @override
  String get homeSeeAll => 'सब देखें';

  @override
  String get searchHint => 'हेयरकट, फेशियल, स्पा खोजें…';

  @override
  String searchNothing(String query) {
    return 'यहाँ \"$query\" नाम का कुछ नहीं है। कोई और शब्द आज़माएँ या सब देखें।';
  }

  @override
  String searchAll(int count) {
    return 'सभी $count सेवाएँ';
  }

  @override
  String searchFound(int count) {
    return '$count मिलीं';
  }

  @override
  String get moreTileWalkIn => 'वॉक-इन';

  @override
  String get moreTileAttention => 'ध्यान दें';

  @override
  String get moreSectionMenu => 'मेन्यू और टीम';

  @override
  String get moreSectionSalon => 'आपका सैलून';

  @override
  String get moreLoginsTitle => 'कौन साइन इन कर सकता है';

  @override
  String get moreLoginsSub => 'जिन नंबरों से आपकी टीम साइन इन करती है';

  @override
  String get navBookings => 'बुकिंग';

  @override
  String get bookingsTitle => 'मेरी बुकिंग';

  @override
  String get bookingsSub => 'आने वाली, पूरी हुई और रद्द - सब एक जगह';

  @override
  String get bookingsAll => 'सभी';

  @override
  String get bookingsUpcoming => 'आने वाली';

  @override
  String get bookingsDone => 'पूरी हुई';

  @override
  String get bookingsCancelled => 'रद्द';

  @override
  String get bookingsToday => 'आज';

  @override
  String get bookingsTomorrow => 'कल';

  @override
  String bookingsInDays(int days) {
    return '$days दिन में';
  }

  @override
  String get bookingsPayNow => 'अभी भुगतान करें';

  @override
  String get bookingsBookAgain => 'फिर से बुक करें';

  @override
  String get bookingsNone =>
      'अभी कोई बुकिंग नहीं। आपकी पहली बुकिंग और उसके बाद की सब यहाँ दिखेंगी।';

  @override
  String get bookingsNoneDone => 'अभी कोई पूरी हुई विज़िट नहीं।';

  @override
  String get bookingsNoneCancelled => 'कुछ भी रद्द या छूटा नहीं।';

  @override
  String get bookingStepBooked => 'बुक हो गई';

  @override
  String get bookingStepDay => 'आपकी विज़िट का दिन';

  @override
  String get bookingStepDone => 'पूरा हुआ';

  @override
  String get bookingBookedTitle => 'आपकी बुकिंग हो गई!';

  @override
  String bookingBookedBody(String date, String time) {
    return '$date को $time बजे मिलते हैं।';
  }

  @override
  String searchFor(String name) {
    return '\"$name\" खोजें';
  }

  @override
  String get homeTileSearch => 'खोजें';

  @override
  String get homeCategoriesTitle => 'आप क्या ढूँढ रहे हैं?';

  @override
  String get updateAvailable => 'ऐप का नया संस्करण तैयार है।';

  @override
  String get updateNow => 'अपडेट करें';

  @override
  String get updateRequiredTitle => 'कृपया ऐप अपडेट करें';

  @override
  String get updateRequiredBody =>
      'यह संस्करण अब सैलून के साथ काम नहीं करता। अपडेट में एक मिनट लगता है, और आपकी बुकिंग, वॉलेट और बिल सब सुरक्षित रहते हैं।';

  @override
  String get walletTopupPaused =>
      'ऐप में पैसे जोड़ना अभी रुका हुआ है। आप काउंटर पर भुगतान कर सकते हैं।';

  @override
  String get kindHair => 'बाल';

  @override
  String get kindBeard => 'दाढ़ी';

  @override
  String get kindNails => 'नाखून';

  @override
  String get kindFacial => 'फेशियल';

  @override
  String get kindSpa => 'स्पा';

  @override
  String get kindMakeup => 'मेकअप';

  @override
  String get kindColour => 'रंग';

  @override
  String get kindWax => 'वैक्सिंग';

  @override
  String get kindOther => 'और';

  @override
  String get staffDoorLink => 'सैलून मालिक या स्टाफ़? यहाँ साइन इन करें';

  @override
  String get staffDoorBack => 'स्टाफ़ नहीं हैं? ग्राहक के रूप में साइन इन करें';

  @override
  String get staffDoorTitle => 'स्टाफ़ साइन-इन';

  @override
  String get staffDoorIntro =>
      'सैलून के मालिक, मैनेजर और स्टाइलिस्ट के लिए। सैलून कोड डालें, फिर वह नंबर जो मालिक ने आपके लिए जोड़ा है।';

  @override
  String get staffPhoneTitle => 'आपका काम का नंबर';

  @override
  String staffPhoneSub(String salon) {
    return 'वह नंबर जो $salon ने आपके लॉगिन के लिए जोड़ा है। हम आपको 6 अंकों का कोड भेजेंगे।';
  }

  @override
  String staffConfirmTitle(String salon) {
    return '$salon में साइन इन करें';
  }

  @override
  String get staffConfirmBody =>
      'आप अपने स्टाफ़ लॉगिन से साइन इन करेंगे। अगर आप यहाँ ग्राहक भी हैं, तो वह अलग खाता है - उसके लिए ग्राहक साइन-इन इस्तेमाल करें।';

  @override
  String get staffNotAdded =>
      'यह नंबर इस सैलून का लॉगिन नहीं है। मालिक से इसे ऐप में जोड़ने को कहें, या ग्राहक के रूप में साइन इन करें।';

  @override
  String get noticeGateTitle => 'निजता सूचना और शर्तें';

  @override
  String get noticeGateSub => 'ज़रूरी - खोलने के लिए टैप करें और अंत तक पढ़ें';

  @override
  String get noticeGateDone => 'पढ़ लिया और सहमत';

  @override
  String get noticeEnd => 'सूचना का अंत';

  @override
  String get noticeScrollHint =>
      'आगे बढ़ने के लिए सूचना के अंत तक स्क्रॉल करें।';

  @override
  String get noticeReadAll =>
      'आपने पूरा पढ़ लिया। अब आप बॉक्स पर टिक कर सकते हैं।';

  @override
  String get noticeAgree =>
      'मैंने सूचना पढ़ ली है और सेवा की शर्तों से सहमत हूँ';

  @override
  String get noticeAgreeLocked => 'पहले सूचना अंत तक पढ़ें';

  @override
  String get noticeRequired =>
      'कृपया निजता सूचना खोलें, अंत तक पढ़ें और बॉक्स पर टिक करें।';

  @override
  String get startCodeTitle => 'आपका स्टार्ट कोड';

  @override
  String get startCodeHow =>
      'बैठने पर इसे अपने स्टाइलिस्ट को बताएँ - वे इसे डालकर शुरू करेंगे। इसे सिर्फ़ आप देख सकते हैं।';

  @override
  String get appearanceTitle => 'रूप';

  @override
  String get appearanceSystem => 'फ़ोन की सेटिंग के अनुसार';

  @override
  String get appearanceLight => 'हल्का';

  @override
  String get appearanceDark => 'गहरा';

  @override
  String get bannersTitle => 'बैनर';

  @override
  String get bannersSub => 'आपके ग्राहकों की होम स्क्रीन पर तस्वीरें';

  @override
  String get bannersAdd => 'बैनर जोड़ें';

  @override
  String get bannersNone =>
      'अभी कोई बैनर नहीं। ग्राहकों का स्वागत एक तस्वीर से करने के लिए एक जोड़ें।';

  @override
  String get bannersMax =>
      'आपके 5 बैनर हैं, जो अधिकतम है। दूसरा जोड़ने के लिए एक हटाएँ।';

  @override
  String bannersSizeTitle(int width, int height) {
    return '$width × $height पिक्सेल अपलोड करें';
  }

  @override
  String get bannersSizeBody =>
      'एक चौड़ी तस्वीर, 12:5। JPG, PNG या WebP, 1.5 MB से कम। शब्द और चेहरे किनारों से दूर रखें।';

  @override
  String get bannersLive => 'दिख रहा है';

  @override
  String get bannersNotLive => 'नहीं दिख रहा';

  @override
  String get bannersEdit => 'बदलें';

  @override
  String get bannersMoveUp => 'ऊपर करें';

  @override
  String get bannersMoveDown => 'नीचे करें';

  @override
  String get bannersDelete => 'हटाएँ';

  @override
  String get bannersDeleteAsk => 'यह बैनर हटाएँ?';

  @override
  String get bannersKeep => 'रहने दें';

  @override
  String get bannersDeleted => 'बैनर हटा दिया गया';

  @override
  String get bannersTooBig => 'यह तस्वीर 1.5 MB से बड़ी है। छोटी तस्वीर चुनें।';

  @override
  String bannersShapeNote(int width, int height) {
    return 'यह तस्वीर $width × $height है। पूर्वावलोकन के अनुसार यह कटकर फ़िट होगी - सटीक फ़िट के लिए 1200 × 500 इस्तेमाल करें।';
  }

  @override
  String get bannersPickFirst => 'पहले एक तस्वीर चुनें।';

  @override
  String get bannersBadDates =>
      'अंतिम तारीख़ शुरुआती तारीख़ के बाद होनी चाहिए।';

  @override
  String get bannersSaved =>
      'बैनर सहेजा गया। ग्राहक इसे कुछ ही सेकंड में देखेंगे।';

  @override
  String get bannersChoose => 'तस्वीर चुनने के लिए टैप करें';

  @override
  String get bannersChange => 'तस्वीर बदलें';

  @override
  String get bannersTitleLabel => 'विवरण (वैकल्पिक)';

  @override
  String get bannersTitleHint => 'जैसे दिवाली मेकओवर';

  @override
  String get bannersTitleHelp =>
      'स्क्रीन रीडर इस्तेमाल करने वाले ग्राहकों को पढ़कर सुनाया जाता है।';

  @override
  String get bannersActionLabel => 'टैप करने पर खोलें';

  @override
  String get bannersShow => 'इसे दिखाएँ';

  @override
  String get bannersFromNow => 'अभी से';

  @override
  String bannersFrom(String date) {
    return '$date से';
  }

  @override
  String get bannersNoEnd => 'कोई अंतिम तारीख़ नहीं';

  @override
  String bannersUntil(String date) {
    return '$date तक';
  }

  @override
  String get bannersClearDates => 'तारीख़ें हटाएँ';

  @override
  String get bannersSave => 'बैनर सहेजें';

  @override
  String get bannerActionNone => 'कुछ नहीं';

  @override
  String get bannerActionBook => 'बुक करें';

  @override
  String get bannerActionBookings => 'मेरी बुकिंग';

  @override
  String get bannerActionWallet => 'पैसे जोड़ें';

  @override
  String get bannerActionRefer => 'रेफ़र करें और कमाएँ';

  @override
  String get bannerActionSearch => 'खोजें';

  @override
  String get rulesWinBackHeading => 'वापसी ऑफ़र';

  @override
  String get rulesWinBackOffer => 'वापसी ऑफ़र';

  @override
  String rulesWinBackValue(String offer, int days) {
    return '$offer · $days दिन बाद';
  }

  @override
  String get rulesWinBackAsk => 'ग्राहक को वापस क्या लाता है?';

  @override
  String get rulesWinBackNote =>
      'अपने शब्दों में, जैसे \"अगली विज़िट पर 20% छूट\"। जो ग्राहक इतने समय से नहीं आया - या उसके सामान्य अंतराल का दोगुना, अगर वह ज़्यादा है - उसे यह एक बार पुश से मिलता है, अगर उसने ऑफ़र के लिए हाँ कहा है। जिसने पहले से बुक कर लिया है, उसे कुछ नहीं भेजा जाता। आप इसे काउंटर पर देते हैं - उनके वॉलेट में कुछ नहीं जुड़ता।';

  @override
  String get rulesWinBackHint => 'अगली विज़िट पर 20% छूट';

  @override
  String get rulesWinBackAfter => 'कितने दिन बाद भेजें';

  @override
  String get rulesWinBackSaved => 'वापसी ऑफ़र सहेजा गया।';

  @override
  String get dashDueTitle => 'विज़िट का समय';

  @override
  String dashDueSummary(int due, int soon, int lapsed) {
    return '$due बकाया · $soon इस हफ़्ते · $lapsed छूटे हुए';
  }

  @override
  String get dashDueEmpty => 'अभी किसी का समय नहीं हुआ है।';

  @override
  String get dueIntro =>
      'वे ग्राहक जिनका सामान्य अंतराल पूरा हो गया है, या होने वाला है। एक कॉल किसी भी मैसेज से ज़्यादा ग्राहक वापस लाती है। जिन्होंने पहले से बुक कर लिया है, वे यहाँ नहीं हैं।';

  @override
  String get dueStateDue => 'समय हो गया';

  @override
  String get dueStateSoon => 'इस हफ़्ते';

  @override
  String get dueStateLapsed => 'छूटे हुए';

  @override
  String dueLastVisit(String date, int visits) {
    return 'पिछली विज़िट $date · $visits विज़िट';
  }

  @override
  String get dueCall => 'कॉल करें';

  @override
  String dueCallFailed(String phone) {
    return 'इस फ़ोन से कॉल नहीं हो सकती। नंबर है $phone।';
  }

  @override
  String get dashInsightsTitle => 'कमाई कहाँ से';

  @override
  String get dashByStylist => 'स्टाइलिस्ट के अनुसार';

  @override
  String dashStylistLine(int visits, String tips) {
    return '$visits विज़िट · टिप $tips';
  }

  @override
  String get dashUnassigned => 'किसी को नहीं सौंपा';

  @override
  String get dashTopServices => 'सबसे ज़्यादा ली गई सेवाएँ';

  @override
  String get dashTopAddOns => 'सबसे ज़्यादा लिए गए ऐड-ऑन';

  @override
  String dashCountMoney(int count, String money) {
    return '$count · $money';
  }

  @override
  String get dashAddOnTakeUp => 'ऐड-ऑन वाली विज़िट';

  @override
  String dashAddOnTakeUpValue(int part, int whole) {
    return '$whole में से $part';
  }

  @override
  String get dashTopCustomers => 'सबसे ज़्यादा खर्च करने वाले ग्राहक';

  @override
  String get dashWinBack => 'वापसी ऑफ़र';

  @override
  String dashWinBackValue(int sent, int returned) {
    return '$sent भेजे · $returned लौटे';
  }

  @override
  String get dashInsightsEmpty => 'इस अवधि में अभी कुछ पूरा नहीं हुआ।';

  @override
  String get addOnGoesWith => 'किसके साथ';

  @override
  String get addOnGoesWithHint =>
      'सिर्फ़ उन सेवाओं के साथ दिखेगा जिन पर आप टिक करें।';

  @override
  String get rateTitle => 'आपकी विज़िट कैसी रही?';

  @override
  String get rateBody => 'रेटिंग देने के लिए स्टार पर टैप करें।';

  @override
  String rateWith(String name) {
    return '$name के साथ';
  }

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count स्टार',
      one: '1 स्टार',
    );
    return '$_temp0';
  }

  @override
  String get ratePrivate => 'आपकी रेटिंग सिर्फ़ सैलून तक जाती है।';

  @override
  String get rateWhatWrong => 'क्या बेहतर हो सकता था? (वैकल्पिक)';

  @override
  String get rateComment => 'कुछ और कहना है? (वैकल्पिक)';

  @override
  String get rateSend => 'रेटिंग भेजें';

  @override
  String get rateFailed => 'रेटिंग नहीं भेजी जा सकी। फिर से कोशिश करें।';

  @override
  String get rateTooLate => 'यह विज़िट अब रेट करने के लिए बहुत पुरानी है।';

  @override
  String get rateThanksTitle => 'धन्यवाद';

  @override
  String get rateThanksBody => 'सैलून आपकी बात पढ़ेगा।';

  @override
  String get rateThanksAskReview =>
      'सैलून आपकी बात पढ़ेगा। चाहें तो आप सार्वजनिक रिव्यू भी दे सकते हैं।';

  @override
  String get rateLeaveReview => 'सार्वजनिक रिव्यू दें';

  @override
  String get ratingsTitle => 'रेटिंग';

  @override
  String get ratingsEmpty =>
      'अभी कोई रेटिंग नहीं। हर विज़िट के बाद ग्राहकों से पूछा जाता है।';

  @override
  String ratingsSummary(String average, int count, int low) {
    return 'औसत $average · $count रेटिंग · $low देखने लायक';
  }

  @override
  String get ratingsAverage => 'औसत';

  @override
  String get ratingsCount => 'रेटिंग';

  @override
  String get ratingsLow => '3 या कम स्टार';

  @override
  String get ratingsPeriod =>
      'पिछले 90 दिन। रेटिंग देने वाले हर ग्राहक को आपका सार्वजनिक रिव्यू लिंक दिखता है, चाहे रेटिंग कुछ भी हो।';

  @override
  String get reviewLinkTitle => 'सार्वजनिक रिव्यू लिंक';

  @override
  String get reviewLinkNote =>
      'आमतौर पर आपका Google रिव्यू लिंक। रेटिंग के बाद हर ग्राहक को दिखेगा - खुश हो या नहीं। कोई लिंक न देना हो तो खाली छोड़ें।';

  @override
  String get reviewLinkField => 'लिंक (https://...)';

  @override
  String get reviewLinkSaved => 'रिव्यू लिंक सेव हुआ।';

  @override
  String get reviewLinkBad => 'यह https:// लिंक नहीं लगता।';

  @override
  String get reviewLinkUnset => 'सेट नहीं';

  @override
  String get rulesReferralCap => 'हर रेफ़र करने वाले के महीने के इनाम';

  @override
  String get rulesReferralCapNone => 'कोई सीमा नहीं';

  @override
  String rulesReferralCapValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count इनाम',
      one: '1 इनाम',
    );
    return '$_temp0';
  }

  @override
  String get addOnPickService =>
      'कम से कम एक सेवा चुनें, वरना यह ऐड-ऑन कोई बुक नहीं कर पाएगा।';
}

/// The translations for Hindi, using the Latin script (`hi_Latn`).
class AppL10nHiLatn extends AppL10nHi {
  AppL10nHiLatn() : super('hi_Latn');

  @override
  String get appTitle => 'Cray Salon';

  @override
  String get joinTitle => 'Apna salon dhundhein';

  @override
  String get joinScanQr => 'Salon ka QR code scan kijiye';

  @override
  String get joinEnterCode => 'Ya salon code daaliye';

  @override
  String get joinCodeHint => 'CRAY-XXXXXX';

  @override
  String joinConfirmTitle(String salonName) {
    return 'Aap $salonName se jud rahe hain';
  }

  @override
  String get joinCodeInvalid =>
      'Yeh code kisi salon se match nahi hua. Check karke dobara try kijiye.';

  @override
  String get joinAlreadyBound =>
      'Yeh number pehle se ek salon mein registered hai.';

  @override
  String get phoneTitle => 'Aapka mobile number';

  @override
  String get otpTitle => '6 digit ka code daaliye';

  @override
  String otpSentTo(String phone) {
    return '$phone par bheja gaya';
  }

  @override
  String get walletBalance => 'Available credit';

  @override
  String walletOnlyAtSalon(String salonName) {
    return 'Sirf $salonName mein use kar sakte hain. Cash nahi nikal sakte.';
  }

  @override
  String get addMoneyPaidNeverExpires =>
      'Aapka paid paisa kabhi expire nahi hota.';

  @override
  String addMoneyBonusExpires(String bonus, String date) {
    return 'Aapka $bonus bonus $date ko expire hoga.';
  }

  @override
  String get markComplete => 'Complete karein';

  @override
  String get needsAttention => 'Dhyan dijiye';

  @override
  String get offlineBanner =>
      'Aap offline hain. Aapke changes save ho gaye hain, sync ho jayenge.';

  @override
  String get retry => 'Dobara try kijiye';

  @override
  String get joinContinue => 'Aage badhein';

  @override
  String get joinNotThisSalon => 'Yeh salon nahi? Dusra code daaliye';

  @override
  String get joinConfirmBody =>
      'Aap isi salon ke customer banenge. Aapka khareeda hua credit aur visits isi salon ke saath rehte hain, kisi dusre salon mein nahi jaate.';

  @override
  String get joinSalonUnavailable =>
      'Yeh salon abhi sign-in nahi le pa raha hai. Counter par poochh lijiye.';

  @override
  String get joinRateLimited =>
      'Bahut baar koshish ho gayi. Kuch minute ruk kar dobara try kijiye.';

  @override
  String get joinOffline =>
      'Connection nahi hai. Internet check karke dobara try kijiye.';

  @override
  String get joinGenericError => 'Yeh nahi ho saka. Dobara try kijiye.';

  @override
  String get phoneHint => '10 digit ka mobile number';

  @override
  String get phoneServiceNote =>
      'Booking, payment aur reminder ke message service ka hissa hain.';

  @override
  String get phoneConsentPromotional =>
      'Is salon ke offers, aur visit ka time hone par reminder bhi bhejiye';

  @override
  String get phoneConsentWhatsapp => 'Offers WhatsApp par bhi';

  @override
  String get otpResend => 'Naya code bhejiye';

  @override
  String otpExpiresIn(int seconds) {
    return '$seconds second mein khatam';
  }

  @override
  String get otpExpired => 'Yeh code khatam ho gaya. Naya code bhejiye.';

  @override
  String otpWrongCode(String attempts) {
    return 'Yeh code match nahi hua. $attempts bachi hain.';
  }

  @override
  String get otpAccountConflict =>
      'Hum aapko sign in nahi kar sake. Salon se contact kijiye.';

  @override
  String joinedTitle(String salonName) {
    return '$salonName mein aapka swagat hai';
  }

  @override
  String get joinedBody => 'Ab aap is salon ke customer hain.';

  @override
  String get joinedStaff => 'Aap apne salon mein sign in hain.';

  @override
  String get joinStart => 'Mera code bhejiye';

  @override
  String get homeReady => 'Booking, credit aur reminder yahin aayenge.';

  @override
  String shortcutTitle(String salonName) {
    return '$salonName ko home screen par add kijiye';
  }

  @override
  String get shortcutBody =>
      'Ek tap mein apna salon kholiye. Aapka phone confirm karne ke liye poochhega.';

  @override
  String get shortcutAdd => 'Home screen par add kijiye';

  @override
  String get shortcutNotNow => 'Abhi nahi';

  @override
  String get shortcutAdded => 'Add ho gaya. Home screen par dekhiye.';

  @override
  String get scanHint => 'Camera ko salon ke QR code par rakhiye';

  @override
  String get scanCameraUnavailable =>
      'Camera available nahi hai. Aap salon code haath se bhi daal sakte hain.';

  @override
  String get joinScanButton => 'QR code scan kijiye';

  @override
  String get customersTitle => 'Customers';

  @override
  String get customersSearchHint => 'Naam, ya poora mobile number';

  @override
  String get customersEmpty =>
      'Abhi koi customer nahi. Wo aapka QR code scan karke judte hain.';

  @override
  String get customersNoMatch =>
      'Koi match nahi mila. Poora number daaliye, ya kam letters.';

  @override
  String get customerNeverVisited => 'Abhi tak nahi aaye';

  @override
  String customerLastVisit(String date) {
    return 'Pichhli visit $date';
  }

  @override
  String customerVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
      zero: 'Koi visit nahi',
    );
    return '$_temp0';
  }

  @override
  String customerLoyalty(String points) {
    return '$points points';
  }

  @override
  String cachedAsOf(String time) {
    return 'Is device se dikhaya gaya, last update $time.';
  }

  @override
  String get cachedNeverLoaded =>
      'Abhi load nahi hua. Ek baar connect karke apne customers dekhiye.';

  @override
  String get loadMore => 'Aur dikhaiye';

  @override
  String get catalogueServices => 'Services';

  @override
  String get catalogueAddOns => 'Add-ons';

  @override
  String get staffTitle => 'Team';

  @override
  String get catalogueEmpty =>
      'Abhi yahan kuch nahi. Crayora aapke saath ise set karta hai.';

  @override
  String get inactiveLabel => 'Chhipa hua';

  @override
  String minutesShort(int minutes) {
    return '$minutes min';
  }

  @override
  String addsMinutes(int minutes) {
    return '$minutes min badhata hai';
  }

  @override
  String get dayViewSoon => 'Din ka view booking ke saath aayega.';

  @override
  String get balanceReadOnly =>
      'Balance top-up aur visits se banta hai. Ise yahan badla nahi ja sakta.';

  @override
  String get catalogueAdd => 'Add kijiye';

  @override
  String get serviceFormTitle => 'Service';

  @override
  String get addOnFormTitle => 'Add-on';

  @override
  String get staffFormTitle => 'Team member';

  @override
  String get fieldName => 'Naam';

  @override
  String get fieldPrice => 'Daam (₹)';

  @override
  String get fieldDuration => 'Minute';

  @override
  String get fieldExtraMinutes => 'Extra minute';

  @override
  String get fieldVisible => 'Customers ise dekh sakte hain';

  @override
  String get actionSave => 'Save kijiye';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get formNameRequired =>
      'Naam zaroori hai - customers ise dekhte hain.';

  @override
  String get formPriceInvalid =>
      'Daam rupees mein daaliye, jaise 400 ya 400.50.';

  @override
  String get formDurationInvalid => 'Minute 5 se 600 ke beech daaliye.';

  @override
  String get saveFailedOffline =>
      'Save nahi hua. Catalogue badalne ke liye connection chahiye.';

  @override
  String get saveFailedRefused =>
      'Aapka account catalogue nahi badal sakta. Owner se kahiye.';

  @override
  String get saveFailed => 'Save nahi hua. Dobara try kijiye.';

  @override
  String get dayTitle => 'Aaj';

  @override
  String get dayDone => 'Ho gaya';

  @override
  String get dayCancelled => 'Cancel';

  @override
  String daySyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes sync hone baaki',
      one: '1 change sync hona baaki',
    );
    return '$_temp0';
  }

  @override
  String get dayCancelBooking => 'Appointment cancel kijiye';

  @override
  String get attentionEmpty => 'Kuch bhi dhyan dene layak nahi.';

  @override
  String get attentionDiscard => 'Hata dijiye';

  @override
  String get attentionOpComplete => 'Complete karein';

  @override
  String get attentionOpBooking => 'Nayi booking';

  @override
  String get attentionOpCancel => 'Cancellation';

  @override
  String get reasonSlotTaken =>
      'Wo time kisi aur ne le liya. Dusra time chunkar try kijiye.';

  @override
  String get reasonForbidden =>
      'Aapka account yeh nahi kar sakta. Owner se kahiye.';

  @override
  String get reasonNotCompletable =>
      'Wo appointment pehle hi complete ya cancel ho chuka hai.';

  @override
  String get reasonSalonUnavailable =>
      'Salon abhi changes nahi le pa raha hai.';

  @override
  String get reasonSalonChanged =>
      'Yeh us salon ke liye tha jismein yeh phone ab sign in nahi hai.';

  @override
  String get reasonGeneric => 'Server ise accept nahi kar saka.';

  @override
  String get walkInTitle => 'Walk-in';

  @override
  String get walkInCustomer => 'Customer';

  @override
  String get walkInService => 'Service';

  @override
  String get walkInAddOns => 'Add-ons (optional)';

  @override
  String get walkInStaff => 'Kiske saath';

  @override
  String get walkInAnyStaff => 'Koi bhi';

  @override
  String get walkInTime => 'Time';

  @override
  String get walkInNoSlots => 'Us din ke liye koi free time nahi.';

  @override
  String get walkInBook => 'Book kijiye';

  @override
  String get walkInBooked => 'Book ho gaya.';

  @override
  String get walkInQueuedOffline =>
      'Save ho gaya. Online aate hi book ho jayega.';

  @override
  String noticeHeading(String salonName) {
    return '$salonName aapke baare mein kya jaanega';
  }

  @override
  String get noticeItemPhone =>
      'Aapka mobile number — login code bhejne ke liye, aur booking ke baare mein contact karne ke liye.';

  @override
  String get noticeItemVisits =>
      'Aapka naam aur aapki visits — taaki aapki history, balance aur points sahi rahein.';

  @override
  String get noticeItemOptional =>
      'Email (receipts ke liye), birthday aur photos optional hain: tabhi rakhe jaate hain jab aap jodein ya haan kahein, aur kabhi bhi hataaye ja sakte hain.';

  @override
  String noticeFiduciary(String salonName) {
    return '$salonName tay karta hai ki kya rakha jaaye aur kyun. Crayora app banata hai aur unke liye data rakhta hai.';
  }

  @override
  String get noticeControl =>
      'Aap kabhi bhi consent wapas le sakte hain, apne data ki copy maang sakte hain, ya mitane ke liye keh sakte hain — “Aapka data” mein.';

  @override
  String get noticeContactHeading => 'Sawaal ya shikayat';

  @override
  String get noticeContactNone =>
      'Salon ke counter par poochein. Jawab na mile to Crayora ko likhein.';

  @override
  String get noticePolicyLink => 'Poori privacy policy padhein';

  @override
  String get noticeLinkFailed =>
      'Is phone mein ise kholne wala kuch nahi hai. Pata upar likha hai.';

  @override
  String get yourDataTitle => 'Aapka data';

  @override
  String get yourDataConsentsHeading =>
      'Aapne kin baaton ke liye haan kaha hai';

  @override
  String get yourDataRightsHeading => 'Aapke adhikaar';

  @override
  String get yourDataFiduciaryHeading => 'Aapka data kiske paas hai';

  @override
  String get consentServiceTitle => 'Booking aur payment ke message';

  @override
  String get consentServiceLocked =>
      'Yeh service ka hissa hai. Inhe rokne ke liye apna account mitane ke liye kahein.';

  @override
  String get consentPromotionalTitle => 'Offers aur visit reminders';

  @override
  String get consentWhatsappTitle => 'WhatsApp par offers';

  @override
  String get consentPhotosTitle => 'Pehle aur baad ki photos';

  @override
  String get consentPhotosSubtitle =>
      'Taaki salon aapko dikha sake ki pichhli baar kya kiya gaya tha.';

  @override
  String get consentSaveFailed =>
      'Yeh save nahi hua. Connection dekh kar phir koshish karein.';

  @override
  String get rightAccessTitle => 'Mere data ki copy maangein';

  @override
  String get rightErasureTitle => 'Mera account mitane ke liye kahein';

  @override
  String get rightGrievanceTitle => 'Apne data ko lekar shikayat darj karein';

  @override
  String rightAsked(String asked, String due) {
    return '$asked ko maanga. Jawab $due tak aana chahiye.';
  }

  @override
  String rightAnswered(String outcome) {
    return 'Jawab: $outcome';
  }

  @override
  String get rightAskedThanks =>
      'Maang darj ho gayi. Salon ke paas jawab dene ke liye 30 din hain.';

  @override
  String get erasureConfirmTitle => 'Account mitane ke liye kahein?';

  @override
  String get erasureConfirmBody =>
      'Aapka naam, number aur birthday hata diye jaayenge aur aap log out ho jaayenge. Payment aur wallet ke record aapke naam ke bina rahenge — salon ko kanoonan apne hisaab-kitaab rakhne hote hain. Wallet mein bacha credit iske baad use nahi ho payega aur cash nahi milega, isliye pehle use kar lein. Yeh wapas nahi ho sakta.';

  @override
  String get erasureConfirmAction => 'Haan, mitane ke liye kahein';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get walletPaidLabel => 'Paid credit';

  @override
  String get walletBonusLabel => 'Bonus credit';

  @override
  String walletBonusExpiryNote(String amount, String date) {
    return '$amount ka bonus $date ko khatam ho jaayega.';
  }

  @override
  String get walletAddMoney => 'Paise jodein';

  @override
  String get walletHistoryHeading => 'Recent activity';

  @override
  String get walletHistoryEmpty =>
      'Abhi kuch nahi. Aap jo paise jodenge aur yahan kharch karenge, woh is list mein dikhega.';

  @override
  String get entryTopUp => 'Paise jode gaye';

  @override
  String get entryBonus => 'Bonus';

  @override
  String get entrySpend => 'Salon mein use hua';

  @override
  String get entryExpiry => 'Bonus khatam hua';

  @override
  String get entryReversal => 'Wapas kiya gaya';

  @override
  String get entryReferral => 'Referral reward';

  @override
  String get entryCorrection => 'Correction';

  @override
  String get addMoneyTitle => 'Paise jodein';

  @override
  String get addMoneyAmount => 'Amount';

  @override
  String addMoneyBonusYouGet(String bonus) {
    return 'Aapko $bonus extra milenge.';
  }

  @override
  String get addMoneyNoBonus => 'Is amount par koi bonus nahi.';

  @override
  String get addMoneyNotRefundable =>
      'Jode gaye paise wapas nahi hote aur cash nahi nikal sakte.';

  @override
  String get addMoneyDisclosureHeading => 'Pay karne se pehle';

  @override
  String addMoneyPay(String amount) {
    return '$amount pay karein';
  }

  @override
  String addMoneyBelowMinimum(String min) {
    return 'Yahan kam se kam $min jod sakte hain.';
  }

  @override
  String get addMoneyInvalid => 'Jodne ke liye amount daalein.';

  @override
  String get addMoneyUnavailable =>
      'Yeh salon abhi payment nahi le sakta. Counter par poochein.';

  @override
  String get addMoneyCheckoutNotReady =>
      'Is version mein app se payment abhi chaalu nahi hai. Aapke paise nahi kate hain.';

  @override
  String get addMoneySubmitted =>
      'Payment bhej diya gaya. Bank ki confirmation ke baad aapka balance dikhega.';

  @override
  String get addMoneyCancelled => 'Payment cancel hua. Kuch nahi kata.';

  @override
  String get addMoneyFailed => 'Yeh payment poora nahi hua. Kuch nahi kata.';

  @override
  String get referTitle => 'Refer karein, kamayein';

  @override
  String referHeadline(String referred, String referrer) {
    return '$referred dilayein, $referrer payein';
  }

  @override
  String referHowItWorks(String salonName) {
    return 'Apna code share karein. Jab aapka dost $salonName se judkar apni pehli visit ka payment kar lega, tab dono ko wallet mein credit milega.';
  }

  @override
  String get referYourCode => 'Aapka code';

  @override
  String get referCopy => 'Copy karein';

  @override
  String get referCopied => 'Copy ho gaya';

  @override
  String get referShare => 'Share karein';

  @override
  String referWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dost jude hain, abhi aaye nahi',
      one: '1 dost juda hai, abhi aaya nahi',
      zero: 'Koi pehli visit ke intezaar mein nahi',
    );
    return '$_temp0';
  }

  @override
  String get referEarnedNone => 'Abhi kuch nahi kamaya.';

  @override
  String referEarned(int count, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dost aa chuke hain. Aapne $amount kamaye.',
      one: '1 dost aa chuka hai. Aapne $amount kamaye.',
    );
    return '$_temp0';
  }

  @override
  String referNotCash(String salonName) {
    return 'Referral credit sirf $salonName mein use hota hai aur cash nahi nikala ja sakta.';
  }

  @override
  String get referClaimTitle => 'Kya aapko kisi ne bulaya hai?';

  @override
  String get referClaimHint => 'Dost ka code daalein';

  @override
  String get referClaimAction => 'Code lagayein';

  @override
  String get referClaimed =>
      'Code lag gaya. Pehli paid visit ke baad dono ko credit milega.';

  @override
  String get referClaimUnknown => 'Yeh code is salon ka nahi hai.';

  @override
  String get referClaimSelf => 'Yeh aapka apna code hai.';

  @override
  String get referClaimAlready =>
      'Aapke account par pehle se ek dost ka code laga hai.';

  @override
  String get referClaimNotNew =>
      'Referral code pehli visit ke liye hote hain, aur aap pehle aa chuke hain.';

  @override
  String get dashTitle => 'Dashboard';

  @override
  String get dashToday => 'Aaj';

  @override
  String get dashRevenue => 'Kamai';

  @override
  String get dashCompleted => 'Poori visits';

  @override
  String get dashAvgBill => 'Average bill';

  @override
  String get dashNoAverage => '—';

  @override
  String get dashBookings => 'Bookings';

  @override
  String dashCancelledNoShow(int cancelled, int noShow) {
    return '$cancelled cancel · $noShow nahi aaye';
  }

  @override
  String get dashThisMonth => 'Is mahine';

  @override
  String get dashNewRepeat => 'Naye / lautne wale';

  @override
  String get dashWalletCollected => 'Wallet top-up';

  @override
  String get dashOutstanding => 'Customers ke paas credit';

  @override
  String get dashOutstandingNote =>
      'Sirf dikhaya jaata hai, badla nahi ja sakta. Balance sirf top-up aur visit se badalta hai.';

  @override
  String get dashBinds => 'Naye customer jude';

  @override
  String get dashMessagingTitle => 'Reminders: kharch aur nateeja';

  @override
  String get dashSpend => 'Message par kharch';

  @override
  String dashRemindersSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reminders bheje',
      one: '1 reminder bheja',
    );
    return '$_temp0';
  }

  @override
  String dashReminderBookings(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reminder se $count bookings',
      one: 'Reminder se 1 booking',
    );
    return '$_temp0';
  }

  @override
  String dashPushSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages app notification se free gaye',
      one: '1 message app notification se free gaya',
    );
    return '$_temp0';
  }

  @override
  String get dashCohortTitle => 'Kya customers wapas aate hain?';

  @override
  String get dashCohortAxis => '% jo lautey';

  @override
  String get dashCohortWallet => 'Wallet wale';

  @override
  String get dashCohortNoWallet => 'Bina wallet';

  @override
  String dashCohortWithin(int days) {
    return '$days din mein';
  }

  @override
  String get dashCohortNotYet => 'abhi nahi';

  @override
  String dashCohortN(int n) {
    return 'n = $n';
  }

  @override
  String get dashCohortEmpty => 'Pehli visit ke baad yahan groups dikhenge.';

  @override
  String get dashCohortTable => 'Yahi aankde';

  @override
  String get dashCohortMonth => 'Jude';

  @override
  String get dashCohortGroup => 'Group';

  @override
  String get dashDrift =>
      'Kuch purane aankde record se match nahi karte aur unki jaanch ho rahi hai.';

  @override
  String get payTake => 'Payment lein';

  @override
  String get payPaid => 'Payment ho gaya';

  @override
  String get payPartial => 'Aadha payment';

  @override
  String get paySheetTitle => 'Payment lein';

  @override
  String get payUseWallet => 'Pehle customer ka wallet use karein';

  @override
  String paySplit(String wallet, String counter) {
    return 'Wallet se $wallet. $counter lein.';
  }

  @override
  String payCollectAll(String amount) {
    return '$amount lein.';
  }

  @override
  String get payNoQuote =>
      'Connection nahi hai, isliye wallet balance check nahi ho sakta. Poori amount lein, ya wallet ke liye online hone tak rukein.';

  @override
  String get payMethod => 'Baaki payment';

  @override
  String get payCash => 'Cash';

  @override
  String get payUpi => 'UPI';

  @override
  String get payCard => 'Card';

  @override
  String get payRecord => 'Payment darj karein';

  @override
  String get payQueued =>
      'Payment darj ho gaya. Server tak pahunchne par yeh paid dikhega.';

  @override
  String get startTitle => 'Shuru karein';

  @override
  String get startAskForCode =>
      'Customer se unke app ka 4 ankon wala code maangein.';

  @override
  String get startWithCode => 'Is code se shuru karein';

  @override
  String startWrongCode(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Yeh unka code nahi hai. $count koshishein baaki.',
      one: 'Yeh unka code nahi hai. 1 koshish baaki.',
    );
    return '$_temp0';
  }

  @override
  String get startLocked =>
      'Bahut galat koshishein huin, isliye code band hai. Bina code shuru karein - owner ko kaaran dikhega.';

  @override
  String get startNoCodeIssued =>
      'Unhone app mein yeh booking abhi nahi kholi, isliye code nahi hai. Kholne ko kahein, ya bina code shuru karein.';

  @override
  String get startNotStartable =>
      'Yeh booking shuru nahi ho sakti - yeh poori ya cancel ho chuki hai.';

  @override
  String get startOffline =>
      'Connection nahi hai, isliye code check nahi ho sakta. Bina code shuru kar sakte hain - owner ko kaaran dikhega.';

  @override
  String get startNoAppExplained =>
      'Is customer ke paas app nahi hai, isliye code nahi hai. Bina code shuru karein - owner ko dikhega.';

  @override
  String get startWithoutExplained =>
      'Bina code shuru karna theek hai. Yeh kaaran ke saath owner ke liye darj hota hai.';

  @override
  String get startWithoutCode => 'Bina code shuru karein';

  @override
  String get dayInProgress => 'Chal raha hai';

  @override
  String get payCounterRequested => 'Counter par payment';

  @override
  String get visitToday => 'Aaj ki aapki visit';

  @override
  String get visitInProgress => 'Aapki service chal rahi hai.';

  @override
  String get visitShowCode => 'Baithne par yeh code apne stylist ko dikhayein.';

  @override
  String visitCodeSemantics(String digits) {
    return 'Aapka start code: $digits';
  }

  @override
  String get billReady => 'Aapka bill taiyaar hai';

  @override
  String get billCounterSaid => 'Aapne counter par payment karne ko kaha hai.';

  @override
  String get billPay => 'Bill bharein';

  @override
  String billToPay(String amount) {
    return 'Payment: $amount';
  }

  @override
  String get payHowTitle => 'Aap payment kaise karna chahenge?';

  @override
  String get payOptWallet => 'Wallet';

  @override
  String payOptWalletAll(String amount, String balance) {
    return 'Apne $balance ke balance se $amount bharein.';
  }

  @override
  String payOptWalletPart(String wallet, String rest) {
    return 'Wallet ke poore $wallet use karein, phir baaki $rest UPI se ya counter par bharein.';
  }

  @override
  String payWalletBreakdown(String paid, String bonus) {
    return 'Ismein $paid aapke jama kiye hue aur $bonus bonus hai.';
  }

  @override
  String get payOptUpi => 'UPI';

  @override
  String payOptUpiBody(String amount) {
    return 'Kisi bhi UPI app se $amount bharein.';
  }

  @override
  String get payOptCounter => 'Counter par';

  @override
  String payOptCounterBody(String amount) {
    return 'Reception par cash ya card se $amount bharein.';
  }

  @override
  String payRestTitle(String amount) {
    return '$amount bharna baaki hai';
  }

  @override
  String get payRestHow =>
      'Aapka wallet use ho gaya. Baaki ka payment kaise karna chahenge?';

  @override
  String get billingReadOnlyTitle => 'Abhi sirf dekh sakte hain';

  @override
  String billingReadOnlyGrace(String date) {
    return 'Aapki subscription ka payment baaki hai, isliye abhi kuch naya darj nahi ho sakta - na booking, na start, na payment. Sab kuch dekh sakte hain. Suspension se bachne ke liye $date se pehle Crayora ko payment karein.';
  }

  @override
  String get billingReadOnlySuspended =>
      'Aapki subscription suspended hai, isliye kuch naya darj nahi ho sakta. Kuch bhi delete nahi hua hai. Payment karke aage badhne ke liye Crayora se contact karein.';

  @override
  String get billingReadOnlyStaff =>
      'Salon abhi kuch naya darj nahi kar sakta - na booking, na start, na payment. Owner ise suljha rahe hain.';

  @override
  String get billingReadOnlyOther =>
      'Yeh salon abhi badlav darj nahi kar sakta. Crayora se contact karein.';

  @override
  String get billAlreadyPaid => 'Yeh bill pehle se bhara hai.';

  @override
  String get billPaidFromWallet => 'Wallet se payment ho gaya.';

  @override
  String get billUpiSent =>
      'Payment bhej diya gaya. Bank ki confirmation ke baad bill bhara hua dikhega.';

  @override
  String get billCounterTold =>
      'Counter ko pata hai. Paise lene par aapka bill bhara hua dikhega.';

  @override
  String get navHome => 'Home';

  @override
  String get navBook => 'Book';

  @override
  String get navMe => 'Main';

  @override
  String get homeGreetingNoName => 'Phir se swagat hai';

  @override
  String homeNextDueService(String service, String date) {
    return 'Aapka agla $service lagbhag $date ko hona hai';
  }

  @override
  String homeNextDue(String date) {
    return 'Aapki agli visit lagbhag $date ko hai';
  }

  @override
  String get homeBookNow => 'Abhi book karein';

  @override
  String get homeNextBooking => 'Aapki agli booking';

  @override
  String get homeWalletUnavailable =>
      'Aapka balance load nahi hua. Dobara try karne ke liye neeche kheenchein.';

  @override
  String get walletView => 'Wallet dekhein';

  @override
  String get referSubtitle => 'Dost ko bulaayein, dono ko credit';

  @override
  String bookStep(int step, int total) {
    return 'Step $step / $total';
  }

  @override
  String get bookChooseService => 'Service chunein';

  @override
  String get bookOther => 'Aur';

  @override
  String get bookNoServices => 'Abhi booking ke liye koi service nahi hai.';

  @override
  String get bookAddOnsTitle => 'Kuch aur jodein?';

  @override
  String get bookAddOnsHint =>
      'Optional. Jab tak aap tick na karein, kuch nahi judta.';

  @override
  String get bookStylistTime => 'Stylist aur time';

  @override
  String get bookStylist => 'Stylist';

  @override
  String get bookAnyone => 'Koi bhi';

  @override
  String get bookDate => 'Tareekh';

  @override
  String get bookNoTimes => 'Is din koi time khaali nahi hai.';

  @override
  String get bookTimesFailed =>
      'Khaali time load nahi hue. Apna connection check karein.';

  @override
  String get bookTotal => 'Total';

  @override
  String bookMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get bookContinue => 'Aage badhein';

  @override
  String get bookReview => 'Apni booking check karein';

  @override
  String get bookService => 'Service';

  @override
  String get bookAddOns => 'Add-ons';

  @override
  String get bookNone => 'Koi nahi';

  @override
  String get bookDateTime => 'Tareekh aur time';

  @override
  String get bookTakesAbout => 'Lagbhag time';

  @override
  String get bookPayAfter =>
      'Payment visit ke baad - wallet, UPI ya counter par.';

  @override
  String get bookChangeHint =>
      'Shuru hone tak aap yeh booking app mein cancel kar sakte hain.';

  @override
  String get bookConfirm => 'Booking pakki karein';

  @override
  String get bookSlotTaken =>
      'Yeh time abhi kisi aur ne le liya. Doosra chunein.';

  @override
  String get bookFailed =>
      'Booking nahi hui. Connection check karke dobara try karein.';

  @override
  String bookDone(String date) {
    return 'Book ho gaya. $date ko milte hain.';
  }

  @override
  String get bookingTitle => 'Aapki booking';

  @override
  String get bookingBooked => 'Booked';

  @override
  String get bookingInProgress => 'Chal raha hai';

  @override
  String get bookingCancelledStatus => 'Cancelled';

  @override
  String get bookingCancel => 'Booking cancel karein';

  @override
  String get bookingCancelAsk => 'Yeh booking cancel karein?';

  @override
  String get bookingCancelBody =>
      'Time salon ko wapas mil jayega. Kuch pay nahi hua, isliye kuch refund nahi.';

  @override
  String get bookingKeep => 'Rehne dein';

  @override
  String get bookingCancelled => 'Booking cancel ho gayi.';

  @override
  String get bookingCancelFailed =>
      'Cancel nahi hui. Connection check karke dobara try karein.';

  @override
  String get bookingNotFound => 'Yeh booking nahi mili.';

  @override
  String withStylist(String name) {
    return '$name ke saath';
  }

  @override
  String get historyPaid => 'Paid';

  @override
  String get historyUnpaid => 'Abhi payment nahi hua';

  @override
  String get meTitle => 'Main';

  @override
  String get meName => 'Naam';

  @override
  String get mePhone => 'Phone';

  @override
  String get meLanguage => 'Bhasha';

  @override
  String get meYourDataSub => 'Copy, mitana, aur kisse poochein';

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
  String get bookingMissed => 'Miss ho gayi';

  @override
  String get homeFirstVisit => 'Apni pehli visit book karein';

  @override
  String get joinIntro =>
      'Judte hi aapke salon ka app khul jayega. Code counter par rakhe card par hai.';

  @override
  String get homeBookAgain => 'Apni agli visit book karein';

  @override
  String get docsTitle => 'Receipts aur invoices';

  @override
  String get docsSub => 'Har top-up aur har paid visit ke liye';

  @override
  String get docsEmpty =>
      'Abhi kuch nahi. Paise jodne par receipt aur visit ka payment karne par bill yahan dikhega.';

  @override
  String get docsFailed => 'Aapki receipts aur invoices load nahi hui.';

  @override
  String get docReceipt => 'Receipt';

  @override
  String get docReceiptNote =>
      'Yeh aapke wallet mein jode gaye credit ki receipt hai. Yeh tax invoice nahi hai.';

  @override
  String get docTaxInvoice => 'Tax invoice';

  @override
  String get docBillOfSupply => 'Bill of supply';

  @override
  String get docNumber => 'Number';

  @override
  String get docDate => 'Tareekh';

  @override
  String get docAmountPaid => 'Paid amount';

  @override
  String get docBonusAdded => 'Bonus credit joda gaya';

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
  String get docPaidWith => 'Payment kaise hua';

  @override
  String get docPaidWallet => 'Wallet';

  @override
  String get docPaidBonus => 'Bonus credit';

  @override
  String get docPaidOther => 'UPI ya counter par';

  @override
  String get docNoGst => 'Koi GST nahi laga.';

  @override
  String get moreTitle => 'Aur';

  @override
  String get moreServicesSub => 'Keemat, time, aur menu mein kya hai';

  @override
  String get moreAddOnsSub =>
      'Extras jo customer chun sakte hain - kabhi pehle se tick nahi';

  @override
  String get moreTeamSub => 'Yahan kaun kaam karta hai';

  @override
  String get rulesTitle => 'Rules';

  @override
  String get moreRulesSub => 'Wallet bonus, Refer & Earn, reminders';

  @override
  String get hoursTitle => 'Timings';

  @override
  String get moreHoursSub => 'Salon kab khula hai';

  @override
  String get billingTitle => 'Billing';

  @override
  String get moreBillingSub => 'Crayora ke saath aapka plan';

  @override
  String get profileTitle => 'Salon profile';

  @override
  String get moreProfileSub => 'Naam, contact, GST aur privacy contact';

  @override
  String get rulesFooter =>
      'Bonus credit kitne din chale, yeh aap tay karte hain. Baaki rules Crayora aapke saath set karta hai - badalne ke liye apne Crayora contact se kahein.';

  @override
  String get rulesBonus => 'Bonus';

  @override
  String rulesBonusValue(String bonus, String every) {
    return 'Har $every par $bonus';
  }

  @override
  String get rulesNone => 'Koi nahi';

  @override
  String get rulesSmallestTopup => 'Sabse chhota top-up';

  @override
  String get rulesBonusLasts => 'Bonus kitne din chalta hai';

  @override
  String rulesDays(int days) {
    return '$days din';
  }

  @override
  String get rulesPaidCredit => 'Paid credit';

  @override
  String get rulesNeverExpires => 'Kabhi expire nahi hota';

  @override
  String get rulesReferrer => 'Invite karne wale customer ko';

  @override
  String get rulesFriend => 'Judne wale dost ko';

  @override
  String get rulesReferralWhen =>
      'Dost ki pehli visit complete aur paid hone ke baad hi milta hai.';

  @override
  String get rulesReminders => 'Reminders';

  @override
  String get rulesRemindAfter => 'Customers ko yaad dilayein';

  @override
  String get rulesCancellation => 'Cancellation policy';

  @override
  String get hoursFooter =>
      'Customer sirf kisi stylist ke kaam ke time mein book kar sakte hain, chhutti ke din kabhi nahi.';

  @override
  String get hoursNotSet => 'Aapki timings abhi record nahi hain.';

  @override
  String get hoursClosed => 'Band';

  @override
  String get billingActive => 'Active';

  @override
  String get billingGrace => 'Payment baaki - sirf dekhne ke liye';

  @override
  String get billingSuspended => 'Suspended';

  @override
  String get billingClosing => 'Band ho raha hai';

  @override
  String get billingUnbilled => 'Abhi bill nahi hua';

  @override
  String get billingFooter =>
      'Crayora aapse app ka bill leta hai. Aapke customers ka payment aapke apne account mein jaata hai, Crayora ko kabhi nahi.';

  @override
  String get billingPlan => 'Plan';

  @override
  String get billingStatus => 'Status';

  @override
  String get billingMonthly => 'Monthly';

  @override
  String get billingYearly => 'Yearly';

  @override
  String get billingPaidUntil => 'Kab tak paid hai';

  @override
  String get profileFooter =>
      'Aapka logo, rang aur fonts Crayora ke saath set hote hain. Badalne ke liye apne Crayora contact se kahein.';

  @override
  String get profileLegalName => 'Legal naam';

  @override
  String get profileAddress => 'Pata';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileNoGst => 'Registered nahi';

  @override
  String get profilePrivacyContact => 'Privacy contact';

  @override
  String get rulesNever => 'Kabhi expire nahi hota';

  @override
  String get rulesExpiryAsk => 'Bonus credit kitne din chale?';

  @override
  String get rulesExpiryNote =>
      'Yeh ab se diye jaane wale bonus par lagu hoga. Pehle diya gaya bonus apni date rakhega. Paid credit kabhi expire nahi hota.';

  @override
  String rulesExpirySaved(String lasts) {
    return 'Save ho gaya. Naya bonus: $lasts.';
  }

  @override
  String get rulesSaveFailed =>
      'Save nahi hua. Connection check karke dobara try karein.';

  @override
  String get hoursBookable => 'Customer kab book kar sakte hain';

  @override
  String get hoursNoneSet =>
      'Abhi kisi stylist ka kaam ka time set nahi hai, isliye customer book nahi kar sakte. Team mein har stylist ka hafta set karein.';

  @override
  String get hoursSetUnderTeam => 'Team mein time set karein';

  @override
  String get hoursHolidays => 'Chhuttiyan aur time off';

  @override
  String get hoursNoHolidays => 'Aage koi chhutti ya time off nahi hai.';

  @override
  String get hoursAddHoliday => 'Chhutti jodein';

  @override
  String get hoursSalonClosed => 'Salon band';

  @override
  String get hoursRemove => 'Hatayein';

  @override
  String get hoursHolidayReason => 'Kaaran (optional)';

  @override
  String get hoursHolidayAdd => 'Salon band karein';

  @override
  String get hoursHolidayAdded =>
      'Chhutti jud gayi. Us samay koi booking nahi dikhegi.';

  @override
  String get hoursSaveFailed =>
      'Save nahi hua. Connection check karke dobara try karein.';

  @override
  String get staffHoursTitle => 'Kaam ka time';

  @override
  String get staffHoursNone => 'Time set nahi - book nahi ho sakte';

  @override
  String staffHoursFor(String name) {
    return '$name ka hafta';
  }

  @override
  String get staffHoursNote =>
      'Customer is stylist ko sirf isi time mein book kar sakte hain.';

  @override
  String get staffHoursDayOff => 'Chhutti';

  @override
  String get staffHoursSave => 'Time save karein';

  @override
  String staffHoursSaved(String name) {
    return 'Save ho gaya. Customer $name ko is time mein book kar sakte hain.';
  }

  @override
  String staffHoursInvalid(String day) {
    return '$day ko end time start ke baad hona chahiye.';
  }

  @override
  String get loginsTitle => 'Kaun sign in kar sakta hai';

  @override
  String get loginsIntro =>
      'Manager aur stylist aapki tarah sign in karte hain: salon code, phir apna number aur us par aaya code.';

  @override
  String get loginsAdd => 'Login jodiye';

  @override
  String get loginsName => 'Naam';

  @override
  String get loginsPhone => 'Unka mobile number';

  @override
  String get loginsRoleOwner => 'Malik';

  @override
  String get loginsRoleManager => 'Manager';

  @override
  String get loginsRoleStylist => 'Stylist';

  @override
  String get loginsManagerHint => 'Din ka kaam, menu aur team sambhalte hain';

  @override
  String get loginsStylistHint =>
      'Din dekhte hain aur service shuru aur poori karte hain';

  @override
  String get loginsSave => 'Jodiye';

  @override
  String loginsAdded(String name) {
    return '$name ab sign in kar sakte hain';
  }

  @override
  String get loginsCanSignIn => 'Sign in kar sakte hain';

  @override
  String get loginsNotYet => 'Abhi sign in nahin kiya';

  @override
  String get loginsSwitchedOff => 'Band hai';

  @override
  String get loginsSwitchOff => 'Band kijiye';

  @override
  String get loginsSwitchOn => 'Chaalu kijiye';

  @override
  String get loginsNumberInUse =>
      'Yeh number pehle se kisi salon mein sign in karta hai. Pehle woh login band karwana hoga.';

  @override
  String get loginsPlanLimit =>
      'Aapke plan mein aur staff login ki jagah nahin hai. Koi ek login band kijiye, ya bade plan ke liye Crayora se kahiye.';

  @override
  String get loginsBadPhone => 'Yeh sahi mobile number nahin hai.';

  @override
  String get loginsNameRequired => 'Unka naam likhiye.';

  @override
  String get loginsOwnLogin => 'Aapka apna login band nahin kiya ja sakta.';

  @override
  String get loginsFailed =>
      'Yeh nahin hua. Internet dekhiye aur phir se koshish kijiye.';

  @override
  String get loginsSendCode => 'Unhe code bhejiye';

  @override
  String loginsCodeIntro(String last4, String name) {
    return 'Humne ••••$last4 par code bheja hai. $name se code padhkar batane ko kahiye, aur yahan likhiye.';
  }

  @override
  String get loginsCode => 'Unka code';

  @override
  String get loginsWrongCode =>
      'Yeh code match nahi hua. Unse phir se padhkar batane ko kahiye.';

  @override
  String get loginsTooManyCodes =>
      'Is number par bahut saare code bheje ja chuke hain. Kuch minute rukkar phir koshish kijiye.';

  @override
  String get loginsSendFailed =>
      'Code nahin bheja ja saka. Ek minute baad phir koshish kijiye.';

  @override
  String get loginsWhyCode =>
      'Login sirf usi number ke liye judta hai jo us vyakti ke paas hai - taaki koi kisi aur ke number se na joda jaye.';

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
    return '$name ke saath';
  }

  @override
  String dayHeaderSummary(int booked, int done) {
    return '$booked book · $done poore';
  }

  @override
  String get dayEmptyTitle => 'Abhi tak din shaant hai';

  @override
  String get dayEmptyBody => 'Booking aur walk-in aate hi yahan dikhenge.';

  @override
  String get yourDataLoadFailed =>
      'Aapki pasand load nahin ho saki. Internet jaanchein aur phir koshish karein.';

  @override
  String get addMoneyOtherAmount => 'Ya rakam likhein';

  @override
  String get walkInChooseCustomer => 'Customer chunein';

  @override
  String get walkInChooseService => 'Service chunein';

  @override
  String get walkInPickServiceFirst =>
      'Khaali samay dekhne ke liye service chunein.';

  @override
  String get walkInNoCustomers =>
      'Abhi koi customer nahin. Walk-in customer pehle aapka QR code scan karke judein.';

  @override
  String get catalogueEmptyCanAdd =>
      'Abhi yahan kuch nahi. Menu mein pehla jodne ke liye Add dabayein.';

  @override
  String get joinAgeQuestion => 'Aapki umar kya hai?';

  @override
  String get joinAgeAdult => '18 ya usse zyada';

  @override
  String get joinAgeMinor => '18 se kam';

  @override
  String get joinGuardianIntro =>
      '18 se kam umar walon ke liye mata-pita ya abhibhavak ki sahmati zaroori hai. Kripya phone unhein dein.';

  @override
  String get joinGuardianName => 'Mata-pita ya abhibhavak ka poora naam';

  @override
  String joinGuardianConfirm(String salon) {
    return 'Main inka mata-pita ya abhibhavak hoon, aur main sahmat hoon ki $salon upar bataye anusaar inki jaankari rakhe.';
  }

  @override
  String get joinMinorNoOffers =>
      '18 se kam umar walon ko offer aur visit reminder kabhi nahin bheje jaate.';

  @override
  String get joinAgeRequired =>
      'Kripya batayein ki aapki umar 18 ya usse zyada hai ya nahin.';

  @override
  String get joinGuardianRequired =>
      'Mata-pita ya abhibhavak apna naam likhein aur box par tick karein.';

  @override
  String get joinTermsLine =>
      'Aage badhkar aap service ki sharton se sahmat hote hain.';

  @override
  String get linkTerms => 'Service ki sharten';

  @override
  String get linkPrivacy => 'Privacy policy';

  @override
  String get linkRefunds => 'Refund aur cancel karna';

  @override
  String get linkAbout => 'Crayora ke baare mein';

  @override
  String get meLegalHeading => 'Niyam aur neetiyan';

  @override
  String get consoleOnlyMessage =>
      'Yeh Crayora operator khaata hai. Salon console mein sambhale jaate hain.';

  @override
  String get consentMinorLocked => '18 se kam umar ke liye uplabdh nahin';

  @override
  String get linkLicences => 'Open-source licence';

  @override
  String get nomineeHeading => 'Aapki or se kaam karne wala vyakti';

  @override
  String get nomineeExplain =>
      'Agar aapki mrityu ho jaaye ya aap khud kuch na kar sakein, to yahan jiska naam aap denge, woh aapke data par aapke adhikaron ka istemaal kar sakta hai - use dekhna, sudhaarna ya mitwana.';

  @override
  String get nomineeNone => 'Abhi kisi ka naam nahin diya.';

  @override
  String get nomineeAdd => 'Kisi ka naam dein';

  @override
  String get nomineeChange => 'Badlein';

  @override
  String get nomineeRemove => 'Hatayein';

  @override
  String get nomineeName => 'Unka poora naam';

  @override
  String get nomineePhone => 'Unka mobile number';

  @override
  String get nomineeRelation => 'Aapse unka rishta (vaikalpik)';

  @override
  String get nomineeSave => 'Save karein';

  @override
  String get nomineeNameRequired => 'Unka naam likhein.';

  @override
  String get nomineeInvalidPhone => '10 ankon ka mobile number likhein.';

  @override
  String get rulesBirthdayHeading => 'Janamdin';

  @override
  String get rulesBirthdayOffer => 'Janamdin offer';

  @override
  String get rulesBirthdayOff => 'Band';

  @override
  String get rulesBirthdayAsk =>
      'Customers ko unke janamdin par kya milta hai?';

  @override
  String get rulesBirthdayNote =>
      'Apne shabdon mein, jaise \"free head massage\". Jin customers ne apna janamdin joda hai aur offer ke liye haan kaha hai, unhein yeh us din milta hai, aur poore mahine dikhta hai. Aap ise counter par dete hain - unke wallet mein kuch nahin judta.';

  @override
  String get rulesBirthdayHint => 'free head massage';

  @override
  String get rulesBirthdaySave => 'Save karein';

  @override
  String get rulesBirthdayTurnOff => 'Band karein';

  @override
  String get rulesBirthdaySaved => 'Janamdin offer save ho gaya.';

  @override
  String get meBirthday => 'Aapka janamdin';

  @override
  String meBirthdayAdd(String salon) {
    return '$salon se janamdin ka tohfa paane ke liye jodein';
  }

  @override
  String meBirthdayExplain(String salon) {
    return 'Sirf din aur mahina - saal kabhi nahin. $salon ise janamdin ki shubhkaamna aur offer ke liye istemaal karta hai, agar aapne offer ke liye haan kaha hai. Ise kabhi bhi hata sakte hain.';
  }

  @override
  String get meBirthdayMonth => 'Mahina';

  @override
  String get meBirthdayDay => 'Din';

  @override
  String get meBirthdaySave => 'Save karein';

  @override
  String get meBirthdayRemove => 'Hatayein';

  @override
  String get homeBirthdayTitle => 'Janamdin ka mahina mubarak!';

  @override
  String homeBirthdayBody(String offer) {
    return '$offer - ise counter par dikhayein.';
  }

  @override
  String get joinStepSalon => 'Salon';

  @override
  String get joinStepNumber => 'Number';

  @override
  String get joinStepCode => 'Code';

  @override
  String get joinScanSub =>
      'Sabse tez. Yeh counter par poster ya card par hai.';

  @override
  String get joinCodeGuide =>
      'CRAY- se shuru hota hai. Na mile to counter par poochhein.';

  @override
  String get joinPerkBook => 'Kuch tap mein apni visit book karein';

  @override
  String get joinPerkWallet => 'Aapka wallet, bill aur raseedein ek jagah';

  @override
  String get joinPerkRemind => 'Visit ka samay hone par yaad dilana';

  @override
  String get phoneSub => 'Hum is number par SMS se 6 ankon ka code bhejenge.';

  @override
  String get phoneGuide => '10 ank, aage 0 ya +91 ke bina.';

  @override
  String get otpVerify => 'Verify karein';

  @override
  String get otpChangeNumber => 'Badlein';

  @override
  String get otpWaitingForSms =>
      'SMS ka intezaar hai. App ke padhne se pehle aapka phone aapse poochhega.';

  @override
  String get otpFilledFromSms => 'Code aapke SMS se bhara gaya.';

  @override
  String get joinedContinue => 'Chaliye shuru karein';

  @override
  String get meTileBills => 'Bills';

  @override
  String get meSectionDetails => 'Aapki jaankari';

  @override
  String get meSectionActivity => 'Aapki activity';

  @override
  String get meSectionPrivacy => 'Privacy';

  @override
  String get meEditProfile => 'Profile badlein';

  @override
  String get meEditProfileSub => 'Aapka naam, number aur bhasha';

  @override
  String get meNoName => 'Apna naam jodein';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutTitle => 'Is phone se sign out karein?';

  @override
  String get signOutBody =>
      'Aapki visits, wallet aur bill salon ke paas surakshit rehte hain. Wapas aane ke liye salon code aur apna number phir se daalein.';

  @override
  String get signOutUnsent =>
      'Is phone ke kuch badlav abhi bheje nahi gaye hain. Internet se judein, unhe jaane dein, phir sign out karein.';

  @override
  String get profileSaved => 'Profile save ho gayi';

  @override
  String get profileLoadFailed =>
      'Aapki profile load nahi ho saki. Connection check karein aur phir koshish karein.';

  @override
  String get profileNameLabel => 'Poora naam';

  @override
  String get profileNameHint => 'Jaise Asha Rao';

  @override
  String profileNameHelp(String salon) {
    return '$salon aapko isi naam se bulayega aur bill par likhega.';
  }

  @override
  String get profileEmailLabel => 'Email (zaroori nahin)';

  @override
  String profileEmailHelp(String salon) {
    return '$salon aapki receipt aur bill isi email par bhejega. Nahin chahiye to khaali chhod dein.';
  }

  @override
  String get profileEmailInvalid => 'Yeh email address sahi nahin lag raha.';

  @override
  String get profileNameLength => 'Naam mein 2 se 60 akshar hone chahiye.';

  @override
  String get profileNameInvalid =>
      'Yeh naam jaisa nahi lagta. Akshar use karein.';

  @override
  String get profileErased =>
      'Aapke anurodh par aapki jaankari mita di gayi thi, isliye badalne ko kuch nahi hai.';

  @override
  String get profileLanguageHelp =>
      'App aur salon ke aapko messages isi bhasha mein honge.';

  @override
  String get profileBirthdayAdd => 'Apna janamdin jodein';

  @override
  String get profileSave => 'Badlav save karein';

  @override
  String get profileChangeNumber => 'Badlein';

  @override
  String get profileChangeNumberTitle => 'Apna number badlein';

  @override
  String profileChangeNumberBody(String salon) {
    return 'Aapka number hi $salon ki pehchaan hai ki yeh aap hain, isliye ise app mein nahi badla ja sakta. Yahan badlav maangein: salon confirm karega ki yeh aap hain, phir aapka account, wallet aur visits naye number par aa jayenge.';
  }

  @override
  String get profileOtherCorrection => 'Kuch aur galat hai? Sudhaar maangein';

  @override
  String profileCorrectionBody(String salon) {
    return '$salon ko batayein ki aapki jaankari mein kya galat hai. Unhe 30 dinon mein jawab dena hoga.';
  }

  @override
  String get profileCorrectionDetail => 'Kya badalna chahiye? (optional)';

  @override
  String get profileCorrectionDetailHint =>
      'Jaise mere bill par janamdin galat hai';

  @override
  String get profileNumberDetailHint => 'Jaise mujhe call karne ka sahi samay';

  @override
  String get profileNumberRequestPrefix => 'Phone number badalna';

  @override
  String get profileCorrectionSend => 'Badlav maangein';

  @override
  String get homeQuickTitle => 'Aap kya karna chahenge?';

  @override
  String get homeTileBirthday => 'Janamdin';

  @override
  String get homeServicesTitle => 'Services';

  @override
  String get homeSeeAll => 'Sab dekhein';

  @override
  String get searchHint => 'Haircut, facial, spa khojein…';

  @override
  String searchNothing(String query) {
    return 'Yahan \"$query\" naam ka kuch nahi hai. Koi aur shabd try karein ya sab dekhein.';
  }

  @override
  String searchAll(int count) {
    return 'Sabhi $count services';
  }

  @override
  String searchFound(int count) {
    return '$count mili';
  }

  @override
  String get moreTileWalkIn => 'Walk-in';

  @override
  String get moreTileAttention => 'Dhyaan dein';

  @override
  String get moreSectionMenu => 'Menu aur team';

  @override
  String get moreSectionSalon => 'Aapka salon';

  @override
  String get moreLoginsTitle => 'Kaun sign in kar sakta hai';

  @override
  String get moreLoginsSub => 'Jin numbers se aapki team sign in karti hai';

  @override
  String get navBookings => 'Bookings';

  @override
  String get bookingsTitle => 'Meri bookings';

  @override
  String get bookingsSub => 'Aane wali, poori hui aur cancel - sab ek jagah';

  @override
  String get bookingsAll => 'Sabhi';

  @override
  String get bookingsUpcoming => 'Aane wali';

  @override
  String get bookingsDone => 'Poori hui';

  @override
  String get bookingsCancelled => 'Cancel';

  @override
  String get bookingsToday => 'Aaj';

  @override
  String get bookingsTomorrow => 'Kal';

  @override
  String bookingsInDays(int days) {
    return '$days din mein';
  }

  @override
  String get bookingsPayNow => 'Abhi pay karein';

  @override
  String get bookingsBookAgain => 'Phir se book karein';

  @override
  String get bookingsNone =>
      'Abhi koi booking nahi. Aapki pehli booking aur uske baad ki sab yahan dikhengi.';

  @override
  String get bookingsNoneDone => 'Abhi koi poori hui visit nahi.';

  @override
  String get bookingsNoneCancelled => 'Kuch bhi cancel ya chhoota nahi.';

  @override
  String get bookingStepBooked => 'Book ho gayi';

  @override
  String get bookingStepDay => 'Aapki visit ka din';

  @override
  String get bookingStepDone => 'Poora hua';

  @override
  String get bookingBookedTitle => 'Aapki booking ho gayi!';

  @override
  String bookingBookedBody(String date, String time) {
    return '$date ko $time baje milte hain.';
  }

  @override
  String searchFor(String name) {
    return '\"$name\" khojein';
  }

  @override
  String get homeTileSearch => 'Khojein';

  @override
  String get homeCategoriesTitle => 'Aap kya dhoondh rahe hain?';

  @override
  String get updateAvailable => 'App ka naya version taiyaar hai.';

  @override
  String get updateNow => 'Update karein';

  @override
  String get updateRequiredTitle => 'Kripya app update karein';

  @override
  String get updateRequiredBody =>
      'Yeh version ab salon ke saath kaam nahi karta. Update mein ek minute lagta hai, aur aapki bookings, wallet aur bill sab surakshit rehte hain.';

  @override
  String get walletTopupPaused =>
      'App mein paise jodna abhi ruka hua hai. Aap counter par pay kar sakte hain.';

  @override
  String get kindHair => 'Baal';

  @override
  String get kindBeard => 'Daadhi';

  @override
  String get kindNails => 'Nakhoon';

  @override
  String get kindFacial => 'Facial';

  @override
  String get kindSpa => 'Spa';

  @override
  String get kindMakeup => 'Makeup';

  @override
  String get kindColour => 'Rang';

  @override
  String get kindWax => 'Waxing';

  @override
  String get kindOther => 'Aur';

  @override
  String get staffDoorLink => 'Salon owner ya staff? Yahan sign in karein';

  @override
  String get staffDoorBack =>
      'Staff nahi hain? Customer ke roop mein sign in karein';

  @override
  String get staffDoorTitle => 'Staff sign-in';

  @override
  String get staffDoorIntro =>
      'Salon ke owner, manager aur stylist ke liye. Salon code daalein, phir woh number jo owner ne aapke liye joda hai.';

  @override
  String get staffPhoneTitle => 'Aapka kaam ka number';

  @override
  String staffPhoneSub(String salon) {
    return 'Woh number jo $salon ne aapke login ke liye joda hai. Hum aapko 6 ankon ka code bhejenge.';
  }

  @override
  String staffConfirmTitle(String salon) {
    return '$salon mein sign in karein';
  }

  @override
  String get staffConfirmBody =>
      'Aap apne staff login se sign in karenge. Agar aap yahan customer bhi hain, to woh alag account hai - uske liye customer sign-in use karein.';

  @override
  String get staffNotAdded =>
      'Yeh number is salon ka login nahi hai. Owner se ise app mein jodne ko kahein, ya customer ke roop mein sign in karein.';

  @override
  String get noticeGateTitle => 'Privacy notice aur terms';

  @override
  String get noticeGateSub =>
      'Zaroori - kholne ke liye tap karein aur ant tak padhein';

  @override
  String get noticeGateDone => 'Padh liya aur sahmat';

  @override
  String get noticeEnd => 'Notice ka ant';

  @override
  String get noticeScrollHint =>
      'Aage badhne ke liye notice ke ant tak scroll karein.';

  @override
  String get noticeReadAll =>
      'Aapne poora padh liya. Ab aap box par tick kar sakte hain.';

  @override
  String get noticeAgree =>
      'Maine notice padh li hai aur Terms of Service se sahmat hoon';

  @override
  String get noticeAgreeLocked => 'Pehle notice ant tak padhein';

  @override
  String get noticeRequired =>
      'Kripya privacy notice kholein, ant tak padhein aur box par tick karein.';

  @override
  String get startCodeTitle => 'Aapka start code';

  @override
  String get startCodeHow =>
      'Baithne par ise apne stylist ko batayein - woh ise daal kar shuru karenge. Ise sirf aap dekh sakte hain.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSystem => 'Phone ki setting ke anusaar';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String get bannersTitle => 'Banners';

  @override
  String get bannersSub => 'Aapke customers ki home screen par tasveerein';

  @override
  String get bannersAdd => 'Banner jodein';

  @override
  String get bannersNone =>
      'Abhi koi banner nahi. Customers ka swagat ek tasveer se karne ke liye ek jodein.';

  @override
  String get bannersMax =>
      'Aapke 5 banner hain, jo adhiktam hai. Doosra jodne ke liye ek hatayein.';

  @override
  String bannersSizeTitle(int width, int height) {
    return '$width × $height pixel upload karein';
  }

  @override
  String get bannersSizeBody =>
      'Ek chaudi tasveer, 12:5. JPG, PNG ya WebP, 1.5 MB se kam. Shabd aur chehre kinaaron se door rakhein.';

  @override
  String get bannersLive => 'Dikh raha hai';

  @override
  String get bannersNotLive => 'Nahi dikh raha';

  @override
  String get bannersEdit => 'Badlein';

  @override
  String get bannersMoveUp => 'Upar karein';

  @override
  String get bannersMoveDown => 'Neeche karein';

  @override
  String get bannersDelete => 'Hatayein';

  @override
  String get bannersDeleteAsk => 'Yeh banner hatayein?';

  @override
  String get bannersKeep => 'Rehne dein';

  @override
  String get bannersDeleted => 'Banner hata diya gaya';

  @override
  String get bannersTooBig =>
      'Yeh tasveer 1.5 MB se badi hai. Chhoti tasveer chunein.';

  @override
  String bannersShapeNote(int width, int height) {
    return 'Yeh tasveer $width × $height hai. Preview ke anusaar yeh katkar fit hogi - perfect fit ke liye 1200 × 500 use karein.';
  }

  @override
  String get bannersPickFirst => 'Pehle ek tasveer chunein.';

  @override
  String get bannersBadDates => 'End date start date ke baad honi chahiye.';

  @override
  String get bannersSaved =>
      'Banner save ho gaya. Customers ise kuch hi second mein dekhenge.';

  @override
  String get bannersChoose => 'Tasveer chunne ke liye tap karein';

  @override
  String get bannersChange => 'Tasveer badlein';

  @override
  String get bannersTitleLabel => 'Vivaran (optional)';

  @override
  String get bannersTitleHint => 'Jaise Diwali makeover';

  @override
  String get bannersTitleHelp =>
      'Screen reader use karne wale customers ko padhkar sunaya jaata hai.';

  @override
  String get bannersActionLabel => 'Tap karne par kholein';

  @override
  String get bannersShow => 'Ise dikhayein';

  @override
  String get bannersFromNow => 'Abhi se';

  @override
  String bannersFrom(String date) {
    return '$date se';
  }

  @override
  String get bannersNoEnd => 'Koi end date nahi';

  @override
  String bannersUntil(String date) {
    return '$date tak';
  }

  @override
  String get bannersClearDates => 'Dates hatayein';

  @override
  String get bannersSave => 'Banner save karein';

  @override
  String get bannerActionNone => 'Kuch nahi';

  @override
  String get bannerActionBook => 'Book';

  @override
  String get bannerActionBookings => 'Meri bookings';

  @override
  String get bannerActionWallet => 'Paise jodein';

  @override
  String get bannerActionRefer => 'Refer & Earn';

  @override
  String get bannerActionSearch => 'Khojein';

  @override
  String get rulesWinBackHeading => 'Wapsi offer';

  @override
  String get rulesWinBackOffer => 'Wapsi offer';

  @override
  String rulesWinBackValue(String offer, int days) {
    return '$offer · $days din baad';
  }

  @override
  String get rulesWinBackAsk => 'Customer ko wapas kya laata hai?';

  @override
  String get rulesWinBackNote =>
      'Apne shabdon mein, jaise \"agli visit par 20% off\". Jo customer itne samay se nahin aaya - ya uske usual gap ka dugna, agar woh zyada hai - use yeh ek baar push se milta hai, agar usne offer ke liye haan kaha hai. Jisne pehle se book kar liya hai, use kuch nahin bheja jaata. Aap ise counter par dete hain - unke wallet mein kuch nahin judta.';

  @override
  String get rulesWinBackHint => 'agli visit par 20% off';

  @override
  String get rulesWinBackAfter => 'Kitne din baad bhejein';

  @override
  String get rulesWinBackSaved => 'Wapsi offer save ho gaya.';

  @override
  String get dashDueTitle => 'Visit ka samay';

  @override
  String dashDueSummary(int due, int soon, int lapsed) {
    return '$due due · $soon is hafte · $lapsed chhoote hue';
  }

  @override
  String get dashDueEmpty => 'Abhi kisi ka samay nahin hua hai.';

  @override
  String get dueIntro =>
      'Woh customers jinka usual gap poora ho gaya hai, ya hone wala hai. Ek call kisi bhi message se zyada customers wapas laati hai. Jinhone pehle se book kar liya hai, woh yahan nahin hain.';

  @override
  String get dueStateDue => 'Samay ho gaya';

  @override
  String get dueStateSoon => 'Is hafte';

  @override
  String get dueStateLapsed => 'Chhoote hue';

  @override
  String dueLastVisit(String date, int visits) {
    return 'Pichhli visit $date · $visits visits';
  }

  @override
  String get dueCall => 'Call karein';

  @override
  String dueCallFailed(String phone) {
    return 'Is phone se call nahin ho sakti. Number hai $phone.';
  }

  @override
  String get dashInsightsTitle => 'Kamai kahan se';

  @override
  String get dashByStylist => 'Stylist ke hisaab se';

  @override
  String dashStylistLine(int visits, String tips) {
    return '$visits visits · tip $tips';
  }

  @override
  String get dashUnassigned => 'Kisi ko nahin saunpa';

  @override
  String get dashTopServices => 'Top services';

  @override
  String get dashTopAddOns => 'Top add-ons';

  @override
  String dashCountMoney(int count, String money) {
    return '$count · $money';
  }

  @override
  String get dashAddOnTakeUp => 'Add-on wali visits';

  @override
  String dashAddOnTakeUpValue(int part, int whole) {
    return '$whole mein se $part';
  }

  @override
  String get dashTopCustomers => 'Top customers';

  @override
  String get dashWinBack => 'Wapsi offer';

  @override
  String dashWinBackValue(int sent, int returned) {
    return '$sent bheje · $returned laute';
  }

  @override
  String get dashInsightsEmpty => 'Is period mein abhi kuch poora nahin hua.';

  @override
  String get addOnGoesWith => 'Kiske saath';

  @override
  String get addOnGoesWithHint =>
      'Sirf un services ke saath dikhega jin par aap tick karein.';

  @override
  String get rateTitle => 'Aapki visit kaisi rahi?';

  @override
  String get rateBody => 'Rating dene ke liye star par tap karein.';

  @override
  String rateWith(String name) {
    return '$name ke saath';
  }

  @override
  String rateStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count star',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String get ratePrivate => 'Aapki rating sirf salon tak jaati hai.';

  @override
  String get rateWhatWrong => 'Kya behtar ho sakta tha? (optional)';

  @override
  String get rateComment => 'Kuch aur kehna hai? (optional)';

  @override
  String get rateSend => 'Rating bhejein';

  @override
  String get rateFailed => 'Rating nahi bheji ja saki. Phir se koshish karein.';

  @override
  String get rateTooLate => 'Yeh visit ab rate karne ke liye bahut purani hai.';

  @override
  String get rateThanksTitle => 'Dhanyavaad';

  @override
  String get rateThanksBody => 'Salon aapki baat padhega.';

  @override
  String get rateThanksAskReview =>
      'Salon aapki baat padhega. Chahein to aap public review bhi de sakte hain.';

  @override
  String get rateLeaveReview => 'Public review dein';

  @override
  String get ratingsTitle => 'Rating';

  @override
  String get ratingsEmpty =>
      'Abhi koi rating nahi. Har visit ke baad customers se poochha jaata hai.';

  @override
  String ratingsSummary(String average, int count, int low) {
    return 'Average $average · $count rating · $low dekhne laayak';
  }

  @override
  String get ratingsAverage => 'Average';

  @override
  String get ratingsCount => 'Rating';

  @override
  String get ratingsLow => '3 ya kam star';

  @override
  String get ratingsPeriod =>
      'Pichhle 90 din. Rating dene wale har customer ko aapka public review link dikhta hai, chahe rating kuch bhi ho.';

  @override
  String get reviewLinkTitle => 'Public review link';

  @override
  String get reviewLinkNote =>
      'Aam taur par aapka Google review link. Rating ke baad har customer ko dikhega - khush ho ya nahi. Koi link na dena ho to khaali chhodein.';

  @override
  String get reviewLinkField => 'Link (https://...)';

  @override
  String get reviewLinkSaved => 'Review link save hua.';

  @override
  String get reviewLinkBad => 'Yeh https:// link nahi lagta.';

  @override
  String get reviewLinkUnset => 'Set nahi';

  @override
  String get rulesReferralCap => 'Har refer karne wale ke mahine ke inaam';

  @override
  String get rulesReferralCapNone => 'Koi seema nahi';

  @override
  String rulesReferralCapValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inaam',
      one: '1 inaam',
    );
    return '$_temp0';
  }

  @override
  String get addOnPickService =>
      'Kam se kam ek service chunein, warna yeh add-on koi book nahi kar payega.';
}
