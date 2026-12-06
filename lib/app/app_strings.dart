import 'package:flutter/widgets.dart';

String tr(BuildContext context, String key) {
  final isArabic = Localizations.localeOf(context).languageCode == 'ar';
  final values = _strings[key];
  if (values == null) return key;
  return isArabic ? values[1] : values[0];
}

const Map<String, List<String>> _strings = {
  'appName': ['HealthyLife', 'HealthyLife'],
  'tagline': [
    'Your journey to a healthier life starts here.',
    'رحلتك نحو حياة أكثر صحة تبدأ هنا.',
  ],
  'language': ['العربية', 'English'],
  'login': ['Log In', 'تسجيل الدخول'],
  'welcome': ['Welcome', 'أهلًا بيك'],
  'welcomeBack': ['Welcome back!', 'أهلًا بعودتك!'],
  'welcomeMessage': [
    'Log in to continue your healthy journey.',
    'سجّل دخولك لمتابعة رحلتك الصحية.',
  ],
  'email': ['Email Address', 'البريد الإلكتروني'],
  'emailHint': ['you@example.com', 'you@example.com'],
  'password': ['Password', 'كلمة المرور'],
  'passwordHint': ['Enter your password', 'أدخل كلمة المرور'],
  'rememberMe': ['Remember me', 'تذكرني'],
  'forgotPassword': ['Forgot Password?', 'نسيت كلمة المرور؟'],
  'signIn': ['Log In', 'تسجيل الدخول'],
  'continueGoogle': ['Continue with Google', 'المتابعة باستخدام Google'],
  'noAccount': ["Don't have an account?", 'ليس لديك حساب؟'],
  'createAccount': ['Create Account', 'إنشاء حساب'],
  'signUp': ['Sign Up', 'إنشاء حساب'],
  'newAccount': ['New Account', 'حساب جديد'],
  'firstName': ['First Name', 'الاسم الأول'],
  'lastName': ['Last Name', 'اسم العائلة'],
  'firstNameHint': ['First name', 'الاسم الأول'],
  'lastNameHint': ['Last name', 'اسم العائلة'],
  'dateOfBirth': ['Date of Birth', 'تاريخ الميلاد'],
  'dateHint': ['DD / MM / YYYY', 'يوم / شهر / سنة'],
  'phone': ['Phone Number', 'رقم الهاتف'],
  'phoneHint': ['\u202A+20 100 123 4567\u202C', '\u202A+20 100 123 4567\u202C'],
  'confirmPassword': ['Confirm Password', 'تأكيد كلمة المرور'],
  'confirmPasswordHint': ['Repeat your password', 'أعد كتابة كلمة المرور'],
  'passwordRequirements': [
    'Password must contain:',
    'يجب أن تحتوي كلمة المرور على:',
  ],
  'passwordMin': ['At least 8 characters', '8 أحرف على الأقل'],
  'passwordUpper': [
    'At least one uppercase letter (A-Z)',
    'حرف كبير واحد على الأقل (A-Z)',
  ],
  'passwordSpecial': [
    'At least one special character (e.g. @, #, !)',
    'رمز خاص واحد على الأقل (مثل @ أو # أو !)',
  ],
  'passwordNoSpace': ['No spaces', 'بدون مسافات'],
  'alreadyAccount': ['Already have an account?', 'لديك حساب بالفعل؟'],
  'resetPassword': ['Reset Password', 'إعادة تعيين كلمة المرور'],
  'resetDescription': [
    'Enter your email address and follow the instructions to reset your password.',
    'أدخل بريدك الإلكتروني واتبع التعليمات لإعادة تعيين كلمة المرور.',
  ],
  'backToLogin': ['Back to Log In', 'العودة لتسجيل الدخول'],
  'resetNotConnected': [
    'Password reset by email is not available yet: it needs the account server. No email was sent.',
    'استعادة كلمة المرور بالبريد غير متاحة بعد: تحتاج خدمة الحسابات على السيرفر. لم يتم إرسال أي بريد.',
  ],
  'yourHealthJourney': ['YOUR HEALTH JOURNEY', 'رحلتك الصحية'],
  'personalInfoTitle': ["Let's Get to Know You!", 'خلينا نتعرف عليك!'],
  'personalInfoDescription': [
    'Tell us a little about yourself so we can personalize your HealthyLife experience.',
    'أخبرنا ببعض المعلومات عنك لنخصص تجربتك في HealthyLife.',
  ],
  'height': ['Height', 'الطول'],
  'heightHint': ['e.g. 178', 'مثال: 178'],
  'currentWeight': ['Current Weight', 'الوزن الحالي'],
  'currentWeightHint': ['e.g. 80', 'مثال: 80'],
  'targetWeight': ['Target Weight', 'الوزن المستهدف'],
  'targetWeightHint': ['e.g. 75', 'مثال: 75'],
  'cm': ['cm', 'سم'],
  'kg': ['kg', 'كجم'],
  'gender': ['Gender', 'النوع'],
  'male': ['Male', 'ذكر'],
  'female': ['Female', 'أنثى'],
  'activityLevel': ['Activity Level', 'مستوى النشاط'],
  'selectActivity': ['Select your activity level', 'اختر مستوى نشاطك'],
  'lowActivity': ['Low — Mostly sitting', 'منخفض — معظم الوقت جلوس'],
  'moderateActivity': [
    'Moderate — Some daily activity',
    'متوسط — نشاط يومي بسيط',
  ],
  'highActivity': ['High — Very active', 'مرتفع — نشاط كبير'],
  'primaryGoal': ["What's Your Primary Goal?", 'ما هدفك الصحي الأساسي؟'],
  'selectGoal': ['Choose your health goal', 'اختر هدفك الصحي'],
  'loseWeight': ['Lose Weight', 'خسارة الوزن'],
  'maintainWeight': ['Maintain Weight', 'الحفاظ على الوزن'],
  'gainWeight': ['Gain Weight', 'زيادة الوزن'],
  'saveContinue': ['Save & Continue', 'حفظ ومتابعة'],
  'privateInfo': [
    'Your personal information is kept private and secure.',
    'نحافظ على خصوصية معلوماتك الشخصية وأمانها.',
  ],
  'required': ['This field is required.', 'هذا الحقل مطلوب.'],
  'invalidEmail': [
    'Enter a valid email address.',
    'أدخل بريدًا إلكترونيًا صحيحًا.',
  ],
  'passwordWeak': [
    'Your password does not meet all requirements.',
    'كلمة المرور لا تحقق كل الشروط المطلوبة.',
  ],
  'passwordMismatch': [
    'Passwords do not match.',
    'كلمتا المرور غير متطابقتين.',
  ],
  'enterFirstName': ['Enter your first name.', 'أدخل الاسم الأول.'],
  'enterLastName': ['Enter your last name.', 'أدخل اسم العائلة.'],
  'enterPhone': ['Enter your phone number.', 'أدخل رقم الهاتف.'],
  'invalidNumber': [
    'Enter a valid positive number.',
    'أدخل رقمًا موجبًا صحيحًا.',
  ],
  'selectGender': ['Please select your gender.', 'من فضلك اختر النوع.'],
  'selectActivityError': [
    'Please select your activity level.',
    'من فضلك اختر مستوى النشاط.',
  ],
  'selectGoalError': [
    'Please select your health goal.',
    'من فضلك اختر هدفك الصحي.',
  ],
  'demoNotice': [
    'Prototype mode: authentication is simulated until the backend is connected.',
    'وضع تجريبي: تسجيل الدخول محاكاة لحين ربط الـBackend.',
  ],
  'googleNotConnected': [
    'Google sign-in is not available yet: it needs the account server.',
    'تسجيل الدخول باستخدام Google غير متاح بعد: يحتاج خدمة الحسابات على السيرفر.',
  ],
  'homeTitle': ['Home', 'الرئيسية'],
  'homePlaceholder': [
    'Your Home screen will be implemented in a later step.',
    'سيتم تنفيذ الصفحة الرئيسية في مرحلة لاحقة.',
  ],
  'profileSaved': ['Profile step completed.', 'تم إكمال بياناتك الشخصية.'],
  'signOut': ['Sign Out', 'تسجيل الخروج'],
  'chooseDate': ['Choose date of birth', 'اختر تاريخ الميلاد'],
  'orDivider': ['OR', 'أو'],
  'invalidCredentials': [
    'Incorrect email or password.',
    'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  ],
  'signInFailed': [
    'Could not sign in. Please try again.',
    'تعذر تسجيل الدخول. حاول مرة أخرى.',
  ],
  'emailExists': [
    'An account with this email already exists.',
    'يوجد حساب مسجل بهذا البريد الإلكتروني بالفعل.',
  ],
  'signUpFailed': [
    'Could not create the account. Please try again.',
    'تعذر إنشاء الحساب. حاول مرة أخرى.',
  ],
  'passwordChanged': [
    'Your password has been changed.',
    'تم تغيير كلمة المرور.',
  ],
  'passwordChangeFailed': [
    'The current password is incorrect.',
    'كلمة المرور الحالية غير صحيحة.',
  ],
  'showPassword': ['Show password', 'إظهار كلمة المرور'],
  'hidePassword': ['Hide password', 'إخفاء كلمة المرور'],
};
