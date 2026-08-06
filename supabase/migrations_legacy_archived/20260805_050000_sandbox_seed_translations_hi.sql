-- Migration: sandbox_seed_translations_hi
-- Date: 2026-08-05
-- Purpose: Replace English-content Hindi locale rows with actual Hindi translations.
--          Previously, hi/ta/ar/bn rows were copies of English data with a different locale tag.
--          This migration updates the 'hi' rows for all 5 disciplines with translated content.
--          Translatable fields: title, position, degree, type, expertise, name, content, news title
--          Non-translated (proper nouns): company, email, city, country, salary, dates, numbers
-- Rollback: UPDATE sandbox_seed_data SET alumni_data = (SELECT alumni_data FROM sandbox_seed_data WHERE discipline = X AND locale = 'en') WHERE discipline = X AND locale = 'hi';

BEGIN;

-- ─── Engineering (hi) ───────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Bangalore","name":"अर्जुन शर्मा","email":"arjun.sharma@techcorp.com","degree":"बी.टेक कंप्यूटर साइंस","company":"Google","country":"India","position":"वरिष्ठ सॉफ्टवेयर इंजीनियर","graduation_year":2018},
    {"city":"Mumbai","name":"प्रिया पटेल","email":"priya.patel@deloitte.com","degree":"बी.टेक इलेक्ट्रॉनिक्स","company":"Deloitte","country":"India","position":"सलाहकार","graduation_year":2016},
    {"city":"Hyderabad","name":"राजेश कुमार","email":"rajesh.kumar@startup.io","degree":"एम.टेक एआई","company":"AI Startup","country":"India","position":"एमएल इंजीनियर","graduation_year":2020},
    {"city":"Seattle","name":"स्नेहा रेड्डी","email":"sneha.reddy@amazon.com","degree":"बी.टेक मैकेनिकल","company":"Amazon","country":"USA","position":"ऑपरेशंस मैनेजर","graduation_year":2015},
    {"city":"Hyderabad","name":"विक्रम सिंह","email":"vikram.singh@microsoft.com","degree":"बी.टेक इन्फॉर्मेशन टेक्नोलॉजी","company":"Microsoft","country":"India","position":"प्रोडक्ट मैनेजर","graduation_year":2019}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-12-15","name":"वार्षिक पूर्व छात्र पुनर्मिलन 2026","type":"पुनर्मिलन","location":"मुख्य कैम्पस","attendees":250},
    {"date":"2026-09-20","name":"तकनीकी वार्ता: शिक्षा में एआई","type":"वेबिनार","location":"वर्चुअल","attendees":180},
    {"date":"2026-08-10","name":"प्लेसमेंट ड्राइव नेटवर्किंग","type":"नेटवर्किंग","location":"ऑडिटोरियम","attendees":120}
  ]'::jsonb,
  jobs_data = '[
    {"type":"पूर्णकालिक","title":"वरिष्ठ सॉफ्टवेयर इंजीनियर","salary":"₹25-40 LPA","company":"Google","location":"Bangalore","applicants":45},
    {"type":"पूर्णकालिक","title":"एमएल इंजीनियर","salary":"₹15-25 LPA","company":"AI Startup","location":"Hyderabad","applicants":32},
    {"type":"पूर्णकालिक","title":"प्रोडक्ट मैनेजर","salary":"₹30-50 LPA","company":"Microsoft","location":"Hyderabad","applicants":28}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":8,"expertise":"सॉफ्टवेयर इंजीनियरिंग","mentee_name":"रवि कुमार","mentor_name":"अर्जुन शर्मा"},
    {"sessions":5,"expertise":"ऑपरेशंस प्रबंधन","mentee_name":"अनिता सिंह","mentor_name":"स्नेहा रेड्डी"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"नई एआई लैब का उद्घाटन","content":"संस्थान ने पूर्व छात्रों के योगदान से वित्तपोषित एक अत्याधुनिक एआई अनुसंधान लैब का उद्घाटन किया।"},
    {"date":"2026-07-15","title":"प्लेसमेंट सीज़न 2026 शुरू","content":"इस वर्ष कैम्पस प्लेसमेंट के लिए 200 से अधिक कंपनियों ने पंजीकरण किया है।"}
  ]'::jsonb
WHERE discipline = 'engineering' AND locale = 'hi';

-- ─── Management (hi) ─────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Mumbai","name":"आदित्य वर्मा","email":"aditya.verma@mckinsey.com","degree":"एमबीए वित्त","company":"McKinsey & Company","country":"India","position":"वरिष्ठ सहयोगी","graduation_year":2017},
    {"city":"Bangalore","name":"काव्या नायर","email":"kavya.nair@bain.com","degree":"एमबीए विपणन","company":"Bain & Company","country":"India","position":"सलाहकार","graduation_year":2018},
    {"city":"Mumbai","name":"रोहन मेहता","email":"rohan.mehta@unilever.com","degree":"पीजीडीएम","company":"Unilever","country":"India","position":"ब्रांड मैनेजर","graduation_year":2015},
    {"city":"New York","name":"दिव्या जोशी","email":"divya.joshi@goldman.com","degree":"एमबीए रणनीति","company":"Goldman Sachs","country":"USA","position":"निवेश विश्लेषक","graduation_year":2019},
    {"city":"Delhi","name":"करण मल्होत्रा","email":"karan.m@startups.com","degree":"एमबीए उद्यमित्व","company":"Self-Employed","country":"India","position":"संस्थापक और सीईओ","graduation_year":2020}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-10-20","name":"एमबीए पूर्व छात्र नेटवर्किंग रात","type":"नेटवर्किंग","location":"Taj Hotel Mumbai","attendees":180},
    {"date":"2026-11-05","name":"नेतृत्व शिखर सम्मेलन 2026","type":"सम्मेलन","location":"Convention Center","attendees":300},
    {"date":"2026-09-15","name":"केस प्रतियोगिता फाइनल","type":"प्रतियोगिता","location":"Campus Auditorium","attendees":150}
  ]'::jsonb,
  jobs_data = '[
    {"type":"पूर्णकालिक","title":"प्रबंधन सलाहकार","salary":"₹20-35 LPA","company":"McKinsey & Company","location":"Mumbai","applicants":52},
    {"type":"पूर्णकालिक","title":"ब्रांड मैनेजर","salary":"₹18-28 LPA","company":"Unilever","location":"Mumbai","applicants":38},
    {"type":"पूर्णकालिक","title":"निवेश विश्लेषक","salary":"₹25-40 LPA","company":"Goldman Sachs","location":"Mumbai","applicants":41}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":10,"expertise":"परामर्श करियर","mentee_name":"स्नेहा गुप्ता","mentor_name":"आदित्य वर्मा"},
    {"sessions":7,"expertise":"निवेश बैंकिंग","mentee_name":"अर्जुन रेड्डी","mentor_name":"दिव्या जोशी"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"बी-स्कूल रैंकिंग: भारत में टॉप 10","content":"हमारा एमबीए कार्यक्रम NIRF 2026 रैंकिंग में 7वें स्थान पर रहा।"},
    {"date":"2026-07-20","title":"पूर्व छात्र का स्टार्टअप 10 मिलियन डॉलर सीरीज ए जुटाता है","content":"करण मल्होत्रा और उनके एडटेक स्टार्टअप ने सेक्वोया के नेतृत्व में सीरीज ए फंडिंग हासिल की।"}
  ]'::jsonb
WHERE discipline = 'management' AND locale = 'hi';

-- ─── Medical (hi) ────────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Delhi","name":"डॉ. अनन्या अय्यर","email":"ananya.iyer@aiims.edu","degree":"एमबीबीएस, एमडी हृदय रोग","company":"AIIMS Delhi","country":"India","position":"हृदय रोग विशेषज्ञ","graduation_year":2014},
    {"city":"Chennai","name":"डॉ. संजय गुप्ता","email":"sanjay.gupta@apollo.com","degree":"एमबीबीएस, एमएस सर्जरी","company":"Apollo Hospitals","country":"India","position":"वरिष्ठ सर्जन","graduation_year":2012},
    {"city":"Bangalore","name":"डॉ. मीरा कृष्णन","email":"meera.k@fortis.com","degree":"एमबीबीएस, एमडी बाल रोग","company":"Fortis Healthcare","country":"India","position":"बाल रोग विशेषज्ञ","graduation_year":2016},
    {"city":"London","name":"डॉ. अर्जुन नायर","email":"arjun.nair@nhs.uk","degree":"एमबीबीएस, एमआरसीपी","company":"NHS UK","country":"UK","position":"रजिस्ट्रार","graduation_year":2015},
    {"city":"Pune","name":"डॉ. पूजा देसाई","email":"pooja.desai@clinic.com","degree":"बीडीएस, एमडीएस","company":"Private Practice","country":"India","position":"दंत सर्जन","graduation_year":2018}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-11-10","name":"मेडिकल पूर्व छात्र सम्मेलन 2026","type":"सम्मेलन","location":"AIIMS Auditorium","attendees":200},
    {"date":"2026-09-25","name":"सीएमई: हृदय रोग में प्रगति","type":"कार्यशाला","location":"वर्चुअल","attendees":150},
    {"date":"2026-08-15","name":"निःशुल्क स्वास्थ्य जांच शिविर","type":"सामुदायिक","location":"Community Center","attendees":300}
  ]'::jsonb,
  jobs_data = '[
    {"type":"पूर्णकालिक","title":"हृदय रोग विशेषज्ञ","salary":"₹15-25 LPA","company":"Apollo Hospitals","location":"Chennai","applicants":18},
    {"type":"पूर्णकालिक","title":"बाल रोग विशेषज्ञ","salary":"₹12-20 LPA","company":"Fortis Healthcare","location":"Bangalore","applicants":22},
    {"type":"पूर्णकालिक","title":"निवासी चिकित्सक","salary":"₹8-12 LPA","company":"AIIMS","location":"Delhi","applicants":35}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":12,"expertise":"हृदय रोग विशेषज्ञता","mentee_name":"डॉ. रिया शर्मा","mentor_name":"डॉ. अनन्या अय्यर"},
    {"sessions":9,"expertise":"शल्य चिकित्सा तकनीक","mentee_name":"डॉ. विक्रम राव","mentor_name":"डॉ. संजय गुप्ता"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"नया अनुसंधान विंग खुला","content":"मेडिकल कॉलेज ने जीनोमिक्स और व्यक्तिगत चिकित्सा पर केंद्रित एक नया अनुसंधान विंग खोला।"},
    {"date":"2026-07-10","title":"पूर्व छात्र का लैंसेट में प्रकाशन","content":"डॉ. अनन्या अय्यर ने द लैंसेट में एक ऐतिहासिक हृदय रोग अध्ययन का सह-लेखन किया।"}
  ]'::jsonb
WHERE discipline = 'medical' AND locale = 'hi';

-- ─── Arts (hi) ───────────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Kolkata","name":"अनन्या बनर्जी","email":"ananya.b@timesgroup.com","degree":"एमए अंग्रेजी साहित्य","company":"Times Group","country":"India","position":"वरिष्ठ संपादक","graduation_year":2016},
    {"city":"Delhi","name":"विक्रम राव","email":"vikram.rao@ndtv.com","degree":"बीए राजनीति विज्ञान","company":"NDTV","country":"India","position":"पत्रकार","graduation_year":2014},
    {"city":"New York","name":"इशिता कपूर","email":"ishita.k@un.org","degree":"एमए अंतर्राष्ट्रीय संबंध","company":"United Nations","country":"USA","position":"कार्यक्रम अधिकारी","graduation_year":2018},
    {"city":"Bhopal","name":"राहुल सक्सेना","email":"rahul.s@civils.gov.in","degree":"बीए इतिहास","company":"Government of India","country":"India","position":"आईएएस अधिकारी","graduation_year":2015},
    {"city":"Chennai","name":"मीरा लक्ष्मी","email":"meera.l@artscollege.edu","degree":"एमएफए ललित कला","company":"Freelance","country":"India","position":"कलाकार और क्यूरेटर","graduation_year":2020}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-10-05","name":"साहित्यिक महोत्सव 2026","type":"महोत्सव","location":"Campus Quadrangle","attendees":400},
    {"date":"2026-09-12","name":"पूर्व छात्र लेखक मिलन","type":"नेटवर्किंग","location":"Library Hall","attendees":80},
    {"date":"2026-08-20","name":"कला प्रदर्शनी: पूर्व छात्र कलाकृतियां","type":"प्रदर्शनी","location":"Gallery","attendees":120}
  ]'::jsonb,
  jobs_data = '[
    {"type":"पूर्णकालिक","title":"संपादक","salary":"₹8-15 LPA","company":"Times Group","location":"Kolkata","applicants":25},
    {"type":"अनुबंध","title":"सिविल सेवा सलाहकार","salary":"₹6-10 LPA","company":"Government","location":"Delhi","applicants":18},
    {"type":"फ्रीलांस","title":"सामग्री लेखक","salary":"₹4-8 LPA","company":"Various","location":"Remote","applicants":32}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":15,"expertise":"सिविल सेवा तैयारी","mentee_name":"प्रिया सिंह","mentor_name":"राहुल सक्सेना"},
    {"sessions":6,"expertise":"अंतर्राष्ट्रीय करियर","mentee_name":"अर्जुन मेहता","mentor_name":"इशिता कपूर"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"पूर्व छात्र लेखक को साहित्य अकादमी पुरस्कार","content":"अनन्या बनर्जी को उनके पहले उपन्यास के लिए साहित्य अकादमी पुरस्कार मिला।"},
    {"date":"2026-07-15","title":"साहित्यिक महोत्सव की घोषणा","content":"5वें वार्षिक साहित्यिक महोत्सव में 30 पूर्व छात्र लेखक शामिल होंगे।"}
  ]'::jsonb
WHERE discipline = 'arts' AND locale = 'hi';

-- ─── Law (hi) ────────────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Delhi","name":"अडव. हरीश सल्वे","email":"harish.s@salvechambers.com","degree":"एलएलबी, एलएलएम संविधान कानून","company":"Salve Chambers","country":"India","position":"वरिष्ठ साझेदार","graduation_year":2010},
    {"city":"Mumbai","name":"अडव. पिंकी आनंद","email":"pinky.a@anandlaw.com","degree":"एलएलबी, एलएलएम कॉर्पोरेट कानून","company":"Anand Law Associates","country":"India","position":"प्रबंध साझेदार","graduation_year":2012},
    {"city":"Bangalore","name":"अडव. राजेश अय्यर","email":"rajesh.i@cyberlaw.in","degree":"एलएलबी, पीजी डिप्लोमा साइबर कानून","company":"Cyber Law Associates","country":"India","position":"साझेदार","graduation_year":2016},
    {"city":"London","name":"अडव. सारा थॉमस","email":"sarah.t@linklaters.com","degree":"एलएलबी, एलएलएम अंतर्राष्ट्रीय कानून","company":"Linklaters LLP","country":"UK","position":"सहयोगी","graduation_year":2014},
    {"city":"Chandigarh","name":"अडव. मोहित अग्रवाल","email":"mohit.a@legalaid.org","degree":"एलएलबी","company":"Legal Aid Society","country":"India","position":"सार्वजनिक बचावकर्ता","graduation_year":2018}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-11-20","name":"वार्षिक विधि पूर्व छात्र भोज","type":"भोज","location":"Oberoi Hotel","attendees":150},
    {"date":"2026-09-30","name":"सेमिनार: विधिक अभ्यास में एआई","type":"सेमिनार","location":"Moot Court","attendees":100},
    {"date":"2026-08-25","name":"मूट कोर्ट: पूर्व छात्र बनाम छात्र","type":"प्रतियोगिता","location":"Moot Court Hall","attendees":80}
  ]'::jsonb,
  jobs_data = '[
    {"type":"पूर्णकालिक","title":"सहयोगी वकील","salary":"₹15-25 LPA","company":"Linklaters LLP","location":"Mumbai","applicants":28},
    {"type":"पूर्णकालिक","title":"कॉर्पोरेट परामर्शदाता","salary":"₹20-35 LPA","company":"Tata Group","location":"Mumbai","applicants":22},
    {"type":"पूर्णकालिक","title":"विधिक सलाहकार","salary":"₹12-20 LPA","company":"Cyber Law Associates","location":"Bangalore","applicants":18}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":11,"expertise":"संविधान संबंधी मुकदमा","mentee_name":"अडव. स्नेहा आर","mentor_name":"अडव. हरीश सल्वे"},
    {"sessions":8,"expertise":"अंतर्राष्ट्रीय कानून करियर","mentee_name":"अडव. करण एस","mentor_name":"अडव. सारा थॉमस"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"पूर्व छात्र ने ऐतिहासिक सुप्रीम कोर्ट केस जीता","content":"अडव. हरीश सल्वे ने एक ऐतिहासिक डेटा गोपनीयता केस में याचिकाकर्ताओं का प्रतिनिधित्व किया।"},
    {"date":"2026-07-10","title":"बार काउंसिल की मान्यता","content":"हमारे विधि कार्यक्रम को बार काउंसिल ऑफ इंडिया से ए+ रेटिंग मिली।"}
  ]'::jsonb
WHERE discipline = 'law' AND locale = 'hi';

COMMIT;
