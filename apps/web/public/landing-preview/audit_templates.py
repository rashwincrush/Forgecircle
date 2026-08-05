#!/usr/bin/env python3
"""
Reverse Audit + Engineering Review for 21 Landing Page Templates
Checks: file existence, HTML validity, section composition, industry adaptations,
        CSS correctness, index links, config-to-output consistency.
"""
import json, os, re, sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
CONFIG_PATH = os.path.join(SCRIPT_DIR, "template-config.json")

STORIES = ["alumni_connect", "placements", "complete_campus"]
INDUSTRIES = ["medical", "engineering", "management", "law", "design", "maritime", "university"]

# Expected sections per story (from config)
EXPECTED_SECTIONS = {
    "alumni_connect": [
        "hero", "accreditation", "stats", "distinguished_alumni", "events",
        "alumni_stories", "mentorship", "chapters", "giving_back", "news", "footer"
    ],
    "placements": [
        "hero", "accreditation", "placement_stats", "top_recruiters", "placement_process",
        "success_stories", "sector_breakdown", "active_jobs", "for_recruiters",
        "for_students", "placement_reports", "footer"
    ],
    "complete_campus": [
        "hero", "accreditation", "stats", "institution_overview", "distinguished_alumni",
        "placement_highlights", "alumni_student_mentorship", "events", "industry_partnerships",
        "success_stories", "giving_back", "for_recruiters", "chapters", "dual_registration", "footer"
    ],
}

# Sections that should NOT appear in each story
HIDDEN_SECTIONS = {
    "alumni_connect": ["placement_stats", "top_recruiters", "placement_process", "active_jobs", "for_recruiters", "for_students", "placement_reports", "sector_breakdown"],
    "placements": ["distinguished_alumni", "alumni_stories", "mentorship", "chapters", "giving_back", "news", "events"],
    "complete_campus": [],
}

# Industry unique sections
INDUSTRY_UNIQUE = {
    "medical": ["research_publications", "hospital_partnerships"],
    "engineering": ["startups_patents", "innovation_lab"],
    "management": ["leadership_council", "entrepreneurship_network"],
    "law": ["pro_bono_legal_aid", "judicial_appointments"],
    "design": ["portfolio_showcase", "design_awards"],
    "maritime": ["global_fleet_map", "maritime_partnerships"],
    "university": ["department_spotlight", "campus_heritage"],
}

# Industry visual themes
INDUSTRY_THEME = {
    "medical": "light", "engineering": "dark", "management": "light",
    "law": "light", "design": "dark", "maritime": "dark", "university": "light",
}

# Industry primary colors
INDUSTRY_PRIMARY = {
    "medical": "#0D9488", "engineering": "#14B8A6", "management": "#1e3a5f",
    "law": "#7c2d12", "design": "#818cf8", "maritime": "#0ea5e9", "university": "#d97706",
}

issues = []
passes = []
warnings = []


def check(condition, pass_msg, fail_msg, severity="CRITICAL"):
    if condition:
        passes.append(pass_msg)
    else:
        issues.append((severity, fail_msg))


# ═══════════════════════════════════════════════════════════════
# AUDIT 1: File Existence + Valid HTML Structure
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 1: File Existence + Valid HTML Structure")
print("=" * 70)

for story in STORIES:
    for industry in INDUSTRIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)

        # File exists
        check(
            os.path.exists(filepath),
            f"PASS: {filename} exists",
            f"FAIL: {filename} does not exist",
        )

        if not os.path.exists(filepath):
            continue

        with open(filepath, "r") as f:
            content = f.read()

        # Valid DOCTYPE
        check(
            content.startswith("<!DOCTYPE html>"),
            f"PASS: {filename} has DOCTYPE",
            f"FAIL: {filename} missing DOCTYPE",
        )

        # Has <html> tag
        check(
            "<html" in content and "</html>" in content,
            f"PASS: {filename} has <html> tags",
            f"FAIL: {filename} missing <html> tags",
        )

        # Has <head> with title
        check(
            "<title>" in content and "</title>" in content,
            f"PASS: {filename} has <title>",
            f"FAIL: {filename} missing <title>",
        )

        # Has <body>
        check(
            "<body>" in content and "</body>" in content,
            f"PASS: {filename} has <body> tags",
            f"FAIL: {filename} missing <body> tags",
        )

        # Has <style> block
        check(
            "<style>" in content and "</style>" in content,
            f"PASS: {filename} has <style> block",
            f"FAIL: {filename} missing <style> block",
        )

        # File size reasonable (15KB - 30KB)
        size = os.path.getsize(filepath)
        check(
            15000 <= size <= 30000,
            f"PASS: {filename} size {size:,} bytes (in range)",
            f"FAIL: {filename} size {size:,} bytes (out of range 15K-30K)",
            "WARNING",
        )

        # No Python traceback or error in output
        check(
            "Traceback" not in content and "SyntaxError" not in content,
            f"PASS: {filename} no Python errors in output",
            f"FAIL: {filename} contains Python errors",
        )

        # No unrendered f-string braces (common generation bug)
        stray_braces = len(re.findall(r'\{[a-z_]+\}', content))
        check(
            stray_braces == 0,
            f"PASS: {filename} no stray f-string braces",
            f"FAIL: {filename} has {stray_braces} stray f-string braces (unrendered variables)",
        )

        # Balanced <div> tags (rough check)
        open_divs = content.count("<div")
        close_divs = content.count("</div>")
        check(
            open_divs == close_divs,
            f"PASS: {filename} div tags balanced ({open_divs} open, {close_divs} close)",
            f"FAIL: {filename} div tags unbalanced ({open_divs} open, {close_divs} close)",
        )

print(f"  → {len([p for p in passes if 'PASS' in p])} passed, {len(issues)} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 2: Section Composition Per Story Type
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 2: Section Composition Per Story Type")
print("=" * 70)

# Section title markers to search for in HTML
SECTION_MARKERS = {
    "accreditation": 'class="accred"',
    "stats": 'class="stats"',
    "distinguished_alumni": "Distinguished Alumni",
    "events": "Upcoming Events",
    "alumni_stories": "Alumni Stories",
    "mentorship": "Mentorship Program",
    "chapters": "Chapters &amp; Communities",
    "giving_back": "Giving Back",
    "news": "News &amp; Achievements",
    "placement_stats": "Placement Statistics",
    "top_recruiters": "Top Recruiters",
    "placement_process": "Placement Process",
    "success_stories": "Success Stories",
    "sector_breakdown": "Sector-wise Breakdown",
    "active_jobs": "Active Job Openings",
    "for_recruiters": "For Recruiters",
    "for_students": 'class="section-bg"><div class="section"><div class="mentor-banner"><div class="mentor-icon">🎓',
    "placement_reports": "Placement Reports",
    "institution_overview": "Institution Overview",
    "placement_highlights": "Placement Highlights",
    "alumni_student_mentorship": "Alumni-Student Mentorship",
    "industry_partnerships": "Industry Partnerships",
    "dual_registration": "Join Our Community",
    "footer": 'class="footer"',
}

for story in STORIES:
    for industry in INDUSTRIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)
        if not os.path.exists(filepath):
            continue

        with open(filepath, "r") as f:
            content = f.read()

        # Check expected sections ARE present
        expected = EXPECTED_SECTIONS[story]
        for section in expected:
            if section == "hero":
                continue  # hero is always first
            marker = SECTION_MARKERS.get(section, "")
            if marker:
                check(
                    marker in content,
                    f"PASS: {filename} has section '{section}'",
                    f"FAIL: {filename} MISSING expected section '{section}' (marker: {marker[:40]})",
                )

        # Check hidden sections are NOT present (as content sections, not footer links)
        hidden = HIDDEN_SECTIONS[story]
        for section in hidden:
            marker = SECTION_MARKERS.get(section, "")
            if marker and "section-link" not in marker:
                # Check it's not a section header (h2 with section-title)
                # Footer links are OK, but section titles are not
                section_title_check = marker in content and f'section-title">{marker}' in content
                # More precise: check if it appears as a section title
                if section in ["placement_stats", "top_recruiters", "placement_process", "active_jobs", "for_recruiters", "for_students", "placement_reports", "sector_breakdown"]:
                    # These should not appear as section titles in alumni_connect
                    has_as_section = f">{marker}</h2>" in content or f'section-title">{marker}' in content
                    check(
                        not has_as_section,
                        f"PASS: {filename} correctly hides '{section}'",
                        f"FAIL: {filename} should NOT have '{section}' as a section (it's hidden in {story})",
                    )
                elif section in ["distinguished_alumni", "alumni_stories", "mentorship", "chapters", "giving_back", "news", "events"]:
                    has_as_section = f">{marker}</h2>" in content or f'section-title">{marker}' in content
                    check(
                        not has_as_section,
                        f"PASS: {filename} correctly hides '{section}'",
                        f"FAIL: {filename} should NOT have '{section}' as a section (it's hidden in {story})",
                    )

print(f"  → {len([p for p in passes if 'PASS' in p and 'section' in p.lower()])} passed, {len([i for i in issues if 'section' in i[1].lower()])} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 3: Industry Adaptations Applied Correctly
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 3: Industry Adaptations (Colors, Content, Unique Sections)")
print("=" * 70)

with open(CONFIG_PATH, "r") as f:
    config = json.load(f)

for story in STORIES:
    for industry in INDUSTRIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)
        if not os.path.exists(filepath):
            continue

        with open(filepath, "r") as f:
            content = f.read()

        ind_config = config["industries"][industry]

        # Check primary color is in CSS
        primary = ind_config["visual"]["primary"]
        check(
            primary in content,
            f"PASS: {filename} uses primary color {primary}",
            f"FAIL: {filename} missing primary color {primary}",
        )

        # Check theme (dark/light)
        theme = ind_config["visual"]["theme"]
        if theme == "dark":
            check(
                "background: #0f172a" in content or "background: #0c1e35" in content or "background: #0f0a1e" in content,
                f"PASS: {filename} has dark theme background",
                f"FAIL: {filename} should have dark theme but no dark background found",
            )
        else:
            check(
                "background: #fff" in content or "background: #fdfcfa" in content,
                f"PASS: {filename} has light theme background",
                f"FAIL: {filename} should have light theme but no light background found",
            )

        # Check hero message is present
        hero_msg = ind_config["hero_message"]
        check(
            hero_msg in content,
            f"PASS: {filename} has hero message '{hero_msg}'",
            f"FAIL: {filename} missing hero message '{hero_msg}'",
        )

        # Check accreditation badges
        for badge in ind_config["accreditation"]:
            check(
                badge in content,
                f"PASS: {filename} has accreditation '{badge}'",
                f"FAIL: {filename} missing accreditation '{badge}'",
            )

        # Check notable alumni names (only for stories that include distinguished_alumni section)
        if "distinguished_alumni" in EXPECTED_SECTIONS[story]:
            for alumni in ind_config["notable_alumni"]:
                check(
                    alumni["name"] in content,
                    f"PASS: {filename} has alumni '{alumni['name']}'",
                    f"FAIL: {filename} missing alumni '{alumni['name']}'",
                )
        else:
            # Placements story should NOT have alumni names (hidden section)
            for alumni in ind_config["notable_alumni"]:
                check(
                    alumni["name"] not in content,
                    f"PASS: {filename} correctly excludes alumni '{alumni['name']}' (hidden in {story})",
                    f"FAIL: {filename} should NOT have alumni '{alumni['name']}' (hidden in {story})",
                )

        # Check recruiters (only for placements and complete_campus)
        if story in ["placements", "complete_campus"]:
            for recruiter in ind_config["recruiters"][:3]:  # check first 3
                check(
                    recruiter in content,
                    f"PASS: {filename} has recruiter '{recruiter}'",
                    f"FAIL: {filename} missing recruiter '{recruiter}'",
                )

        # Check industry-unique sections
        unique_sections = INDUSTRY_UNIQUE[industry]
        for us in unique_sections:
            us_config = ind_config.get("unique_sections", {}).get(us)
            if us_config:
                us_title = us_config["title"]
                check(
                    us_title in content,
                    f"PASS: {filename} has unique section '{us_title}'",
                    f"FAIL: {filename} missing unique section '{us_title}'",
                )

print(f"  → {len([p for p in passes if 'PASS' in p and ('color' in p or 'hero' in p or 'accred' in p or 'alumni' in p or 'recruiter' in p or 'unique' in p)])} passed, {len([i for i in issues if 'color' in i[1] or 'hero' in i[1] or 'accred' in i[1] or 'alumni' in i[1] or 'recruiter' in i[1] or 'unique' in i[1]])} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 4: HTML Structure Integrity
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 4: HTML Structure Integrity")
print("=" * 70)

for story in STORIES:
    for industry in INDUSTRIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)
        if not os.path.exists(filepath):
            continue

        with open(filepath, "r") as f:
            content = f.read()

        # Check for unclosed tags (basic check)
        # Count opening and closing for key tags
        for tag in ["html", "head", "body", "style", "table", "tbody"]:
            open_count = content.count(f"<{tag}")
            close_count = content.count(f"</{tag}>")
            check(
                open_count == close_count,
                f"PASS: {filename} <{tag}> balanced ({open_count}/{close_count})",
                f"FAIL: {filename} <{tag}> unbalanced ({open_count} open, {close_count} close)",
            )

        # Check no None or undefined in output
        check(
            "None" not in content.replace("NoneType", "") and "undefined" not in content,
            f"PASS: {filename} no None/undefined in output",
            f"FAIL: {filename} contains None or undefined (generation bug)",
        )

        # Check no empty sections (section with title but no content)
        empty_sections = re.findall(r'section-title">([^<]+)</h2>\s*</div>\s*<div class="(cards-grid|alumni-grid|events-grid|stats-grid|placement-dashboard|recruiters-grid|chapters-grid|giveback-grid|process-steps|sector-grid)"[^>]*>\s*</div>', content)
        check(
            len(empty_sections) == 0,
            f"PASS: {filename} no empty sections",
            f"FAIL: {filename} has {len(empty_sections)} empty sections: {empty_sections}",
        )

print(f"  → {len([p for p in passes if 'PASS' in p and 'balanced' in p]) + len([p for p in passes if 'PASS' in p and 'None' in p]) + len([p for p in passes if 'PASS' in p and 'empty' in p])} passed, {len([i for i in issues if 'unbalanced' in i[1] or 'None' in i[1] or 'undefined' in i[1] or 'empty' in i[1]])} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 5: Index.html Links Point to Correct Files
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 5: Index.html Links Point to Correct Files")
print("=" * 70)

index_path = os.path.join(SCRIPT_DIR, "index.html")
if os.path.exists(index_path):
    with open(index_path, "r") as f:
        index_content = f.read()

    # Extract all href links to .html files
    links = re.findall(r'href="([^"#]+\.html)"', index_content)
    unique_links = sorted(set(links))

    check(
        len(unique_links) == 21,
        f"PASS: index.html has {len(unique_links)} unique template links",
        f"FAIL: index.html has {len(unique_links)} unique template links (expected 21)",
    )

    for link in unique_links:
        link_path = os.path.join(SCRIPT_DIR, link)
        check(
            os.path.exists(link_path),
            f"PASS: index link '{link}' points to existing file",
            f"FAIL: index link '{link}' points to non-existent file",
        )

    # Check all 21 expected filenames are linked
    for story in STORIES:
        for industry in INDUSTRIES:
            expected_file = f"{story}__{industry}.html"
            check(
                expected_file in unique_links,
                f"PASS: index.html links to {expected_file}",
                f"FAIL: index.html does NOT link to {expected_file}",
            )
else:
    check(False, "", "FAIL: index.html does not exist", "CRITICAL")

print(f"  → {len([p for p in passes if 'PASS' in p and 'index' in p.lower()])} passed, {len([i for i in issues if 'index' in i[1].lower()])} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 6: Config JSON Matches Generated Output
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 6: Config JSON Matches Generated Output")
print("=" * 70)

# Verify config is valid JSON
check(
    config is not None,
    "PASS: template-config.json is valid JSON",
    "FAIL: template-config.json is not valid JSON",
)

# Verify all 3 stories in config
for story in STORIES:
    check(
        story in config["stories"],
        f"PASS: config has story '{story}'",
        f"FAIL: config missing story '{story}'",
    )

# Verify all 7 industries in config
for industry in INDUSTRIES:
    check(
        industry in config["industries"],
        f"PASS: config has industry '{industry}'",
        f"FAIL: config missing industry '{industry}'",
    )

# Verify each industry has required fields
for industry in INDUSTRIES:
    ind = config["industries"][industry]
    for field in ["name", "hero_message", "stats", "accreditation", "notable_alumni", "recruiters", "give_back", "visual", "unique_sections"]:
        check(
            field in ind,
            f"PASS: config industry '{industry}' has field '{field}'",
            f"FAIL: config industry '{industry}' missing field '{field}'",
        )

# Verify visual config has required fields
for industry in INDUSTRIES:
    vis = config["industries"][industry]["visual"]
    for field in ["theme", "primary", "primary_dark", "bg", "text", "border", "hero_bg", "font_heading", "font_body", "imagery_emoji", "card_radius"]:
        check(
            field in vis,
            f"PASS: config industry '{industry}' visual has '{field}'",
            f"FAIL: config industry '{industry}' visual missing '{field}'",
        )

# Verify stats have 4 items each
for industry in INDUSTRIES:
    stats = config["industries"][industry]["stats"]
    check(
        len(stats) == 4,
        f"PASS: config industry '{industry}' has 4 stats",
        f"FAIL: config industry '{industry}' has {len(stats)} stats (expected 4)",
    )

# Verify notable_alumni have 3 items each
for industry in INDUSTRIES:
    alumni = config["industries"][industry]["notable_alumni"]
    check(
        len(alumni) == 3,
        f"PASS: config industry '{industry}' has 3 notable alumni",
        f"FAIL: config industry '{industry}' has {len(alumni)} notable alumni (expected 3)",
    )

print(f"  → {len([p for p in passes if 'PASS' in p and 'config' in p.lower()])} passed, {len([i for i in issues if 'config' in i[1].lower()])} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 7: Engineering Review — CSS, Responsive, Accessibility
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 7: Engineering Review — CSS, Responsive, Accessibility")
print("=" * 70)

for story in STORIES:
    for industry in INDUSTRIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)
        if not os.path.exists(filepath):
            continue

        with open(filepath, "r") as f:
            content = f.read()

        # Has viewport meta tag (responsive)
        check(
            'name="viewport"' in content,
            f"PASS: {filename} has viewport meta tag",
            f"FAIL: {filename} missing viewport meta tag (not responsive)",
        )

        # Has @media query (responsive CSS)
        check(
            "@media" in content,
            f"PASS: {filename} has @media responsive CSS",
            f"FAIL: {filename} missing @media query (not responsive)",
        )

        # Has max-width: 1200px (container constraint)
        check(
            "max-width: 1200px" in content,
            f"PASS: {filename} has max-width container",
            f"FAIL: {filename} missing max-width container",
        )

        # Has CSS reset (* { margin: 0 })
        check(
            "* { margin: 0" in content,
            f"PASS: {filename} has CSS reset",
            f"FAIL: {filename} missing CSS reset",
        )

        # Has hover states
        check(
            ":hover" in content,
            f"PASS: {filename} has hover states",
            f"FAIL: {filename} missing hover states",
        )

        # Has transition/animation
        check(
            "transition" in content,
            f"PASS: {filename} has CSS transitions",
            f"FAIL: {filename} missing CSS transitions",
        )

        # Has lang attribute on html
        check(
            '<html lang="en">' in content,
            f"PASS: {filename} has lang attribute",
            f"FAIL: {filename} missing lang attribute on <html>",
        )

        # Has charset meta
        check(
            'charset="UTF-8"' in content,
            f"PASS: {filename} has charset meta",
            f"FAIL: {filename} missing charset meta",
        )

        # No inline style attributes that are too long (potential generation bug)
        inline_styles = re.findall(r'style="([^"]{200,})"', content)
        check(
            len(inline_styles) == 0,
            f"PASS: {filename} no excessively long inline styles",
            f"FAIL: {filename} has {len(inline_styles)} excessively long inline styles",
            "WARNING",
        )

        # Check for grid-template-columns (modern CSS grid)
        check(
            "grid-template-columns" in content,
            f"PASS: {filename} uses CSS grid",
            f"FAIL: {filename} missing CSS grid (layout may be broken)",
        )

print(f"  → {len([p for p in passes if 'PASS' in p and ('viewport' in p or 'media' in p or 'max-width' in p or 'reset' in p or 'hover' in p or 'transition' in p or 'lang' in p or 'charset' in p or 'inline' in p or 'grid' in p)])} passed, {len([i for i in issues if 'viewport' in i[1] or 'media' in i[1] or 'max-width' in i[1] or 'reset' in i[1] or 'hover' in i[1] or 'transition' in i[1] or 'lang' in i[1] or 'charset' in i[1] or 'inline' in i[1] or 'grid' in i[1]])} issues\n")


# ═══════════════════════════════════════════════════════════════
# AUDIT 8: Cross-Template Consistency
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("AUDIT 8: Cross-Template Consistency")
print("=" * 70)

# All files for the same story should have the same number of sections
section_counts = {}
for story in STORIES:
    counts = []
    for industry in INDUSTRIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)
        if not os.path.exists(filepath):
            continue
        with open(filepath, "r") as f:
            content = f.read()
        # Count section-title h2 elements
        count = len(re.findall(r'class="section-title"', content))
        counts.append((industry, count))

    section_counts[story] = counts

    # Check all industries for this story have the same section count
    unique_counts = set(c for _, c in counts)
    check(
        len(unique_counts) <= 2,  # allow ±1 variation due to unique sections
        f"PASS: {story} has consistent section counts across industries: {counts}",
        f"FAIL: {story} has inconsistent section counts: {counts}",
        "WARNING",
    )

# All files for the same industry should have the same primary color
for industry in INDUSTRIES:
    colors = set()
    for story in STORIES:
        filename = f"{story}__{industry}.html"
        filepath = os.path.join(SCRIPT_DIR, filename)
        if not os.path.exists(filepath):
            continue
        with open(filepath, "r") as f:
            content = f.read()
        expected_color = INDUSTRY_PRIMARY[industry]
        check(
            expected_color in content,
            f"PASS: {filename} uses industry color {expected_color}",
            f"FAIL: {filename} should use {expected_color} but it's missing",
        )

print(f"  → {len([p for p in passes if 'PASS' in p and ('consistent' in p or 'industry color' in p)])} passed, {len([i for i in issues if 'consistent' in i[1] or 'color' in i[1]])} issues\n")


# ═══════════════════════════════════════════════════════════════
# FINAL SUMMARY
# ═══════════════════════════════════════════════════════════════
print("=" * 70)
print("FINAL AUDIT SUMMARY")
print("=" * 70)

critical_issues = [i for i in issues if i[0] == "CRITICAL"]
high_issues = [i for i in issues if i[0] == "HIGH"]
warning_issues = [i for i in issues if i[0] == "WARNING"]

print(f"\nTotal PASS:  {len(passes)}")
print(f"Total FAIL:  {len(issues)}")
print(f"  CRITICAL:  {len(critical_issues)}")
print(f"  HIGH:      {len(high_issues)}")
print(f"  WARNING:   {len(warning_issues)}")

if critical_issues:
    print(f"\n{'─'*70}")
    print("CRITICAL ISSUES:")
    for sev, msg in critical_issues:
        print(f"  ❌ {msg}")

if high_issues:
    print(f"\n{'─'*70}")
    print("HIGH ISSUES:")
    for sev, msg in high_issues:
        print(f"  ⚠️  {msg}")

if warning_issues:
    print(f"\n{'─'*70}")
    print("WARNINGS:")
    for sev, msg in warning_issues:
        print(f"  ℹ️  {msg}")

if not issues:
    print(f"\n{'✅' * 3} ALL CHECKS PASSED — 21 TEMPLATES VERIFIED {'✅' * 3}")
else:
    print(f"\n{'─'*70}")
    print(f"AUDIT RESULT: {len(critical_issues)} critical, {len(high_issues)} high, {len(warning_issues)} warnings")

print(f"\n{'='*70}")
