-- Migration: sandbox_seed_translations_ml
-- Date: 2026-08-05
-- Purpose: Insert Malayalam (ml) locale rows with actual Malayalam translations.
--          Currently no 'ml' rows exist in sandbox_seed_data — this migration INSERTs them.
--          Translatable fields: title, position, degree, type, expertise, name, content, news title
--          Non-translated (proper nouns): company, email, city, country, salary, dates, numbers
-- Rollback: DELETE FROM sandbox_seed_data WHERE locale = 'ml';

BEGIN;

-- ─── Engineering (ml) ────────────────────────────────────────────────────────
INSERT INTO sandbox_seed_data (discipline, locale, alumni_data, events_data, jobs_data, mentorship_data, news_data)
VALUES ('engineering', 'ml',
  '[
    {"city":"Bangalore","name":"അർജുൻ ശർമ","email":"arjun.sharma@techcorp.com","degree":"ബി.ടെക് കമ്പ്യൂട്ടർ സയൻസ്","company":"Google","country":"India","position":"സീനിയർ സോഫ്റ്റ്വെയർ എഞ്ചിനീയർ","graduation_year":2018},
    {"city":"Mumbai","name":"പ്രിയ പട്ടേൽ","email":"priya.patel@deloitte.com","degree":"ബി.ടെക് ഇലക്ട്രോണിക്സ്","company":"Deloitte","country":"India","position":"ഉപദേശകൻ","graduation_year":2016},
    {"city":"Hyderabad","name":"രാജേഷ് കുമാർ","email":"rajesh.kumar@startup.io","degree":"എം.ടെക് എഐ","company":"AI Startup","country":"India","position":"എംഎൽ എഞ്ചിനീയർ","graduation_year":2020},
    {"city":"Seattle","name":"സ്നേഹ റെഡ്ഡി","email":"sneha.reddy@amazon.com","degree":"ബി.ടെക് മെക്കാനിക്കൽ","company":"Amazon","country":"USA","position":"ഓപ്പറേഷൻസ് മാനേജർ","graduation_year":2015},
    {"city":"Hyderabad","name":"വിക്രം സിംഗ്","email":"vikram.singh@microsoft.com","degree":"ബി.ടെക് ഇൻഫർമേഷൻ ടെക്നോളജി","company":"Microsoft","country":"India","position":"പ്രോഡക്റ്റ് മാനേജർ","graduation_year":2019}
  ]'::jsonb,
  '[
    {"date":"2026-12-15","name":"വാർഷിക പൂർവ്വ വിദ്യാർത്ഥി സംഗമം 2026","type":"സംഗമം","location":"പ്രധാന കാമ്പസ്","attendees":250},
    {"date":"2026-09-20","name":"ടെക് ടാക്ക്: വിദ്യാഭ്യാസത്തിൽ എഐ","type":"വെബിനാർ","location":"വിർച്വൽ","attendees":180},
    {"date":"2026-08-10","name":"പ്ലേസ്മെന്റ് ഡ്രൈവ് നെറ്റ്വർക്കിംഗ്","type":"നെറ്റ്വർക്കിംഗ്","location":"ഓഡിറ്റോറിയം","attendees":120}
  ]'::jsonb,
  '[
    {"type":"മുഴുവൻ സമയം","title":"സീനിയർ സോഫ്റ്റ്വെയർ എഞ്ചിനീയർ","salary":"₹25-40 LPA","company":"Google","location":"Bangalore","applicants":45},
    {"type":"മുഴുവൻ സമയം","title":"എംഎൽ എഞ്ചിനീയർ","salary":"₹15-25 LPA","company":"AI Startup","location":"Hyderabad","applicants":32},
    {"type":"മുഴുവൻ സമയം","title":"പ്രോഡക്റ്റ് മാനേജർ","salary":"₹30-50 LPA","company":"Microsoft","location":"Hyderabad","applicants":28}
  ]'::jsonb,
  '[
    {"sessions":8,"expertise":"സോഫ്റ്റ്വെയർ എഞ്ചിനീയറിംഗ്","mentee_name":"രവി കുമാർ","mentor_name":"അർജുൻ ശർമ"},
    {"sessions":5,"expertise":"ഓപ്പറേഷൻസ് മാനേജ്മെന്റ്","mentee_name":"അനിത സിംഗ്","mentor_name":"സ്നേഹ റെഡ്ഡി"}
  ]'::jsonb,
  '[
    {"date":"2026-08-01","title":"പുതിയ എഐ ലാബ് ഉദ്ഘാടനം ചെയ്തു","content":"പൂർവ്വ വിദ്യാർത്ഥികളുടെ സംഭാവനകൾ കൊണ്ട് ധനസഹായം നൽകി സ്ഥാപനം ഒരു അത്യാധുനിക എഐ ഗവേഷണ ലാബ് ഉദ്ഘാടനം ചെയ്തു."},
    {"date":"2026-07-15","title":"പ്ലേസ്മെന്റ് സീസൺ 2026 ആരംഭിക്കുന്നു","content":"ഈ വർഷം കാമ്പസ് പ്ലേസ്മെന്റിനായി 200ലധികം കമ്പനികൾ രജിസ്റ്റർ ചെയ്തിട്ടുണ്ട്."}
  ]'::jsonb
);

-- ─── Management (ml) ─────────────────────────────────────────────────────────
INSERT INTO sandbox_seed_data (discipline, locale, alumni_data, events_data, jobs_data, mentorship_data, news_data)
VALUES ('management', 'ml',
  '[
    {"city":"Mumbai","name":"ആദിത്യ വർമ","email":"aditya.verma@mckinsey.com","degree":"എംബിഎ ഫിനാൻസ്","company":"McKinsey & Company","country":"India","position":"സീനിയർ അസോസിയേറ്റ്","graduation_year":2017},
    {"city":"Bangalore","name":"കാവ്യ നായർ","email":"kavya.nair@bain.com","degree":"എംബിഎ മാർക്കറ്റിംഗ്","company":"Bain & Company","country":"India","position":"ഉപദേശകൻ","graduation_year":2018},
    {"city":"Mumbai","name":"രോഹൻ മേത്താ","email":"rohan.mehta@unilever.com","degree":"പിജിഡിഎം","company":"Unilever","country":"India","position":"ബ്രാൻഡ് മാനേജർ","graduation_year":2015},
    {"city":"New York","name":"ദിവ്യ ജോഷി","email":"divya.joshi@goldman.com","degree":"എംബിഎ സ്ട്രാറ്റജി","company":"Goldman Sachs","country":"USA","position":"നിക്ഷേപ വിശകലന വിദഗ്ദ്ധൻ","graduation_year":2019},
    {"city":"Delhi","name":"കരൺ മൽഹോത്ര","email":"karan.m@startups.com","degree":"എംബിഎ സംരംഭകത്വം","company":"Self-Employed","country":"India","position":"സ്ഥാപകനും സിഇഒയും","graduation_year":2020}
  ]'::jsonb,
  '[
    {"date":"2026-10-20","name":"എംബിഎ പൂർവ്വ വിദ്യാർത്ഥി നെറ്റ്വർക്കിംഗ് രാത്രി","type":"നെറ്റ്വർക്കിംഗ്","location":"Taj Hotel Mumbai","attendees":180},
    {"date":"2026-11-05","name":"നേതൃത്വ ഉച്ചകോടി 2026","type":"സമ്മേളനം","location":"Convention Center","attendees":300},
    {"date":"2026-09-15","name":"കേസ് മത്സരം ഫൈനൽ","type":"മത്സരം","location":"Campus Auditorium","attendees":150}
  ]'::jsonb,
  '[
    {"type":"മുഴുവൻ സമയം","title":"മാനേജ്മെന്റ് ഉപദേശകൻ","salary":"₹20-35 LPA","company":"McKinsey & Company","location":"Mumbai","applicants":52},
    {"type":"മുഴുവൻ സമയം","title":"ബ്രാൻഡ് മാനേജർ","salary":"₹18-28 LPA","company":"Unilever","location":"Mumbai","applicants":38},
    {"type":"മുഴുവൻ സമയം","title":"നിക്ഷേപ വിശകലന വിദഗ്ദ്ധൻ","salary":"₹25-40 LPA","company":"Goldman Sachs","location":"Mumbai","applicants":41}
  ]'::jsonb,
  '[
    {"sessions":10,"expertise":"ഉപദേശന കരിയർ","mentee_name":"സ്നേഹ ഗുപ്ത","mentor_name":"ആദിത്യ വർമ"},
    {"sessions":7,"expertise":"നിക്ഷേപ ബാങ്കിംഗ്","mentee_name":"അർജുൻ റെഡ്ഡി","mentor_name":"ദിവ്യ ജോഷി"}
  ]'::jsonb,
  '[
    {"date":"2026-08-01","title":"ബി-സ്കൂൾ റാങ്കിംഗ്: ഇന്ത്യയിൽ മികച്ച 10","content":"ഞങ്ങളുടെ എംബിഎ പ്രോഗ്രാം NIRF 2026 റാങ്കിംഗിൽ 7-ാം സ്ഥാനത്തെത്തി."},
    {"date":"2026-07-20","title":"പൂർവ്വ വിദ്യാർത്ഥിയുടെ സ്റ്റാർട്ടപ്പ് 10 ദശലക്ഷം ഡോളർ സീരീസ് എ സമാഹരിക്കുന്നു","content":"കരൺ മൽഹോത്രയും അദ്ദേഹത്തിന്റെ എഡ്ടെക് സ്റ്റാർട്ടപ്പും സീക്വോയ നേതൃത്വത്തിൽ സീരീസ് എ ഫണ്ടിംഗ് നേടി."}
  ]'::jsonb
);

-- ─── Medical (ml) ────────────────────────────────────────────────────────────
INSERT INTO sandbox_seed_data (discipline, locale, alumni_data, events_data, jobs_data, mentorship_data, news_data)
VALUES ('medical', 'ml',
  '[
    {"city":"Delhi","name":"ഡോ. അനന്യ അയ്യർ","email":"ananya.iyer@aiims.edu","degree":"എംബിബിഎസ്, എംഡി ഹൃദ്രോഗം","company":"AIIMS Delhi","country":"India","position":"ഹൃദ്രോഗ വിദഗ്ദ്ധൻ","graduation_year":2014},
    {"city":"Chennai","name":"ഡോ. സഞ്ജയ് ഗുപ്ത","email":"sanjay.gupta@apollo.com","degree":"എംബിബിഎസ്, എംഎസ് ശസ്ത്രക്രിയ","company":"Apollo Hospitals","country":"India","position":"മുതിർന്ന ശസ്ത്രക്രിയ വിദഗ്ദ്ധൻ","graduation_year":2012},
    {"city":"Bangalore","name":"ഡോ. മീര കൃഷ്ണൻ","email":"meera.k@fortis.com","degree":"എംബിബിഎസ്, എംഡി ശിശുരോഗം","company":"Fortis Healthcare","country":"India","position":"ശിശുരോഗ വിദഗ്ദ്ധൻ","graduation_year":2016},
    {"city":"London","name":"ഡോ. അർജുൻ നായർ","email":"arjun.nair@nhs.uk","degree":"എംബിബിഎസ്, എംആർസിപി","company":"NHS UK","country":"UK","position":"രജിസ്ട്രാർ","graduation_year":2015},
    {"city":"Pune","name":"ഡോ. പൂജ ദേശായ്","email":"pooja.desai@clinic.com","degree":"ബിഡിഎസ്, എംഡിഎസ്","company":"Private Practice","country":"India","position":"ദന്ത ശസ്ത്രക്രിയ വിദഗ്ദ്ധൻ","graduation_year":2018}
  ]'::jsonb,
  '[
    {"date":"2026-11-10","name":"മെഡിക്കൽ പൂർവ്വ വിദ്യാർത്ഥി സമ്മേളനം 2026","type":"സമ്മേളനം","location":"AIIMS Auditorium","attendees":200},
    {"date":"2026-09-25","name":"സിഎംഇ: ഹൃദ്രോഗത്തിൽ പുരോഗതി","type":"പണിശാല","location":"വിർച്വൽ","attendees":150},
    {"date":"2026-08-15","name":"സൗജന്യ ആരോഗ്യ പരിശോധന ക്യാമ്പ്","type":"സമൂഹം","location":"Community Center","attendees":300}
  ]'::jsonb,
  '[
    {"type":"മുഴുവൻ സമയം","title":"ഹൃദ്രോഗ വിദഗ്ദ്ധൻ","salary":"₹15-25 LPA","company":"Apollo Hospitals","location":"Chennai","applicants":18},
    {"type":"മുഴുവൻ സമയം","title":"ശിശുരോഗ വിദഗ്ദ്ധൻ","salary":"₹12-20 LPA","company":"Fortis Healthcare","location":"Bangalore","applicants":22},
    {"type":"മുഴുവൻ സമയം","title":"റസിഡന്റ് ഡോക്ടർ","salary":"₹8-12 LPA","company":"AIIMS","location":"Delhi","applicants":35}
  ]'::jsonb,
  '[
    {"sessions":12,"expertise":"ഹൃദ്രോഗ വിദഗ്ദ്ധത","mentee_name":"ഡോ. രിയ ശർമ","mentor_name":"ഡോ. അനന്യ അയ്യർ"},
    {"sessions":9,"expertise":"ശസ്ത്രക്രിയ സാങ്കേതികതകൾ","mentee_name":"ഡോ. വിക്രം റാവു","mentor_name":"ഡോ. സഞ്ജയ് ഗുപ്ത"}
  ]'::jsonb,
  '[
    {"date":"2026-08-01","title":"പുതിയ ഗവേഷണ വിഭാഗം തുറന്നു","content":"മെഡിക്കൽ കോളേജ് ജനിറ്റിക്സും വ്യക്തിഗത വൈദ്യചികിത്സയും കേന്ദ്രീകരിച്ച് പുതിയ ഗവേഷണ വിഭാഗം തുറന്നു."},
    {"date":"2026-07-10","title":"പൂർവ്വ വിദ്യാർത്ഥിയുടെ ലാൻസെറ്റിൽ പ്രസിദ്ധീകരണം","content":"ഡോ. അനന്യ അയ്യർ ദ ലാൻസെറ്റിൽ ഒരു ചരിത്രപരമായ ഹൃദ്രോഗ പഠനം സഹ-രചയിതാവായി."}
  ]'::jsonb
);

-- ─── Arts (ml) ───────────────────────────────────────────────────────────────
INSERT INTO sandbox_seed_data (discipline, locale, alumni_data, events_data, jobs_data, mentorship_data, news_data)
VALUES ('arts', 'ml',
  '[
    {"city":"Kolkata","name":"അനന്യ ബാനർജി","email":"ananya.b@timesgroup.com","degree":"എംഎ ഇംഗ്ലീഷ് സാഹിത്യം","company":"Times Group","country":"India","position":"സീനിയർ എഡിറ്റർ","graduation_year":2016},
    {"city":"Delhi","name":"വിക്രം റാവു","email":"vikram.rao@ndtv.com","degree":"ബിഎ പൊളിറ്റിക്കൽ സയൻസ്","company":"NDTV","country":"India","position":"പത്രപ്രവർത്തകൻ","graduation_year":2014},
    {"city":"New York","name":"ഇഷിത കപൂർ","email":"ishita.k@un.org","degree":"എംഎ അന്താരാഷ്ട്ര ബന്ധങ്ങൾ","company":"United Nations","country":"USA","position":"പ്രോഗ്രാം ഓഫീസർ","graduation_year":2018},
    {"city":"Bhopal","name":"രാഹുൽ സക്സേന","email":"rahul.s@civils.gov.in","degree":"ബിഎ ചരിത്രം","company":"Government of India","country":"India","position":"ഐഎഎസ് ഉദ്യോഗസ്ഥൻ","graduation_year":2015},
    {"city":"Chennai","name":"മീര ലക്ഷ്മി","email":"meera.l@artscollege.edu","degree":"എംഎഫ്എ ഫൈൻ ആർട്സ്","company":"Freelance","country":"India","position":"കലാകാരനും ക്യൂറേറ്ററും","graduation_year":2020}
  ]'::jsonb,
  '[
    {"date":"2026-10-05","name":"സാഹിത്യോത്സവം 2026","type":"ഉത്സവം","location":"Campus Quadrangle","attendees":400},
    {"date":"2026-09-12","name":"പൂർവ്വ വിദ്യാർത്ഥി എഴുത്തുകാരൻ സംഗമം","type":"നെറ്റ്വർക്കിംഗ്","location":"Library Hall","attendees":80},
    {"date":"2026-08-20","name":"കലാ പ്രദർശനം: പൂർവ്വ വിദ്യാർത്ഥി കലാസൃഷ്ടികൾ","type":"പ്രദർശനം","location":"Gallery","attendees":120}
  ]'::jsonb,
  '[
    {"type":"മുഴുവൻ സമയം","title":"എഡിറ്റർ","salary":"₹8-15 LPA","company":"Times Group","location":"Kolkata","applicants":25},
    {"type":"കരാർ","title":"സിവിൽ സർവീസ് ഉപദേശകൻ","salary":"₹6-10 LPA","company":"Government","location":"Delhi","applicants":18},
    {"type":"ഫ്രീലാൻസ്","title":"ഉള്ളടക്ക എഴുത്തുകാരൻ","salary":"₹4-8 LPA","company":"Various","location":"Remote","applicants":32}
  ]'::jsonb,
  '[
    {"sessions":15,"expertise":"സിവിൽ സർവീസ് തയ്യാറെടുപ്പ്","mentee_name":"പ്രിയ സിംഗ്","mentor_name":"രാഹുൽ സക്സേന"},
    {"sessions":6,"expertise":"അന്താരാഷ്ട്ര കരിയർ","mentee_name":"അർജുൻ മേത്താ","mentor_name":"ഇഷിത കപൂർ"}
  ]'::jsonb,
  '[
    {"date":"2026-08-01","title":"പൂർവ്വ വിദ്യാർത്ഥി എഴുത്തുകാരന് സാഹിത്യ അക്കാദമി പുരസ്കാരം","content":"അനന്യ ബാനർജിക്ക് അവരുടെ ആദ്യ നോവലിന് സാഹിത്യ അക്കാദമി പുരസ്കാരം ലഭിച്ചു."},
    {"date":"2026-07-15","title":"സാഹിത്യോത്സവം പ്രഖ്യാപനം","content":"5-ാമത് വാർഷിക സാഹിത്യോത്സവത്തിൽ 30 പൂർവ്വ വിദ്യാർത്ഥി എഴുത്തുകാരൻ പങ്കെടുക്കും."}
  ]'::jsonb
);

-- ─── Law (ml) ────────────────────────────────────────────────────────────────
INSERT INTO sandbox_seed_data (discipline, locale, alumni_data, events_data, jobs_data, mentorship_data, news_data)
VALUES ('law', 'ml',
  '[
    {"city":"Delhi","name":"അഡ്വ. ഹരിഷ് സൽവെ","email":"harish.s@salvechambers.com","degree":"എൽഎൽബി, എൽഎൽഎം ഭരണഘടനാ നിയമം","company":"Salve Chambers","country":"India","position":"മുതിർന്ന പങ്കാളി","graduation_year":2010},
    {"city":"Mumbai","name":"അഡ്വ. പിങ്കി ആനന്ദ്","email":"pinky.a@anandlaw.com","degree":"എൽഎൽബി, എൽഎൽഎം കോർപ്പറേറ്റ് നിയമം","company":"Anand Law Associates","country":"India","position":"മാനേജിങ് പങ്കാളി","graduation_year":2012},
    {"city":"Bangalore","name":"അഡ്വ. രാജേഷ് അയ്യർ","email":"rajesh.i@cyberlaw.in","degree":"എൽഎൽബി, പിജി ഡിപ്ലോമ സൈബർ നിയമം","company":"Cyber Law Associates","country":"India","position":"പങ്കാളി","graduation_year":2016},
    {"city":"London","name":"അഡ്വ. സാറ തോമസ്","email":"sarah.t@linklaters.com","degree":"എൽഎൽബി, എൽഎൽഎം അന്താരാഷ്ട്ര നിയമം","company":"Linklaters LLP","country":"UK","position":"അസോസിയേറ്റ്","graduation_year":2014},
    {"city":"Chandigarh","name":"അഡ്വ. മോഹിത് അഗർവാൾ","email":"mohit.a@legalaid.org","degree":"എൽഎൽബി","company":"Legal Aid Society","country":"India","position":"പൊതു പ്രതിരോധ വക്കീൽ","graduation_year":2018}
  ]'::jsonb,
  '[
    {"date":"2026-11-20","name":"വാർഷിക നിയമ പൂർവ്വ വിദ്യാർത്ഥി അത്താഴം","type":"അത്താഴം","location":"Oberoi Hotel","attendees":150},
    {"date":"2026-09-30","name":"സെമിനാർ: നിയമ പ്രാക്ടീസിൽ എഐ","type":"സെമിനാർ","location":"Moot Court","attendees":100},
    {"date":"2026-08-25","name":"മൂട് കോർട്ട്: പൂർവ്വ വിദ്യാർത്ഥി vs വിദ്യാർത്ഥികൾ","type":"മത്സരം","location":"Moot Court Hall","attendees":80}
  ]'::jsonb,
  '[
    {"type":"മുഴുവൻ സമയം","title":"അസോസിയേറ്റ് വക്കീൽ","salary":"₹15-25 LPA","company":"Linklaters LLP","location":"Mumbai","applicants":28},
    {"type":"മുഴുവൻ സമയം","title":"കോർപ്പറേറ്റ് ഉപദേശകൻ","salary":"₹20-35 LPA","company":"Tata Group","location":"Mumbai","applicants":22},
    {"type":"മുഴുവൻ സമയം","title":"നിയമ ഉപദേശകൻ","salary":"₹12-20 LPA","company":"Cyber Law Associates","location":"Bangalore","applicants":18}
  ]'::jsonb,
  '[
    {"sessions":11,"expertise":"ഭരണഘടനാ വാദം","mentee_name":"അഡ്വ. സ്നേഹ ആർ","mentor_name":"അഡ്വ. ഹരിഷ് സൽവെ"},
    {"sessions":8,"expertise":"അന്താരാഷ്ട്ര നിയമ കരിയർ","mentee_name":"അഡ്വ. കരൺ എസ്","mentor_name":"അഡ്വ. സാറ തോമസ്"}
  ]'::jsonb,
  '[
    {"date":"2026-08-01","title":"പൂർവ്വ വിദ്യാർത്ഥി ചരിത്രപരമായ സുപ്രീം കോടതി കേസ് നേടി","content":"അഡ്വ. ഹരിഷ് സൽവെ ഒരു ചരിത്രപരമായ ഡാറ്റ സ്വകാര്യത കേസിൽ ഹാജരാളുകളെ പ്രതിനിധീകരിച്ചു."},
    {"date":"2026-07-10","title":"ബാർ കൗൺസിൽ അംഗീകാരം","content":"ഞങ്ങളുടെ നിയമ പ്രോഗ്രാം ഇന്ത്യൻ ബാർ കൗൺസിലിൽ നിന്ന് എ+ റേറ്റിംഗ് നേടി."}
  ]'::jsonb
);

COMMIT;
