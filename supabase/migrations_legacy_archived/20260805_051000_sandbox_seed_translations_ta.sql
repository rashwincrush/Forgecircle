-- Migration: sandbox_seed_translations_ta
-- Date: 2026-08-05
-- Purpose: Replace English-content Tamil locale rows with actual Tamil translations.
--          Translatable fields: title, position, degree, type, expertise, name, content, news title
--          Non-translated (proper nouns): company, email, city, country, salary, dates, numbers
-- Rollback: UPDATE sandbox_seed_data SET alumni_data = (SELECT alumni_data FROM sandbox_seed_data WHERE discipline = X AND locale = 'en') WHERE discipline = X AND locale = 'ta';

BEGIN;

-- ─── Engineering (ta) ───────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Bangalore","name":"அர்ஜுன் ஷர்மா","email":"arjun.sharma@techcorp.com","degree":"பி.டெக் கணினி அறிவியல்","company":"Google","country":"India","position":"மூத்த மென்பொருள் பொறியாளர்","graduation_year":2018},
    {"city":"Mumbai","name":"ப்ரியா படேல்","email":"priya.patel@deloitte.com","degree":"பி.டெக் மின்னணுவியல்","company":"Deloitte","country":"India","position":"ஆலோசகர்","graduation_year":2016},
    {"city":"Hyderabad","name":"ராஜேஷ் குமார்","email":"rajesh.kumar@startup.io","degree":"எம்.டெக் ஏஐ","company":"AI Startup","country":"India","position":"எம்எல் பொறியாளர்","graduation_year":2020},
    {"city":"Seattle","name":"ஸ்னேஹா ரெட்டி","email":"sneha.reddy@amazon.com","degree":"பி.டெக் இயந்திரவியல்","company":"Amazon","country":"USA","position":"செயல்பாட்டு மேலாளர்","graduation_year":2015},
    {"city":"Hyderabad","name":"விக்ரம் சிங்","email":"vikram.singh@microsoft.com","degree":"பி.டெக் தகவல் தொழில்நுட்பம்","company":"Microsoft","country":"India","position":"தயாரிப்பு மேலாளர்","graduation_year":2019}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-12-15","name":"வருடாந்திர பழைய மாணவர்கள் சந்திப்பு 2026","type":"மறுசந்திப்பு","location":"முதன்மை வளாகம்","attendees":250},
    {"date":"2026-09-20","name":"தொழில்நுட்ப பேச்சு: கல்வியில் ஏஐ","type":"வலையறை","location":"மெய்நிகர்","attendees":180},
    {"date":"2026-08-10","name":"இடம்பெறுதல் இணைப்பு நெட்வொர்க்கிங்","type":"நெட்வொர்க்கிங்","location":"அரங்கம்","attendees":120}
  ]'::jsonb,
  jobs_data = '[
    {"type":"முழுநேரம்","title":"மூத்த மென்பொருள் பொறியாளர்","salary":"₹25-40 LPA","company":"Google","location":"Bangalore","applicants":45},
    {"type":"முழுநேரம்","title":"எம்எல் பொறியாளர்","salary":"₹15-25 LPA","company":"AI Startup","location":"Hyderabad","applicants":32},
    {"type":"முழுநேரம்","title":"தயாரிப்பு மேலாளர்","salary":"₹30-50 LPA","company":"Microsoft","location":"Hyderabad","applicants":28}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":8,"expertise":"மென்பொருள் பொறியியல்","mentee_name":"ரவி குமார்","mentor_name":"அர்ஜுன் ஷர்மா"},
    {"sessions":5,"expertise":"செயல்பாட்டு மேலாண்மை","mentee_name":"அனிதா சிங்","mentor_name":"ஸ்னேஹா ரெட்டி"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"புதிய ஏஐ ஆய்வகம் திறக்கப்பட்டது","content":"நிறுவனம் பழைய மாணவர்களின் பங்களிப்பால் நிதியளிக்கப்பட்ட அத்தியாதுந தொழில்நுட்ப ஏஐ ஆராய்ச்சி ஆய்வகத்தை திறந்தது."},
    {"date":"2026-07-15","title":"இடம்பெறுதல் பருவம் 2026 தொடங்குகிறது","content":"இந்த ஆண்டு வளாக இடம்பெறுதலுக்கு 200க்கும் மேற்பட்ட நிறுவனங்கள் பதிவு செய்துள்ளன."}
  ]'::jsonb
WHERE discipline = 'engineering' AND locale = 'ta';

-- ─── Management (ta) ─────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Mumbai","name":"ஆதித்யா வர்மா","email":"aditya.verma@mckinsey.com","degree":"எம்பிஏ நிதி","company":"McKinsey & Company","country":"India","position":"மூத்த இணைப்பாளர்","graduation_year":2017},
    {"city":"Bangalore","name":"காவ்யா நாயர்","email":"kavya.nair@bain.com","degree":"எம்பிஏ சந்தைப்படுத்தல்","company":"Bain & Company","country":"India","position":"ஆலோசகர்","graduation_year":2018},
    {"city":"Mumbai","name":"ரோஹன் மேத்தா","email":"rohan.mehta@unilever.com","degree":"பிஜிடிஎம்","company":"Unilever","country":"India","position":"பிராண்ட் மேலாளர்","graduation_year":2015},
    {"city":"New York","name":"திவ்யா ஜோஷி","email":"divya.joshi@goldman.com","degree":"எம்பிஏ உத்தி","company":"Goldman Sachs","country":"USA","position":"முதலீட்டு ஆய்வாளர்","graduation_year":2019},
    {"city":"Delhi","name":"கரண் மல்ஹோத்ரா","email":"karan.m@startups.com","degree":"எம்பிஏ தொழில்முனைவோர்","company":"Self-Employed","country":"India","position":"நிறுவனர் மற்றும் சிஇஓ","graduation_year":2020}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-10-20","name":"எம்பிஏ பழைய மாணவர்கள் நெட்வொர்க்கிங் இரவு","type":"நெட்வொர்க்கிங்","location":"Taj Hotel Mumbai","attendees":180},
    {"date":"2026-11-05","name":"தலைமைத்துவ உச்சி மாநாடு 2026","type":"மாநாடு","location":"Convention Center","attendees":300},
    {"date":"2026-09-15","name":"வழக்கு போட்டி இறுதிச்சுற்று","type":"போட்டி","location":"Campus Auditorium","attendees":150}
  ]'::jsonb,
  jobs_data = '[
    {"type":"முழுநேரம்","title":"மேலாண்மை ஆலோசகர்","salary":"₹20-35 LPA","company":"McKinsey & Company","location":"Mumbai","applicants":52},
    {"type":"முழுநேரம்","title":"பிராண்ட் மேலாளர்","salary":"₹18-28 LPA","company":"Unilever","location":"Mumbai","applicants":38},
    {"type":"முழுநேரம்","title":"முதலீட்டு ஆய்வாளர்","salary":"₹25-40 LPA","company":"Goldman Sachs","location":"Mumbai","applicants":41}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":10,"expertise":"ஆலோசனை தொழில்","mentee_name":"ஸ்னேஹா குப்தா","mentor_name":"ஆதித்யா வர்மா"},
    {"sessions":7,"expertise":"முதலீட்டு வங்கி","mentee_name":"அர்ஜுன் ரெட்டி","mentor_name":"திவ்யா ஜோஷி"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"பி-ஸ்கூல் தரவரிசை: இந்தியாவில் சிறந்த 10","content":"எங்கள் எம்பிஏ திட்டம் NIRF 2026 தரவரிசையில் 7வது இடத்தைப் பிடித்தது."},
    {"date":"2026-07-20","title":"பழைய மாணவரின் ஸ்டார்ட்அப் 10 மில்லியன் டாலர் சீரிஸ் ஏ திரட்டுகிறது","content":"கரண் மல்ஹோத்ரா மற்றும் அவரது எட்டெக் ஸ்டார்ட்அப் சீக்வோயா தலைமையில் சீரிஸ் ஏ நிதி பெற்றது."}
  ]'::jsonb
WHERE discipline = 'management' AND locale = 'ta';

-- ─── Medical (ta) ────────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Delhi","name":"டாக்டர் அனன்யா ஐயர்","email":"ananya.iyer@aiims.edu","degree":"எம்பிபிஎஸ், எம்டி இதயநோய்","company":"AIIMS Delhi","country":"India","position":"இதயநோய் நிபுணர்","graduation_year":2014},
    {"city":"Chennai","name":"டாக்டர் சஞ்சய் குப்தா","email":"sanjay.gupta@apollo.com","degree":"எம்பிபிஎஸ், எம்எஸ் அறுவை சிகிச்சை","company":"Apollo Hospitals","country":"India","position":"மூத்த அறுவை சிகிச்சை நிபுணர்","graduation_year":2012},
    {"city":"Bangalore","name":"டாக்டர் மீரா கிருஷ்ணன்","email":"meera.k@fortis.com","degree":"எம்பிபிஎஸ், எம்டி குழந்தைகள் நோய்","company":"Fortis Healthcare","country":"India","position":"குழந்தைகள் நோய் நிபுணர்","graduation_year":2016},
    {"city":"London","name":"டாக்டர் அர்ஜுன் நாயர்","email":"arjun.nair@nhs.uk","degree":"எம்பிபிஎஸ், எம்ஆர்சிபி","company":"NHS UK","country":"UK","position":"பதிவாளர்","graduation_year":2015},
    {"city":"Pune","name":"டாக்டர் பூஜா தேசாய்","email":"pooja.desai@clinic.com","degree":"பிடிஎஸ், எம்டிஎஸ்","company":"Private Practice","country":"India","position":"பல் அறுவை சிகிச்சை நிபுணர்","graduation_year":2018}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-11-10","name":"மருத்துவ பழைய மாணவர்கள் மாநாடு 2026","type":"மாநாடு","location":"AIIMS Auditorium","attendees":200},
    {"date":"2026-09-25","name":"சிஎம்இ: இதயநோயில் முன்னேற்றங்கள்","type":"பட்டறை","location":"மெய்நிகர்","attendees":150},
    {"date":"2026-08-15","name":"இலவச சுகாதார பரிசோதனை முகாம்","type":"சமூக","location":"Community Center","attendees":300}
  ]'::jsonb,
  jobs_data = '[
    {"type":"முழுநேரம்","title":"இதயநோய் நிபுணர்","salary":"₹15-25 LPA","company":"Apollo Hospitals","location":"Chennai","applicants":18},
    {"type":"முழுநேரம்","title":"குழந்தைகள் நோய் நிபுணர்","salary":"₹12-20 LPA","company":"Fortis Healthcare","location":"Bangalore","applicants":22},
    {"type":"முழுநேரம்","title":"குடியிருப்பு மருத்துவர்","salary":"₹8-12 LPA","company":"AIIMS","location":"Delhi","applicants":35}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":12,"expertise":"இதயநோய் நிபுணத்துவம்","mentee_name":"டாக்டர் ரியா ஷர்மா","mentor_name":"டாக்டர் அனன்யா ஐயர்"},
    {"sessions":9,"expertise":"அறுவை சிகிச்சை தொழில்நுட்பங்கள்","mentee_name":"டாக்டர் விக்ரம் ராவ்","mentor_name":"டாக்டர் சஞ்சய் குப்தா"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"புதிய ஆராய்ச்சி பிரிவு திறக்கப்பட்டது","content":"மருத்துவக் கல்லூரி மரபணு மற்றும் தனிப்பயன் மருத்துவத்தில் கவனம் செலுத்தும் புதிய ஆராய்ச்சி பிரிவை திறந்தது."},
    {"date":"2026-07-10","title":"பழைய மாணவர் லேன்செட்டில் வெளியீடு","content":"டாக்டர் அனன்யா ஐயர் த லேன்செட்டில் ஒரு வரலாற்று இதயநோய் ஆய்வை இணைந்து எழுதினார்."}
  ]'::jsonb
WHERE discipline = 'medical' AND locale = 'ta';

-- ─── Arts (ta) ───────────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Kolkata","name":"அனன்யா பானர்ஜி","email":"ananya.b@timesgroup.com","degree":"எம்ஏ ஆங்கில இலக்கியம்","company":"Times Group","country":"India","position":"மூத்த ஆசிரியர்","graduation_year":2016},
    {"city":"Delhi","name":"விக்ரம் ராவ்","email":"vikram.rao@ndtv.com","degree":"பிஏ அரசியல் அறிவியல்","company":"NDTV","country":"India","position":"பத்திரிகையாளர்","graduation_year":2014},
    {"city":"New York","name":"இஷிதா கபூர்","email":"ishita.k@un.org","degree":"எம்ஏ சர்வதேச உறவுகள்","company":"United Nations","country":"USA","position":"திட்ட அதிகாரி","graduation_year":2018},
    {"city":"Bhopal","name":"ராகுல் சக்சேனா","email":"rahul.s@civils.gov.in","degree":"பிஏ வரலாறு","company":"Government of India","country":"India","position":"ஐஏஎஸ் அதிகாரி","graduation_year":2015},
    {"city":"Chennai","name":"மீரா லட்சுமி","email":"meera.l@artscollege.edu","degree":"எம்எஃப்ஏ நுண்கலை","company":"Freelance","country":"India","position":"கலைஞர் மற்றும் கண்காட்சி ஏற்பாட்டாளர்","graduation_year":2020}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-10-05","name":"இலக்கிய திருவிழா 2026","type":"திருவிழா","location":"Campus Quadrangle","attendees":400},
    {"date":"2026-09-12","name":"பழைய மாணவர் எழுத்தாளர் சந்திப்பு","type":"நெட்வொர்க்கிங்","location":"Library Hall","attendees":80},
    {"date":"2026-08-20","name":"கலை கண்காட்சி: பழைய மாணவர் படைப்புகள்","type":"கண்காட்சி","location":"Gallery","attendees":120}
  ]'::jsonb,
  jobs_data = '[
    {"type":"முழுநேரம்","title":"ஆசிரியர்","salary":"₹8-15 LPA","company":"Times Group","location":"Kolkata","applicants":25},
    {"type":"ஒப்பந்தம்","title":"சிவில் சேவை வழிகாட்டி","salary":"₹6-10 LPA","company":"Government","location":"Delhi","applicants":18},
    {"type":"பணியமர்த்தல்","title":"உள்ளடக்க எழுத்தாளர்","salary":"₹4-8 LPA","company":"Various","location":"Remote","applicants":32}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":15,"expertise":"சிவில் சேவை தயாரிப்பு","mentee_name":"ப்ரியா சிங்","mentor_name":"ராகுல் சக்சேனா"},
    {"sessions":6,"expertise":"சர்வதேச தொழில்","mentee_name":"அர்ஜுன் மேத்தா","mentor_name":"இஷிதா கபூர்"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"பழைய மாணவர் எழுத்தாளருக்கு சாகித்ய அகாடமி விருது","content":"அனன்யா பானர்ஜிக்கு அவரது முதல் நாவலுக்காக சாகித்ய அகாடமி விருது கிடைத்தது."},
    {"date":"2026-07-15","title":"இலக்கிய திருவிழா அறிவிப்பு","content":"5வது ஆண்டு இலக்கிய திருவிழாவில் 30 பழைய மாணவர் எழுத்தாளர்கள் கலந்துகொள்வார்கள்."}
  ]'::jsonb
WHERE discipline = 'arts' AND locale = 'ta';

-- ─── Law (ta) ────────────────────────────────────────────────────────────────
UPDATE sandbox_seed_data SET
  alumni_data = '[
    {"city":"Delhi","name":"அட்வ. ஹரிஷ் சல்வே","email":"harish.s@salvechambers.com","degree":"எல்எல்பி, எல்எல்எம் அரசியலமைப்பு சட்டம்","company":"Salve Chambers","country":"India","position":"மூத்த பங்குதாரர்","graduation_year":2010},
    {"city":"Mumbai","name":"அட்வ. பிங்கி ஆனந்த்","email":"pinky.a@anandlaw.com","degree":"எல்எல்பி, எல்எல்எம் நிறுவன சட்டம்","company":"Anand Law Associates","country":"India","position":"நிர்வாக பங்குதாரர்","graduation_year":2012},
    {"city":"Bangalore","name":"அட்வ. ராஜேஷ் ஐயர்","email":"rajesh.i@cyberlaw.in","degree":"எல்எல்பி, பிஜி டிப்ளோமா சைபர் சட்டம்","company":"Cyber Law Associates","country":"India","position":"பங்குதாரர்","graduation_year":2016},
    {"city":"London","name":"அட்வ. சாரா தாமஸ்","email":"sarah.t@linklaters.com","degree":"எல்எல்பி, எல்எல்எம் சர்வதேச சட்டம்","company":"Linklaters LLP","country":"UK","position":"இணை வழக்கறிஞர்","graduation_year":2014},
    {"city":"Chandigarh","name":"அட்வ. மோகித் அகர்வால்","email":"mohit.a@legalaid.org","degree":"எல்எல்பி","company":"Legal Aid Society","country":"India","position":"பொது தடுப்பு வழக்கறிஞர்","graduation_year":2018}
  ]'::jsonb,
  events_data = '[
    {"date":"2026-11-20","name":"வருடாந்திர சட்ட பழைய மாணவர்கள் இராத்தல்","type":"இராத்தல்","location":"Oberoi Hotel","attendees":150},
    {"date":"2026-09-30","name":"கருத்தரங்கு: சட்ட பயிற்சியில் ஏஐ","type":"கருத்தரங்கு","location":"Moot Court","attendees":100},
    {"date":"2026-08-25","name":"மூட் கோர்ட்: பழைய மாணவர்கள் vs மாணவர்கள்","type":"போட்டி","location":"Moot Court Hall","attendees":80}
  ]'::jsonb,
  jobs_data = '[
    {"type":"முழுநேரம்","title":"இணை வழக்கறிஞர்","salary":"₹15-25 LPA","company":"Linklaters LLP","location":"Mumbai","applicants":28},
    {"type":"முழுநேரம்","title":"நிறுவன ஆலோசகர்","salary":"₹20-35 LPA","company":"Tata Group","location":"Mumbai","applicants":22},
    {"type":"முழுநேரம்","title":"சட்ட ஆலோசகர்","salary":"₹12-20 LPA","company":"Cyber Law Associates","location":"Bangalore","applicants":18}
  ]'::jsonb,
  mentorship_data = '[
    {"sessions":11,"expertise":"அரசியலமைப்பு வழக்கு","mentee_name":"அட்வ. ஸ்னேஹா ஆர்","mentor_name":"அட்வ. ஹரிஷ் சல்வே"},
    {"sessions":8,"expertise":"சர்வதேச சட்டம் தொழில்","mentee_name":"அட்வ. கரண் எஸ்","mentor_name":"அட்வ. சாரா தாமஸ்"}
  ]'::jsonb,
  news_data = '[
    {"date":"2026-08-01","title":"பழைய மாணவர் வரலாற்று உச்சநீதிமன்ற வழக்கை வென்றார்","content":"அட்வ. ஹரிஷ் சல்வே ஒரு வரலாற்று தரவு தனியுரிமை வழக்கில் மனுதாரர்களை பிரதிநிதித்துவப்படுத்தினார்."},
    {"date":"2026-07-10","title":"பார் கவுன்சில் அங்கீகாரம்","content":"எங்கள் சட்ட திட்டம் இந்திய பார் கவுன்சிலிடம் இருந்து ஏ+ தரமதிப்பீடு பெற்றது."}
  ]'::jsonb
WHERE discipline = 'law' AND locale = 'ta';

COMMIT;
