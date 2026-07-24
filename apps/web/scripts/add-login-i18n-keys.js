const fs = require('fs');
const path = require('path');
const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

const K = {
  auth: {
    tagline: {
      en: 'Log in to connect with alumni, find opportunities, and advance your career.',
      hi: 'एलुमनाई से जुड़ने, अवसर खोजने और अपने करियर को आगे बढ़ाने के लिए लॉग इन करें।',
      ar: 'سجّل الدخول للتواصل مع الخريجين، وإيجاد الفرص، وتطوير مسيرتك المهنية.',
      ta: 'பழைய மாணவர்களுடன் இணைந்து, வாய்ப்புகளைக் கண்டறிந்து, உங்கள் வாழ்க்கையை மேம்படுத்த உள்நுழைக.',
      bn: 'অ্যালুমনাইদের সাথে সংযুক্ত হতে, সুযোগ খুঁজতে এবং আপনার ক্যারিয়ার এগিয়ে নিতে লগ ইন করুন।',
    },
    loginSubtitle: {
      en: 'Log in to your ForgeCircle account.',
      hi: 'अपने ForgeCircle खाते में लॉग इन करें।',
      ar: 'سجّل الدخول إلى حساب ForgeCircle الخاص بك.',
      ta: 'உங்கள் ForgeCircle கணக்கில் உள்நுழைக.',
      bn: 'আপনার ForgeCircle অ্যাকাউন্টে লগ ইন করুন।',
    },
    lockoutMessage_one: {
      en: 'Too many failed login attempts. Your account is locked. Please try again in {{count}} minute.',
      hi: 'बहुत अधिक असफल लॉगिन प्रयास। आपका खाता लॉक है। कृपया {{count}} मिनट में पुनः प्रयास करें।',
      ar: 'محاولات تسجيل دخول فاشلة كثيرة. تم قفل حسابك. يرجى المحاولة مرة أخرى خلال {{count}} دقيقة.',
      ta: 'மிக அதிகமான தோல்வியடைந்த உள்நுழைவு முயற்சிகள். உங்கள் கணகு பூட்டப்பட்டுள்ளது. {{count}} நிமிடத்தில் மீண்டும் முயற்சிக்கவும்.',
      bn: 'অনেকগুলি ব্যর্থ লগইন প্রচেষ্টা। আপনার অ্যাকাউন্ট লক করা হয়েছে। দয়া করে {{count}} মিনিটের মধ্যে আবার চেষ্টা করুন।',
    },
    lockoutMessage_other: {
      en: 'Too many failed login attempts. Your account is locked. Please try again in {{count}} minutes.',
      hi: 'बहुत अधिक असफल लॉगिन प्रयास। आपका खाता लॉक है। कृपया {{count}} मिनट में पुनः प्रयास करें।',
      ar: 'محاولات تسجيل دخول فاشلة كثيرة. تم قفل حسابك. يرجى المحاولة مرة أخرى خلال {{count}} دقائق.',
      ta: 'மிக அதிகமான தோல்வியடைந்த உள்நுழைவு முயற்சிகள். உங்கள் கணகு பூட்டப்பட்டுள்ளது. {{count}} நிமிடங்களில் மீண்டும் முயற்சிக்கவும்.',
      bn: 'অনেকগুলি ব্যর্থ লগইন প্রচেষ্টা। আপনার অ্যাকাউন্ট লক করা হয়েছে। দয়া করে {{count}} মিনিটের মধ্যে আবার চেষ্টা করুন।',
    },
    otpRequired: {
      en: 'Please enter the verification code from your authenticator app.',
      hi: 'कृपया अपने ऑथेंटिकेटर ऐप से सत्यापन कोड दर्ज करें।',
      ar: 'يرجى إدخال رمز التحقق من تطبيق المصادقة الخاص بك.',
      ta: 'உங்கள் அங்கீகரிப்பு பயன்பாட்டிலிருந்து சரிபார்ப்புக் குறியீட்டை உள்ளிடவும்.',
      bn: 'অনুগ্রহ করে আপনার অথেনটিকেটর অ্যাপ থেকে যাচাইকরণ কোডটি লিখুন।',
    },
    unexpectedError: {
      en: 'An unexpected error occurred. Please try again.',
      hi: 'एक अप्रत्याशित त्रुटि हुई। कृपया पुनः प्रयास करें।',
      ar: 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.',
      ta: 'ஒரு எதிர்பாராத பிழை ஏற்பட்டது. தயவு செய்து மீண்டும் முயற்சிக்கவும்.',
      bn: 'একটি অপ্রত্যাশিত ত্রুটি ঘটেছে। অনুগ্রহ করে আবার চেষ্টা করুন।',
    },
    failedGoogle: {
      en: 'Failed to sign in with Google.',
      hi: 'Google से साइन इन करने में विफल।',
      ar: 'فشل تسجيل الدخول باستخدام Google.',
      ta: 'Google மூலம் உள்நுழைவு தோல்வியடைந்தது.',
      bn: 'Google দিয়ে লগ ইন ব্যর্থ হয়েছে।',
    },
    failedLinkedIn: {
      en: 'Failed to sign in with LinkedIn.',
      hi: 'LinkedIn से साइन इन करने में विफल।',
      ar: 'فشل تسجيل الدخول باستخدام LinkedIn.',
      ta: 'LinkedIn மூலம் உள்நுழைவு தோல்வியடைந்தது.',
      bn: 'LinkedIn দিয়ে লগ ইন ব্যর্থ হয়েছে।',
    },
    emailAddress: {
      en: 'Email address',
      hi: 'ईमेल पता',
      ar: 'عنوان البريد الإلكتروني',
      ta: 'மின்னஞ்சல் முகவரி',
      bn: 'ইমেল ঠিকানা',
    },
    emailPlaceholder: {
      en: 'name@example.com',
      hi: 'name@example.com',
      ar: 'name@example.com',
      ta: 'name@example.com',
      bn: 'name@example.com',
    },
    passwordPlaceholder: {
      en: 'Enter your password',
      hi: 'अपना पासवर्ड दर्ज करें',
      ar: 'أدخل كلمة المرور الخاصة بك',
      ta: 'உங்கள் கடவுச்சொல்லை உள்ளிடவும்',
      bn: 'আপনার পাসওয়ার্ড লিখুন',
    },
    hidePassword: {
      en: 'Hide password',
      hi: 'पासवर्ड छुपाएं',
      ar: 'إخفاء كلمة المرور',
      ta: 'கடவுச்சொல்லை மறைக்கவும்',
      bn: 'পাসওয়ার্ড লুকান',
    },
    showPassword: {
      en: 'Show password',
      hi: 'पासवर्ड दिखाएं',
      ar: 'إظهار كلمة المرور',
      ta: 'கடவுச்சொல்லைக் காட்டு',
      bn: 'পাসওয়ার্ড দেখান',
    },
    verificationCode: {
      en: 'Verification Code',
      hi: 'सत्यापन कोड',
      ar: 'رمز التحقق',
      ta: 'சரிபார்ப்புக் குறியீடு',
      bn: 'যাচাইকরণ কোড',
    },
    otpPlaceholder: {
      en: 'Enter 6-digit code',
      hi: '6-अंकों का कोड दर्ज करें',
      ar: 'أدخل الرمز المكوّن من 6 أرقام',
      ta: '6 இலக்கக் குறியீட்டை உள்ளிடவும்',
      bn: '6-সংখ্যার কোড লিখুন',
    },
    otpHint: {
      en: 'Enter the verification code from your authenticator app',
      hi: 'अपने ऑथेंटिकेटर ऐप से सत्यापन कोड दर्ज करें',
      ar: 'أدخل رمز التحقق من تطبيق المصادقة الخاص بك',
      ta: 'உங்கள் அங்கீகரிப்பு பயன்பாட்டிலிருந்து சரிபார்ப்புக் குறியீட்டை உள்ளிடவும்',
      bn: 'আপনার অথেনটিকেটর অ্যাপ থেকে যাচাইকরণ কোডটি লিখুন',
    },
    loginChecksInfo: {
      en: 'After login, we check: (1) Email verified? (2) Account approved? (3) Profile complete?',
      hi: 'लॉगिन के बाद, हम जांचते हैं: (1) ईमेल सत्यापित? (2) खाता स्वीकृत? (3) प्रोफ़ाइल पूर्ण?',
      ar: 'بعد تسجيل الدخول، نتحقق من: (1) هل تم التحقق من البريد الإلكتروني؟ (2) هل الحساب معتمد؟ (3) هل الملف الشخصي مكتمل؟',
      ta: 'உள்நுழைந்த பிறகு, நாங்கள் சரிபார்க்கிறோம்: (1) மின்னஞ்சல் சரிபார்க்கப்பட்டதா? (2) கணகு அங்கீகரிக்கப்பட்டதா? (3) சுயவிவரம் முழுமையானதா?',
      bn: 'লগইনের পরে, আমরা পরীক্ষা করি: (1) ইমেল যাচাই করা হয়েছে? (2) অ্যাকাউন্ট অনুমোদিত? (3) প্রোফাইল সম্পূর্ণ?',
    },
    signingIn: {
      en: 'Signing in...',
      hi: 'साइन इन हो रहा है...',
      ar: 'جارٍ تسجيل الدخول...',
      ta: 'உள்நுழைகிறது...',
      bn: 'সাইন ইন হচ্ছে...',
    },
    verifyCode: {
      en: 'Verify Code',
      hi: 'कोड सत्यापित करें',
      ar: 'تحقق من الرمز',
      ta: 'குறியீட்டை சரிபார்க்கவும்',
      bn: 'কোড যাচাই করুন',
    },
    continueWithLinkedIn: {
      en: 'Continue with LinkedIn',
      hi: 'LinkedIn के साथ जारी रखें',
      ar: 'المتابعة باستخدام LinkedIn',
      ta: 'LinkedIn மூலம் தொடரவும்',
      bn: 'LinkedIn দিয়ে চালিয়ে যান',
    },
    connecting: {
      en: 'Connecting...',
      hi: 'कनेक्ट हो रहा है...',
      ar: 'جارٍ الاتصال...',
      ta: 'இணைகிறது...',
      bn: 'সংযুক্ত হচ্ছে...',
    },
  },
};

let total = 0;
for (const loc of LOCALES) {
  const fp = path.join(LOCALES_DIR, `${loc}.json`);
  const c = JSON.parse(fs.readFileSync(fp, 'utf8'));
  let n = 0;
  for (const [ns, keys] of Object.entries(K)) {
    if (!c[ns]) c[ns] = {};
    for (const [k, tr] of Object.entries(keys)) {
      if (!c[ns][k]) {
        c[ns][k] = tr[loc];
        n++;
      }
    }
  }
  fs.writeFileSync(fp, JSON.stringify(c, null, 2) + '\n', 'utf8');
  console.log(`✅ ${loc}: +${n}`);
  total += n;
}
console.log(`Total: ${total}`);
