#!/usr/bin/env python3
"""
Translate sandbox seed data from English to Hindi, Tamil, Malayalam using Gemini 2.5 Flash.

This is a ONE-TIME script that:
1. Fetches all seed data (5 disciplines × 15 items)
2. Identifies translatable fields (titles, descriptions, positions, etc.)
3. Sends batch translation requests to Gemini
4. Stores translated data in a JSON file for insertion into the DB

Usage:
    python3 translate_sandbox_seed.py

Output:
    /tmp/sandbox_translations.json
"""

import json
import os
import time
import urllib.request
import urllib.error

# ─── Configuration ───────────────────────────────────────────────────────────
GEMINI_API_KEY = os.environ.get("GEMINI_API_KEY", "")
GEMINI_MODEL = "gemini-2.5-flash"
GEMINI_URL = f"https://generativelanguage.googleapis.com/v1beta/models/{GEMINI_MODEL}:generateContent"

SUPABASE_URL = "https://sjksibkuxvduuuvakwqx.supabase.co"
SUPABASE_ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNqa3NpYmt1eHZkdXV1dmFrd3F4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYyMzc3OTMsImV4cCI6MjA5MTgxMzc5M30.WgDipf1uz1eRwVDjI2hc-J80lGPtZV_eGfeahpkLw68"

DISCIPLINES = ["engineering", "management", "medical", "arts", "law"]
TARGET_LOCALES = ["hi", "ta", "ml"]
LOCALE_NAMES = {"hi": "Hindi", "ta": "Tamil", "ml": "Malayalam"}

# Fields that SHOULD be translated (content/meaning)
TRANSLATABLE_FIELDS = {
    "title", "name", "position", "expertise", "content",
    "type", "degree", "salary", "applicants", "sessions", "attendees",
    "graduation_year"
}

# Fields that should NOT be translated (proper nouns, identifiers)
SKIP_FIELDS = {
    "company", "city", "country", "email", "mentee_name", "mentor_name",
    "location", "date", "id"
}

# ─── Gemini API Call ─────────────────────────────────────────────────────────
def translate_batch(texts, target_lang_name):
    """Translate a list of texts to the target language using Gemini.
    
    Returns a list of translated strings (same order as input).
    """
    if not texts:
        return []
    
    # Build a numbered list for the prompt
    numbered = "\n".join(f"{i+1}. {t}" for i, t in enumerate(texts))
    
    prompt = f"""Translate each of the following English texts to {target_lang_name}.
Return ONLY the translations, one per line, numbered identically to the input.
Do NOT add any explanation, notes, or extra text.
Keep proper nouns (company names, person names, place names) as-is in their original form.
Keep numbers, dates, and currency symbols as-is.

Texts to translate:
{numbered}

Translations:"""

    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": 0.1,  # Low temperature for consistent translations
            "maxOutputTokens": 4096,
        }
    }
    
    req_data = json.dumps(payload).encode("utf-8")
    url = f"{GEMINI_URL}?key={GEMINI_API_KEY}"
    
    req = urllib.request.Request(url, data=req_data, headers={"Content-Type": "application/json"})
    
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            result = json.loads(resp.read().decode("utf-8"))
        
        if "candidates" not in result:
            print(f"  ERROR: No candidates in response: {str(result)[:200]}")
            return texts  # Return original on error
        
        output_text = result["candidates"][0]["content"]["parts"][0]["text"].strip()
        lines = output_text.split("\n")
        
        # Parse numbered lines
        translations = []
        for line in lines:
            line = line.strip()
            if not line:
                continue
            # Remove leading number and dot (e.g., "1. " or "1. ")
            if line[0:2].rstrip(".").isdigit():
                # Find the first ". " or ".\t" and take everything after
                parts = line.split(". ", 1)
                if len(parts) > 1:
                    translations.append(parts[1].strip())
                else:
                    translations.append(line)
            else:
                translations.append(line)
        
        # Ensure we have the right number of translations
        while len(translations) < len(texts):
            translations.append(texts[len(translations)])  # Fallback to original
        
        return translations[:len(texts)]
        
    except urllib.error.HTTPError as e:
        error_body = e.read().decode("utf-8")
        print(f"  HTTP ERROR {e.code}: {error_body[:200]}")
        if e.code == 429:
            print("  Rate limited — waiting 30 seconds...")
            time.sleep(30)
            return translate_batch(texts, target_lang_name)  # Retry
        return texts  # Return original on error
    except Exception as e:
        print(f"  ERROR: {str(e)[:200]}")
        return texts  # Return original on error


# ─── Fetch Seed Data ─────────────────────────────────────────────────────────
def fetch_seed_data(discipline):
    """Fetch seed data for a discipline from Supabase."""
    url = f"{SUPABASE_URL}/rest/v1/rpc/get_sandbox_seed_data"
    payload = json.dumps({"p_discipline": discipline, "p_locale": "en"}).encode("utf-8")
    
    req = urllib.request.Request(
        url,
        data=payload,
        headers={
            "Content-Type": "application/json",
            "apikey": SUPABASE_ANON_KEY,
            "Authorization": f"Bearer {SUPABASE_ANON_KEY}",
        }
    )
    
    with urllib.request.urlopen(req, timeout=15) as resp:
        return json.loads(resp.read().decode("utf-8"))


# ─── Extract Translatable Texts ──────────────────────────────────────────────
def extract_translatable_texts(seed_data):
    """Extract all translatable text fields from seed data.
    
    Returns:
        texts: list of strings to translate
        locations: list of (category, index, field) tuples
    """
    texts = []
    locations = []
    
    for category, items in seed_data.items():
        if not isinstance(items, list):
            continue
        for i, item in enumerate(items):
            if not isinstance(item, dict):
                continue
            for field, value in item.items():
                if field in TRANSLATABLE_FIELDS and isinstance(value, str) and value.strip():
                    texts.append(value)
                    locations.append((category, i, field))
    
    return texts, locations


# ─── Apply Translations ──────────────────────────────────────────────────────
def apply_translations(seed_data, translations, locations):
    """Apply translated texts back to the seed data structure."""
    result = json.loads(json.dumps(seed_data))  # Deep copy
    
    for (category, idx, field), translation in zip(locations, translations):
        if category in result and isinstance(result[category], list) and idx < len(result[category]):
            result[category][idx][field] = translation
    
    return result


# ─── Main ────────────────────────────────────────────────────────────────────
def main():
    if not GEMINI_API_KEY:
        print("ERROR: GEMINI_API_KEY environment variable not set")
        print("Set it with: export GEMINI_API_KEY=your_key_here")
        return
    
    print("=" * 60)
    print("Sandbox Seed Data Translation")
    print("=" * 60)
    print(f"Model: {GEMINI_MODEL}")
    print(f"Disciplines: {', '.join(DISCIPLINES)}")
    print(f"Target locales: {', '.join(TARGET_LOCALES)}")
    print()
    
    all_translations = {}
    total_api_calls = 0
    total_texts_translated = 0
    
    for discipline in DISCIPLINES:
        print(f"\n{'─' * 40}")
        print(f"Discipline: {discipline}")
        print(f"{'─' * 40}")
        
        # Fetch English seed data
        seed_data = fetch_seed_data(discipline)
        texts, locations = extract_translatable_texts(seed_data)
        
        print(f"  Translatable texts: {len(texts)}")
        
        all_translations[discipline] = {"en": seed_data}
        
        for locale in TARGET_LOCALES:
            lang_name = LOCALE_NAMES[locale]
            print(f"\n  → Translating to {lang_name} ({locale})...")
            
            # Translate in batches of 20 (to stay within token limits)
            BATCH_SIZE = 20
            all_translated = []
            
            for batch_start in range(0, len(texts), BATCH_SIZE):
                batch = texts[batch_start:batch_start + BATCH_SIZE]
                batch_num = batch_start // BATCH_SIZE + 1
                total_batches = (len(texts) + BATCH_SIZE - 1) // BATCH_SIZE
                print(f"    Batch {batch_num}/{total_batches} ({len(batch)} texts)...", end=" ")
                
                translated = translate_batch(batch, lang_name)
                all_translated.extend(translated)
                total_api_calls += 1
                total_texts_translated += len(batch)
                
                print("✓")
                
                # Rate limit: 10 RPM on free tier — wait 6.5 seconds between calls
                time.sleep(6.5)
            
            # Apply translations to seed data structure
            translated_data = apply_translations(seed_data, all_translated, locations)
            all_translations[discipline][locale] = translated_data
            
            print(f"  ✓ {lang_name} translation complete ({len(all_translated)} texts)")
    
    # Save to file
    output_path = "/tmp/sandbox_translations.json"
    with open(output_path, "w", encoding="utf-8") as f:
        json.dump(all_translations, f, ensure_ascii=False, indent=2)
    
    print(f"\n{'=' * 60}")
    print(f"TRANSLATION COMPLETE")
    print(f"{'=' * 60}")
    print(f"Total API calls: {total_api_calls}")
    print(f"Total texts translated: {total_texts_translated}")
    print(f"Output: {output_path}")
    print(f"Disciplines: {len(DISCIPLINES)}")
    print(f"Locales: {len(TARGET_LOCALES)} (hi, ta, ml)")
    
    # Show sample
    print(f"\nSample (engineering, jobs_data[0]):")
    for locale in ["en", "hi", "ta", "ml"]:
        job = all_translations["engineering"][locale]["jobs_data"][0]
        print(f"  {locale}: title={job.get('title')}")


if __name__ == "__main__":
    main()
