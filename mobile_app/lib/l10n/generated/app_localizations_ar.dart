// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'سند';

  @override
  String get settingsLabel => 'الإعدادات';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get arabic => 'العربية';

  @override
  String get english => 'English';

  @override
  String get bannedMessage => 'تم حظر حسابك. يرجى التواصل مع الدعم.';

  @override
  String get profileSettings => 'الإعدادات والملف الشخصي';

  @override
  String get phoneNumber => 'رقم الهاتف';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmPassword => 'تأكيد كلمة المرور';

  @override
  String get saveChanges => 'حفظ التغييرات';

  @override
  String get volunteer => 'متطوع';

  @override
  String get individual => 'محتاج للمساعدة';

  @override
  String get login => 'تسجيل الدخول';

  @override
  String get register => 'إنشاء حساب';

  @override
  String get home => 'الرئيسية';

  @override
  String get logout => 'تسجيل الخروج';

  @override
  String get loading => 'جاري التحميل...';

  @override
  String get error => 'حدث خطأ';

  @override
  String get success => 'تمت العملية بنجاح';

  @override
  String get welcomeBack => 'مرحباً بعودتك!';

  @override
  String get loginToContinue => 'سجل دخولك للمتابعة';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get loginButton => 'تسجيل الدخول 🚀';

  @override
  String get forgotPasswordLink => 'نسيت كلمة المرور؟';

  @override
  String get noAccountLink => 'ليس لديك حساب؟ أنشئ حساباً الآن';

  @override
  String get errorInvalidEmail => 'بريد إلكتروني غير صحيح';

  @override
  String get errorRequired => 'مطلوب';

  @override
  String get loggingIn => 'جاري تسجيل الدخول...';

  @override
  String welcomeUser(String name) {
    return '✅ أهلاً بك $name!';
  }

  @override
  String get errorLoginFailed => '❌ الإيميل أو كلمة المرور غير صحيحة!';

  @override
  String get errorServerDown => '⚠️ تأكد إن سيرفر الباك إند شغال!';

  @override
  String get registerTitle => 'حساب جديد';

  @override
  String get creatingAccount => 'جاري إنشاء الحساب...';

  @override
  String get errorPhoneInvalid =>
      '⚠️ رقم الهاتف يجب أن يكون 11 رقماً ويبدأ بـ 01';

  @override
  String get errorMediaRequired => '⚠️ لازم ترفع صورة البطاقة والسيلفي!';

  @override
  String get successRegister => '✅ تم إنشاء الحساب بنجاح!';

  @override
  String get errorRegisterFailed => '❌ حدث خطأ في التسجيل';

  @override
  String get errorInvalidPassword => '❌ كلمة المرور غير صحيحة';

  @override
  String get personalData => 'البيانات الشخصية 👤';

  @override
  String get fullName => 'الاسم (ثلاثي)';

  @override
  String get age => 'السن';

  @override
  String get gender => 'النوع';

  @override
  String get male => 'ذكر';

  @override
  String get female => 'أنثى';

  @override
  String get phone => 'رقم التليفون';

  @override
  String get loginData => 'بيانات الدخول 🔒';

  @override
  String get errorPasswordShort => 'كلمة المرور قصيرة';

  @override
  String get errorPasswordMismatch => 'كلمة المرور غير متطابقة!';

  @override
  String get accountType => 'نوع الحساب 🤝';

  @override
  String get searchForHelp => 'أبحث عن مساعدة';

  @override
  String get disabilityType => 'نوع الإعاقة';

  @override
  String get disabilityPhysical => 'حركية';

  @override
  String get disabilityVisual => 'بصرية';

  @override
  String get disabilityHearing => 'سمعية';

  @override
  String get disabilityMental => 'ذهنية';

  @override
  String get disabilityLearning => 'صعوبات تعلم';

  @override
  String get other => 'أخرى';

  @override
  String get enterDisability => 'اكتب نوع الإعاقة';

  @override
  String get requiredDocs => 'المستندات المطلوبة 📄';

  @override
  String get idCard => 'البطاقة';

  @override
  String get idCardReady => 'البطاقة جاهزة ✅';

  @override
  String get change => 'تغيير';

  @override
  String get selfie => 'سيلفي';

  @override
  String get selfieReady => 'السيلفي جاهز ✅';

  @override
  String get back => 'رجوع';

  @override
  String get next => 'التالي';

  @override
  String get createAccount => 'إنشاء الحساب 🚀';

  @override
  String get errorPhoneStart => 'رقم الهاتف يجب أن يكون 11 رقماً ويبدأ بـ 01';

  @override
  String get errorPasswordMin => 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';

  @override
  String get profileUpdated => '✅ تم تحديث الملف الشخصي بنجاح!';

  @override
  String get profileUpdateFailed => 'فشل تحديث الملف الشخصي';

  @override
  String get deleteAccountConfirmTitle => 'حذف الحساب نهائياً؟';

  @override
  String get deleteAccountConfirmMessage =>
      'هل أنت متأكد؟ سيتم مسح جميع بياناتك وطلباتك من النظام ولا يمكن استرجاعها.';

  @override
  String get cancel => 'إلغاء';

  @override
  String get yesDelete => 'نعم، احذف';

  @override
  String get deleteAccountFailed => 'فشل حذف الحساب';

  @override
  String get darkMode => 'الوضع الليلي';

  @override
  String get lightMode => 'الوضع النهاري';

  @override
  String get deleteAccountButton => 'حذف الحساب نهائياً';

  @override
  String get adminPanelTitle => 'لوحة تحكم الإدارة';

  @override
  String get volunteersTab => 'المتطوعون';

  @override
  String get individualsTab => 'المحتاجون';

  @override
  String get platformStats => 'إحصائيات المنصة';

  @override
  String get totalUsers => 'المستخدمون';

  @override
  String get totalRequests => 'الطلبات';

  @override
  String get bannedUsers => 'محظورون';

  @override
  String get noVolunteers => 'لا يوجد متطوعون مسجلون';

  @override
  String get noIndividuals => 'لا يوجد محتاجون مسجلون';

  @override
  String get userBanned => 'محظور';

  @override
  String get viewDetails => 'عرض التفاصيل';

  @override
  String get banUser => 'حظر';

  @override
  String get unbanUser => 'إلغاء الحظر';

  @override
  String confirmBan(String name) {
    return 'هل أنت متأكد من حظر $name؟';
  }

  @override
  String confirmUnban(String name) {
    return 'هل أنت متأكد من إلغاء حظر $name؟';
  }

  @override
  String get successBanned => '✅ تم حظر المستخدم';

  @override
  String get successUnbanned => '✅ تم إلغاء الحظر';

  @override
  String get successUserDeleted => '✅ تم حذف المستخدم نهائياً';

  @override
  String get errorDeleteUserFailed => 'فشل حذف المستخدم';

  @override
  String get errorServerDownAdmin => 'تأكد من تشغيل السيرفر!';

  @override
  String get errorConnection => 'خطأ في الاتصال';

  @override
  String get deleteUserTitle => 'حذف المستخدم';

  @override
  String confirmDeleteUser(String name) {
    return 'هل أنت متأكد من حذف $name؟';
  }

  @override
  String get noVolunteersYet => 'لا يوجد متطوعون بعد';

  @override
  String get noIndividualsYet => 'لا يوجد محتاجون بعد';

  @override
  String get cancelledRequests => 'الطلبات الملغاة';

  @override
  String get ratings => 'تقييمات';

  @override
  String get banUserAction => 'حظر المستخدم';

  @override
  String get unbanUserAction => 'إلغاء حظر المستخدم';

  @override
  String get helpRequestsTitle => 'طلبات المساعدة';

  @override
  String get notificationsActive => '🔔 تم تفعيل الإشعارات الفورية';

  @override
  String get connected => 'متصل';

  @override
  String get disconnected => 'غير متصل';

  @override
  String get errorLoadingRequests => 'خطأ في تحميل الطلبات';

  @override
  String get errorCallFailed => 'لا يمكن إجراء المكالمة';

  @override
  String get successRequestAccepted => '✅ تم قبول الطلب بنجاح!';

  @override
  String get errorAcceptFailed => '❌ فشل قبول الطلب';

  @override
  String get noRequests => 'لا توجد طلبات مساعدة حالياً';

  @override
  String get locationLabel => 'الموقع:';

  @override
  String get requestType => 'نوع المساعدة:';

  @override
  String get location => 'الموقع';

  @override
  String get detailsLabel => 'التفاصيل:';

  @override
  String get callButton => 'اتصال';

  @override
  String get acceptButton => 'قبول الطلب';

  @override
  String get waitingForApproval => 'في انتظار موافقة الشخص المحتاج';

  @override
  String get chatButton => 'محادثة';

  @override
  String get myRequestsTitle => 'طلباتي';

  @override
  String get successVolunteerAccepted => '✅ تم قبول المتطوع!';

  @override
  String get errorVolunteerRejected => '❌ تم رفض المتطوع';

  @override
  String get confirmCancelTitle => 'تأكيد الإلغاء';

  @override
  String get confirmCancelMessage =>
      'هل أنت متأكد من رغبتك في إلغاء هذا الطلب نهائياً؟';

  @override
  String get confirmCancelAcceptedMessage =>
      'تم قبول طلبك بالفعل من قبل متطوع. الإلغاء الآن سيقوم بإشعاره. هل تود المتابعة؟';

  @override
  String get yesCancel => 'نعم، إلغاء';

  @override
  String get successRequestCancelled => '✅ تم إلغاء الطلب بنجاح';

  @override
  String get errorCancelFailed => 'فشل في إلغاء الطلب';

  @override
  String get newHelpRequestTitle => 'طلب مساعدة جديد';

  @override
  String get requestDetailsLabel => 'تفاصيل الطلب';

  @override
  String get sendRequestButton => 'إرسال الطلب';

  @override
  String get successRequestCreated => '✅ تم إنشاء الطلب بنجاح!';

  @override
  String get errorCreateRequestFailed => 'خطأ في إنشاء الطلب';

  @override
  String get noRequestsYet => 'لم تقم بإنشاء أي طلبات بعد';

  @override
  String get clickToCreate => 'اضغط على الزر أدناه لإنشاء طلب';

  @override
  String get statusPending => 'قيد الانتظار';

  @override
  String get statusAccepted => 'تم القبول من متطوع';

  @override
  String get statusConfirmed => 'مؤكد';

  @override
  String get cancelRequestButton => 'إلغاء الطلب';

  @override
  String get volunteerLabel => 'المتطوع:';

  @override
  String get requestHelpButton => 'طلب مساعدة';

  @override
  String get settingsAndProfile => 'الإعدادات والملف الشخصي';

  @override
  String get accept => 'قبول';

  @override
  String get reject => 'رفض';

  @override
  String get complete => 'إنهاء';

  @override
  String get rejectButton => 'رفض';

  @override
  String get completeButton => 'إنهاء';

  @override
  String get forgotPasswordTitle => 'نسيت كلمة المرور';

  @override
  String get enterPhoneNumber => 'أدخل رقم هاتفك';

  @override
  String get verificationCodeSent => 'سنرسل رمز تحقق مكون من 6 أرقام إلى رقمك';

  @override
  String get sendCodeButton => 'إرسال الرمز';

  @override
  String get errorInvalidPhone => 'رقم هاتف غير صحيح';

  @override
  String get verificationCodeTitle => 'رمز التحقق';

  @override
  String get enterVerificationCode => 'أدخل رمز التحقق';

  @override
  String codeSentTo(String phone) {
    return 'تم إرسال رمز مكون من 6 أرقام للرقم $phone';
  }

  @override
  String get verifyButton => 'تحقق';

  @override
  String get errorInvalidOtp => 'رمز التحقق غير صحيح';

  @override
  String get newPasswordTitle => 'كلمة مرور جديدة';

  @override
  String get setNewPassword => 'تعيين كلمة مرور جديدة';

  @override
  String get successPasswordReset => 'تم تغيير كلمة المرور!';

  @override
  String get changeButton => 'تغيير';

  @override
  String get adminDialogTitle => 'لوحة الإدارة 🛡️';

  @override
  String get adminDialogHint => 'أدخل الرمز السري للمتابعة';

  @override
  String get adminDialogPlaceholder => '••••••••';

  @override
  String get enterButton => 'دخول';

  @override
  String get motto => 'معاً.. لغدٍ أفضل ❤️';

  @override
  String get errorInvalidOtpLength => 'أدخل 6 أرقام';

  @override
  String get sentSuccess => 'تم الإرسال بنجاح!';

  @override
  String get newPasswordLabel => 'كلمة المرور الجديدة';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String ratingsCount(int count) {
    return '($count تقييم)';
  }

  @override
  String requestsCount(int count) {
    return '$count طلب';
  }

  @override
  String get noName => 'بدون اسم';

  @override
  String get noPhone => 'لا يوجد رقم';

  @override
  String get bannedTitle => 'تم حظر حسابك';

  @override
  String get bannedDetail =>
      'بسبب السلوك السيئ والتقييمات المنخفضة، تم حظر حسابك بشكل دائم من منصة سند';

  @override
  String get supportContact => 'للاستفسار، يرجى التواصل مع الدعم الفني';

  @override
  String get backToLogin => 'العودة لتسجيل الدخول';

  @override
  String get rateVolunteer => 'قيّم المتطوع';

  @override
  String get selectRatingError => 'الرجاء اختيار تقييم';

  @override
  String get thanksForRating => '✅ شكراً لتقييمك!';

  @override
  String get ratingFailed => '❌ فشل إرسال التقييم';

  @override
  String get commentLabel => 'تعليق (اختياري)';

  @override
  String get commentHint => 'شاركنا رأيك في الخدمة...';

  @override
  String get sendButton => 'إرسال';

  @override
  String get userDetailsTitle => 'تفاصيل المستخدم';

  @override
  String get retryButton => 'إعادة المحاولة';

  @override
  String get errorLoadingUserDetails => 'فشل تحميل بيانات المستخدم';

  @override
  String get errorServerConnection => 'خطأ في الاتصال بالسيرفر';

  @override
  String get activeStatus => 'نشط';

  @override
  String get documentsAndImages => 'المستندات والصور';

  @override
  String get idCardPhoto => 'صورة البطاقة الشخصية';

  @override
  String get personalPhoto => 'الصورة الشخصية';

  @override
  String get tapToViewFull => 'اضغط للعرض بالحجم الكامل';

  @override
  String get noImage => 'لا توجد صورة';

  @override
  String get imageLoadFailed => 'فشل تحميل الصورة';

  @override
  String get volunteerStats => 'إحصائيات المتطوع';

  @override
  String get individualStats => 'إحصائيات المحتاج';

  @override
  String get ratingLabel => 'التقييم';

  @override
  String get acceptedRequests => 'طلبات مقبولة';

  @override
  String get completedRequests => 'طلبات مكتملة';

  @override
  String get totalRequestsLabel => 'إجمالي الطلبات';

  @override
  String get volunteerRole => 'متطوع';

  @override
  String get needyRole => 'محتاج مساعدة';

  @override
  String get noMessagesYet => 'لا توجد رسائل بعد';

  @override
  String get startConversation => 'ابدأ المحادثة الآن!';

  @override
  String get typeMessage => 'اكتب رسالة...';

  @override
  String get recordingStatus => 'جاري التسجيل...';

  @override
  String get micPermissionError => 'يرجى منح إذن الميكروفون';

  @override
  String get errorStartingRecord => 'حدث خطأ أثناء بدء التسجيل';

  @override
  String get errorReadingAudio => 'فشل قراءة الملف الصوتي';

  @override
  String get errorUploadingAudio => 'فشل رفع الصوت';

  @override
  String get errorSendingMessage => 'فشل إرسال الرسالة';

  @override
  String get noAudioUrl => 'لم يُرجع الخادم رابط الصوت';

  @override
  String get performanceStats => 'إحصائيات الأداء';

  @override
  String get updatedTooltip => 'تحديث';

  @override
  String get totalReceived => 'إجمالي المستلمة';

  @override
  String get banDialogTitle => '⛔ تم حظر حسابك';

  @override
  String get banReasonShort => 'لقد تم حظر حسابك لسوء سلوكك';

  @override
  String get okButton => 'حسناً';

  @override
  String get newRequestNotificationTitle => '🆕 طلب مساعدة جديد';

  @override
  String get requestAcceptedNotificationTitle => '✅ تم قبول عرضك';

  @override
  String requestAcceptedNotificationBody(Object name) {
    return 'قبل $name عرضك للمساعدة';
  }

  @override
  String get newVolunteerOfferTitle => '👋 متطوع جديد';

  @override
  String newVolunteerOfferBody(Object name) {
    return 'تقدم $name لمساعدتك';
  }

  @override
  String get reconnectErrorMessage => 'فشل الاتصال بعد عدة محاولات';

  @override
  String get helpLabel => 'مساعدة';

  @override
  String get unknownLocation => 'غير محدد';

  @override
  String get needyPerson => 'الشخص المحتاج';

  @override
  String get loadingRegister => 'جاري إنشاء الحساب...';

  @override
  String get publicProfileTitle => 'الملف الشخصي العام';

  @override
  String get reviews => 'التقييمات';

  @override
  String get averageRating => 'متوسط التقييم';

  @override
  String get noReviewsYet => 'لا توجد تقييمات بعد';

  @override
  String get totalReviews => 'إجمالي التقييمات';

  @override
  String get deleteReviewConfirmTitle => 'حذف التعليق؟';

  @override
  String get deleteReviewConfirmMessage =>
      'هل أنت متأكد من حذف هذا التعليق؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get readMore => 'اقرأ المزيد';

  @override
  String get readLess => 'عرض أقل';

  @override
  String get reportUser => 'الإبلاغ عن المستخدم';

  @override
  String get reportUserTitle => 'الإبلاغ عن المستخدم';

  @override
  String get reportReasonHint => 'اذكر سبب الإبلاغ...';

  @override
  String get reportReasonLabel => 'السبب';

  @override
  String get reportSubmit => 'إرسال البلاغ';

  @override
  String get reportSubmitted => 'تم إرسال البلاغ بنجاح';

  @override
  String get reportFailed => 'فشل إرسال البلاغ';

  @override
  String get reportReasonRequired => 'يرجى إدخال سبب البلاغ';

  @override
  String get adminReportsTitle => 'البلاغات';

  @override
  String get reportsManagement => 'إدارة البلاغات';

  @override
  String get reportStatusPending => 'قيد المراجعة';

  @override
  String get reportStatusResolved => 'تم الحل';

  @override
  String get reportStatusDismissed => 'تم الرفض';

  @override
  String get reporterIdLabel => 'المُبلِّغ';

  @override
  String get reportedUserIdLabel => 'المُبلَّغ عنه';

  @override
  String get resolveReport => 'حل البلاغ';

  @override
  String get dismissReport => 'رفض البلاغ';

  @override
  String get adminNotesHint => 'ملاحظات الإدارة (اختياري)...';

  @override
  String get reportResolvedSuccess => 'تم حل البلاغ';

  @override
  String get reportDismissedSuccess => 'تم رفض البلاغ';

  @override
  String get reportActionFailed => 'فشل تنفيذ الإجراء';

  @override
  String get noReportsYet => 'لا توجد بلاغات بعد';

  @override
  String get errorLoadingReports => 'فشل تحميل البلاغات';
}
