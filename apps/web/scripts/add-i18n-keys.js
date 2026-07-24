/**
 * Add missing i18n keys for Dashboard, Messages, Security, and NotificationSettings
 * to all 5 locale files (en, hi, ar, ta, bn).
 *
 * Usage: node scripts/add-i18n-keys.js
 */
const fs = require('fs');
const path = require('path');

const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

// New keys to add, organized by namespace
const NEW_KEYS = {
  // Dashboard — AlumniDashboard-V3.jsx
  dashboard: {
    welcomeBack: {
      en: 'Welcome back, {{name}}',
      hi: 'वापसी पर स्वागत है, {{name}}',
      ar: 'مرحباً بعودتك، {{name}}',
      ta: 'மீண்டும் வரவேற்கிறோம், {{name}}',
      bn: 'ফিরে এসেছেন, {{name}}',
    },
    subtitleToday: {
      en: "Here's what's happening in your alumni network today.",
      hi: 'आज आपके एलुमनाई नेटवर्क में क्या हो रहा है।',
      ar: 'إليك ما يحدث في شبكة الخريجين الخاصة بك اليوم.',
      ta: 'இன்று உங்கள் பழைய மாணவர் நெட்வொர்க்கில் நடப்பது இதோ.',
      bn: 'আজকে আপনার অ্যালুমনাই নেটওয়ার্কে কী ঘটছে তা এখানে।',
    },
    totalAlumni: {
      en: 'Total Alumni',
      hi: 'कुल एलुमनाई',
      ar: 'إجمالي الخريجين',
      ta: 'மொத்த பழைய மாணவர்கள்',
      bn: 'মোট অ্যালুমনাই',
    },
    activeMentors: {
      en: 'Active Mentors',
      hi: 'सक्रिय मेंटर',
      ar: 'المرشدون النشطون',
      ta: 'செயலில் உள்ள வழிகாட்டிகள்',
      bn: 'সক্রিয় মেন্টর',
    },
    openJobs: {
      en: 'Open Jobs',
      hi: 'खुली नौकरियां',
      ar: 'الوظائف المتاحة',
      ta: 'திறந்த வேலைகள்',
      bn: 'খোলা কাজ',
    },
    growingNetwork: {
      en: 'Growing network',
      hi: 'बढ़ता नेटवर्क',
      ar: 'شبكة متنامية',
      ta: 'வளரும் நெட்வொர்க்',
      bn: 'বর্ধমান নেটওয়ার্ক',
    },
    mentorshipLive: {
      en: 'Mentorship live',
      hi: 'मेंटरशिप लाइव',
      ar: 'الإرشاد مباشر',
      ta: 'வழிகாட்டுதல் நேரடி',
      bn: 'মেন্টরশিপ লাইভ',
    },
    activePostings: {
      en: 'Active postings',
      hi: 'सक्रिय पोस्टिंग',
      ar: 'إعلانات نشطة',
      ta: 'செயலில் உள்ள வெளியீடுகள்',
      bn: 'সক্রিয় পোস্টিং',
    },
    mentorshipRequests: {
      en: 'Mentorship Requests',
      hi: 'मेंटरशिप अनुरोध',
      ar: 'طلبات الإرشاد',
      ta: 'வழிகாட்டுதல் கோரிக்கைகள்',
      bn: 'মেন্টরশিপ অনুরোধ',
    },
    viewAll: {
      en: 'View all',
      hi: 'सभी देखें',
      ar: 'عرض الكل',
      ta: 'அனைத்தையும் காண்க',
      bn: 'সব দেখুন',
    },
    browseAll: {
      en: 'Browse all',
      hi: 'सभी ब्राउज़ करें',
      ar: 'تصفح الكل',
      ta: 'அனைத்தையும் உலாவு',
      bn: 'সব ব্রাউজ করুন',
    },
    seeCalendar: {
      en: 'See calendar',
      hi: 'कैलेंडर देखें',
      ar: 'عرض التقويم',
      ta: 'நாட்காட்டியை காண்க',
      bn: 'ক্যালেন্ডার দেখুন',
    },
    noPendingRequests: {
      en: 'No pending requests',
      hi: 'कोई लंबित अनुरोध नहीं',
      ar: 'لا توجد طلبات معلقة',
      ta: 'நிலுவையில் உள்ள கோரிக்கைகள் இல்லை',
      bn: 'কোনো অপেক্ষমান অনুরোধ নেই',
    },
    noPendingRequestsDesc: {
      en: 'You have no outgoing mentorship requests right now.',
      hi: 'आपके पास अभी कोई आउटगोइंग मेंटरशिप अनुरोध नहीं है।',
      ar: 'ليس لديك طلبات إرشاد صادرة حالياً.',
      ta: 'உங்களுக்கு தற்போது வெளிச்செல்லும் வழிகாட்டுதல் கோரிக்கைகள் இல்லை.',
      bn: 'আপনার এখন কোনো বহির্গামী মেন্টরশিপ অনুরোধ নেই।',
    },
    noJobRecommendations: {
      en: 'No job recommendations',
      hi: 'कोई नौकरी सुझाव नहीं',
      ar: 'لا توجد توصيات وظائف',
      ta: 'வேலை பரிந்துரைகள் இல்லை',
      bn: 'কোনো কাজের সুপারিশ নেই',
    },
    noJobRecommendationsDesc: {
      en: 'New opportunities will appear here based on your profile.',
      hi: 'आपकी प्रोफ़ाइल के आधार पर नए अवसर यहां दिखाई देंगे।',
      ar: 'ستظهر فرص جديدة هنا بناءً على ملفك الشخصي.',
      ta: 'உங்கள் சுயவிவரத்தின் அடிப்படையில் புதிய வாய்ப்புகள் இங்கே தோன்றும்.',
      bn: 'আপনার প্রোফাইলের উপর ভিত্তি করে নতুন সুযোগ এখানে উপস্থিত হবে।',
    },
    noUpcomingEvents: {
      en: 'No upcoming events',
      hi: 'कोई आगामी कार्यक्रम नहीं',
      ar: 'لا توجد فعاليات قادمة',
      ta: 'வரவிருக்கும் நிகழ்வுகள் இல்லை',
      bn: 'কোনো আসন্ন ইভেন্ট নেই',
    },
    noUpcomingEventsDesc: {
      en: 'Check back soon for alumni meetups, webinars, and networking events.',
      hi: 'एलुमनाई मीटअप, वेबिनार और नेटवर्किंग कार्यक्रमों के लिए जल्द ही वापस जांचें।',
      ar: 'تحقق قريباً من لقاءات الخريجين والندوات وفعاليات التواصل.',
      ta: 'பழைய மாணவர் சந்திப்புகள், வெபினார்கள் மற்றும் நெட்வொர்க்கிங் நிகழ்வுகளுக்காக விரைவில் மீண்டும் சரிபார்க்கவும்.',
      bn: 'অ্যালুমনাই মিটআপ, ওয়েবিনার এবং নেটওয়ার্কিং ইভেন্টের জন্য শীঘ্রই আবার দেখুন।',
    },
    openPosition: {
      en: 'Open Position',
      hi: 'खुली पदवी',
      ar: 'وظيفة شاغرة',
      ta: 'திறந்த பதவி',
      bn: 'খোলা পদ',
    },
    open: {
      en: 'Open',
      hi: 'खुला',
      ar: 'مفتوح',
      ta: 'திறந்த',
      bn: 'খোলা',
    },
    alumniEvent: {
      en: 'Alumni Event',
      hi: 'एलुमनाई कार्यक्रम',
      ar: 'فعالية الخريجين',
      ta: 'பழைய மாணவர் நிகழ்வு',
      bn: 'অ্যালুমনাই ইভেন্ট',
    },
    dateTBD: {
      en: 'Date TBD',
      hi: 'तिथि निर्धारित होगी',
      ar: 'التاريخ سيحدد لاحقاً',
      ta: 'தேதி தீர்மானிக்கப்படும்',
      bn: 'তারিখ নির্ধারিত হবে',
    },
    tbd: {
      en: 'TBD',
      hi: 'निर्धारित',
      ar: 'سيحدد',
      ta: 'தீர்மானிக்கப்படும்',
      bn: 'নির্ধারিত',
    },
    failedToLoad: {
      en: 'Failed to load dashboard stats. Please try refreshing.',
      hi: 'डैशबोर्ड आँकड़े लोड करने में विफल। कृपया रिफ्रेश करें।',
      ar: 'فشل تحميل إحصائيات لوحة التحكم. يرجى تحديث الصفحة.',
      ta: 'டேஷ்போர்டு புள்ளிவிவரங்களை ஏற்றுவதில் தோல்வி. புதுப்பிக்கவும்.',
      bn: 'ড্যাশবোর্ড পরিসংখ্যান লোড করতে ব্যর্থ। রিফ্রেশ করুন।',
    },
    someDataNotLoaded: {
      en: 'Some dashboard data could not load. Please refresh the page.',
      hi: 'कुछ डैशबोर्ड डेटा लोड नहीं हो सका। कृपया पृष्ठ रिफ्रेश करें।',
      ar: 'تعذر تحميل بعض بيانات لوحة التحكم. يرجى تحديث الصفحة.',
      ta: 'சில டேஷ்போர்டு தரவை ஏற்ற முடியவில்லை. பக்கத்தை புதுப்பிக்கவும்.',
      bn: 'কিছু ড্যাশবোর্ড ডেটা লোড করা যায়নি। পৃষ্ঠা রিফ্রেশ করুন।',
    },
    statusPending: {
      en: 'Pending',
      hi: 'लंबित',
      ar: 'معلق',
      ta: 'நிலுவையில்',
      bn: 'অপেক্ষমান',
    },
    statusActive: {
      en: 'Active',
      hi: 'सक्रिय',
      ar: 'نشط',
      ta: 'செயலில்',
      bn: 'সক্রিয়',
    },
    statusRejected: {
      en: 'Rejected',
      hi: 'अस्वीकृत',
      ar: 'مرفوض',
      ta: 'நிராகரிக்கப்பட்டது',
      bn: 'প্রত্যাখ্যাত',
    },
    statusCancelled: {
      en: 'Cancelled',
      hi: 'रद्द',
      ar: 'ملغى',
      ta: 'ரத்து செய்யப்பட்டது',
      bn: 'বাতিল',
    },
    statusUnknown: {
      en: 'Unknown',
      hi: 'अज्ञात',
      ar: 'غير معروف',
      ta: 'தெரியாத',
      bn: 'অজানা',
    },
  },

  // Messages — ChatWindow.js + ConversationList.js
  messages: {
    groupChat: {
      en: 'Group Chat',
      hi: 'ग्रुप चैट',
      ar: 'محادثة جماعية',
      ta: 'குழு அரட்டை',
      bn: 'গ্রুপ চ্যাট',
    },
    groupConversation: {
      en: 'Group conversation',
      hi: 'ग्रुप वार्तालाप',
      ar: 'محادثة جماعية',
      ta: 'குழு உரையாடல்',
      bn: 'গ্রুপ কথোপকথন',
    },
    participants: {
      en: '{{count}} participants',
      hi: '{{count}} प्रतिभागी',
      ar: '{{count}} مشاركين',
      ta: '{{count}} பங்கேற்பாளர்கள்',
      bn: '{{count}} অংশগ্রহণকারী',
    },
    connectedCanSend: {
      en: 'Connected – you can send messages',
      hi: 'जुड़े हुए – आप संदेश भेज सकते हैं',
      ar: 'متصل – يمكنك إرسال الرسائل',
      ta: 'இணைக்கப்பட்டது – நீங்கள் செய்திகளை அனுப்பலாம்',
      bn: 'সংযুক্ত – আপনি বার্তা পাঠাতে পারেন',
    },
    mentorshipConversation: {
      en: 'Mentorship conversation',
      hi: 'मेंटरशिप वार्तालाप',
      ar: 'محادثة الإرشاد',
      ta: 'வழிகாட்டுதல் உரையாடல்',
      bn: 'মেন্টরশিপ কথোপকথন',
    },
    connectionRequired: {
      en: 'Connection required to continue messaging',
      hi: 'संदेश जारी रखने के लिए कनेक्शन आवश्यक',
      ar: 'مطلوب اتصال لمتابعة المراسلة',
      ta: 'செய்தியிடலை தொடர இணைப்பு தேவை',
      bn: 'বার্তা পাঠানো চালিয়ে যেতে সংযোগ প্রয়োজন',
    },
    loadingConversations: {
      en: 'Loading conversations...',
      hi: 'वार्तालाप लोड हो रहे हैं...',
      ar: 'جارٍ تحميل المحادثات...',
      ta: 'உரையாடல்களை ஏற்றுகிறது...',
      bn: 'কথোপকথন লোড হচ্ছে...',
    },
    searchConversations: {
      en: 'Search conversations',
      hi: 'वार्तालाप खोजें',
      ar: 'البحث في المحادثات',
      ta: 'உரையாடல்களை தேடு',
      bn: 'কথোপকথন অনুসন্ধান',
    },
    noConversationsFound: {
      en: 'No conversations found',
      hi: 'कोई वार्तालाप नहीं मिला',
      ar: 'لم يتم العثور على محادثات',
      ta: 'உரையாடல்கள் எதுவும் கிடைக்கவில்லை',
      bn: 'কোনো কথোপকথন পাওয়া যায়নি',
    },
    noConversationsMatch: {
      en: 'No conversations match your search criteria.',
      hi: 'आपकी खोज मानदंड से कोई वार्तालाप मेल नहीं खाता।',
      ar: 'لا توجد محادثات تطابق معايير البحث الخاصة بك.',
      ta: 'உங்கள் தேடல் அளவுகோல்களுடன் பொருந்தும் உரையாடல்கள் இல்லை.',
      bn: 'আপনার অনুসন্ধান মানদণ্ডের সাথে কোনো কথোপকথন মেলে না।',
    },
    startConversation: {
      en: 'Start a conversation with another alumni.',
      hi: 'किसी अन्य एलुमनाई के साथ वार्तालाप शुरू करें।',
      ar: 'ابدأ محادثة مع خريج آخر.',
      ta: 'மற்றொரு பழைய மாணவருடன் உரையாடலை தொடங்குங்கள்.',
      bn: 'অন্য একজন অ্যালুমনাইয়ের সাথে কথোপকথন শুরু করুন।',
    },
    searchMessages: {
      en: 'Search messages...',
      hi: 'संदेश खोजें...',
      ar: 'البحث في الرسائل...',
      ta: 'செய்திகளை தேடு...',
      bn: 'বার্তা অনুসন্ধান...',
    },
    loadingMessages: {
      en: 'Loading messages...',
      hi: 'संदेश लोड हो रहे हैं...',
      ar: 'جارٍ تحميل الرسائل...',
      ta: 'செய்திகளை ஏற்றுகிறது...',
      bn: 'বার্তা লোড হচ্ছে...',
    },
    noConversationYet: {
      en: 'No conversation yet. The thread will appear once a connection is established.',
      hi: 'अभी कोई वार्तालाप नहीं। कनेक्शन स्थापित होने पर थ्रेड दिखाई देगा।',
      ar: 'لا توجد محادثة بعد. سيظهر الموضوع بمجرد إنشاء الاتصال.',
      ta: 'இன்னும் உரையாடல் இல்லை. இணைப்பு ஏற்படுத்தப்பட்டவுடன் நூல் தோன்றும்.',
      bn: 'এখনো কোনো কথোপকথন নেই। সংযোগ স্থাপিত হলে থ্রেড উপস্থিত হবে।',
    },
    connectionRequiredToSend: {
      en: 'Connection required to send messages.',
      hi: 'संदेश भेजने के लिए कनेक्शन आवश्यक।',
      ar: 'مطلوب اتصال لإرسال الرسائل.',
      ta: 'செய்திகளை அனுப்ப இணைப்பு தேவை.',
      bn: 'বার্তা পাঠাতে সংযোগ প্রয়োজন।',
    },
    requestedToConnect: {
      en: 'This user requested to connect.',
      hi: 'इस उपयोगकर्ता ने कनेक्ट करने का अनुरोध किया।',
      ar: 'طلب هذا المستخدم الاتصال.',
      ta: 'இந்த பயனர் இணைக்க கோரிக்கை விடுத்தார்.',
      bn: 'এই ব্যবহারকারী সংযুক্ত হতে অনুরোধ করেছেন।',
    },
    requestPendingApproval: {
      en: 'Connection request pending approval.',
      hi: 'कनेक्शन अनुरोध अनुमोदन लंबित है।',
      ar: 'طلب الاتصال قيد الموافقة.',
      ta: 'இணைப்பு கோரிக்கை அங்கீகாரத்தில் உள்ளது.',
      bn: 'সংযোগ অনুরোধ অনুমোদনের অপেক্ষায়।',
    },
    disconnected: {
      en: 'You are disconnected from this user.',
      hi: 'आप इस उपयोगकर्ता से डिस्कनेक्ट हैं।',
      ar: 'أنت غير متصل بهذا المستخدم.',
      ta: 'நீங்கள் இந்த பயனருடன் இணைக்கப்படவில்லை.',
      bn: 'আপনি এই ব্যবহারকারীর থেকে বিচ্ছিন্ন।',
    },
    historyReadOnly: {
      en: 'Message history is read-only. Reconnect to continue messaging.',
      hi: 'संदेश इतिहास केवल पढ़ने के लिए है। संदेश जारी रखने के लिए पुनः कनेक्ट करें।',
      ar: 'سجل الرسائل للقراءة فقط. أعد الاتصال لمتابعة المراسلة.',
      ta: 'செய்தி வரலாறு படிக்க மட்டும். செய்தியிடலை தொடர மீண்டும் இணைக்கவும்.',
      bn: 'বার্তা ইতিহাস শুধুমাত্র পঠনযোগ্য। বার্তা পাঠানো চালিয়ে যেতে পুনরায় সংযুক্ত হন।',
    },
    sendConnectionRequestToStart: {
      en: 'Send a connection request to start messaging.',
      hi: 'संदेश शुरू करने के लिए कनेक्शन अनुरोध भेजें।',
      ar: 'أرسل طلب اتصال لبدء المراسلة.',
      ta: 'செய்தியிடலை தொடங்க இணைப்பு கோரிக்கையை அனுப்புங்கள்.',
      bn: 'বার্তা শুরু করতে একটি সংযোগ অনুরোধ পাঠান।',
    },
    attachFile: {
      en: 'Attach file (max 10MB) - Images (JPG, PNG, GIF), PDF, Word, Excel, Text files allowed',
      hi: 'फ़ाइल संलग्न करें (अधिकतम 10MB) - छवियां (JPG, PNG, GIF), PDF, Word, Excel, Text फ़ाइलें अनुमत हैं',
      ar: 'إرفاق ملف (بحد أقصى 10 ميجابايت) - مسموح بالصور (JPG، PNG، GIF)، PDF، Word، Excel، ملفات نصية',
      ta: 'கோப்பை இணைக்கவும் (அதிகபட்சம் 10MB) - படங்கள் (JPG, PNG, GIF), PDF, Word, Excel, Text கோப்புகள் அனுமதிக்கப்படும்',
      bn: 'ফাইল সংযুক্ত করুন (সর্বোচ্চ 10MB) - ছবি (JPG, PNG, GIF), PDF, Word, Excel, Text ফাইল অনুমোদিত',
    },
    sending: {
      en: 'Sending...',
      hi: 'भेजा जा रहा है...',
      ar: 'جارٍ الإرسال...',
      ta: 'அனுப்புகிறது...',
      bn: 'পাঠানো হচ্ছে...',
    },
    sendingMessage: {
      en: 'Sending message...',
      hi: 'संदेश भेजा जा रहा है...',
      ar: 'جارٍ إرسال الرسالة...',
      ta: 'செய்தி அனுப்பப்படுகிறது...',
      bn: 'বার্তা পাঠানো হচ্ছে...',
    },
    sendLabel: {
      en: 'Send message',
      hi: 'संदेश भेजें',
      ar: 'إرسال الرسالة',
      ta: 'செய்தி அனுப்பு',
      bn: 'বার্তা পাঠান',
    },
    accept: {
      en: 'Accept',
      hi: 'स्वीकारें',
      ar: 'قبول',
      ta: 'ஏற்க',
      bn: 'গ্রহণ',
    },
    accepting: {
      en: 'Accepting...',
      hi: 'स्वीकारा जा रहा है...',
      ar: 'جارٍ القبول...',
      ta: 'ஏற்கப்படுகிறது...',
      bn: 'গ্রহণ করা হচ্ছে...',
    },
    cancelRequest: {
      en: 'Cancel Request',
      hi: 'अनुरोध रद्द करें',
      ar: 'إلغاء الطلب',
      ta: 'கோரிக்கையை ரத்து செய்',
      bn: 'অনুরোধ বাতিল',
    },
    canceling: {
      en: 'Canceling...',
      hi: 'रद्द किया जा रहा है...',
      ar: 'جارٍ الإلغاء...',
      ta: 'ரத்து செய்யப்படுகிறது...',
      bn: 'বাতিল করা হচ্ছে...',
    },
    pendingApprovalCannotReconnect: {
      en: 'Pending approval – cannot reconnect yet',
      hi: 'अनुमोदन लंबित – अभी पुनः कनेक्ट नहीं कर सकते',
      ar: 'بانتظار الموافقة – لا يمكن إعادة الاتصال بعد',
      ta: 'அங்கீகாரத்தில் உள்ளது – இன்னும் மீண்டும் இணைக்க முடியாது',
      bn: 'অনুমোদনের অপেক্ষায় – এখনো পুনরায় সংযুক্ত হতে পারবেন না',
    },
    pendingApprovalCannotSend: {
      en: 'Pending approval – cannot send connection request',
      hi: 'अनुमोदन लंबित – कनेक्शन अनुरोध नहीं भेज सकते',
      ar: 'بانتظار الموافقة – لا يمكن إرسال طلب اتصال',
      ta: 'அங்கீகாரத்தில் உள்ளது – இணைப்பு கோரிக்கையை அனுப்ப முடியாது',
      bn: 'অনুমোদনের অপেক্ষায় – সংযোগ অনুরোধ পাঠাতে পারবেন না',
    },
    requestConnection: {
      en: 'Request Connection',
      hi: 'कनेक्शन अनुरोध',
      ar: 'طلب اتصال',
      ta: 'இணைப்பு கோரிக்கை',
      bn: 'সংযোগ অনুরোধ',
    },
    pendingApproval: {
      en: 'Pending approval',
      hi: 'अनुमोदन लंबित',
      ar: 'بانتظار الموافقة',
      ta: 'அங்கீகாரத்தில் உள்ளது',
      bn: 'অনুমোদনের অপেক্ষায়',
    },
    failedToLoadMessages: {
      en: 'Failed to load messages.',
      hi: 'संदेश लोड करने में विफल।',
      ar: 'فشل تحميل الرسائل.',
      ta: 'செய்திகளை ஏற்றுவதில் தோல்வி.',
      bn: 'বার্তা লোড করতে ব্যর্থ।',
    },
    failedToSendConnection: {
      en: 'Failed to send connection request',
      hi: 'कनेक्शन अनुरोध भेजने में विफल',
      ar: 'فشل إرسال طلب الاتصال',
      ta: 'இணைப்பு கோரிக்கையை அனுப்புவதில் தோல்வி',
      bn: 'সংযোগ অনুরোধ পাঠাতে ব্যর্থ',
    },
    failedToAccept: {
      en: 'Failed to accept connection. Please try again.',
      hi: 'कनेक्शन स्वीकारने में विफल। कृपया पुनः प्रयास करें।',
      ar: 'فشل قبول الاتصال. يرجى المحاولة مرة أخرى.',
      ta: 'இணைப்பை ஏற்பதில் தோல்வி. மீண்டும் முயற்சிக்கவும்.',
      bn: 'সংযোগ গ্রহণ করতে ব্যর্থ। আবার চেষ্টা করুন।',
    },
    failedToReject: {
      en: 'Failed to reject connection. Please try again.',
      hi: 'कनेक्शन अस्वीकारने में विफल। कृपया पुनः प्रयास करें।',
      ar: 'فشل رفض الاتصال. يرجى المحاولة مرة أخرى.',
      ta: 'இணைப்பை நிராகரிப்பதில் தோல்வி. மீண்டும் முயற்சிக்கவும்.',
      bn: 'সংযোগ প্রত্যাখ্যান করতে ব্যর্থ। আবার চেষ্টা করুন।',
    },
    failedToCancel: {
      en: 'Failed to cancel request. Please try again.',
      hi: 'अनुरोध रद्द करने में विफल। कृपया पुनः प्रयास करें।',
      ar: 'فشل إلغاء الطلب. يرجى المحاولة مرة أخرى.',
      ta: 'கோரிக்கையை ரத்து செய்வதில் தோல்வி. மீண்டும் முயற்சிக்கவும்.',
      bn: 'অনুরোধ বাতিল করতে ব্যর্থ। আবার চেষ্টা করুন।',
    },
    fileSent: {
      en: 'File sent',
      hi: 'फ़ाइल भेजी गई',
      ar: 'تم إرسال الملف',
      ta: 'கோப்பு அனுப்பப்பட்டது',
      bn: 'ফাইল পাঠানো হয়েছে',
    },
    fileTypeNotAllowed: {
      en: 'File type not allowed. Allowed types: Images (JPEG, PNG, GIF), PDF, Word, Excel, Text',
      hi: 'फ़ाइल प्रकार अनुमत नहीं। अनुमत प्रकार: छवियां (JPEG, PNG, GIF), PDF, Word, Excel, Text',
      ar: 'نوع الملف غير مسموح. الأنواع المسموحة: الصور (JPEG، PNG، GIF)، PDF، Word، Excel، Text',
      ta: 'கோப்பு வகை அனுமதிக்கப்படாது. அனுமதிக்கப்படும் வகைகள்: படங்கள் (JPEG, PNG, GIF), PDF, Word, Excel, Text',
      bn: 'ফাইল টাইপ অনুমোদিত নয়। অনুমোদিত প্রকার: ছবি (JPEG, PNG, GIF), PDF, Word, Excel, Text',
    },
    fileBlocked: {
      en: 'File type not allowed. Executable and script files are blocked.',
      hi: 'फ़ाइल प्रकार अनुमत नहीं। निष्पादन योग्य और स्क्रिप्ट फ़ाइलें ब्लॉक की गई हैं।',
      ar: 'نوع الملف غير مسموح. يتم حظر الملفات القابلة للتنفيذ وملفات البرامج النصية.',
      ta: 'கோப்பு வகை அனுமதிக்கப்படாது. இயங்கக்கூடிய மற்றும் ஸ்கிரிப்ட் கோப்புகள் தடுக்கப்பட்டுள்ளன.',
      bn: 'ফাইল টাইপ অনুমোদিত নয়। এক্সিকিউটেবল এবং স্ক্রিপ্ট ফাইল ব্লক করা হয়েছে।',
    },
    fileMismatch: {
      en: 'File content does not match its type. The file may be disguised.',
      hi: 'फ़ाइल सामग्री इसके प्रकार से मेल नहीं खाती। फ़ाइल छलावरण हो सकती है।',
      ar: 'محتوى الملف لا يتطابق مع نوعه. قد يكون الملف متنكراً.',
      ta: 'கோப்பு உள்ளடக்கம் அதன் வகையுடன் பொருந்தவில்லை. கோப்பு மறைக்கப்பட்டிருக்கலாம்.',
      bn: 'ফাইল কন্টেন্ট এর টাইপের সাথে মেলে না। ফাইলটি ছদ্মবেশী হতে পারে।',
    },
    failedToUpload: {
      en: 'Failed to upload file: {{error}}',
      hi: 'फ़ाइल अपलोड करने में विफल: {{error}}',
      ar: 'فشل تحميل الملف: {{error}}',
      ta: 'கோப்பை பதிவேற்றுவதில் தோல்வி: {{error}}',
      bn: 'ফাইল আপলোড করতে ব্যর্থ: {{error}}',
    },
  },

  // Security — Security.jsx
  security: {
    accountSettings: {
      en: 'Account & Settings',
      hi: 'खाता और सेटिंग्स',
      ar: 'الحساب والإعدادات',
      ta: 'கணக்கு மற்றும் அமைப்புகள்',
      bn: 'অ্যাকাউন্ট এবং সেটিংস',
    },
    securityPrivacy: {
      en: 'Security & Privacy',
      hi: 'सुरक्षा और गोपनीयता',
      ar: 'الأمان والخصوصية',
      ta: 'பாதுகாப்பு மற்றும் தனியுரிமை',
      bn: 'নিরাপত্তা এবং গোপনীয়তা',
    },
    securityPrivacyDesc: {
      en: 'Manage your password, account recovery, data export, and privacy preferences.',
      hi: 'अपना पासवर्ड, खाता पुनर्प्राप्ति, डेटा निर्यात, और गोपनीयता प्राथमिकताएं प्रबंधित करें।',
      ar: 'إدارة كلمة المرور واسترداد الحساب وتصدير البيانات وتفضيلات الخصوصية.',
      ta: 'உங்கள் கடவுச்சொல், கணக்கு மீட்பு, தரவு ஏற்றுமதி மற்றும் தனியுரிமை விருப்பத்தேர்வுகளை நிர்வகிக்கவும்.',
      bn: 'আপনার পাসওয়ার্ড, অ্যাকাউন্ট পুনরুদ্ধার, ডেটা রপ্তানি এবং গোপনীয়তা পছন্দ পরিচালনা করুন।',
    },
    password: {
      en: 'Password',
      hi: 'पासवर्ड',
      ar: 'كلمة المرور',
      ta: 'கடவுச்சொல்',
      bn: 'পাসওয়ার্ড',
    },
    passwordDesc: {
      en: 'Change your password or set one if you signed up with OAuth only.',
      hi: 'अपना पासवर्ड बदलें या सेट करें यदि आपने केवल OAuth से साइन अप किया है।',
      ar: 'قم بتغيير كلمة المرور أو تعيينها إذا قمت بالتسجيل باستخدام OAuth فقط.',
      ta: 'உங்கள் கடவுச்சொல்லை மாற்றவும் அல்லது OAuth மூலம் மட்டும் பதிவு செய்திருந்தால் அமைக்கவும்.',
      bn: 'আপনার পাসওয়ার্ড পরিবর্তন করুন বা শুধুমাত্র OAuth দিয়ে সাইন আপ করে থাকলে সেট করুন।',
    },
    securityQuestion: {
      en: 'Security Question',
      hi: 'सुरक्षा प्रश्न',
      ar: 'سؤال الأمان',
      ta: 'பாதுகாப்பு கேள்வி',
      bn: 'নিরাপত্তা প্রশ্ন',
    },
    securityQuestionDesc: {
      en: 'Set up a recovery question to verify your identity if you forget your password.',
      hi: 'पासवर्ड भूल जाने पर अपनी पहचान सत्यापित करने के लिए एक पुनर्प्राप्ति प्रश्न सेट करें।',
      ar: 'قم بإعداد سؤال استرداد للتحقق من هويتك إذا نسيت كلمة المرور.',
      ta: 'கடவுச்சொல்லை மறந்தால் உங்கள் அடையாளத்தை சரிபார்க்க மீட்பு கேள்வியை அமைக்கவும்.',
      bn: 'পাসওয়ার্ড ভুলে গেলে আপনার পরিচয় যাচাই করার জন্য একটি পুনরুদ্ধার প্রশ্ন সেট আপ করুন।',
    },
    deleteAccount: {
      en: 'Delete My Account',
      hi: 'मेरा खाता हटाएं',
      ar: 'حذف حسابي',
      ta: 'எனது கணக்கை நீக்கு',
      bn: 'আমার অ্যাকাউন্ট মুছুন',
    },
    deleteAccountDesc: {
      en: 'Request permanent deletion of your account and personal data.',
      hi: 'अपने खाते और व्यक्तिगत डेटा के स्थायी विलोपन का अनुरोध करें।',
      ar: 'طلب الحذف الدائم لحسابك وبياناتك الشخصية.',
      ta: 'உங்கள் கணக்கு மற்றும் தனிப்பட்ட தரவின் நிரந்தர நீக்கத்தை கோருங்கள்.',
      bn: 'আপনার অ্যাকাউন্ট এবং ব্যক্তিগত ডেটা স্থায়ীভাবে মুছে ফেলার অনুরোধ করুন।',
    },
    deleteWarning: {
      en: 'This action will anonymize your profile, remove PII from posts and messages, and delete your data in accordance with GDPR Article 17. You have 30 days to cancel this request by contacting support.',
      hi: 'यह क्रिया आपकी प्रोफ़ाइल को गुमनाम कर देगी, पोस्ट और संदेशों से PII हटा देगी, और GDPR अनुच्छेद 17 के अनुसार आपका डेटा हटा देगी। आपके पास सहायता से संपर्क करके इस अनुरोध को रद्द करने के लिए 30 दिन हैं।',
      ar: 'سيؤدي هذا الإجراء إلى إخفاء هوية ملفك الشخصي وإزالة المعلومات الشخصية من المنشورات والرسائل وحذف بياناتك وفقاً للمادة 17 من اللائحة العامة لحماية البيانات (GDPR). لديك 30 يوماً لإلغاء هذا الطلب عن طريق الاتصال بالدعم.',
      ta: 'இந்த செயல் உங்கள் சுயவிவரத்தை அநாமதேயமாக்கும், இடுகைகள் மற்றும் செய்திகளில் இருந்து PII-ஐ நீக்கும், மேலும் GDPR பிரிவு 17 படி உங்கள் தரவை நீக்கும். ஆதரவை தொடர்பு கொண்டு இந்த கோரிக்கையை ரத்து செய்ய 30 நாட்கள் உள்ளன.',
      bn: 'এই ক্রিয়াটি আপনার প্রোফাইল বেনামী করবে, পোস্ট এবং বার্তা থেকে PII সরিয়ে দেবে এবং GDPR অনুচ্ছেদ 17 অনুযায়ী আপনার ডেটা মুছে ফেলবে। সহায়তার সাথে যোগাযোগ করে এই অনুরোধ বাতিল করার জন্য আপনার কাছে 30 দিন আছে।',
    },
    requestDeletion: {
      en: 'Request Account Deletion',
      hi: 'खाता विलोपन अनुरोध करें',
      ar: 'طلب حذف الحساب',
      ta: 'கணக்கு நீக்கத்தை கோரு',
      bn: 'অ্যাকাউন্ট মুছে ফেলার অনুরোধ',
    },
    privacyCenter: {
      en: 'Privacy Center',
      hi: 'गोपनीयता केंद्र',
      ar: 'مركز الخصوصية',
      ta: 'தனியுரிமை மையம்',
      bn: 'গোপনীয়তা কেন্দ্র',
    },
    privacyCenterDesc: {
      en: 'Manage your GDPR and DPDP data rights — data subject requests, cookie consent history, sub-processor registry, and retention policies.',
      hi: 'अपने GDPR और DPDP डेटा अधिकारों को प्रबंधित करें — डेटा विषय अनुरोध, कुकी सहमति इतिहास, सब-प्रोसेसर रजिस्ट्री, और प्रतिधारण नीतियां।',
      ar: 'إدارة حقوق البيانات الخاصة بك بموجب اللائحة العامة لحماية البيانات (GDPR) وقانون حماية البيانات الشخصية (DPDP) — طلبات أصحاب البيانات وسجل موافقة ملفات تعريف الارتباط وسجل المعالجات الفرعية وسياسات الاحتفاظ.',
      ta: 'உங்கள் GDPR மற்றும் DPDP தரவு உரிமைகளை நிர்வகிக்கவும் — தரவு பொருள் கோரிக்கைகள், குக்கீ ஒப்புதல் வரலாறு, துணை-செயலாக்கி பதிவேடு மற்றும் தக்கவைப்பு கொள்கைகள்.',
      bn: 'আপনার GDPR এবং DPDP ডেটা অধিকার পরিচালনা করুন — ডেটা সাবজেক্ট অনুরোধ, কুকি সম্মতি ইতিহাস, সাব-প্রসেসর রেজিস্ট্রি এবং ধরে রাখার নীতি।',
    },
    goToPrivacyCenter: {
      en: 'Go to Privacy Center',
      hi: 'गोपनीयता केंद्र पर जाएं',
      ar: 'الذهاب إلى مركز الخصوصية',
      ta: 'தனியுரிமை மையத்திற்கு செல்',
      bn: 'গোপনীয়তা কেন্দ্রে যান',
    },
    pleaseLogin: {
      en: 'Please log in to view security settings.',
      hi: 'सुरक्षा सेटिंग्स देखने के लिए कृपया लॉगिन करें।',
      ar: 'يرجى تسجيل الدخول لعرض إعدادات الأمان.',
      ta: 'பாதுகாப்பு அமைப்புகளை காண உள்நுழையவும்.',
      bn: 'নিরাপত্তা সেটিংস দেখতে লগইন করুন।',
    },
    exportMyData: {
      en: 'Export My Data',
      hi: 'मेरा डेटा निर्यात करें',
      ar: 'تصدير بياناتي',
      ta: 'எனது தரவை ஏற்றுமதி செய்',
      bn: 'আমার ডেটা রপ্তানি',
    },
    exportDataDesc: {
      en: 'Download a copy of your personal data stored on the platform.',
      hi: 'प्लेटफ़ॉर्म पर संग्रहीत अपने व्यक्तिगत डेटा की एक प्रति डाउनलोड करें।',
      ar: 'قم بتنزيل نسخة من بياناتك الشخصية المخزنة على المنصة.',
      ta: 'தளத்தில் சேமிக்கப்பட்ட உங்கள் தனிப்பட்ட தரவின் நகலை பதிவிறக்கவும்.',
      bn: 'প্ল্যাটফর্মে সংরক্ষিত আপনার ব্যক্তিগত ডেটার একটি অনুলিপি ডাউনলোড করুন।',
    },
    exportIncludes: {
      en: 'This includes your profile, job applications, connections, event registrations, and more. The export is for your records and to comply with GDPR data portability requirements.',
      hi: 'इसमें आपकी प्रोफ़ाइल, नौकरी आवेदन, कनेक्शन, कार्यक्रम पंजीकरण, और बहुत कुछ शामिल है। निर्यात आपके रिकॉर्ड के लिए और GDPR डेटा पोर्टेबिलिटी आवश्यकताओं का पालन करने के लिए है।',
      ar: 'يشمل ذلك ملفك الشخصي وطلبات الوظائف والاتصالات وتسجيلات الفعاليات والمزيد. التصدير هو من أجل سجلاتك والامتثال لمتطلبات نقل البيانات بموجب اللائحة العامة لحماية البيانات (GDPR).',
      ta: 'இதில் உங்கள் சுயவிவரம், வேலை விண்ணப்பங்கள், இணைப்புகள், நிகழ்வு பதிவுகள் மற்றும் பல அடங்கும். ஏற்றுமதி உங்கள் பதிவுகளுக்காக மற்றும் GDPR தரவு எடுக்கக்கூடிய தேவைகளை பூர்த்தி செய்ய.',
      bn: 'এর মধ্যে আপনার প্রোফাইল, কাজের আবেদন, সংযোগ, ইভেন্ট নিবন্ধন এবং আরও অনেক কিছু অন্তর্ভুক্ত। রপ্তানিটি আপনার রেকর্ডের জন্য এবং GDPR ডেটা পোর্টেবিলিটি প্রয়োজনীয়তা মেনে চলার জন্য।',
    },
    yourExportReady: {
      en: 'Your data export is ready!',
      hi: 'आपका डेटा निर्यात तैयार है!',
      ar: 'تصدير بياناتك جاهز!',
      ta: 'உங்கள் தரவு ஏற்றுமதி தயார்!',
      bn: 'আপনার ডেটা রপ্তানি প্রস্তুত!',
    },
    downloadJSON: {
      en: 'Download JSON',
      hi: 'JSON डाउनलोड करें',
      ar: 'تنزيل JSON',
      ta: 'JSON பதிவிறக்கு',
      bn: 'JSON ডাউনলোড',
    },
    creatingExport: {
      en: 'Creating Export…',
      hi: 'निर्यात बनाया जा रहा है…',
      ar: 'جارٍ إنشاء التصدير…',
      ta: 'ஏற்றுமதி உருவாக்கப்படுகிறது…',
      bn: 'রপ্তানি তৈরি হচ্ছে…',
    },
    generateNewExport: {
      en: 'Generate New Export',
      hi: 'नया निर्यात उत्पन्न करें',
      ar: 'إنشاء تصدير جديد',
      ta: 'புதிய ஏற்றுமதியை உருவாக்கு',
      bn: 'নতুন রপ্তানি তৈরি করুন',
    },
    requestDataExport: {
      en: 'Request Data Export',
      hi: 'डेटा निर्यात अनुरोध करें',
      ar: 'طلب تصدير البيانات',
      ta: 'தரவு ஏற்றுமதி கோரிக்கை',
      bn: 'ডেটা রপ্তানি অনুরোধ',
    },
    exportNote: {
      en: 'Note: For security and performance reasons, you can only request one data export every 24 hours. The export will be available for download for 7 days.',
      hi: 'नोट: सुरक्षा और प्रदर्शन कारणों से, आप हर 24 घंटे में केवल एक डेटा निर्यात का अनुरोध कर सकते हैं। निर्यात 7 दिनों के लिए डाउनलोड के लिए उपलब्ध होगा।',
      ar: 'ملاحظة: لأسباب أمنية وأداء، يمكنك طلب تصدير بيانات واحد فقط كل 24 ساعة. سيكون التصدير متاحاً للتنزيل لمدة 7 أيام.',
      ta: 'குறிப்பு: பாதுகாப்பு மற்றும் செயல்திறன் காரணங்களுக்காக, நீங்கள் 24 மணிநேரத்திற்கு ஒரு தரவு ஏற்றுமதி கோரிக்கையை மட்டுமே கோர முடியும். ஏற்றுமதி 7 நாட்களுக்கு பதிவிறக்கத்திற்கு கிடைக்கும்.',
      bn: 'নোট: নিরাপত্তা এবং কর্মক্ষমতার কারণে, আপনি প্রতি 24 ঘন্টায় একটি ডেটা রপ্তানি অনুরোধ করতে পারেন। রপ্তানিটি 7 দিনের জন্য ডাউনলোডের জন্য উপলব্ধ থাকবে।',
    },
    confirmDeletion: {
      en: 'Confirm Account Deletion',
      hi: 'खाता विलोपन की पुष्टि करें',
      ar: 'تأكيد حذف الحساب',
      ta: 'கணக்கு நீக்கத்தை உறுதிப்படுத்து',
      bn: 'অ্যাকাউন্ট মুছে ফেলা নিশ্চিত করুন',
    },
    confirmDeletionDesc: {
      en: 'This will initiate the permanent deletion of your account. Your profile will be anonymized, your email and personal information removed, and your content anonymized across the platform.',
      hi: 'यह आपके खाते के स्थायी विलोपन की शुरुआत करेगा। आपकी प्रोफ़ाइल गुमनाम कर दी जाएगी, आपका ईमेल और व्यक्तिगत जानकारी हटा दी जाएगी, और आपकी सामग्री प्लेटफ़ॉर्म पर गुमनाम कर दी जाएगी।',
      ar: 'سيؤدي هذا إلى بدء الحذف الدائم لحسابك. سيتم إخفاء هوية ملفك الشخصي وإزالة بريدك الإلكتروني ومعلوماتك الشخصية وإخفاء هوية محتواك عبر المنصة.',
      ta: 'இது உங்கள் கணக்கின் நிரந்தர நீக்கத்தை தொடங்கும். உங்கள் சுயவிவரம் அநாமதேயமாக்கப்படும், உங்கள் மின்னஞ்சல் மற்றும் தனிப்பட்ட தகவல் நீக்கப்படும், மேலும் உங்கள் உள்ளடக்கம் தளத்தில் அநாமதேயமாக்கப்படும்.',
      bn: 'এটি আপনার অ্যাকাউন্ট স্থায়ীভাবে মুছে ফেলা শুরু করবে। আপনার প্রোফাইল বেনামী করা হবে, আপনার ইমেল এবং ব্যক্তিগত তথ্য মুছে ফেলা হবে এবং প্ল্যাটফর্ম জুড়ে আপনার কন্টেন্ট বেনামী করা হবে।',
    },
    permanentlyDelete: {
      en: 'Permanently Delete Account',
      hi: 'खाता स्थायी रूप से हटाएं',
      ar: 'حذف الحساب نهائياً',
      ta: 'கணக்கை நிரந்தரமாக நீக்கு',
      bn: 'স্থায়ীভাবে অ্যাকাউন্ট মুছুন',
    },
    cannotBeUndone: {
      en: 'This cannot be undone. You will lose access to all data, jobs, events, mentorships, and group memberships.',
      hi: 'इसे पूर्ववत नहीं किया जा सकता। आप सभी डेटा, नौकरियों, कार्यक्रमों, मेंटरशिप, और समूह सदस्यताओं तक पहुंच खो देंगे।',
      ar: 'لا يمكن التراجع عن هذا. ستفقد الوصول إلى جميع البيانات والوظائف والفعاليات والإرشادات وعضويات المجموعات.',
      ta: 'இதை மீட்டெடுக்க முடியாது. நீங்கள் அனைத்து தரவு, வேலைகள், நிகழ்வுகள், வழிகாட்டுதல்கள் மற்றும் குழு உறுப்பினர்களுக்கான அணுகலை இழப்பீர்கள்.',
      bn: 'এটি পূর্বাবস্থায় ফেরানো যাবে না। আপনি সমস্ত ডেটা, কাজ, ইভেন্ট, মেন্টরশিপ এবং গ্রুপ সদস্যপদে অ্যাক্সেস হারাবেন।',
    },
    typeDeleteConfirm: {
      en: 'To confirm, type DELETE below:',
      hi: 'पुष्टि करने के लिए, नीचे DELETE टाइप करें:',
      ar: 'للتأكيد، اكتب DELETE أدناه:',
      ta: 'உறுதிப்படுத்த, கீழே DELETE என தட்டச்சு செய்யவும்:',
      bn: 'নিশ্চিত করতে, নিচে DELETE টাইপ করুন:',
    },
    typeDelete: {
      en: 'Type DELETE',
      hi: 'DELETE टाइप करें',
      ar: 'اكتب DELETE',
      ta: 'DELETE என தட்டச்சு செய்',
      bn: 'DELETE টাইপ করুন',
    },
    deletionSubmitted: {
      en: 'Your account deletion request has been submitted. Your account will be anonymized within 30 days.',
      hi: 'आपका खाता विलोपन अनुरोध सबमिट कर दिया गया है। आपका खाता 30 दिनों के भीतर गुमनाम कर दिया जाएगा।',
      ar: 'تم تقديم طلب حذف حسابك. سيتم إخفاء هوية حسابك خلال 30 يوماً.',
      ta: 'உங்கள் கணக்கு நீக்க கோரிக்கை சமர்ப்பிக்கப்பட்டது. உங்கள் கணக்கு 30 நாட்களுக்குள் அநாமதேயமாக்கப்படும்.',
      bn: 'আপনার অ্যাকাউন্ট মুছে ফেলার অনুরোধ জমা দেওয়া হয়েছে। আপনার অ্যাকাউন্ট 30 দিনের মধ্যে বেনামী করা হবে।',
    },
    contactSupportCancel: {
      en: 'Contact support immediately if you wish to cancel.',
      hi: 'रद्द करना चाहते हैं तो तुरंत सहायता से संपर्क करें।',
      ar: 'اتصل بالدعم فوراً إذا كنت ترغب في الإلغاء.',
      ta: 'ரத்து செய்ய விரும்பினால் உடனே ஆதரவை தொடர்பு கொள்ளவும்.',
      bn: 'বাতিল করতে চাইলে অবিলম্বে সহায়তার সাথে যোগাযোগ করুন।',
    },
    pleaseTypeDelete: {
      en: 'Please type DELETE to confirm',
      hi: 'पुष्टि करने के लिए कृपया DELETE टाइप करें',
      ar: 'يرجى كتابة DELETE للتأكيد',
      ta: 'உறுதிப்படுத்த DELETE என தட்டச்சு செய்யவும்',
      bn: 'নিশ্চিত করতে অনুগ্রহ করে DELETE টাইপ করুন',
    },
    downloadStarted: {
      en: 'Download started!',
      hi: 'डाउनलोड शुरू हो गया!',
      ar: 'بدأ التنزيل!',
      ta: 'பதிவிறக்கம் தொடங்கியது!',
      bn: 'ডাউনলোড শুরু হয়েছে!',
    },
    recentExportAvailable: {
      en: 'A recent export is already available. You can request a new one after 24 hours.',
      hi: 'एक हालिया निर्यात पहले से उपलब्ध है। आप 24 घंटे बाद नया अनुरोध कर सकते हैं।',
      ar: 'يتوفر تصدير حديث بالفعل. يمكنك طلب تصدير جديد بعد 24 ساعة.',
      ta: 'சமீபத்திய ஏற்றுமதி ஏற்கனவே கிடைக்கிறது. 24 மணிநேரம் கழித்து புதியதை கோரலாம்.',
      bn: 'একটি সাম্প্রতিক রপ্তানি ইতিমধ্যে উপলব্ধ। 24 ঘন্টা পরে আপনি নতুন একটি অনুরোধ করতে পারেন।',
    },
    exportReady: {
      en: 'Your data export is ready!',
      hi: 'आपका डेटा निर्यात तैयार है!',
      ar: 'تصدير بياناتك جاهز!',
      ta: 'உங்கள் தரவு ஏற்றுமதி தயார்!',
      bn: 'আপনার ডেটা রপ্তানি প্রস্তুত!',
    },
    failedToCreateExport: {
      en: 'Failed to create export',
      hi: 'निर्यात बनाने में विफल',
      ar: 'فشل إنشاء التصدير',
      ta: 'ஏற்றுமதியை உருவாக்குவதில் தோல்வி',
      bn: 'রপ্তানি তৈরি করতে ব্যর্থ',
    },
    failedToExportData: {
      en: 'Failed to export data: {{error}}',
      hi: 'डेटा निर्यात करने में विफल: {{error}}',
      ar: 'فشل تصدير البيانات: {{error}}',
      ta: 'தரவை ஏற்றுமதி செய்வதில் தோல்வி: {{error}}',
      bn: 'ডেটা রপ্তানি করতে ব্যর্থ: {{error}}',
    },
    failedToDownload: {
      en: 'Failed to download: {{error}}',
      hi: 'डाउनलोड करने में विफल: {{error}}',
      ar: 'فشل التنزيل: {{error}}',
      ta: 'பதிவிறக்குவதில் தோல்வி: {{error}}',
      bn: 'ডাউনলোড করতে ব্যর্থ: {{error}}',
    },
    linkExpiresOn: {
      en: 'This link expires on: {{date}}',
      hi: 'यह लिंक समाप्त होगा: {{date}}',
      ar: 'ينتهي هذا الرابط في: {{date}}',
      ta: 'இந்த இணைப்பு காலாவதி: {{date}}',
      bn: 'এই লিংকটি মেয়াদ শেষ হবে: {{date}}',
    },
    requestedExportOn: {
      en: 'You requested an export on {{date}}.',
      hi: 'आपने {{date}} को निर्यात का अनुरोध किया था।',
      ar: 'لقد طلبت تصديراً في {{date}}.',
      ta: 'நீங்கள் {{date}} அன்று ஏற்றுமதி கோரினீர்கள்.',
      bn: 'আপনি {{date}} তারিখে একটি রপ্তানি অনুরোধ করেছিলেন।',
    },
    canRequestAfter24h: {
      en: 'You can request a new export after 24 hours.',
      hi: 'आप 24 घंटे बाद नया निर्यात अनुरोध कर सकते हैं।',
      ar: 'يمكنك طلب تصدير جديد بعد 24 ساعة.',
      ta: '24 மணிநேரம் கழித்து புதிய ஏற்றுமதியை கோரலாம்.',
      bn: '24 ঘন্টা পরে আপনি নতুন রপ্তানি অনুরোধ করতে পারেন।',
    },
    size: {
      en: 'Size: {{size}} KB',
      hi: 'आकार: {{size}} KB',
      ar: 'الحجم: {{size}} كيلوبايت',
      ta: 'அளவு: {{size}} KB',
      bn: 'আকার: {{size}} KB',
    },
  },
};

function addKeysToLocale(locale) {
  const filePath = path.join(LOCALES_DIR, `${locale}.json`);
  const content = JSON.parse(fs.readFileSync(filePath, 'utf8'));

  let addedCount = 0;
  for (const [namespace, keys] of Object.entries(NEW_KEYS)) {
    if (!content[namespace]) {
      content[namespace] = {};
    }
    for (const [key, translations] of Object.entries(keys)) {
      if (!content[namespace][key]) {
        content[namespace][key] = translations[locale];
        addedCount++;
      } else {
        // Update if the existing value is the same as English (likely a placeholder)
        // but only for non-English locales
        if (locale !== 'en' && content[namespace][key] === translations.en) {
          content[namespace][key] = translations[locale];
          addedCount++;
        }
      }
    }
  }

  fs.writeFileSync(filePath, JSON.stringify(content, null, 2) + '\n', 'utf8');
  console.log(`✅ ${locale}: Added ${addedCount} new keys`);
  return addedCount;
}

let totalAdded = 0;
for (const locale of LOCALES) {
  totalAdded += addKeysToLocale(locale);
}

console.log(`\n=== Done. Total keys added across all locales: ${totalAdded} ===`);
