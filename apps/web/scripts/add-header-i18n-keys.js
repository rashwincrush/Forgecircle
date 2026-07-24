const fs = require('fs');
const path = require('path');
const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

const K = {
  header: {
    postJob: { en: 'Post Job', hi: 'नौकरी पोस्ट करें', ar: 'نشر وظيفة', ta: 'வேலை பதிவு', bn: 'চাকরি পোস্ট করুন' },
    postJobAria: { en: 'Post a new job', hi: 'एक नई नौकरी पोस्ट करें', ar: 'نشر وظيفة جديدة', ta: 'புதிய வேலையை பதிவு செய்யவும்', bn: 'নতুন চাকরি পোস্ট করুন' },
    mentor: { en: 'Mentor', hi: 'मेंटर', ar: 'مرشد', ta: 'வழிகாட்டி', bn: 'মেন্টর' },
    mentorAria: { en: 'Become a mentor or view mentees', hi: 'मेंटर बनें या मेंटी देखें', ar: 'كن مرشداً أو عرض المتدربين', ta: 'வழிகாட்டியாக ஆவது அல்லது mentees-ஐக் காணுவது', bn: 'মেন্টর হন বা মেন্টি দেখুন' },
    findJobs: { en: 'Find Jobs', hi: 'नौकरियां खोजें', ar: 'البحث عن وظائف', ta: 'வேலைகள் தேடு', bn: 'চাকরি খুঁজুন' },
    findJobsAria: { en: 'Browse available jobs', hi: 'उपलब्ध नौकरियां ब्राउज़ करें', ar: 'تصفح الوظائف المتاحة', ta: 'கிடைக்கும் வேலைகளை உலாவு', bn: 'উপলব্ধ চাকরি ব্রাউজ করুন' },
    invite: { en: 'Invite', hi: 'आमंत्रित करें', ar: 'دعوة', ta: 'அழைக்கவும்', bn: 'আমন্ত্রণ' },
    inviteAria: { en: 'Invite new users', hi: 'नए उपयोगकर्ताओं को आमंत्रित करें', ar: 'دعوة مستخدمين جدد', ta: 'புதிய பயனர்களை அழைக்கவும்', bn: 'নতুন ব্যবহারকারীদের আমন্ত্রণ করুন' },
    newDrive: { en: 'New Drive', hi: 'नया ड्राइव', ar: 'حملة جديدة', ta: 'புதிய தேர்வு', bn: 'নতুন ড্রাইভ' },
    newDriveAria: { en: 'Create a new placement drive', hi: 'एक नया प्लेसमेंट ड्राइव बनाएं', ar: 'إنشاء حملة توظيف جديدة', ta: 'புதிய பணிநிலை இயக்கத்தை உருவாக்கு', bn: 'নতুন প্লেসমেন্ট ড্রাইভ তৈরি করুন' },
    openNavigation: { en: 'Open navigation menu', hi: 'नेविगेशन मेनू खोलें', ar: 'فتح قائمة التنقل', ta: 'வழிசெலுத்தல் மெனுவைத் திற', bn: 'নেভিগেশন মেনু খুলুন' },
    closeNavigation: { en: 'Close navigation menu', hi: 'नेविगेशन मेनू बंद करें', ar: 'إغلاق قائمة التنقل', ta: 'வழிசெலுத்தல் மெனுவை மூடு', bn: 'নেভিগেশন মেনু বন্ধ করুন' },
    userMenu: { en: 'User menu', hi: 'उपयोगकर्ता मेनू', ar: 'قائمة المستخدم', ta: 'பயனர் மெனு', bn: 'ব্যবহারকারী মেনু' },
    noEmail: { en: 'No email provided', hi: 'कोई ईमेल प्रदान नहीं किया गया', ar: 'لم يتم توفير بريد إلكتروني', ta: 'மின்னஞ்சல் வழங்கப்படவில்லை', bn: 'কোনো ইমেল প্রদান করা হয়নি' },
    yourProfile: { en: 'Your Profile', hi: 'आपकी प्रोफ़ाइल', ar: 'ملفك الشخصي', ta: 'உங்கள் சுயவிவரம்', bn: 'আপনার প্রোফাইল' },
    companyDetails: { en: 'Company Details', hi: 'कंपनी विवरण', ar: 'تفاصيل الشركة', ta: 'நிறுவன விவரங்கள்', bn: 'কোম্পানির বিবরণ' },
    helpCenter: { en: 'Help Center', hi: 'सहायता केंद्र', ar: 'مركز المساعدة', ta: 'உதவி மையம்', bn: 'সাহায্য কেন্দ্র' },
    contactUs: { en: 'Contact Us', hi: 'हमसे संपर्क करें', ar: 'اتصل بنا', ta: 'எங்களைத் தொடர்பு கொள்ளவும்', bn: 'আমাদের সাথে যোগাযোগ করুন' },
    signingOut: { en: 'Signing out...', hi: 'साइन आउट हो रहा है...', ar: 'جارٍ تسجيل الخروج...', ta: 'வெளியேறுகிறது...', bn: 'সাইন আউট হচ্ছে...' },
    signOut: { en: 'Sign out', hi: 'साइन आउट', ar: 'تسجيل الخروج', ta: 'வெளியேறு', bn: 'সাইন আউট' },
    failedSignOut: { en: 'Failed to sign out. Please try again.', hi: 'साइन आउट विफल। कृपया पुनः प्रयास करें।', ar: 'فشل تسجيل الخروج. يرجى المحاولة مرة أخرى.', ta: 'வெளியேறல் தோல்வியடைந்தது. தயவு செய்து மீண்டும் முயற்சிக்கவும்.', bn: 'সাইন আউট ব্যর্থ। অনুগ্রহ করে আবার চেষ্টা করুন।' },
    twoFactorEnabled: { en: 'Two-factor authentication enabled', hi: 'दो-कारक प्रमाणीकरण सक्षम', ar: 'المصادقة الثنائية مفعّلة', ta: 'இரு-காரணி அங்கீகரிப்பு இயக்கப்பட்டது', bn: 'দুই-ফ্যাক্টর প্রমাণীকরণ সক্ষম' },
    twoFactorEnabledAria: { en: 'Two-factor authentication is enabled on this account', hi: 'इस खाते पर दो-कारक प्रमाणीकरण सक्षम है', ar: 'المصادقة الثنائية مفعّلة على هذا الحساب', ta: 'இந்த கணக்கில் இரு-காரணி அங்கீகரிப்பு இயக்கப்பட்டுள்ளது', bn: 'এই অ্যাকাউন্টে দুই-ফ্যাক্টর প্রমাণীকরণ সক্ষম' },
    impersonating: { en: 'Impersonating: {{name}}', hi: 'प्रतिरूपण: {{name}}', ar: 'انتحال الهوية: {{name}}', ta: 'போலியாகச் செயல்படுதல்: {{name}}', bn: 'ছদ্মবেশ: {{name}}' },
    user: { en: 'User', hi: 'उपयोगकर्ता', ar: 'المستخدم', ta: 'பயனர்', bn: 'ব্যবহারকারী' },
    sessionExpiresIn: { en: '(Session expires in {{minutes}}m)', hi: '(सत्र {{minutes}} मिनट में समाप्त होगा)', ar: '(تنتهي الجلسة خلال {{minutes}} د)', ta: '(அமர்வு {{minutes}} நிமிடங்களில் முடிவடையும்)', bn: '(সেশন {{minutes}} মিনিটে শেষ হবে)' },
    viewOnlyMode: { en: 'View-only mode', hi: 'केवल देखने वाला मोड', ar: 'وضع العرض فقط', ta: 'காண்பு மட்டும் பயன்முறை', bn: 'কেবল দেখার মোড' },
    endSession: { en: 'End Session', hi: 'सत्र समाप्त करें', ar: 'إنهاء الجلسة', ta: 'அமர்வை முடி', bn: 'সেশন শেষ করুন' },
    impersonationEnded: { en: 'Impersonation session ended', hi: 'प्रतिरूपण सत्र समाप्त', ar: 'انتهت جلسة انتحال الهوية', ta: 'போலியாகச் செயல்படும் அமர்வு முடிந்தது', bn: 'ছদ্মবেশ সেশন শেষ হয়েছে' },
    failedEndImpersonation: { en: 'Failed to end impersonation: {{error}}', hi: 'प्रतिरूपण समाप्त करने में विफल: {{error}}', ar: 'فشل إنهاء انتحال الهوية: {{error}}', ta: 'போலியாகச் செயல்படுதலை முடிக்க முடியவில்லை: {{error}}', bn: 'ছদ্মবেশ শেষ করতে ব্যর্থ: {{error}}' },
  },
  roles: {
    superAdmin: { en: 'Super Admin', hi: 'सुपर एडमिन', ar: 'المشرف المميز', ta: 'சூப்பர் நிர்வாகி', bn: 'সুপার অ্যাডমিন' },
    admin: { en: 'Administrator', hi: 'प्रशासक', ar: 'المسؤول', ta: 'நிர்வாகி', bn: 'অ্যাডমিনিস্ট্রেটর' },
    employer: { en: 'Employer', hi: 'नियोक्ता', ar: 'صاحب العمل', ta: 'வேலை வழங்குநர்', bn: 'নিয়োগকর্তা' },
    student: { en: 'Student', hi: 'छात्र', ar: 'طالب', ta: 'மாணவர்', bn: 'ছাত্র' },
    alumni: { en: 'Alumni', hi: 'एलुमनाई', ar: 'الخريج', ta: 'பழைய மாணவர்', bn: 'অ্যালুমনাই' },
    placementOfficer: { en: 'Placement Officer', hi: 'प्लेसमेंट अधिकारी', ar: 'مسؤول التوظيف', ta: 'பணிநிலை அதிகாரி', bn: 'প্লেসমেন্ট অফিসার' },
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
