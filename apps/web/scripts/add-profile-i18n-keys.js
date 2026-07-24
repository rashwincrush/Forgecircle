const fs = require('fs');
const path = require('path');
const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

const T = (en, hi, ar, ta, bn) => ({ en, hi, ar, ta, bn });

const K = {
  profile: {
    // Loading / empty states
    loadingProfile: T(
      'Loading your profile...',
      'आपकी प्रोफ़ाइल लोड हो रही है...',
      'جارٍ تحميل ملفك الشخصي...',
      'உங்கள் சுயவிவரம் ஏற்றப்படுகிறது...',
      'আপনার প্রোফাইল লোড হচ্ছে...'
    ),
    profileNotFound: T(
      'Profile not found.',
      'प्रोफ़ाइल नहीं मिली।',
      'لم يتم العثور على الملف الشخصي.',
      'சுயவிவரம் காணப்படவில்லை.',
      'প্রোফাইল পাওয়া যায়নি।'
    ),

    // Header / actions
    profileSettings: T(
      'Profile Settings',
      'प्रोफ़ाइल सेटिंग्स',
      'إعدادات الملف الشخصي',
      'சுயவிவர அமைப்புகள்',
      'প্রোফাইল সেটিংস'
    ),
    profileCompletion: T(
      'Profile Completion',
      'प्रोफ़ाइल पूर्णता',
      'اكتمال الملف الشخصي',
      'சுயவிவர முழுமை',
      'প্রোফাইল সম্পূর্ণতা'
    ),
    profileAlt: T('Profile', 'प्रोफ़ाइल', 'الملف الشخصي', 'சுயவிவரம்', 'প্রোফাইল'),
    changeProfilePhoto: T(
      'Change profile photo',
      'प्रोफ़ाइल फोटो बदलें',
      'تغيير صورة الملف الشخصي',
      'சுயவிவரப் புகைப்படத்தை மாற்று',
      'প্রোফাইল ছবি পরিবর্তন করুন'
    ),
    removePhoto: T('Remove Photo', 'फोटो हटाएं', 'إزالة الصورة', 'புகைப்படத்தை நீக்கு', 'ছবি সরান'),
    removing: T('Removing...', 'हटाया जा रहा है...', 'جارٍ الإزالة...', 'நீக்கப்படுகிறது...', 'সরানো হচ্ছে...'),
    passwordConfiguration: T(
      'Password Configuration',
      'पासवर्ड कॉन्फ़िगरेशन',
      'إعدادات كلمة المرور',
      'கடவுச்சொல் உள்ளமைவு',
      'পাসওয়ার্ড কনফিগারেশন'
    ),
    cancelEditing: T(
      'Cancel Editing',
      'संपादन रद्द करें',
      'إلغاء التعديل',
      'திருத்தத்தை ரத்து செய்',
      'সম্পাদনা বাতিল করুন'
    ),

    // Sections
    personalInformation: T(
      'Personal Information',
      'व्यक्तिगत जानकारी',
      'المعلومات الشخصية',
      'தனிப்பட்ட தகவல்கள்',
      'ব্যক্তিগত তথ্য'
    ),
    professionalInformation: T(
      'Professional Information',
      'पेशेवर जानकारी',
      'المعلومات المهنية',
      'தொழில்முறை தகவல்கள்',
      'পেশাদার তথ্য'
    ),
    primaryDegree: T(
      'Primary Degree',
      'प्राथमिक डिग्री',
      'الدرجة العلمية الأساسية',
      'முதன்மை பட்டம்',
      'প্রাথমিক ডিগ্রি'
    ),
    aboutTitle: T('About', 'परिचय', 'نبذة', 'பற்றி', 'সম্পর্কে'),
    contactInformation: T(
      'Contact Information',
      'संपर्क जानकारी',
      'معلومات الاتصال',
      'தொடர்பு தகவல்கள்',
      'যোগাযোগের তথ্য'
    ),
    skillsAndAchievements: T(
      'Skills & Achievements',
      'कौशल और उपलब्धियां',
      'المهارات والإنجازات',
      'திறன்கள் மற்றும் சாதனைகள்',
      'দক্ষতা এবং অর্জন'
    ),
    achievements: T(
      'Achievements',
      'उपलब्धियां',
      'الإنجازات',
      'சாதனைகள்',
      'অর্জনসমূহ'
    ),

    // Field labels
    firstName: T('First Name', 'पहला नाम', 'الاسم الأول', 'முதல் பெயர்', 'প্রথম নাম'),
    lastName: T('Last Name', 'अंतिम नाम', 'اسم العائلة', 'கடைசி பெயர்', 'শেষ নাম'),
    phone: T('Phone', 'फ़ोन', 'الهاتف', 'தொலைபேசி', 'ফোন'),
    location: T('Location', 'स्थान', 'الموقع', 'இருப்பிடம்', 'অবস্থান'),
    dateOfBirth: T(
      'Date of Birth',
      'जन्म तिथि',
      'تاريخ الميلاد',
      'பிறந்த தேதி',
      'জন্ম তারিখ'
    ),
    aboutMe: T(
      'About Me',
      'मेरे बारे में',
      'نبذة عني',
      'என்னைப் பற்றி',
      'আমার সম্পর্কে'
    ),
    studentId: T(
      'Student ID',
      'छात्र आईडी',
      'رقم الطالب',
      'மாணவர் அடையாள எண்',
      'ছাত্র আইডি'
    ),
    company: T('Company', 'कंपनी', 'الشركة', 'நிறுவனம்', 'কোম্পানি'),
    position: T('Position', 'पद', 'المنصب', 'பதவி', 'পদবি'),
    experience: T('Experience', 'अनुभव', 'الخبرة', 'அனுபவம்', 'অভিজ্ঞতা'),
    professionalHeadline: T(
      'Professional Headline',
      'पेशेवर शीर्षक',
      'العنوان المهني',
      'தொழில்முறை தலைப்பு',
      'পেশাদার শিরোনাম'
    ),
    degree: T('Degree', 'डिग्री', 'الدرجة العلمية', 'பட்டம்', 'ডিগ্রি'),
    department: T('Department', 'विभाग', 'القسم', 'துறை', 'বিভাগ'),

    // Placeholders
    locationPlaceholder: T(
      'City, Country',
      'शहर, देश',
      'المدينة، الدولة',
      'நகரம், நாடு',
      'শহর, দেশ'
    ),
    aboutPlaceholder: T(
      'Tell us about yourself, your experience, and interests...',
      'अपने बारे में, अपने अनुभव और रुचियों के बारे में बताएं...',
      'أخبرنا عن نفسك، خبرتك، واهتماماتك...',
      'உங்களைப் பற்றி, உங்கள் அனுபவம் மற்றும் ஆர்வங்களைப் பகிர்ந்து கொள்ளுங்கள்...',
      'আপনার সম্পর্কে, আপনার অভিজ্ঞতা এবং আগ্রহগুলি বলুন...'
    ),
    studentIdPlaceholder: T(
      'For verification, if applicable',
      'सत्यापन के लिए, यदि लागू हो',
      'للتحقق، إن كان مطبقاً',
      'சரிபார்ப்புக்கு, பொருந்தினால்',
      'যাচাইকরণের জন্য, প্রযোজ্য হলে'
    ),
    experiencePlaceholder: T(
      'e.g., 10+ years in marine engineering',
      'उदा., समुद्री इंजीनियरिंग में 10+ वर्ष',
      'مثل، 10+ سنوات في الهندسة البحرية',
      'எ.கா., கடல் பொறியியலில் 10+ ஆண்டுகள்',
      'যেমন, মেরিন ইঞ্জিনিয়ারিং-এ 10+ বছর'
    ),
    headlinePlaceholder: T(
      'e.g., Senior Marine Engineer at Ocean Shipping Ltd.',
      'उदा., ओशन शिपिंग लि. में सीनियर मरीन इंजीनियर',
      'مثل، مهندس بحرية أول في شركة أوشن للشحن',
      'எ.கா., ஓசன் ஷிப்பிங் லிமிடெட்-இல் மூத்த கடல் பொறியாளர்',
      'যেমন, ওশান শিপিং লি. এ সিনিয়র মেরিন ইঞ্জিনিয়ার'
    ),
    skillPlaceholder: T(
      'Type a skill and press Enter',
      'एक कौशल लिखें और Enter दबाएं',
      'اكتب مهارة واضغط Enter',
      'ஒரு திறனை தட்டச்சு செய்து Enter சொடுக்கவும்',
      'একটি দক্ষতা টাইপ করুন এবং Enter চাপুন'
    ),
    phonePlaceholder: T('9876543210', '9876543210', '9876543210', '9876543210', '9876543210'),

    // Batch / graduation year
    batchGraduationYear: T(
      'Batch / Graduation Year',
      'बैच / स्नातक वर्ष',
      'سنة الدفعة / التخرج',
      'பட்ச் / பட்டமளிப்பு ஆண்டு',
      'ব্যাচ / স্নাতক বছর'
    ),
    graduationYear: T(
      'Graduation Year',
      'स्नातक वर्ष',
      'سنة التخرج',
      'பட்டமளிப்பு ஆண்டு',
      'স্নাতক বছর'
    ),
    expectedGraduationYear: T(
      'Expected Graduation Year',
      'अपेक्षित स्नातक वर्ष',
      'سنة التخرج المتوقعة',
      'எதிர்பார்க்கப்பட்ட பட்டமளிப்பு ஆண்டு',
      'প্রত্যাশিত স্নাতক বছর'
    ),
    batchGraduationYearPlaceholder: T(
      'e.g., {{year}}',
      'उदा., {{year}}',
      'مثل، {{year}}',
      'எ.கா., {{year}}',
      'যেমন, {{year}}'
    ),
    graduationYearPlaceholder: T(
      'e.g., {{year}}',
      'उदा., {{year}}',
      'مثل، {{year}}',
      'எ.கா., {{year}}',
      'যেমন, {{year}}'
    ),
    expectedGraduationYearPlaceholder: T(
      'e.g., {{year}}',
      'उदा., {{year}}',
      'مثل، {{year}}',
      'எ.கா., {{year}}',
      'যেমন, {{year}}'
    ),
    yearOfCompletion: T(
      'Year of completion {{year}}',
      'पूरा होने का वर्ष {{year}}',
      'سنة الإكمال {{year}}',
      'முடிப்பு ஆண்டு {{year}}',
      'সমাপ্তির বছর {{year}}'
    ),
    yearOfCompletionNotSpecified: T(
      'Year of completion not specified',
      'पूरा होने का वर्ष निर्दिष्ट नहीं',
      'سنة الإكمال غير محددة',
      'முடிப்பு ஆண்டு குறிப்பிடப்படவில்லை',
      'সমাপ্তির বছর উল্লেখ করা হয়নি'
    ),
    classOf: T(
      'Class of {{year}}',
      '{{year}} का बैच',
      'دفعة {{year}}',
      '{{year}} வகுப்பு',
      '{{year}} শ্রেণী'
    ),
    studentIdLabel: T(
      'Student ID: {{id}}',
      'छात्र आईडी: {{id}}',
      'رقم الطالب: {{id}}',
      'மாணவர் அடையாள எண்: {{id}}',
      'ছাত্র আইডি: {{id}}'
    ),

    // Skills
    addSkill: T(
      'Add a skill',
      'एक कौशल जोड़ें',
      'إضافة مهارة',
      'திறனைச் சேர்',
      'একটি দক্ষতা যোগ করুন'
    ),
    removeSkill: T(
      'Remove {{skill}}',
      '{{skill}} हटाएं',
      'إزالة {{skill}}',
      '{{skill}}-ஐ நீக்கு',
      '{{skill}} সরান'
    ),
    aiCompleteProfile: T(
      'AI Complete Profile',
      'AI पूरा प्रोफ़ाइल',
      'إكمال الملف الشخصي بالذكاء الاصطناعي',
      'AI முழு சுயவிவரம்',
      'AI সম্পূর্ণ প্রোফাইল'
    ),
    generating: T(
      'Generating...',
      'जनरेट हो रहा है...',
      'جارٍ التوليد...',
      'உருவாக்கப்படுகிறது...',
      'জেনারেট হচ্ছে...'
    ),
    saving: T('Saving...', 'सहेजा जा रहा है...', 'جارٍ الحفظ...', 'சேமிக்கப்படுகிறது...', 'সেভ করা হচ্ছে...'),

    // Social links
    linkedin: T('LinkedIn', 'LinkedIn', 'LinkedIn', 'LinkedIn', 'LinkedIn'),
    linkedinPlaceholder: T(
      'LinkedIn URL or ID (free text)',
      'LinkedIn URL या ID (मुक्त पाठ)',
      'رابط LinkedIn أو المعرف (نص حر)',
      'LinkedIn URL அல்லது ID (சுதந்திர உரை)',
      'LinkedIn URL বা ID (মুক্ত পাঠ)'
    ),
    facebook: T('Facebook', 'Facebook', 'Facebook', 'Facebook', 'Facebook'),
    facebookPlaceholder: T(
      'Facebook URL or ID (free text)',
      'Facebook URL या ID (मुक्त पाठ)',
      'رابط Facebook أو المعرف (نص حر)',
      'Facebook URL அல்லது ID (சுதந்திர உரை)',
      'Facebook URL বা ID (মুক্ত পাঠ)'
    ),
    twitterX: T('Twitter/X', 'Twitter/X', 'Twitter/X', 'Twitter/X', 'Twitter/X'),
    twitterPlaceholder: T(
      'https://twitter.com/yourname',
      'https://twitter.com/yourname',
      'https://twitter.com/yourname',
      'https://twitter.com/yourname',
      'https://twitter.com/yourname'
    ),
    personalWebsite: T(
      'Personal Website',
      'व्यक्तिगत वेबसाइट',
      'الموقع الشخصي',
      'தனிப்பட்ட இணையதளம்',
      'ব্যক্তিগত ওয়েবসাইট'
    ),
    websitePlaceholder: T(
      'https://yourwebsite.com',
      'https://yourwebsite.com',
      'https://yourwebsite.com',
      'https://yourwebsite.com',
      'https://yourwebsite.com'
    ),
    view: T('View', 'देखें', 'عرض', 'காண்க', 'দেখুন'),

    // WhatsApp
    connectWhatsapp: T(
      'Connect WhatsApp',
      'WhatsApp कनेक्ट करें',
      'ربط WhatsApp',
      'WhatsApp இணைக்கவும்',
      'WhatsApp সংযোগ করুন'
    ),
    whatsappPhoneNumber: T(
      'WhatsApp Phone Number',
      'WhatsApp फ़ोन नंबर',
      'رقم هاتف WhatsApp',
      'WhatsApp தொலைபேசி எண்',
      'WhatsApp ফোন নম্বর'
    ),
    whatsappPhonePlaceholder: T(
      '+919876543210',
      '+919876543210',
      '+919876543210',
      '+919876543210',
      '+919876543210'
    ),
    whatsappFormatHint: T(
      'Enter your number in E.164 format (e.g. +919876543210)',
      'E.164 प्रारूप में अपना नंबर दर्ज करें (उदा. +919876543210)',
      'أدخل رقمك بالتنسيق E.164 (مثل +919876543210)',
      'E.164 வடிவமைப்பில் உங்கள் எண்ணை உள்ளிடவும் (எ.கா. +919876543210)',
      'E.164 ফরম্যাটে আপনার নম্বর লিখুন (যেমন +919876543210)'
    ),
    whatsappConnected: T(
      'WhatsApp connected',
      'WhatsApp कनेक्ट है',
      'WhatsApp متصل',
      'WhatsApp இணைக்கப்பட்டது',
      'WhatsApp সংযুক্ত'
    ),
    whatsappConnectedWithPhone: T(
      'WhatsApp connected ({{phone}})',
      'WhatsApp कनेक्ट है ({{phone}})',
      'WhatsApp متصل ({{phone}})',
      'WhatsApp இணைக்கப்பட்டது ({{phone}})',
      'WhatsApp সংযুক্ত ({{phone}})'
    ),
    whatsappNotConnected: T(
      'WhatsApp not connected',
      'WhatsApp कनेक्ट नहीं है',
      'WhatsApp غير متصل',
      'WhatsApp இணைக்கப்படவில்லை',
      'WhatsApp সংযুক্ত নয়'
    ),
    disconnect: T('Disconnect', 'डिस्कनेक्ट करें', 'فصل', 'துண்டிக்கவும்', 'সংযোগ বিচ্ছিন্ন করুন'),
    connect: T('Connect', 'कनेक्ट करें', 'ربط', 'இணைக்கவும்', 'সংযোগ করুন'),
    whatsappComingSoon: T(
      "WhatsApp Business API integration coming soon. You'll be able to connect your WhatsApp number to receive notifications.",
      'WhatsApp Business API एकीकरण जल्द आ रहा है। आप अपने WhatsApp नंबर को सूचनाएं प्राप्त करने के लिए जोड़ पाएंगे।',
      'تكامل WhatsApp Business API قادم قريباً. ستتمكن من ربط رقم WhatsApp الخاص بك لتلقي الإشعارات.',
      'WhatsApp Business API ஒருங்கிணைப்பு விரைவில் வருகிறது. அறிவிப்புகளைப் பெற உங்கள் WhatsApp எண்ணை இணைக்க முடியும்.',
      'WhatsApp Business API ইন্টিগ্রেশন শীঘ্রই আসছে। আপনি বিজ্ঞপ্তি পেতে আপনার WhatsApp নম্বর সংযোগ করতে সক্ষম হবেন।'
    ),

    // Toasts / errors
    failedToInitialize: T(
      'Failed to initialize profile data',
      'प्रोफ़ाइल डेटा प्रारंभ करने में विफल',
      'فشل تهيئة بيانات الملف الشخصي',
      'சுயவிவரத் தரவைத் தொடங்க முடியவில்லை',
      'প্রোফাইল ডেটা আরম্ভ করতে ব্যর্থ'
    ),
    invalidImageFile: T(
      'Please select a valid image file (JPEG, PNG, GIF, or WebP)',
      'कृपया एक मान्य छवि फ़ाइल चुनें (JPEG, PNG, GIF, या WebP)',
      'يرجى اختيار ملف صورة صالح (JPEG أو PNG أو GIF أو WebP)',
      'சரியான படக் கோப்பைத் தேர்ந்தெடுக்கவும் (JPEG, PNG, GIF, அல்லது WebP)',
      'অনুগ্রহ করে একটি বৈধ ছবির ফাইল নির্বাচন করুন (JPEG, PNG, GIF, বা WebP)'
    ),
    imageSizeLimit: T(
      'Image size should be less than 2MB',
      'छवि का आकार 2MB से कम होना चाहिए',
      'يجب أن يكون حجم الصورة أقل من 2 ميجابايت',
      'பட அளவு 2MB-க்கும் குறைவாக இருக்க வேண்டும்',
      'ছবির আকার 2MB-এর কম হওয়া উচিত'
    ),
    fileValidationFailed: T(
      'File validation failed: {{reason}}',
      'फ़ाइल सत्यापन विफल: {{reason}}',
      'فشل التحقق من الملف: {{reason}}',
      'கோப்பு சரிபார்ப்பு தோல்வியடைந்தது: {{reason}}',
      'ফাইল যাচাইকরণ ব্যর্থ: {{reason}}'
    ),
    fileContentMismatch: T(
      'file content does not match type',
      'फ़ाइल की सामग्री प्रकार से मेल नहीं खाती',
      'محتوى الملف لا يطابق النوع',
      'கோப்பு உள்ளடக்கம் வகையுடன் பொருந்தவில்லை',
      'ফাইলের বিষয়বস্তু ধরনের সাথে মেলে না'
    ),
    photoRemoved: T(
      'Profile photo removed successfully',
      'प्रोफ़ाइल फोटो सफलतापूर्वक हटा दी गई',
      'تمت إزالة صورة الملف الشخصي بنجاح',
      'சுயவிவரப் புகைப்படம் வெற்றிகரமாக நீக்கப்பட்டது',
      'প্রোফাইল ছবি সফলভাবে সরানো হয়েছে'
    ),
    failedToRemovePhoto: T(
      'Failed to remove profile photo',
      'प्रोफ़ाइल फोटो हटाने में विफल',
      'فشل إزالة صورة الملف الشخصي',
      'சுயவிவரப் புகைப்படத்தை நீக்க முடியவில்லை',
      'প্রোফাইল ছবি সরাতে ব্যর্থ'
    ),
    confirmRemovePhoto: T(
      'Are you sure you want to remove your profile photo?',
      'क्या आप निश्चित हैं कि आप अपनी प्रोफ़ाइल फोटो हटाना चाहते हैं?',
      'هل أنت متأكد أنك تريد إزالة صورة ملفك الشخصي؟',
      'உங்கள் சுயவிவரப் புகைப்படத்தை நீக்க விரும்புகிறீர்களா?',
      'আপনি কি নিশ্চিত যে আপনি আপনার প্রোফাইল ছবি সরাতে চান?'
    ),
    degreeDataLoading: T(
      'Degree data is still loading. Please wait and try again.',
      'डिग्री डेटा अभी भी लोड हो रहा है। कृपया प्रतीक्षा करें और पुनः प्रयास करें।',
      'بيانات الدرجة العلمية لا تزال تحمّل. يرجى الانتظار والمحاولة مرة أخرى.',
      'பட்டத் தரவு இன்னும் ஏற்றப்படுகிறது. தயவு செய்து காத்திருந்து மீண்டும் முயற்சிக்கவும்.',
      'ডিগ্রি ডেটা এখনও লোড হচ্ছে। অনুগ্রহ করে অপেক্ষা করুন এবং আবার চেষ্টা করুন।'
    ),
    phoneInvalid: T(
      'Please enter a valid phone in international format (E.164), e.g. +14155552671 or 9876543210 (7-15 digits).',
      'कृपया अंतर्राष्ट्रीय प्रारूप (E.164) में एक मान्य फ़ोन दर्ज करें, उदा. +14155552671 या 9876543210 (7-15 अंक)।',
      'يرجى إدخال هاتف صالح بالتنسيق الدولي (E.164)، مثل +14155552671 أو 9876543210 (7-15 رقماً).',
      'சர்வதேச வடிவமைப்பில் (E.164) சரியான தொலைபேசி எண்ணை உள்ளிடவும், எ.கா. +14155552671 அல்லது 9876543210 (7-15 இலக்கங்கள்).',
      'আন্তর্জাতিক ফরম্যাটে (E.164) একটি বৈধ ফোন নম্বর লিখুন, যেমন +14155552671 বা 9876543210 (7-15 সংখ্যা)।'
    ),
    phoneLengthOff: T(
      'Phone length looks off for {{country}}. Expected {{digits}} digits after the country code.',
      '{{country}} के लिए फ़ोन लंबाई ठीक नहीं लगती। देश कोड के बाद {{digits}} अंक अपेक्षित हैं।',
      'يبدو طول الهاتف غير صحيح لـ {{country}}. {{digits}} أرقام متوقعة بعد رمز الدولة.',
      '{{country}} க்கு தொலைபேசி நீளம் சரியாக இல்லை. நாட்டின் குறியீட்டிற்குப் பிறகு {{digits}} இலக்கங்கள் எதிர்பார்க்கப்படுகின்றன.',
      '{{country}}-এর জন্য ফোনের দৈর্ঘ্য ঠিক মনে হচ্ছে না। দেশের কোডের পরে {{digits}}টি সংখ্যা প্রত্যাশিত।'
    ),
    phoneUniquenessError: T(
      'Could not validate phone uniqueness. Please try again.',
      'फ़ोन की अद्वितीयता सत्यापित नहीं कर सका। कृपया पुनः प्रयास करें।',
      'تعذر التحقق من فريدية الهاتف. يرجى المحاولة مرة أخرى.',
      'தொலைபேசி தனித்துவத்தைச் சரிபார்க்க முடியவில்லை. தயவு செய்து மீண்டும் முயற்சிக்கவும்.',
      'ফোনের অনন্যতা যাচাই করা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।'
    ),
    phoneAlreadyRegistered: T(
      'This phone number is already registered to another account.',
      'यह फ़ोन नंबर पहले से ही किसी अन्य खाते में पंजीकृत है।',
      'هذا الرقم مسجل بالفعل لحساب آخر.',
      'இந்த தொலைபேசி எண் ஏற்கனவே மற்றொரு கணக்கில் பதிவுசெய்யப்பட்டுள்ளது.',
      'এই ফোন নম্বরটি ইতিমধ্যে অন্য অ্যাকাউন্টে নিবন্ধিত।'
    ),
    pleaseFill: T(
      'Please fill: {{fields}}',
      'कृपया भरें: {{fields}}',
      'يرجى ملء: {{fields}}',
      'தயவு செய்து நிரப்பவும்: {{fields}}',
      'অনুগ্রহ করে পূরণ করুন: {{fields}}'
    ),
    failedToLoadProfileData: T(
      'Failed to load profile data',
      'प्रोफ़ाइल डेटा लोड करने में विफल',
      'فشل تحميل بيانات الملف الشخصي',
      'சுயவிவரத் தரவை ஏற்ற முடியவில்லை',
      'প্রোফাইল ডেটা লোড করতে ব্যর্থ'
    ),
    failedToUploadPhoto: T(
      'Failed to upload profile picture',
      'प्रोफ़ाइल चित्र अपलोड करने में विफल',
      'فشل رفع صورة الملف الشخصي',
      'சுயவிவரப் படத்தை பதிவேற்ற முடியவில்லை',
      'প্রোফাইল ছবি আপলোড করতে ব্যর্থ'
    ),
    databaseError: T(
      'Database error: {{message}}',
      'डेटाबेस त्रुटि: {{message}}',
      'خطأ في قاعدة البيانات: {{message}}',
      'தரவுத்தளப் பிழை: {{message}}',
      'ডাটাবেস ত্রুটি: {{message}}'
    ),
    noDataReturned: T(
      'No data returned from database update',
      'डेटाबेस अपडेट से कोई डेटा वापस नहीं आया',
      'لم يتم إرجاع بيانات من تحديث قاعدة البيانات',
      'தரவுத்தள புதுப்பிப்பிலிருந்து எந்த தரவும் வரவில்லை',
      'ডাটাবেস আপডেট থেকে কোনো ডেটা ফেরত আসেনি'
    ),
    failedToUpdateSocialLinks: T(
      'Failed to update social links',
      'सोशल लिंक अपडेट करने में विफल',
      'فشل تحديث روابط التواصل الاجتماعي',
      'சமூக இணைப்புகளை புதுப்பிக்க முடியவில்லை',
      'সোশ্যাল লিঙ্ক আপডেট করতে ব্যর্থ'
    ),
    failedToUpdateCompany: T(
      'Failed to update company: {{message}}',
      'कंपनी अपडेट करने में विफल: {{message}}',
      'فشل تحديث الشركة: {{message}}',
      'நிறுவனத்தை புதுப்பிக்க முடியவில்லை: {{message}}',
      'কোম্পানি আপডেট করতে ব্যর্থ: {{message}}'
    ),
    profileUpdated: T(
      'Profile updated successfully!',
      'प्रोफ़ाइल सफलतापूर्वक अपडेट हो गई!',
      'تم تحديث الملف الشخصي بنجاح!',
      'சுயவிவரம் வெற்றிகரமாக புதுப்பிக்கப்பட்டது!',
      'প্রোফাইল সফলভাবে আপডেট হয়েছে!'
    ),
    requestTimedOut: T(
      'Request timed out. Please try again.',
      'अनुरोध का समय समाप्त हो गया। कृपया पुनः प्रयास करें।',
      'انتهت مهلة الطلب. يرجى المحاولة مرة أخرى.',
      'கோரிக்கை காலாவதியாகிவிட்டது. தயவு செய்து மீண்டும் முயற்சிக்கவும்.',
      'অনুরোধের সময়সীমা শেষ। অনুগ্রহ করে আবার চেষ্টা করুন।'
    ),
    failedToUpdateProfile: T(
      'Failed to update profile: {{message}}',
      'प्रोफ़ाइल अपडेट करने में विफल: {{message}}',
      'فشل تحديث الملف الشخصي: {{message}}',
      'சுயவிவரத்தை புதுப்பிக்க முடியவில்லை: {{message}}',
      'প্রোফাইল আপডেট করতে ব্যর্থ: {{message}}'
    ),
    unknownError: T(
      'Unknown error',
      'अज्ञात त्रुटि',
      'خطأ غير معروف',
      'தெரியாத பிழை',
      'অজানা ত্রুটি'
    ),
    aiNotAvailable: T(
      'AI profile suggestions are not available on your current plan',
      'AI प्रोफ़ाइल सुझाव आपकी वर्तमान योजना पर उपलब्ध नहीं हैं',
      'اقتراحات ملفك الشخصي بالذكاء الاصطناعي غير متوفرة في خطتك الحالية',
      'AI சுயவிவர பரிந்துரைகள் உங்கள் தற்போதைய திட்டத்தில் கிடைக்கவில்லை',
      'AI প্রোফাইল পরামর্শগুলি আপনার বর্তমান পরিকল্পনায় উপলব্ধ নয়'
    ),
    aiSuggestionsGenerated: T(
      'AI suggestions generated!',
      'AI सुझाव जनरेट हुए!',
      'تم إنشاء الاقتراحات بالذكاء الاصطناعي!',
      'AI பரிந்துரைகள் உருவாக்கப்பட்டன!',
      'AI পরামর্শগুলি তৈরি হয়েছে!'
    ),
    failedToGenerateSuggestions: T(
      'Failed to generate suggestions',
      'सुझाव जनरेट करने में विफल',
      'فشل إنشاء الاقتراحات',
      'பரிந்துரைகளை உருவாக்க முடியவில்லை',
      'পরামর্শগুলি তৈরি করতে ব্যর্থ'
    ),
    appliedSuggestion: T(
      'Applied {{field}} suggestion',
      '{{field}} सुझाव लागू किया गया',
      'تم تطبيق اقتراح {{field}}',
      '{{field}} பரிந்துரை பயன்படுத்தப்பட்டது',
      '{{field}} পরামর্শ প্রয়োগ করা হয়েছে'
    ),
    whatsappDisconnected: T(
      'WhatsApp disconnected',
      'WhatsApp डिस्कनेक्ट हो गया',
      'تم فصل WhatsApp',
      'WhatsApp துண்டிக்கப்பட்டது',
      'WhatsApp সংযোগ বিচ্ছিন্ন হয়েছে'
    ),
    failedToDisconnectWhatsapp: T(
      'Failed to disconnect WhatsApp',
      'WhatsApp डिस्कनेक्ट करने में विफल',
      'فشل فصل WhatsApp',
      'WhatsApp-ஐ துண்டிக்க முடியவில்லை',
      'WhatsApp সংযোগ বিচ্ছিন্ন করতে ব্যর্থ'
    ),
    pleaseEnterValidPhone: T(
      'Please enter a valid phone number',
      'कृपया एक मान्य फ़ोन नंबर दर्ज करें',
      'يرجى إدخال رقم هاتف صالح',
      'தயவு செய்து சரியான தொலைபேசி எண்ணை உள்ளிடவும்',
      'অনুগ্রহ করে একটি বৈধ ফোন নম্বর লিখুন'
    ),
    whatsappNumberSaved: T(
      'WhatsApp number saved',
      'WhatsApp नंबर सहेजा गया',
      'تم حفظ رقم WhatsApp',
      'WhatsApp எண் சேமிக்கப்பட்டது',
      'WhatsApp নম্বর সংরক্ষিত হয়েছে'
    ),
    failedToSaveWhatsappNumber: T(
      'Failed to save WhatsApp number',
      'WhatsApp नंबर सहेजने में विफल',
      'فشل حفظ رقم WhatsApp',
      'WhatsApp எண்ணை சேமிக்க முடியவில்லை',
      'WhatsApp নম্বর সংরক্ষণ করতে ব্যর্থ'
    ),

    // Confirm dialogs
    confirmLeavePage: T(
      'You have unsaved changes. Leave this page?',
      'आपके पास unsaved परिवर्तन हैं। क्या इस पेज को छोड़ना चाहते हैं?',
      'لديك تغييرات غير محفوظة. ترك هذه الصفحة؟',
      'சேமிக்கப்படாத மாற்றங்கள் உள்ளன. இந்தப் பக்கத்தை விட்டு வெளியேற வேண்டுமா?',
      'আপনার অসংরক্ষিত পরিবর্তন রয়েছে। এই পৃষ্ঠা ছেড়ে যাবেন?'
    ),
    confirmDiscardChanges: T(
      'Discard unsaved changes?',
      'unsaved परिवर्तनों को छोड़ें?',
      'تجاهل التغييرات غير المحفوظة؟',
      'சேமிக்கப்படாத மாற்றங்களை கைவிடவா?',
      'অসংরক্ষিত পরিবর্তনগুলি বাতিল করবেন?'
    ),

    // Validation errors
    firstNameRequired: T(
      'First name is required',
      'पहला नाम आवश्यक है',
      'الاسم الأول مطلوب',
      'முதல் பெயர் தேவை',
      'প্রথম নাম প্রয়োজন'
    ),
    lastNameRequired: T(
      'Last name is required',
      'अंतिम नाम आवश्यक है',
      'اسم العائلة مطلوب',
      'கடைசி பெயர் தேவை',
      'শেষ নাম প্রয়োজন'
    ),
    emailRequired: T(
      'Email is required',
      'ईमेल आवश्यक है',
      'البريد الإلكتروني مطلوب',
      'மின்னஞ்சல் தேவை',
      'ইমেল প্রয়োজন'
    ),
    emailInvalid: T(
      'Email is invalid',
      'ईमेल अमान्य है',
      'البريد الإلكتروني غير صالح',
      'மின்னஞ்சல் தவறானது',
      'ইমেল অবৈধ'
    ),

    // Batch year validation errors
    graduationYearRequiredAlumni: T(
      'Graduation year is required for alumni',
      'एलुमनाई के लिए स्नातक वर्ष आवश्यक है',
      'سنة التخرج مطلوبة للخريجين',
      'பழைய மாணவர்களுக்கு பட்டமளிப்பு ஆண்டு தேவை',
      'অ্যালুমনাইদের জন্য স্নাতক বছর প্রয়োজন'
    ),
    expectedGraduationYearRequiredStudents: T(
      'Expected graduation year is required for students',
      'छात्रों के लिए अपेक्षित स्नातक वर्ष आवश्यक है',
      'سنة التخرج المتوقعة مطلوبة للطلاب',
      'மாணவர்களுக்கு எதிர்பார்க்கப்பட்ட பட்டமளிப்பு ஆண்டு தேவை',
      'ছাত্রদের জন্য প্রত্যাশিত স্নাতক বছর প্রয়োজন'
    ),
    pleaseEnterValidYear: T(
      'Please enter a valid year',
      'कृपया एक मान्य वर्ष दर्ज करें',
      'يرجى إدخال سنة صالحة',
      'தயவு செய்து சரியான ஆண்டை உள்ளிடவும்',
      'অনুগ্রহ করে একটি বৈধ বছর লিখুন'
    ),
    yearOutOfRange: T(
      'Year must be between {{min}} and {{max}}',
      'वर्ष {{min}} और {{max}} के बीच होना चाहिए',
      'يجب أن تكون السنة بين {{min}} و {{max}}',
      'ஆண்டு {{min}} மற்றும் {{max}} இடையே இருக்க வேண்டும்',
      'বছর {{min}} এবং {{max}}-এর মধ্যে হতে হবে'
    ),
    graduationYearFutureAlumni: T(
      'Graduation year cannot be in the future for alumni',
      'एलुमनाई के लिए स्नातक वर्ष भविष्य में नहीं हो सकता',
      'سنة التخرج لا يمكن أن تكون في المستقبل للخريجين',
      'பழைய மாணவர்களுக்கு பட்டமளிப்பு ஆண்டு எதிர்காலத்தில் இருக்க முடியாது',
      'অ্যালুমনাইদের জন্য স্নাতক বছর ভবিষ্যতে হতে পারে না'
    ),

    // Account status labels
    statusApproved: T(
      'Approved',
      'स्वीकृत',
      'معتمد',
      'அங்கீகரிக்கப்பட்டது',
      'অনুমোদিত'
    ),
    statusPending: T('Pending', 'लंबित', 'معلق', 'நிலுவையில்', 'বিচারাধীন'),
    statusRejected: T(
      'Rejected',
      'अस्वीकृत',
      'مرفوض',
      'நிராகரிக்கப்பட்டது',
      'প্রত্যাখ্যান'
    ),
    statusBlocked: T(
      'Blocked',
      'अवरुद्ध',
      'محظور',
      'தடுக்கப்பட்டது',
      'ব্লক করা হয়েছে'
    ),
    statusDeleted: T(
      'Deleted',
      'हटाया गया',
      'محذوف',
      'நீக்கப்பட்டது',
      'মুছে ফেলা হয়েছে'
    ),
    statusUnknown: T(
      'Unknown',
      'अज्ञात',
      'غير معروف',
      'தெரியாதது',
      'অজানা'
    ),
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
