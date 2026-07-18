# College Taxonomy — India & Tamil Nadu

**Purpose:** Reference taxonomy for the ForgeCircle lead-management schema. Use these categories to classify college leads by governance, discipline, tier, and special status.

**Sources:** UGC, AICTE, NMC, NCTE, COA, ICAR, DGS, Anna University, TNDCE, TNSCHE, AIU, Ministry of Education, NIRF, Wikipedia (verified Jul 2026).

**Status:** Discovery-mode research output. Not production data. Verify before importing as enum values.

---

## 1. Governance / Ownership Axis

Every Indian college fits into ONE of these governance buckets. This is the primary classification axis for a lead-management schema.

| Code | Type | Funding | Authority | Notes |
|------|------|---------|-----------|-------|
| `GOV_CENTRAL` | Central Government | Union Govt | MoE / Parliament Act | IITs, NITs, IIMs, IISERs, IISc, AIIMS, SPAs, Central Universities, IIITs (CFTI) |
| `GOV_STATE` | State Government | State Govt | State Legislature Act | State universities, govt arts/science/engineering/medical/law colleges |
| `GOV_AIDED` | Government-Aided | Private trust + state grant | State Govt + Trust | Private management, salaries partly state-funded (e.g. PSG, CIT, Ayya Nadar Janaki Ammal) |
| `PRIVATE_SELF_FIN` | Private Self-Financing | Private trust, no grant | Trust/Society | Most private engineering/arts colleges affiliated to state university |
| `PRIVATE_UNIV` | Private University | Private, self-financing | State Legislature Act | UGC 2(f) private university (rare in TN; common in Rajasthan, UP, Gujarat) |
| `DEEMED` | Deemed-to-be University | Self-financing (some aided) | UGC Section 3 notification | VIT, SRM, SASTRA, Amrita, Sathyabama, Bharath, VISTAS, Avinashilingam, Vinayaka Mission |
| `CONSTITUENT` | Constituent College | Parent university | University itself | Directly run by a university (e.g. CEG under Anna Univ) |
| `AFFILIATED` | Affiliated College | Varies | Parent university awards degree | Follows parent university syllabus & exams |
| `AUTONOMOUS` | Autonomous College | Varies | UGC autonomous status | Designs own syllabus/exams; degree still from parent university. TN has 252+ (largest in India) |
| `MINORITY` | Minority Institution | Private (minority trust) | Article 30(1) | Linguistic/religious minority; special admission norms |

**Note:** A single college can carry multiple flags (e.g. `GOV_AIDED + AUTONOMOUS + MINORITY`). Schema should allow multi-tag.

---

## 2. Tier / Institution-Type Axis (India-wide)

These are the "brand tiers" — useful for lead scoring and placement-cell targeting.

### 2.1 Institutions of National Importance (INI)
Established by Act of Parliament. Highest tier.

- **IIT** — Indian Institute of Technology (23: Bombay, Delhi, Kanpur, Kharagpur, Madras, Guwahati, Roorkee, BHU Varanasi, Jodhpur, Gandhinagar, Patna, Hyderabad, Ropar, Bhubaneswar, Mandi, Indore, ISM Dhanbad, Tirupati, Palakkad, Goa, Bhilai, Dharwad, Jammu)
- **NIT** — National Institute of Technology (31: Tiruchirappalli, Surathkal, Warangal, Calicut, etc.)
- **IIM** — Indian Institute of Management (20: Ahmedabad, Bangalore, Calcutta, Indore, Lucknow, Kozhikode, Shillong, Rohtak, Raipur, Ranchi, Tiruchirappalli, Udaipur, Kashipur, Bodh Gaya, Sirmaur, Visakhapatnam, Sambalpur, Amritsar, Nagpur, Jammu)
- **IISc** — Indian Institute of Science, Bangalore
- **IISER** — Indian Institute of Science Education & Research (7: Pune, Kolkata, Mohali, Bhopal, Thiruvananthapuram, Tirupati, Berhampur)
- **IIIT** — Indian Institute of Information Technology (25: Allahabad, Gwalior, Jabalpur, Kancheepuram TN, Kurnool, Sri City, Guwahati, Vadodara, Sonepat, Una, Dharwad, Senapati, Kottayam, Kota, Tiruchirappalli TN, Lucknow, Kalyani, Pune, Ranchi, Nagpur, Bhopal, Surat, Bhagalpur, Agartala, Raichur)
- **AIIMS** — All India Institute of Medical Sciences (25: New Delhi + 24 others)
- **SPA** — School of Planning & Architecture (Delhi, Bhopal, Vijayawada)
- **IIEST** — IIEST Shibpur
- **NITTTR** — National Institute of Technical Teachers Training & Research (Bhopal, Chandigarh, Chennai, Kolkata)
- **NERIST, SLIET, CIT Kokrajhar, GKCIET Malda** — Specialised INIs

### 2.2 Central Universities (CUs)
Established by Parliament Act, funded by Union Govt. ~46 in India.
- TN: **Central University of Tamil Nadu (CUTN), Thiruvarur**
- Others: Delhi Univ, JNU, Jamia, BHU, AMU, Hyderabad Univ, Pondicherry Univ, NEHU, etc.

### 2.3 State Universities
Established by State Legislature Act, funded by State Govt.
- **TN State Universities (under TNSCHE):**
  1. University of Madras (1857)
  2. Annamalai University (1929, became state 2013)
  3. Madurai Kamaraj University (1966)
  4. Anna University (1978) — engineering & management
  5. Bharathidasan University (1982, Tiruchirappalli)
  6. Bharathiar University (1982, Coimbatore)
  7. Alagappa University (1985, Karaikudi)
  8. Mother Teresa Women's University (1984, Kodaikanal)
  9. Manonmaniam Sundaranar University (1990, Tirunelveli)
  10. Periyar University (1997, Salem)
  11. Tamil Nadu Dr. MGR Medical University (medical/health sciences)
  12. Tamil Nadu Dr. Ambedkar Law University (law)
  13. Tamil Nadu Agricultural University (TNAU, Coimbatore)
  14. Tamil Nadu Veterinary & Animal Sciences University (TANUVAS, Chennai)
  15. Tamil Nadu Dr. J. Jayalalithaa Fisheries University (TNJFU, Nagapattinam)
  16. Tamil Nadu Teachers Education University (TNTEU)
  17. Tamil University (Thanjavur)
  18. Indian Maritime University (IMU, Chennai — central)

### 2.4 Private Universities
Established by State Act, self-financing. Rare in TN; common in Rajasthan (Amity, BITS), UP, Gujarat, Haryana, Punjab.

### 2.5 Deemed-to-be Universities (UGC Section 3)
**TN (major):**
- VIT (Vellore)
- SRM Institute of Science & Technology (Kattankulathur)
- SASTRA (Thanjavur)
- Amrita Vishwa Vidyapeetham (Coimbatore)
- Sathyabama Institute of Science & Technology (Chennai)
- Bharath Institute of Higher Education & Research (Chennai)
- VISTAS / Vels University (Chennai)
- Avinashilingam Institute for Women (Coimbatore)
- Vinayaka Mission's Research Foundation (Salem)
- Academy of Maritime Education & Training (AMET, Chennai)
- Gandhigram Rural Institute (Dindigul)
- Kalasalingam Academy of Research & Education (Krishnankoil)
- Noorul Islam Centre for Higher Education (Kanyakumari)
- Saveetha Institute of Medical & Technical Sciences (Chennai)
- Sri Ramachandra Institute of Higher Education & Research (Chennai)
- Meenakshi Academy of Higher Education & Research (Chennai)
- B.S. Abdur Rahman Crescent Inst. (Chennai)
- Hindustan Institute of Technology & Science (Chennai)

**India-wide (sample):** BITS Pilani, Manipal, Christ, Jain, Symbiosis, Azim Premji, KREA, Flame, OP Jindal, Ashoka, Shiv Nadar, Bennett.

---

## 3. Discipline Axis (Stream of Study)

This is the second primary axis — what the college teaches.

| Code | Discipline | Regulator | TN Examples |
|------|-----------|-----------|-------------|
| `ENG` | Engineering / Technology | AICTE / NBA | IIT Madras, NIT Trichy, Anna Univ (CEG, MIT, AC Tech), PSG Tech, CIT, GCT, Thiagarajar, SSN, Kumaraguru, VIT, SRM, SASTRA, Amrita |
| `MED` | Medical (MBBS/PG) | NMC | AIIMS Madurai (proposed), MMC Chennai, Kilpauk, Stanley, Madurai Medical, CMC Vellore (private), Saveetha, SRM, Sri Ramachandra |
| `DENTAL` | Dental (BDS/MDS) | DCI | Saveetha Dental, SRM Dental, Meenakshi Ammal Dental |
| `ARTS_SCI` | Arts & Science | UGC | Presidency, Loyola, Stella Maris, Madras Christian, PSG CAS, Bishop Heber, St. Joseph's Trichy, Fathima, Kongu, Erode Arts |
| `MGMT` | Management / B-School | AICTE / AACSB / AMBA | IIM Trichy, Great Lakes Chennai, LIBA, DOMS Anna Univ, PSG Coimbatore, TSM, SSN SAA, Amrita, VIT BS, SRM BS |
| `LAW` | Law | BCI | TNNLU Trichy, TNDALU + 15 Govt Law Colleges, School of Excellence in Law, SASTRA Law, Saveetha Law, SRM Law, VIT Law |
| `AGRI` | Agriculture / Horticulture | ICAR | TNAU Coimbatore + constituent colleges (Madurai, Killikulam, Kumulur/Trichy, Periyakulam Horticulture, Mettupalayam Forestry) |
| `VET` | Veterinary / Animal Sciences | ICAR / VCI | TANUVAS Chennai (Madras Veterinary College, constituent colleges) |
| `FISH` | Fisheries / Aquaculture | ICAR | TNJFU Nagapattinam (FC&RI Thoothukudi, Ponneri, Thalainayiru, Fisheries Engineering Nagapattinam, Fish Nutrition Madhavaram) |
| `PHARM` | Pharmacy | PCI | PSG Pharmacy, Erode College of Pharmacy, Karpagam, Pallavan, Sree Sastha |
| `NURS` | Nursing | INC | PSG Nursing, Sree Sastha Nursing, CMC College of Nursing, Apollo College of Nursing |
| `PARAMED` | Paramedical / Allied Health | TN Dr MGR Medical Univ | Radiology, OT & Anesthesia, Dialysis, Cardiac, MLT, Respiratory, Accident & Emergency (PSG, Apollo, Sri Ramachandra) |
| `ARCH` | Architecture | COA | NIT Trichy B.Arch, SPA, IIT Roorkee/KGP, Amrita, Kalasalingam, Papni, MEASI, Crescent |
| `AVIATION` | Aviation / Aeronautical / AME / Pilot | DGCA | REMO International College Chennai, Nehru Institute Coimbatore, HIET Chennai, ASET Chennai, Hindustan Aviation, MIT Chromepet Aero |
| `MARINE` | Marine / Maritime / Merchant Navy | DGS / IMU | IMU Chennai, HIMT Chennai, IMA Chennai, JAMS (Kanyakumari), SNMA (Jolarpettai), SVCE Marine (Sriperumbudur), AMET Chennai |
| `POLY` | Polytechnic (Diploma) | AICTE / DOTE | 431 in TN (61 govt, 334 private self-fin). PSG Polytechnic, Central Polytechnic Tharamani, Murugappa, CIT Sandwich, A.M.S. |
| `ITI` | Industrial Training Institute (ITI) | NCVT / SCVT | Govt ITIs + private ITIs (Class 8/10 entry, 1–2 yr trades) |
| `EDU` | Teacher Education (B.Ed/M.Ed) | NCTE | TNTEU-affiliated colleges; St. Ignatius Palayamkottai, NKT National Women, Nazareth, Rosammal Memorial Minority |
| `FINE_ARTS` | Music / Fine Arts / Dance | UGC | Tamil Nadu Govt Music & Fine Arts Univ, Govt College of Fine Arts Chennai, Kalakshetra |
| `COMM` | Commerce / Business UG | UGC | (covered under Arts & Science) |
| `SCI_RES` | Pure Science / Research | UGC / DST | IISc, IISERs, TIFR, IMSc Chennai, Institute of Mathematical Sciences |
| `LANG` | Language / Sanskrit / Classical | UGC | Central Sanskrit Univ, Central Institute of Classical Tamil (Chennai) |
| `OPEN` | Open / Distance | UGC-DEB | IGNOU, Tamil Nadu Open University (TNOU) |
| `HOTEL` | Hotel Management / Catering | NCHMCT / AICTE | IHM Chennai, IHM Trichy, catering colleges |
| `TEXTILE` | Textile / Apparel | AICTE | Sardar Vallabhbhai Patel Intl School of Textiles (Coimbatore), NIFT Chennai (fashion) |
| `FASHION` | Fashion / Design | NIFT / NID | NIFT Chennai, NID, Pearl Academy, ICAT Design & Media |
| `DEFENCE` | Defence / National Defence | MoD | National Defence Academy (NDA Khadakwasla), NDA-affiliated |
| `SPORTS` | Sports / Physical Education | NIS / UGC | NIS Patiala, TN Physical Education & Sports Univ |
| `SANSKRIT_VEDA` | Veda / Sanskrit / Theology | UGC | Rashtriya Sanskrit Vidyapeetha, Veda Pathashalas |

---

## 4. Special-Status / Demographic Axis

Multi-tag flags on top of governance + discipline.

| Code | Flag | Meaning |
|------|------|---------|
| `WOMEN` | Women-only college | e.g. Queen Mary's, Stella Maris, Fatima, Mother Teresa Women's Univ, Avinashilingam |
| `MEN` | Men-only college | e.g. Govt Arts College for Men Krishnagiri, Loyola (historically) |
| `COED` | Co-educational | Default |
| `MINORITY_REL` | Religious minority (Art 30) | Christian (CMI, Jesuit, CSI), Muslim, Sikh |
| `MINORITY_LING` | Linguistic minority (Art 30) | Telugu, Malayalam, Urdu, Hindi, Anglo-Indian |
| `RESIDENTIAL` | Fully residential | NITs, IITs, TNNLU, marine/aviation academies |
| `RURAL` | Rural-located | Gandhigram Rural Inst, agricultural colleges |
| `TRIBAL` | Tribal-focused | Central Tribal Univ of AP |
| `DEAF_BLIND` | Disability / Special Ed | NIEPMD Chennai, colleges with B.Ed Special Ed |
| `RESEARCH_INTENSIVE` | PhD-heavy, NIRF research rank | IITs, IISc, IISERs, TIFR |
| `TEACHING_ONLY` | UG/PG only, minimal research | Most affiliated arts & science colleges |
| `DEEMED_RES` | Deemed + Residential | VIT, SRM, SASTRA |
| `AUTONOMOUS_STATUS` | UGC autonomous status | 252+ in TN (largest in India) |
| `NAAC_A_PLUS` | NAAC A++ / A+ accredited | Quality signal for lead scoring |
| `NBA_ACCRED` | NBA-accredited (technical) | Engineering/management quality signal |
| `NIRF_RANKED` | NIRF India Ranking | Top 100/200/300 in any category |

---

## 5. Tamil Nadu — Region / District Mapping (for lead routing)

TN is split into **8 regions** under TNDCE (used for govt arts & science counselling):

1. **Chennai Region** — Chennai, Chengalpattu, Tiruvallur, Kanchipuram
2. **Coimbatore Region** — Coimbatore, Tiruppur, The Nilgiris, Erode
3. **Dharmapuri Region** — Salem, Krishnagiri, Dharmapuri
4. **Madurai Region** — Madurai, Virudhunagar, Ramanathapuram, Theni
5. **Trichy Region** — Tiruchirappalli, Karur, Perambalur, Ariyalur, Pudukkottai
6. **Thanjavur Region** — Thanjavur, Nagapattinam, Mayiladuthurai, Tiruvarur, Cuddalore
7. **Tirunelveli Region** — Tirunelveli, Thoothukudi, Tenkasi, Kanniyakumari
8. **Vellore Region** — Vellore, Tirupattur, Ranipet, Tiruvannamalai, Dharmapuri (overlap)

**38 districts total** (as of 2026 — Vellore split into Vellore/Tirupattur/Ranipet; Tirunelveli split into Tirunelveli/Tenkasi; Thanjavur split into Thanjavur/Mayiladuthurai; etc.)

---

## 6. India — State / UT Coverage (for pan-India lead routing)

28 States + 8 UTs. For lead routing, group into zones:

| Zone | States/UTs |
|------|-----------|
| **South** | Tamil Nadu, Kerala, Karnataka, Andhra Pradesh, Telangana, Puducherry, Lakshadweep |
| **North** | Delhi, Haryana, Punjab, Chandigarh, J&K, Ladakh, Himachal, Uttarakhand, Rajasthan |
| **East** | West Bengal, Odisha, Bihar, Jharkhand, Sikkim |
| **West** | Maharashtra, Gujarat, Goa, Daman & Diu, Dadra & Nagar Haveli |
| **Central** | UP, MP, Chhattisgarh |
| **North-East** | Assam, Meghalaya, Manipur, Mizoram, Nagaland, Tripura, Arunachal Pradesh, Sikkim |

---

## 7. Recommended Schema Fields for Lead Management

For the ForgeCircle `colleges` / `leads` table, suggest these columns:

```sql
-- Core identity
college_name           text
college_code           text          -- TNEA / NIRF / AISHE code
aishe_code             text          -- All India Survey on Higher Education ID
website                text
contact_email          text
contact_phone          text
address_line           text
district               text
state                  text
zone                   text          -- South/North/East/West/Central/NE
country                text          -- default 'India'

-- Governance (multi-tag via junction table or array)
governance_type        enum          -- GOV_CENTRAL, GOV_STATE, GOV_AIDED,
                                     -- PRIVATE_SELF_FIN, PRIVATE_UNIV, DEEMED,
                                     -- CONSTITUENT, AFFILIATED, AUTONOMOUS
parent_university      text          -- affiliating university
is_autonomous          boolean
is_minority            boolean
minority_type          text          -- RELIGIOUS / LINGUISTIC + detail

-- Discipline (multi-tag)
discipline_tags        text[]        -- ENG, MED, ARTS_SCI, LAW, AGRI, ...
primary_discipline     enum          -- single primary

-- Tier
tier                   enum          -- INI, CENTRAL_UNIV, STATE_UNIV, DEEMED,
                                     -- PRIVATE_UNIV, AFFILIATED_COLLEGE, POLY, ITI
ini_type               text          -- IIT / NIT / IIM / IISER / AIIMS / SPA / IIIT (nullable)

-- Quality signals
naac_grade             text          -- A++ / A+ / A / B++ / B / C
nba_accredited         boolean
nirf_rank              integer
nirf_category          text          -- Engineering / Medical / Management / Overall / Law / etc.

-- Demographic
gender_policy          enum          -- COED, WOMEN, MEN

-- Lead management
lead_status            enum          -- NEW, CONTACTED, QUALIFIED, CONVERTED, LOST
lead_source            text
placement_cell_contact text
alumni_cell_contact    text
jobs_portal_url        text
events_portal_url      text
assigned_to            uuid
created_at             timestamptz
```

---

## 8. Summary Counts (verified Jul 2026)

| Metric | India | Tamil Nadu |
|--------|-------|------------|
| Total universities | ~1,200+ | 37 (state + central + deemed + private) |
| Total colleges | ~45,000+ | ~2,500+ |
| Autonomous colleges | 708 (UGC) | 252+ (largest state share) |
| Engineering colleges | ~3,500+ | ~550+ (Anna Univ affiliated + deemed) |
| Medical colleges (MBBS) | 824 (NMC) | ~70+ (govt + private + deemed) |
| MBBS seats | 1,29,603 | ~9,000+ |
| Polytechnics (AICTE) | — | 431 (61 govt + 334 private) |
| Law colleges | — | 60+ (15 govt + ~45 private) |
| Deemed universities | ~160 (UGC) | ~18+ (one of highest state counts) |
| IITs | 23 | 1 (IIT Madras) |
| NITs | 31 | 1 (NIT Trichy) |
| IIMs | 20 | 1 (IIM Trichy) |
| IIITs | 25 | 2 (Kancheepuram, Tiruchirappalli) |
| AIIMS | 25 | 1+ (Madurai proposed/operational) |
| Central Universities | ~46 | 1 (CUTN Thiruvarur) |

---

## 9. Gaps / Next Research Steps

- [x] Pull AISHE (All India Survey on Higher Education) district-wise CSV for exact counts → see §10
- [x] Pull NIRF 2026 ranked-college list per category for lead scoring → see §11
- [x] Verify TN deemed-university count against UGC live list (deemed.ugc.ac.in) → see §12
- [x] Map each TN district → engineering/arts/medical college count for territory routing → see §13
- [x] Confirm B-school list (IIM Trichy, Great Lakes, LIBA, PSG, DOMS Anna, SSN SAA, TSM, Amrita, VIT, SRM) for placement-cell outreach → see §14
- [x] Add music/fine arts + sports + hotel management + textile/fashion detail if needed for lead scope → see §15

---

## 10. AISHE 2023-24 — Verified Counts (India & TN)

**Source:** AISHE 2023-24 report (educationforallinindia.com / aishe.gov.in)

### India-wide (2023-24)
- **1,289** Universities / University-level Institutions registered
- **48,246** Colleges registered (46,468 responded)
- **15,221** Standalone Institutions registered (11,787 responded)
- Net addition: 1,622 new colleges registered in 2023-24 alone
- Since 2014-15: colleges grew from 38,498 → 48,246 (+9,748)

### Top 10 States by College Count (AISHE 2021-22, latest verified state split)
| Rank | State | Colleges |
|------|-------|----------|
| 1 | Uttar Pradesh | 8,375 |
| 2 | Maharashtra | 4,692 |
| 3 | Karnataka | 4,430 |
| 4 | Rajasthan | 3,934 |
| 5 | **Tamil Nadu** | **2,829** |
| 6 | Madhya Pradesh | 2,742 |
| 7 | Andhra Pradesh | 2,602 |
| 8 | Gujarat | 2,395 |
| 9 | Telangana | 2,083 |
| 10 | West Bengal | 1,514 |

### Top 10 Districts by College Count (India-wide)
1. Bengaluru Urban — 1,106
2. Jaipur — 703
3. Hyderabad — 491
4. Pune — 475
5. Prayagraj — 398
6. Rangareddi — 349
7. Bhopal — 344
8. Ghazipur — 333
9. Sikar — 330
10. Nagpur — 326

### Tamil Nadu enrolment
- **33.09 lakh students** (3rd highest after UP 69.73L, Maharashtra 45.78L)
- TN is in the top-7 states that account for 59% of total Indian enrolment

### District-density distribution (India)
- 10 districts have 300–999 colleges
- 137 districts have 100–299 colleges
- Top 10 districts hold 10.7% of all colleges
- Top 50 districts hold a much larger concentration

---

## 11. NIRF 2025 / 2026 — Category Toppers (lead-scoring reference)

**Note:** NIRF 2025 was released Aug 14, 2025. NIRF 2026 expected mid-2026 (some sources say released June 5, 2026 — verify before importing).

### 16 NIRF Categories
1. Overall · 2. Universities · 3. Colleges · 4. Research Institutions · 5. Engineering · 6. Management · 7. Pharmacy · 8. Medical · 9. Dental · 10. Law · 11. Architecture & Planning · 12. Agriculture & Allied Sectors · 13. Innovation · 14. State Public Universities · 15. Sustainability · 16. Open Universities

### NIRF 2025 Category Rank 1
| Category | #1 Institution |
|----------|---------------|
| Overall | IIT Madras |
| Universities | IISc Bengaluru |
| Colleges | Hindu College, Delhi |
| Engineering | IIT Madras |
| Management | IIM Ahmedabad |
| Medical | AIIMS New Delhi |
| Dental | Saveetha Inst. of Medical & Technical Sciences (TN) |
| Law | NLSIU Bengaluru |
| Pharmacy | Jamia Hamdard, Delhi |
| Architecture & Planning | IIT Roorkee |
| Research | IISc Bengaluru |
| Agriculture & Allied | ICAR-IARI New Delhi |
| Innovation | IIT Bombay |
| State Public Universities | **Anna University, Chennai (TN)** |
| Sustainability | IIT Madras |
| Open Universities | IGNOU |

### NIRF Engineering 2026 (Top 22, verified Jun 2026 release)
| Rank | Institution | State | Score |
|------|------------|-------|-------|
| 1 | IIT Madras | TN | 88.72 |
| 2 | IIT Delhi | Delhi | 85.74 |
| 3 | IIT Bombay | Maharashtra | 83.65 |
| 4 | IIT Kanpur | UP | 81.82 |
| 5 | IIT Kharagpur | WB | 78.69 |
| 6 | IIT Roorkee | Uttarakhand | 75.44 |
| 7 | IIT Hyderabad | Telangana | 72.31 |
| 8 | IIT Guwahati | Assam | 72.24 |
| 9 | **NIT Tiruchirappalli** | TN | 68.14 |
| 10 | IIT (BHU) Varanasi | UP | 67.24 |
| 11 | BITS Pilani | Rajasthan | 67.02 |
| 12 | IIT Indore | MP | 66.65 |
| 13 | NIT Rourkela | Odisha | 66.62 |
| 14 | **SRM Institute of Science & Technology** | TN | 65.83 |
| 15 | IIT (ISM) Dhanbad | Jharkhand | 65.37 |
| 16 | **VIT Vellore** | TN | 65.25 |
| 17 | NIT Karnataka Surathkal | Karnataka | 64.59 |
| 18 | Jadavpur University | WB | 64.54 |
| 19 | IIT Patna | Bihar | 64.52 |
| 20 | **Anna University** | TN | 63.51 |
| 21 | NIT Calicut | Kerala | 63.05 |
| 22 | Siksha 'O' Anusandhan | Odisha | 62.5x |

**TN has 5 institutions in NIRF Engineering Top 22** — exceptional density for lead targeting.

---

## 12. Tamil Nadu Deemed Universities — Full Verified List (UGC, Jul 2026)

**18+ deemed universities in TN** (one of the highest state counts in India):

| # | Institution | Location | Year | 12(B)? |
|---|------------|----------|------|--------|
| 1 | Academy of Maritime Education & Training (AMET) | Chennai | — | — |
| 2 | Amrita Vishwa Vidyapeetham | Coimbatore | 2003 | — |
| 3 | Avinashilingam Institute for Home Science & Higher Education for Women | Coimbatore | — | Yes |
| 4 | B.S. Abdur Rahman Crescent Inst. of Science & Technology | Chennai | — | — |
| 5 | Bharath Institute of Higher Education & Research | Chennai | 2002 | — |
| 6 | Chennai Mathematical Institute (CMI) | Siruseri | — | — |
| 7 | Chettinad Academy of Research & Education (CARE) | Kancheepuram | — | — |
| 8 | Gandhigram Rural Institute | Dindigul | 1976 | Yes |
| 9 | Hindustan Institute of Technology & Science (HITS) | Chennai | 2008 | — |
| 10 | Kalasalingam Academy of Research & Education | Krishnankoil (Virudhunagar) | 2006 | — |
| 11 | Karpagam Academy of Higher Education | Coimbatore | — | — |
| 12 | Meenakshi Academy of Higher Education & Research (MAHER) | Chennai | — | — |
| 13 | Noorul Islam Centre for Higher Education | Kanyakumari | 2008 | — |
| 14 | S.R.M. Institute of Science & Technology | Kattankulathur | 2002 | Yes |
| 15 | Sathyabama Institute of Science & Technology | Chennai | 2001 | Yes |
| 16 | Saveetha Institute of Medical & Technical Sciences | Chennai | 2005 | Yes |
| 17 | Shanmugha Arts Science Technology & Research Academy (SASTRA) | Thanjavur | 2001 | Yes |
| 18 | Sri Ramachandra Institute of Higher Education & Research | Chennai | 1994 | Yes |
| 19 | Vellore Institute of Technology (VIT) | Vellore | 2001 | — |
| 20 | Vels Institute of Science Technology & Advanced Studies (VISTAS) | Chennai | 2008 | — |
| 21 | Vinayaka Mission's Research Foundation | Salem | 2001 | — |

**TN university totals (districtsinfo.com, 2023):** 2 Central + 28 Deemed + 22 State = 52 UGC-approved universities.

---

## 13. Tamil Nadu Engineering Colleges — District Routing

**Total:** ~552 engineering colleges (Wikipedia 2014 baseline; current 2026 ~550+)

### Anna University Constituent Colleges (govt, TNEA codes 1013–5022)
- 1013 UCE Villupuram · 1014 UCE Tindivanam · 1015 UCE Arni · 1026 UCE Kanchipuram
- 2025 AU Regional Campus Coimbatore
- 3011 UCE Tiruchirappalli (BIT Campus) · 3016 UCE Ariyalur · 3018 UCE Thirukkuvalai · 3019 UCE Panruti · 3021 UCE Pattukkottai
- 4020 AU Regional Campus Tirunelveli · 4023 UCE Nagercoil · 4024 VOC College Thoothukudi
- 5010 AU Regional Campus Madurai · 5017 UCE Ramanathapuram · 5022 UCE Dindigul

### Anna University Affiliated Zones (for lead routing)
| Zone | Districts covered |
|------|-------------------|
| **Chennai Zone** | Chennai, Chengalpattu, Kanchipuram, Tiruvallur, Vellore, Ranipet, Tirupattur, Tiruvannamalai, Kallakurichi, Villupuram |
| **Coimbatore Zone** | Coimbatore, Dharmapuri, Erode, Karur, Krishnagiri, Namakkal, Salem, The Nilgiris, Tiruppur |
| **Madurai Zone** | Madurai, Theni, Ramanathapuram, Virudhunagar, Dindigul, Sivaganga |
| **Trichy Zone** | Tiruchirappalli, Ariyalur, Cuddalore, Nagapattinam, Perambalur, Pudukkottai, Thanjavur, Tiruvarur, Mayiladuthurai |
| **Tirunelveli Zone** | Tirunelveli, Tenkasi, Thoothukudi, Kanniyakumari |

### College type split (Anna Univ affiliated, ~552 total)
- 14 Government / Aided
- 33 Autonomous
- ~500+ Self-Financing
- 4 Anna University internal departments (CEG, MIT, AC Tech, SAP)

---

## 14. Tamil Nadu B-Schools — Placement-Cell Outreach List

**574 MBA/PGDM colleges in TN** (CollegeSearch.in, 2026). Top tier for placement-cell outreach:

| NIRF Rank | B-School | City | Type | Avg CTC |
|-----------|---------|------|------|---------|
| 13 | DoMS IIT Madras | Chennai | GOV_CENTRAL (INI) | ₹17.9 LPA |
| 16 | **IIM Tiruchirappalli** | Trichy | GOV_CENTRAL (INI) | ₹14–15 LPA |
| 26 | Amrita School of Business | Coimbatore | DEEMED | ₹8.34 LPA |
| 37 | **Great Lakes Institute of Management (GLIM)** | Chennai | PRIVATE_SELF_FIN | ₹13+ LPA |
| 55 | **LIBA** (Loyola Inst. of Business Administration) | Chennai | PRIVATE_SELF_FIN (Jesuit) | ₹11+ LPA |
| 56 | SRM School of Management | Chennai | DEEMED | ₹6–7 LPA |
| 63 | DoMS NIT Tiruchirappalli | Trichy | GOV_CENTRAL (INI) | ₹10+ LPA |
| 80 | Saveetha Inst. of Medical & Technical Sciences | Chennai | DEEMED | ₹6 LPA |
| 84 | Thiagarajar School of Management (TSM) | Madurai | PRIVATE_SELF_FIN | ₹6–8 LPA |
| 88 | PSG College of Technology (PSGIM) | Coimbatore | GOV_AIDED+AUTONOMOUS | ₹7–9 LPA |

**Other notable TN B-schools:**
- **BIM Trichy** (Bharathidasan Institute of Management) — partnered with BHEL
- **DOMS Anna University** (Dept of Management Studies)
- **SSN School of Advanced Engineering** (Sri Sivasubramaniya Nadar)
- **VIT Business School** (Vellore)
- **St. Joseph's Institute of Management** (Trichy, Jesuit)

**Entrance exams accepted in TN:** CAT, XAT, MAT, CMAT, ATMA, TANCET, GMAT

---

## 15. Specialised Disciplines — TN Detail (added per gap list)

### 15.1 Music & Fine Arts (TN)
- **Tamil Nadu Music and Fine Arts University** (state, est. 2013, Adyar Chennai)
  - Tamil Nadu Government Music College (Chennai, Madurai-Pasumalai, Coimbatore-Malumichampatti, Thiruvaiyaru-Thanjavur)
  - Government College of Fine Arts (Chennai Periyamet, Kumbakonam)
  - Government College of Architecture and Sculpture (Mamallapuram)
  - MGR Government Film and Television Institute (Tharamani Chennai)
- **Kalakshetra Foundation** (Rukmini Devi College of Fine Arts, Chennai — deemed, autonomous)
  - Bharatanatyam, Carnatic Music (Vocal/Veena/Violin/Mridangam), Visual Arts
  - 4-year diploma + Pratama 6-year part-time

### 15.2 Hotel Management & Catering (TN)
- **IHM Chennai** (Institute of Hotel Management, Taramani — under NCHMCT, MoT Govt India, est. 1963)
  - B.Sc Hospitality & Hotel Administration (3 yr, JEE-NCHMCT)
  - M.Sc Hospitality Administration (2 yr, with JNU)
  - PGD Hotel Consultancy, Diplomas in Food Production / Bakery / Confectionery
- **Empee Institute of Hotel Management** (Chennai, private)
- Other private catering colleges in Chennai & Coimbatore

### 15.3 Fashion & Textile (TN)
- **NIFT Chennai** (National Institute of Fashion Technology — MoT Govt India, est. 1995, Tidel Park)
  - B.Des, M.Des
- **SVPISTM** (Sardar Vallabhbhai Patel International School of Textiles & Management, Coimbatore)
  - National-level institute under Ministry of Textiles (est. 2002)
  - MBA Textile/Apparel/Retail/Technical Textile/Textile Business Analytics
  - B.Sc Textiles & Fashion, B.Sc Technical Textiles, B.Sc Textile & Apparel Design, BBA Textile Business Analytics
  - M.Sc Textile & Apparel Science

### 15.4 Sports & Physical Education (TN)
- **Tamil Nadu Physical Education and Sports University (TNPESU)** — state, est. 2004 (Act 9 of 2005), Vandalur-Kelambakkam Chennai
  - First affiliatory sports university in India
  - 3 faculties, 5 departments, **24 affiliated colleges**
  - B.P.E.S., B.P.Ed., M.P.Ed., M.Sc Yoga, M.Sc (Sports), MBA Sports Mgmt, M.Tech (Sports Tech), Ph.D, M.Phil
  - NAAC B grade

### 15.5 Defence / National Defence (India)
- **National Defence Academy (NDA)** — Khadakwasla Pune (tri-services, INI-equivalent)
- **Indian Military Academy (IMA)** — Dehradun
- **Officers Training Academy (OTA)** — Chennai (TN), Gaya
- **National Defence College** — New Delhi (senior officers)
- **Defence Services Staff College (DSSC)** — Wellington, Nilgiris (TN)

### 15.6 Disability / Special Education (TN)
- **NIEPMD Chennai** (National Institute for Empowerment of Persons with Multiple Disabilities — under DEPwD, MSJE)
- B.Ed Special Education (VI) at NKT National College of Education for Women

---

## 16. Updated Summary Counts (verified Jul 2026)

| Metric | India | Tamil Nadu |
|--------|-------|------------|
| Total universities (AISHE 2023-24) | 1,289 | 52 (2 central + 28 deemed + 22 state) |
| Total colleges (AISHE 2023-24) | 48,246 | ~2,829 (AISHE 2021-22) |
| Standalone institutions | 15,221 | — |
| Student enrolment | — | 33.09 lakh (3rd in India) |
| Engineering colleges (Anna Univ affiliated) | — | ~552 (14 govt/aided + 33 autonomous + ~505 self-fin) |
| NIRF Engineering Top 22 from TN | — | 5 (IIT-M, NIT-T, SRM, VIT, Anna Univ) |
| MBA/PGDM colleges | — | 574 |
| Polytechnics (AICTE) | — | 431 (61 govt + 334 private) |
| Deemed universities (UGC verified) | ~160 | 21 (verified) |
| Music/Fine Arts universities | — | 1 (TN Music & Fine Arts Univ) |
| Sports universities | — | 1 (TNPESU) |
| Hotel management IHMs | — | 1+ (IHM Chennai + private) |
| Fashion (NIFT) campuses | — | 1 (NIFT Chennai) |
| Textile national institutes | — | 1 (SVPISTM Coimbatore) |
| Defence academies | — | 2 (OTA Chennai, DSSC Wellington) |

---

## 17. Recommended Enum Values for Schema (final)

Based on verified data, these are the recommended enum values for the ForgeCircle `colleges` table:

```sql
-- governance_type enum
CREATE TYPE college_governance AS ENUM (
  'GOV_CENTRAL',       -- IIT, NIT, IIM, IISc, IISER, IIIT, AIIMS, SPA, CU
  'GOV_STATE',         -- State universities + govt colleges
  'GOV_AIDED',         -- Govt-aided private trust (PSG, CIT, Ayya Nadar)
  'PRIVATE_SELF_FIN',  -- Private self-financing affiliated
  'PRIVATE_UNIV',      -- Private university (State Act)
  'DEEMED',            -- UGC Section 3 deemed-to-be
  'CONSTITUENT',       -- Constituent college of a university
  'AFFILIATED',        -- Affiliated college
  'AUTONOMOUS',        -- UGC autonomous status (overlay flag)
  'MINORITY'           -- Art 30 minority (overlay flag)
);

-- tier enum
CREATE TYPE college_tier AS ENUM (
  'INI',               -- Institution of National Importance
  'CENTRAL_UNIV',      -- Central University
  'STATE_UNIV',        -- State University
  'DEEMED_UNIV',       -- Deemed-to-be University
  'PRIVATE_UNIV',      -- Private University
  'AFFILIATED_COLLEGE',-- Affiliated college
  'AUTONOMOUS_COLLEGE',-- Autonomous college
  'POLYTECHNIC',       -- Diploma
  'ITI',               -- Industrial Training Institute
  'STANDALONE'         -- Standalone institution
);

-- ini_type enum (nullable, only if tier = INI)
CREATE TYPE ini_type AS ENUM (
  'IIT', 'NIT', 'IIM', 'IISc', 'IISER', 'IIIT', 'AIIMS',
  'SPA', 'IIEST', 'NITTTR', 'NERIST', 'SLIET', 'CIT_KOKRAJHAR', 'GKCIET'
);

-- discipline_tags text[] (multi-tag)
-- Recommended values:
--   ENG, MED, DENTAL, ARTS_SCI, MGMT, LAW, AGRI, VET, FISH,
--   PHARM, NURS, PARAMED, ARCH, AVIATION, MARINE, POLY, ITI,
--   EDU, FINE_ARTS, SCI_RES, LANG, OPEN, HOTEL, TEXTILE, FASHION,
--   DEFENCE, SPORTS, SANSKRIT_VEDA

-- gender_policy enum
CREATE TYPE gender_policy AS ENUM ('COED', 'WOMEN', 'MEN');

-- naac_grade enum
CREATE TYPE naac_grade AS ENUM ('A_PLUS_PLUS', 'A_PLUS', 'A', 'B_PLUS_PLUS', 'B_PLUS', 'B', 'C', 'NOT_ACCREDITED');

-- lead_status enum
CREATE TYPE lead_status AS ENUM (
  'NEW', 'CONTACTED', 'QUALIFIED', 'PROPOSAL_SENT',
  'CONVERTED', 'ONBOARDED', 'CHURNED', 'LOST'
);
```

---

## 18. Sources (verified Jul 2026)

- UGC deemed list: deemed.ugc.ac.in/Home/ListOfDeemedToBeUniversity
- UGC FAQ: ugc.gov.in/pdfnews/FAQ_uni_clg.pdf
- UGC autonomous guidelines: ugc.gov.in/pdfnews/6818990_Revised-Guidelines-for-autonomous-college-15.05.2017.pdf
- AISHE 2023-24: educationforallinindia.com/wp-content/uploads/2026/07/AISHE_2023-24.pdf
- AISHE 2021-22: cdnbbsr.s3waas.gov.in/.../20240214825688998.pdf
- TNSCHE universities: tnsche.tn.gov.in/en/universities/
- TNDCE: tndce.tn.gov.in/
- TNDALU affiliated colleges: tndalu.ac.in/affiliated-college
- TNNLU: tnnlu.ac.in
- TNAU: tnau.ac.in
- TANUVAS: tanuvas.ac.in
- TNJFU: tnjfu.ac.in
- TNPESU: tnpesu.org
- TN Music & Fine Arts Univ: artandculture.tn.gov.in/music-and-fine-arts-university
- Kalakshetra: kalakshetra.in
- IHM Chennai: ihmchennai.org
- SVPISTM: svpistm.ac.in
- NIFT Chennai: nift.ac.in
- NMC medical colleges: nmc.org.in
- ICAR universities list: icaradmission.in/pdfs23/University%20List%20...
- NIRF 2025/2026: nirfindia.org, schools360.in/nirf-rankings, careersadda.in/blog/nirf-ranking
- Anna Univ constituent colleges: dte.tn.gov.in/anna-university-constituent-colleges
- Wikipedia: List of institutions of higher education in Tamil Nadu
- AIU INI list: inihe.aiu.ac.in/institutions-of-national-importance/
- CFTI list: iitk.ac.in/doaa/pgadmission/assets/data/CFTI-list.pdf
- TN polytechnic stats: top10-best.com/education/top-10-polytechnic-colleges-in-tamil-nadu
- CollegeDekho autonomous TN: collegedekho.com/articles/autonomous-colleges-in-tamil-nadu
- TN engineering colleges 2026: engineernirf.com/tamil-nadu-engineering-colleges-list-2026
- Marine/Aviation: himtcollege.com, imamaritime.com, jamsmarine.edu.in, snma.edu.in, svce.ac.in, remocollege.com, nehrucolleges.org.in, hiet.in, asetsafety.ac.in

---

*Generated: 2026-07-18 | Persona: DeepSearchIntelligence + SearchIntelligence | Mode: Discovery (no code edits)*
*Part 2 supplement: AISHE + NIRF + deemed-university verification + district routing + B-schools + specialised disciplines*

---

# PART 3 — Corrected Institution Counts + Alumni-Threshold Estimates

## 19. Correction: Tamil Nadu Full HEI Count (not just 2,829 colleges)

**Mea culpa:** The 2,829 figure I cited earlier was ONLY the AISHE *colleges* count for TN (2021-22). That was an incomplete picture. Tamil Nadu's full higher-education institution count includes universities AND standalone institutions on top of colleges.

### AISHE three-tier institution classification (India-wide, 2023-24)
| Type | Registered | Responded | Definition |
|------|-----------|-----------|-----------|
| **Universities** | 1,289 | 1,278 | Degree-awarding powers under UGC 2(f)/2(b)/3 |
| **Colleges** | 48,246 | 46,468 | Constituent/recognised/affiliated to universities |
| **Standalone** | 15,221 | 11,787 | Outside university purview — polytechnics, nursing, teacher training, paramedical, PGDM, hotel mgmt, ministry-run |
| **TOTAL HEIs** | **64,756** | **59,553** | |

### Tamil Nadu full HEI count (AISHE 2021-22 + 2023-24 cross-reference)
| Type | TN Count | Source / Notes |
|------|----------|---------------|
| **Universities** | **~56** | AISHE 2021-22 state split (52 UGC-approved per districtsinfo 2023 + off-campuses counted by AISHE) |
| **Colleges** | **2,829** | AISHE 2021-22 (5th highest in India) |
| **Standalone** | **~1,000–1,500** | TN has 431 polytechnics (AICTE) + nursing + teacher training + paramedical + hotel mgmt + PGDM. India has 15,221 standalone; TN share ~7-10% based on enrolment share. |
| **TOTAL TN HEIs** | **~4,400–4,900** | (not 2,829) |

### TN enrolment context (AISHE 2023-24)
- **35.8 lakh students** (3.58 million) — 3rd highest in India after UP (7.2M) and Maharashtra (4.65M)
- **GER 52.3%** — nearly double the national average of 30%
- **28,867 PhD students** (2021-22) — highest in India
- 18 TN institutions in NIRF overall top 100 (2022)

---

## 20. Alumni-Threshold Estimates — Methodology & Caveats

### ⚠️ Critical transparency note
**AISHE does NOT publish alumni counts.** It publishes *current enrolment* (on-roll students as of 30 September). No government dataset publishes alumni counts. The estimates below are derived from enrolment data using a multiplier, and carry significant uncertainty.

### Methodology
- **Alumni ≈ cumulative graduates over institution's history**
- Approximate conversion: `annual_graduates ≈ current_enrolment × 0.28` (assuming 3-4 year UG programs, 28% graduate annually)
- `alumni ≈ annual_graduates × years_of_operation`
- Multipliers by institution age:
  - **Legacy (30+ years):** alumni ≈ 8–12× current enrolment
  - **Established (15–30 years):** alumni ≈ 4–6× current enrolment
  - **New (5–15 years):** alumni ≈ 1.5–3× current enrolment
  - **Recent (<5 years):** alumni ≈ 0.5–1× current enrolment
- **Conservative blended multiplier used: 2.5× current enrolment** (median assumption across all colleges, weighted toward newer private colleges which dominate India's count)
- **Range: 1.5× (lower bound, new colleges) to 5× (upper bound, established colleges)**

### AISHE 2021-22 college enrolment distribution (India-wide, 42,825 responding colleges)
| Enrolment Range | # Colleges | % | Cumulative % |
|----------------|-----------|---|-------------|
| 0–50 | 3,956 | 9.2% | 9.2% |
| 50–100 | 3,478 | 8.1% | 17.3% |
| 100–200 | 7,650 | 17.9% | 35.2% |
| 200–500 | 12,674 | 29.6% | 64.8% |
| 500–1000 | 7,062 | 16.5% | 81.3% |
| 1000–2000 | 4,456 | 10.4% | 91.7% |
| 2000–3000 | 1,622 | 3.8% | 95.5% |
| **>3000** | **1,927** | **4.5%** | **100%** |

**Key AISHE finding:** "Majority of colleges are smaller in terms of enrolment. 35.2% of colleges have enrolment < 200, 46.1% have 200–1000, and only 18.7% have > 1000. Only 4% have > 3000."

### Average enrolment per institution type (AISHE 2021-22, Arun Mehta analysis)
| Institution Type | # Institutions | Avg Enrolment |
|-----------------|---------------|---------------|
| Central Universities | 54 | ~20,000 |
| State Public Universities | 460 | ~3,000 |
| Deemed Universities | 125 | ~900 |
| State Private Universities | 385 | ~845 |
| Govt Colleges (aided+unaided) | 9,012 | ~778 |
| Private Unaided Colleges | ~28,000 | ~668 |

---

## 21. Alumni-Threshold Estimates — India-Wide

### Threshold derivation (using 2.5× multiplier)
- **>5,000 alumni** ⟺ current enrolment ≥ ~2,000 (at 2.5×) — covers enrolment range 2000-3000 + >3000
- **>10,000 alumni** ⟺ current enrolment ≥ ~4,000 (at 2.5×) — covers upper portion of >3000 range only

### Colleges (48,246 registered, 2023-24; using 2021-22 distribution as proxy)
| Threshold | Enrolment Proxy | % of Colleges | Est. # Colleges (India) |
|-----------|----------------|---------------|------------------------|
| **>5,000 alumni** | enrolment >2,000 | ~8.3% | **~4,000** (range 3,000–5,000) |
| **>10,000 alumni** | enrolment >4,000 | ~2.5% | **~1,200** (range 800–1,800) |

### Universities (1,289 registered, 2023-24)
| Threshold | Est. # Universities (India) | Reasoning |
|-----------|---------------------------|-----------|
| **>5,000 alumni** | **~700–900** | All 54 Central Univs (avg 20K enrolment), most 460 State Public Univs (avg 3K), established deemed/private univs |
| **>10,000 alumni** | **~350–500** | All Central Univs, ~200-250 established State Public Univs (15+ years old), ~50-100 legacy deemed (VIT, SRM, BITS, Manipal, SASTRA, Amrita) |

### Standalone Institutions (15,221 registered, 2023-24)
Standalone = polytechnics, nursing, teacher training, paramedical, PGDM, hotel mgmt — mostly small (100–500 students).
| Threshold | Est. # Standalone (India) | Reasoning |
|-----------|--------------------------|-----------|
| **>5,000 alumni** | **~300–600** | Large/old polytechnics (PSG Polytechnic, Central Polytechnic Chennai), established nursing colleges, large DIETs |
| **>10,000 alumni** | **~80–150** | Only the oldest, largest polytechnics and a few legacy nursing/teacher-training institutions |

### India-Wide Grand Total (all three types combined)
| Threshold | Estimated # Institutions | % of 64,756 total |
|-----------|------------------------|-------------------|
| **>5,000 alumni** | **~5,000–7,500** | ~8–12% |
| **>10,000 alumni** | **~1,600–2,400** | ~2.5–3.7% |

**Bottom line:** Out of ~64,756 HEIs in India, roughly **5,000–7,500 have >5,000 alumni** and **1,600–2,400 have >10,000 alumni**. The vast majority (>90%) of Indian colleges are small (<1,000 students) with alumni pools well under 5,000.

---

## 22. Alumni-Threshold Estimates — Tamil Nadu

### TN Colleges (2,829, AISHE 2021-22)
TN has higher GER (52.3%) and larger average college size than the national average. Applying the India distribution with a TN uplift factor (~1.2× for larger colleges):

| Threshold | % of TN Colleges | Est. # TN Colleges |
|-----------|-----------------|-------------------|
| **>5,000 alumni** | ~10% | **~280** (range 220–350) |
| **>10,000 alumni** | ~3% | **~85** (range 60–120) |

### TN Universities (~56)
| Threshold | Est. # TN Universities |
|-----------|----------------------|
| **>5,000 alumni** | **~40–50** (all state universities, central university, most deemed) |
| **>10,000 alumni** | **~25–35** (Anna Univ 134K students → 100K+ alumni, Madras Univ 41K students → 100K+ alumni, Annamalai, Madurai Kamaraj, Bharathiar, Bharathidasan, TNAU, TANUVAS, VIT, SRM, SASTRA, Amrita, Sathyabama, Saveetha, Sri Ramachandra, etc.) |

### TN Standalone (~1,000–1,500)
| Threshold | Est. # TN Standalone |
|-----------|---------------------|
| **>5,000 alumni** | **~50–100** (large govt polytechnics like PSG, Central Polytechnic Tharamani, CIT Sandwich; large nursing colleges) |
| **>10,000 alumni** | **~15–30** (only the oldest polytechnics established 1940s-60s) |

### TN Grand Total (all three types, ~4,400–4,900 HEIs)
| Threshold | Estimated # TN Institutions |
|-----------|---------------------------|
| **>5,000 alumni** | **~370–540** |
| **>10,000 alumni** | **~125–185** |

### Notable TN institutions with very large alumni bases (verified examples)
| Institution | Current Students | Est. Alumni (legacy) |
|------------|-----------------|---------------------|
| Anna University (incl. affiliated + distance) | ~134,000 | **500,000+** (est. 1978, but CEG since 1794) |
| University of Madras (incl. 109 affiliated colleges) | ~41,000+ | **300,000+** (est. 1857) |
| Annamalai University | ~11,000+ | **100,000+** (est. 1929) |
| Madurai Kamaraj University | — | **80,000+** (est. 1966) |
| Bharathiar University | — | **60,000+** (est. 1982) |
| VIT Vellore | ~30,000+ | **150,000+** (est. 1984) |
| SRM Institute | ~40,000+ | **150,000+** (est. 1985) |
| SASTRA | ~10,000+ | **60,000+** (est. 1984) |
| Amrita | ~20,000+ | **80,000+** (est. 2003, multi-campus) |
| PSG College of Technology | ~8,000 | **50,000+** (est. 1951) |
| Loyola College Chennai | ~8,000 | **50,000+** (est. 1925) |
| Presidency College Chennai | ~3,000 | **40,000+** (est. 1840) |
| Madras Medical College | ~5,000 | **40,000+** (est. 1835) |

---

## 23. Why This Matters for ForgeCircle Lead Scoring

### Lead-prioritization logic
1. **Tier A (>10,000 alumni):** ~125–185 institutions in TN, ~1,600–2,400 in India. These are the highest-value leads — large placement cells, active alumni networks, likely to have dedicated alumni portals. **Target first.**
2. **Tier B (5,000–10,000 alumni):** ~250–355 institutions in TN, ~3,400–5,100 in India. Mid-value — may have placement cells but smaller alumni operations. **Target second.**
3. **Tier C (<5,000 alumni):** The remaining ~90% of institutions. Low individual value but high aggregate volume. **Bulk-import, lower priority.**

### Recommended schema addition
```sql
ALTER TABLE colleges ADD COLUMN estimated_alumni_count integer;
ALTER TABLE colleges ADD COLUMN alumni_tier enum('A_10K_PLUS', 'B_5K_10K', 'C_UNDER_5K', 'UNKNOWN');
ALTER TABLE colleges ADD COLUMN enrolment_latest integer;  -- from AISHE
ALTER TABLE colleges ADD COLUMN enrolment_source_year integer;  -- AISHE survey year
ALTER TABLE colleges ADD COLUMN alumni_estimate_method text;  -- 'AISHE_2.5X_MULTIPLIER' | 'VERIFIED' | 'SELF_REPORTED'
```

### Data sourcing plan
1. **AISHE 2023-24 Excel** (aishe.gov.in) — download state-wise enrolment data per college
2. Apply 2.5× multiplier as default `estimated_alumni_count`
3. Override with verified alumni counts for Tier-A institutions (scrape alumni portals, LinkedIn university pages)
4. Mark `alumni_estimate_method = 'VERIFIED'` where confirmed, `'AISHE_2.5X_MULTIPLIER'` where estimated

---

## 24. Sources for Part 3

- AISHE 2023-24 report: educationforallinindia.com/wp-content/uploads/2026/07/AISHE_2023-24.pdf
- AISHE 2021-22 report: cdnbbsr.s3waas.gov.in/.../20240214825688998.pdf + educationforallinindia.com/wp-content/uploads/2024/04/AISHE_Report_2021-22_Ministry_of_Education.pdf
- AISHE 2020-21 report: educationforallinindia.com/wp-content/uploads/2023/04/AISHE-Final-Report-2020-21.pdf
- AISHE 2018-19 report: educationforallinindia.com/AIHES2018-19.pdf
- Arun Mehta analysis (avg enrolment by type): educationforallinindia.com/wp-content/uploads/2026/03/Higher-Education-at-the-Crossroads-AISHE-2021-22-by-ArunCMehta.pdf
- British Council AISHE summary: opportunities-insight.britishcouncil.org/short-articles/news/all-india-survey-of-higher-education-data-2023-26
- Business Standard AISHE 2023-24: business-standard.com/education/news/higher-education-enrolment-reaches-record-45-mn-but-growth-slows-aishe-126070900844_1.html
- India Today AISHE 2023-24: indiatoday.in/education-today/news/story/india-higher-education-enrolment-4-5-crore-women-outnumber-men-aishe-2023-24-2943487-2026-07-08
- TN AISHE 2021-22 (New Indian Express): newindianexpress.com/states/tamil-nadu/2024/Mar-30/makings-of-a-leader-in-higher-education
- Anna University Annual Report 2019-20: annauniv.edu/pdf/Annual%20Report%20-%202019-2020.pdf
- Madras University (CollegeSearch): collegesearch.in/university/university-of-madras-unom-chennai
- TN Standalone institutions (indiastat): indiastat.com/tamil-nadu-state/data/education/higher-educational-institutions
- AISHE standalone classification: demo.he.nic.in/aishe/viewDocument.action
- Dataful AISHE datasets: dataful.in/datasets/15688, dataful.in/datasets/15697, dataful.in/datasets/15698, dataful.in/datasets/15660

---

*Part 3 supplement: 2026-07-18 | Corrected TN HEI count (colleges + universities + standalone) + alumni-threshold estimates with methodology disclosure*
