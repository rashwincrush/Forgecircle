const fs = require('fs');
const path = require('path');
const LOCALES_DIR = path.join(__dirname, '..', 'src', 'i18n', 'locales');
const LOCALES = ['en', 'hi', 'ar', 'ta', 'bn'];

const K = {
  notifications: {
    pageTitle: { en: 'Notifications', hi: 'नोटिफिकेशन', ar: 'الإشعارات', ta: 'அறிவிப்புகள்', bn: 'নোটিফিকেশন' },
    connectionRequests: { en: 'Connection Requests', hi: 'कनेक्शन अनुरोध', ar: 'طلبات الاتصال', ta: 'இணைப்பு கோரிக்கைகள்', bn: 'সংযোগ অনুরোধ' },
    incomingRequests: { en: 'Incoming Requests', hi: 'आने वाले अनुरोध', ar: 'الطلبات الواردة', ta: 'வரும் கோரிக்கைகள்', bn: 'আগত অনুরোধ' },
    sentRequests: { en: 'Sent Requests', hi: 'भेजे गए अनुरोध', ar: 'الطلبات المرسلة', ta: 'அனுப்பப்பட்ட கோரிக்கைகள்', bn: 'প্রেরিত অনুরোধ' },
    accept: { en: 'Accept', hi: 'स्वीकार करें', ar: 'قبول', ta: 'ஏற்கவும்', bn: 'গ্রহণ করুন' },
    decline: { en: 'Decline', hi: 'अस्वीकार करें', ar: 'رفض', ta: 'நிராகரிக்கவும்', bn: 'প্রত্যাখ্যান করুন' },
    cancelRequest: { en: 'Cancel Request', hi: 'अनुरोध रद्द करें', ar: 'إلغاء الطلب', ta: 'கோரிக்கையை ரத்து செய்', bn: 'অনুরোধ বাতিল করুন' },
    noPendingRequests: { en: 'No pending connection requests', hi: 'कोई लंबित कनेक्शन अनुरोध नहीं', ar: 'لا توجد طلبات اتصال معلقة', ta: 'நிலுவையில் உள்ள இணைப்பு கோரிக்கைகள் இல்லை', bn: 'কোনো অপেক্ষমান সংযোগ অনুরোধ নেই' },
    allNotifications: { en: 'All Notifications', hi: 'सभी नोटिफिकेशन', ar: 'جميع الإشعارات', ta: 'அனைத்து அறிவிப்புகள்', bn: 'সমস্ত নোটিফিকেশন' },
    markAllAsRead: { en: 'Mark all as read', hi: 'सभी को पढ़ा हुआ चिह्नित करें', ar: 'وضع علامة مقروء على الكل', ta: 'அனைத்தையும் படித்ததாகக் குறி', bn: 'সব পড়া হিসেবে চিহ্নিত করুন' },
    tabAll: { en: 'All', hi: 'सभी', ar: 'الكل', ta: 'அனைத்தும்', bn: 'সব' },
    tabUnread: { en: 'Unread', hi: 'अपठित', ar: 'غير مقروء', ta: 'படிக்காதது', bn: 'অপঠিত' },
    tabRead: { en: 'Read', hi: 'पढ़ा हुआ', ar: 'مقروء', ta: 'படித்தது', bn: 'পড়া হয়েছে' },
    failedToLoad: { en: 'Failed to load notifications.', hi: 'नोटिफिकेशन लोड करने में विफल।', ar: 'فشل تحميل الإشعارات.', ta: 'அறிவிப்புகளை ஏற்ற முடியவில்லை.', bn: 'নোটিফিকেশন লোড করতে ব্যর্থ।' },
    loadMore: { en: 'Load more', hi: 'और लोड करें', ar: 'تحميل المزيد', ta: 'மேலும் ஏற்று', bn: 'আরো লোড করুন' },
    noNotifications: { en: 'No notifications', hi: 'कोई नोटिफिकेशन नहीं', ar: 'لا توجد إشعارات', ta: 'அறிவிப்புகள் இல்லை', bn: 'কোনো নোটিফিকেশন নেই' },
    allCaughtUp: { en: "You're all caught up!", hi: 'आप पूरी तरह से अपडेट हैं!', ar: 'لقد استكملت كل شيء!', ta: 'நீங்கள் எல்லாவற்றையும் பார்த்துவிட்டீர்கள்!', bn: 'আপনি সবকিছু দেখে নিয়েছেন!' },
    sentOn: { en: 'Sent {{date}}', hi: '{{date}} को भेजा गया', ar: 'تم الإرسال {{date}}', ta: '{{date}} அனுப்பப்பட்டது', bn: '{{date}} পাঠানো হয়েছে' },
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
