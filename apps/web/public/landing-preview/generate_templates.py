#!/usr/bin/env python3
"""
Template Generator — 3 Stories × 7 Industries = 21 Variations
Reads template-config.json and generates all 21 HTML preview files.

Architecture:
  - 3 base stories (alumni_connect, placements, complete_campus) — each has different sections
  - 7 industries — each adapts content, visual style, tone, and unique sections
  - 21 total HTML files generated from 3 code paths + 1 config file
"""
import json, os, sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
CONFIG_PATH = os.path.join(SCRIPT_DIR, "template-config.json")
OUTPUT_DIR = SCRIPT_DIR

STORIES = ["alumni_connect", "placements", "complete_campus"]
INDUSTRIES = ["medical", "engineering", "management", "law", "design", "maritime", "university"]


def load_config():
    with open(CONFIG_PATH, "r") as f:
        return json.load(f)


def css_var(v, key, fallback=""):
    return v.get(key, fallback)


def generate_css(v, story_key):
    """Generate CSS from industry visual config."""
    theme = v["theme"]
    is_dark = theme == "dark"
    primary = v["primary"]
    primary_dark = v["primary_dark"]
    primary_light = v["primary_light"]
    bg = v["bg"]
    bg_alt = v["bg_alt"]
    text = v["text"]
    text_muted = v["text_muted"]
    border = v["border"]
    hero_bg = v["hero_bg"]
    font_heading = v["font_heading"]
    font_body = v["font_body"]
    radius = v["card_radius"]
    accent = v.get("accent", primary)

    return f"""
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  body {{ font-family: {font_body}; color: {text}; background: {bg}; }}

  /* Header */
  .header {{ position: sticky; top: 0; z-index: 100; background: {'rgba(15,23,42,0.9); backdrop-filter: blur(12px)' if is_dark else bg}; border-bottom: 1px solid {border}; {'box-shadow: 0 1px 3px rgba(0,0,0,0.05)' if not is_dark else ''}; }}
  .header-inner {{ max-width: 1200px; margin: 0 auto; padding: 0 24px; display: flex; align-items: center; justify-content: space-between; height: 64px; }}
  .brand {{ display: flex; align-items: center; gap: 12px; }}
  .brand-logo {{ width: 44px; height: 44px; border-radius: 10px; background: {primary}; display: flex; align-items: center; justify-content: center; color: #fff; font-weight: 700; font-size: 18px; }}
  .brand-name {{ font-weight: 700; font-size: 15px; {'color: #f1f5f9' if is_dark else ''}; }}
  .brand-sub {{ font-size: 11px; color: {text_muted}; }}
  .nav {{ display: flex; gap: 22px; }}
  .nav a {{ font-size: 14px; color: {text_muted}; text-decoration: none; font-weight: 500; }}
  .nav a:hover {{ color: {primary}; }}
  .header-cta {{ display: flex; gap: 12px; }}
  .btn {{ padding: 8px 20px; border-radius: 8px; font-size: 14px; font-weight: 600; cursor: pointer; border: none; transition: all 0.2s; text-decoration: none; display: inline-flex; align-items: center; }}
  .btn-ghost {{ background: transparent; color: {text_muted}; border: 1px solid {border}; }}
  .btn-ghost:hover {{ border-color: {primary}; color: {primary}; }}
  .btn-primary {{ background: {primary}; color: #fff; }}
  .btn-primary:hover {{ background: {primary_dark}; }}
  .btn-accent {{ background: {accent}; color: #fff; }}
  .btn-accent:hover {{ opacity: 0.9; }}

  /* Hero */
  .hero {{ padding: 64px 24px 48px; background: {hero_bg}; text-align: center; }}
  .hero-badge {{ display: inline-block; padding: 6px 16px; background: {primary_light}; color: {primary}; border-radius: 20px; font-size: 13px; font-weight: 600; margin-bottom: 20px; {'border: 1px solid ' + primary + '33' if is_dark else ''}; }}
  .hero h1 {{ font-size: 42px; font-weight: 800; margin-bottom: 14px; font-family: {font_heading}; {'color: #f1f5f9' if is_dark else ''}; }}
  .hero h1 .hl {{ color: {primary}; }}
  .hero p {{ font-size: 18px; color: {text_muted}; max-width: 650px; margin: 0 auto 28px; line-height: 1.6; }}
  .hero-ctas {{ display: flex; gap: 12px; justify-content: center; }}
  .btn-lg {{ padding: 12px 28px; font-size: 15px; }}

  /* Accreditation */
  .accred {{ background: {'#0f172a' if is_dark else '#1a1a2e'}; padding: 16px 24px; }}
  .accred-inner {{ max-width: 1200px; margin: 0 auto; display: flex; justify-content: center; gap: 36px; flex-wrap: wrap; }}
  .accred-item {{ color: #94a3b8; font-size: 12px; font-weight: 600; letter-spacing: 1px; }}
  .accred-item::before {{ content: '✓ '; color: {primary}; }}

  /* Stats */
  .stats {{ max-width: 1200px; margin: 0 auto; padding: 48px 24px; }}
  .stats-grid {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 24px; }}
  .stat-card {{ text-align: center; padding: 24px 16px; background: {bg_alt}; border-radius: {radius}; {'border: 1px solid ' + border if is_dark else 'border: 1px solid ' + border}; }}
  .stat-value {{ font-size: 36px; font-weight: 800; color: {primary}; }}
  .stat-label {{ font-size: 13px; color: {text_muted}; margin-top: 6px; }}

  /* Section common */
  .section {{ max-width: 1200px; margin: 0 auto; padding: 48px 24px; }}
  .section-bg {{ background: {bg_alt}; }}
  .section-bg .section {{ padding: 48px 24px; }}
  .section-header {{ display: flex; justify-content: space-between; align-items: center; margin-bottom: 28px; }}
  .section-title {{ font-size: 28px; font-weight: 800; font-family: {font_heading}; {'color: #f1f5f9' if is_dark else ''}; }}
  .section-link {{ font-size: 14px; color: {primary}; font-weight: 600; text-decoration: none; }}
  .section-link:hover {{ text-decoration: underline; }}

  /* Cards grid */
  .cards-grid {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; }}
  .card {{ background: {'transparent' if is_dark else '#fff'}; border: 1px solid {border}; border-radius: {radius}; overflow: hidden; transition: all 0.2s; }}
  .card:hover {{ {'border-color: ' + primary + '; transform: translateY(-2px)' if is_dark else 'box-shadow: 0 4px 16px rgba(0,0,0,0.08)'}; }}
  .card-img {{ height: 140px; display: flex; align-items: center; justify-content: center; font-size: 40px; background: {bg_alt}; }}
  .card-body {{ padding: 18px; }}
  .card-meta {{ font-size: 12px; color: {primary}; font-weight: 600; margin-bottom: 6px; }}
  .card-title {{ font-size: 15px; font-weight: 700; margin-bottom: 6px; line-height: 1.4; {'color: #f1f5f9' if is_dark else ''}; }}
  .card-excerpt {{ font-size: 13px; color: {text_muted}; line-height: 1.5; }}

  /* Alumni cards */
  .alumni-grid {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; }}
  .alumni-card {{ background: {bg_alt}; border: 1px solid {border}; border-radius: {radius}; padding: 24px; text-align: center; }}
  .alumni-avatar {{ width: 72px; height: 72px; border-radius: 50%; background: {primary}; display: flex; align-items: center; justify-content: center; font-size: 28px; margin: 0 auto 14px; }}
  .alumni-name {{ font-size: 16px; font-weight: 700; {'color: #f1f5f9' if is_dark else ''}; }}
  .alumni-title {{ font-size: 13px; color: {primary}; margin-top: 4px; }}
  .alumni-quote {{ font-size: 13px; color: {text_muted}; margin-top: 12px; font-style: italic; line-height: 1.5; }}

  /* Events */
  .events-grid {{ display: grid; grid-template-columns: repeat(3, 1fr); gap: 20px; }}
  .event-card {{ background: {'transparent' if is_dark else '#fff'}; border: 1px solid {border}; border-radius: {radius}; padding: 20px; display: flex; gap: 16px; }}
  .event-date {{ flex-shrink: 0; width: 56px; text-align: center; }}
  .event-day {{ font-size: 28px; font-weight: 800; color: {primary}; }}
  .event-month {{ font-size: 12px; color: {text_muted}; text-transform: uppercase; font-weight: 600; }}
  .event-info h4 {{ font-size: 15px; font-weight: 700; margin-bottom: 4px; {'color: #f1f5f9' if is_dark else ''}; }}
  .event-loc {{ font-size: 13px; color: {text_muted}; }}
  .event-tag {{ display: inline-block; margin-top: 8px; padding: 3px 8px; background: {primary_light}; color: {primary}; border-radius: 4px; font-size: 11px; font-weight: 600; }}

  /* Recruiters */
  .recruiters-grid {{ display: flex; flex-wrap: wrap; gap: 16px; }}
  .recruiter-badge {{ padding: 12px 24px; background: {bg_alt}; border: 1px solid {border}; border-radius: 8px; font-size: 14px; font-weight: 600; {'color: #f1f5f9' if is_dark else ''}; }}

  /* Process steps */
  .process-steps {{ display: grid; grid-template-columns: repeat(5, 1fr); gap: 16px; }}
  .process-step {{ text-align: center; }}
  .process-num {{ width: 40px; height: 40px; border-radius: 50%; background: {primary}; color: #fff; display: flex; align-items: center; justify-content: center; font-weight: 700; margin: 0 auto 10px; }}
  .process-label {{ font-size: 13px; font-weight: 600; {'color: #f1f5f9' if is_dark else ''}; }}

  /* Sector breakdown */
  .sector-grid {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; }}
  .sector-card {{ padding: 20px; background: {bg_alt}; border: 1px solid {border}; border-radius: {radius}; text-align: center; }}
  .sector-pct {{ font-size: 28px; font-weight: 800; color: {primary}; }}
  .sector-name {{ font-size: 13px; color: {text_muted}; margin-top: 4px; }}

  /* Mentorship */
  .mentor-banner {{ display: flex; gap: 32px; align-items: center; background: {bg_alt}; border: 1px solid {border}; border-radius: {radius}; padding: 32px; }}
  .mentor-icon {{ flex-shrink: 0; font-size: 48px; }}
  .mentor-text h3 {{ font-size: 22px; font-weight: 700; margin-bottom: 8px; {'color: #f1f5f9' if is_dark else ''}; }}
  .mentor-text p {{ font-size: 15px; color: {text_muted}; line-height: 1.6; }}

  /* Chapters */
  .chapters-grid {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 16px; }}
  .chapter-card {{ padding: 20px; background: {bg_alt}; border: 1px solid {border}; border-radius: {radius}; text-align: center; }}
  .chapter-emoji {{ font-size: 28px; margin-bottom: 8px; }}
  .chapter-name {{ font-size: 14px; font-weight: 700; {'color: #f1f5f9' if is_dark else ''}; }}
  .chapter-count {{ font-size: 12px; color: {text_muted}; margin-top: 4px; }}

  /* Give back */
  .giveback-grid {{ display: grid; grid-template-columns: repeat(2, 1fr); gap: 16px; }}
  .giveback-card {{ display: flex; gap: 16px; align-items: center; padding: 20px; background: {bg_alt}; border: 1px solid {border}; border-radius: {radius}; }}
  .giveback-icon {{ font-size: 28px; flex-shrink: 0; }}
  .giveback-text {{ font-size: 14px; font-weight: 600; {'color: #f1f5f9' if is_dark else ''}; }}

  /* Placement stats dashboard */
  .placement-dashboard {{ display: grid; grid-template-columns: repeat(4, 1fr); gap: 20px; }}
  .pd-card {{ padding: 28px 20px; background: {bg_alt}; border: 1px solid {border}; border-radius: {radius}; text-align: center; }}
  .pd-value {{ font-size: 42px; font-weight: 800; color: {primary}; }}
  .pd-label {{ font-size: 13px; color: {text_muted}; margin-top: 6px; }}

  /* Dual CTA */
  .dual-cta {{ display: flex; gap: 16px; justify-content: center; }}

  /* Footer */
  .footer {{ background: {'#0a0f1e' if is_dark else '#1a1a2e'}; color: #94a3b8; padding: 48px 24px 24px; }}
  .footer-inner {{ max-width: 1200px; margin: 0 auto; display: grid; grid-template-columns: 2fr 1fr 1fr 1fr; gap: 32px; }}
  .footer-brand {{ font-size: 18px; font-weight: 700; color: #fff; margin-bottom: 8px; }}
  .footer-desc {{ font-size: 13px; line-height: 1.6; }}
  .footer h4 {{ font-size: 14px; font-weight: 700; color: #fff; margin-bottom: 12px; }}
  .footer a {{ display: block; font-size: 13px; color: #94a3b8; text-decoration: none; margin-bottom: 8px; }}
  .footer a:hover {{ color: {primary}; }}
  .footer-bottom {{ max-width: 1200px; margin: 32px auto 0; padding-top: 20px; border-top: 1px solid #334155; font-size: 12px; text-align: center; }}

  /* Badge tag */
  .story-badge {{ display: inline-block; padding: 4px 12px; border-radius: 6px; font-size: 12px; font-weight: 600; margin-bottom: 12px; background: {primary_light}; color: {primary}; }}

  @media (max-width: 768px) {{
    .nav {{ display: none; }}
    .stats-grid, .cards-grid, .alumni-grid, .events-grid, .sector-grid, .chapters-grid {{ grid-template-columns: 1fr; }}
    .process-steps {{ grid-template-columns: repeat(2, 1fr); }}
    .placement-dashboard {{ grid-template-columns: repeat(2, 1fr); }}
    .footer-inner {{ grid-template-columns: 1fr; }}
    .hero h1 {{ font-size: 30px; }}
  }}
  """


def section_accreditation(industry):
    items = "".join(f'<span class="accred-item">{a}</span>' for a in industry["accreditation"])
    return f'<div class="accred"><div class="accred-inner">{items}</div></div>'


def section_stats(industry):
    cards = "".join(
        f'<div class="stat-card"><div class="stat-value">{s["value"]}</div><div class="stat-label">{s["label"]}</div></div>'
        for s in industry["stats"]
    )
    return f'<div class="stats"><div class="stats-grid">{cards}</div></div>'


def section_distinguished_alumni(industry):
    cards = "".join(
        f'<div class="alumni-card"><div class="alumni-avatar">{a["emoji"]}</div><div class="alumni-name">{a["name"]}</div><div class="alumni-title">{a["title"]}</div><div class="alumni-quote">"{a["quote"]}"</div></div>'
        for a in industry["notable_alumni"]
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Distinguished Alumni</h2><a class="section-link" href="#">View All →</a></div><div class="alumni-grid">{cards}</div></div>'


def section_events(industry):
    events = [
        {"day": "15", "month": "AUG", "title": "Annual Alumni Reunion 2026", "loc": "Main Campus", "tag": "Reunion"},
        {"day": "22", "month": "AUG", "title": "Industry Connect Webinar", "loc": "Virtual", "tag": "Webinar"},
        {"day": "05", "month": "SEP", "title": "Mentorship Kickoff", "loc": "Auditorium", "tag": "Mentorship"},
    ]
    cards = "".join(
        f'<div class="event-card"><div class="event-date"><div class="event-day">{e["day"]}</div><div class="event-month">{e["month"]}</div></div><div class="event-info"><h4>{e["title"]}</h4><div class="event-loc">{e["loc"]}</div><span class="event-tag">{e["tag"]}</span></div></div>'
        for e in events
    )
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Upcoming Events</h2><a class="section-link" href="#">View Calendar →</a></div><div class="events-grid">{cards}</div></div></div>'


def section_alumni_stories(industry):
    stories = [
        {"emoji": industry["visual"]["imagery_emoji"], "meta": "Alumni Story", "title": "From Campus to Global Leadership", "excerpt": "How our alumni community shaped a journey from first-year student to industry leader."},
        {"emoji": industry["visual"]["imagery_emoji"], "meta": "Alumni Story", "title": "Giving Back: The Mentorship Circle", "excerpt": "Senior alumni mentoring the next generation — building bridges across decades."},
        {"emoji": industry["visual"]["imagery_emoji"], "meta": "Alumni Story", "title": "The Network That Never Sleeps", "excerpt": "How our global alumni chapters create opportunities across 35+ countries."},
    ]
    cards = "".join(
        f'<div class="card"><div class="card-img">{s["emoji"]}</div><div class="card-body"><div class="card-meta">{s["meta"]}</div><div class="card-title">{s["title"]}</div><div class="card-excerpt">{s["excerpt"]}</div></div></div>'
        for s in stories
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Alumni Stories</h2><a class="section-link" href="#">Read More →</a></div><div class="cards-grid">{cards}</div></div>'


def section_mentorship(industry):
    return f'<div class="section"><div class="mentor-banner"><div class="mentor-icon">🤝</div><div class="mentor-text"><h3>Mentorship Program</h3><p>Give back by mentoring current students. Share your experience, guide careers, and shape the next generation. 300+ alumni already mentoring.</p></div><a class="btn btn-primary" href="#">Become a Mentor</a></div></div>'


def section_chapters(industry):
    chapters = [
        {"emoji": "🇺🇸", "name": "USA Chapter", "count": "1,200+ members"},
        {"emoji": "🇬🇧", "name": "UK Chapter", "count": "650+ members"},
        {"emoji": "🇮🇳", "name": "Bengaluru Chapter", "count": "2,800+ members"},
        {"emoji": "🇸🇬", "name": "Singapore Chapter", "count": "450+ members"},
        {"emoji": "🇦🇪", "name": "Dubai Chapter", "count": "580+ members"},
        {"emoji": "🇦🇺", "name": "Australia Chapter", "count": "320+ members"},
        {"emoji": "🇨🇦", "name": "Canada Chapter", "count": "410+ members"},
        {"emoji": "🌐", "name": "Virtual Chapter", "count": "3,500+ members"},
    ]
    cards = "".join(
        f'<div class="chapter-card"><div class="chapter-emoji">{c["emoji"]}</div><div class="chapter-name">{c["name"]}</div><div class="chapter-count">{c["count"]}</div></div>'
        for c in chapters
    )
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Chapters &amp; Communities</h2><a class="section-link" href="#">Find Your Chapter →</a></div><div class="chapters-grid">{cards}</div></div></div>'


def section_giving_back(industry):
    items = industry["give_back"]
    cards = "".join(
        f'<div class="giveback-card"><div class="giveback-icon">✨</div><div class="giveback-text">{item}</div></div>'
        for item in items
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Giving Back</h2><a class="section-link" href="#">Donate →</a></div><div class="giveback-grid">{cards}</div></div>'


def section_news(industry):
    news = [
        {"emoji": industry["visual"]["imagery_emoji"], "date": "Aug 5, 2026", "title": "Alumni Achievement Awards 2026 Announced", "excerpt": "12 alumni recognized for outstanding contributions in their fields."},
        {"emoji": industry["visual"]["imagery_emoji"], "date": "Jul 28, 2026", "title": "New Scholarship Fund Launches", "excerpt": "₹5 Crore fund established by alumni for underprivileged students."},
        {"emoji": industry["visual"]["imagery_emoji"], "date": "Jul 15, 2026", "title": "Global Alumni Meet — Registration Open", "excerpt": "Join 5,000+ alumni for the biggest reunion event of the year."},
    ]
    cards = "".join(
        f'<div class="card"><div class="card-img">{n["emoji"]}</div><div class="card-body"><div class="card-meta">{n["date"]}</div><div class="card-title">{n["title"]}</div><div class="card-excerpt">{n["excerpt"]}</div></div></div>'
        for n in news
    )
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">News &amp; Achievements</h2><a class="section-link" href="#">View All →</a></div><div class="cards-grid">{cards}</div></div></div>'


def section_placement_stats(industry):
    stats = [
        {"value": "₹1.2 Cr", "label": "Highest Package"},
        {"value": "₹19 LPA", "label": "Average Package"},
        {"value": "742", "label": "Companies Visited"},
        {"value": "10,071", "label": "Offers Made"},
    ]
    cards = "".join(
        f'<div class="pd-card"><div class="pd-value">{s["value"]}</div><div class="pd-label">{s["label"]}</div></div>'
        for s in stats
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Placement Statistics</h2><a class="section-link" href="#">Download Report →</a></div><div class="placement-dashboard">{cards}</div></div>'


def section_top_recruiters(industry):
    badges = "".join(f'<div class="recruiter-badge">{r}</div>' for r in industry["recruiters"])
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Top Recruiters</h2></div><div class="recruiters-grid">{badges}</div></div></div>'


def section_placement_process(industry):
    steps = [
        "Registration", "Pre-Placement Talk", "Aptitude Test", "Interviews", "Offer"
    ]
    cards = "".join(
        f'<div class="process-step"><div class="process-num">{i+1}</div><div class="process-label">{s}</div></div>'
        for i, s in enumerate(steps)
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Placement Process</h2></div><div class="process-steps">{cards}</div></div>'


def section_success_stories(industry):
    stories = [
        {"emoji": industry["visual"]["imagery_emoji"], "meta": "₹45 LPA — Google", "title": "From Classroom to Google HQ", "excerpt": "Placed at Google as SDE-2. The placement cell made it possible."},
        {"emoji": industry["visual"]["imagery_emoji"], "meta": "₹38 LPA — Microsoft", "title": "Dream Offer at Microsoft", "excerpt": "Three rounds, one offer, a lifetime opportunity. Here's the story."},
        {"emoji": industry["visual"]["imagery_emoji"], "meta": "₹1.2 Cr — Atlassian", "title": "International Placement at Atlassian", "excerpt": "From a tier-2 city to Sydney, Australia. The placement cell's global reach."},
    ]
    cards = "".join(
        f'<div class="card"><div class="card-img">{s["emoji"]}</div><div class="card-body"><div class="card-meta">{s["meta"]}</div><div class="card-title">{s["title"]}</div><div class="card-excerpt">{s["excerpt"]}</div></div></div>'
        for s in stories
    )
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Success Stories</h2><a class="section-link" href="#">Read All →</a></div><div class="cards-grid">{cards}</div></div></div>'


def section_sector_breakdown(industry):
    sectors = [
        {"pct": "50%", "name": "IT / Software"},
        {"pct": "16%", "name": "Analytics"},
        {"pct": "7%", "name": "Banking & Finance"},
        {"pct": "6%", "name": "Core Engineering"},
    ]
    cards = "".join(
        f'<div class="sector-card"><div class="sector-pct">{s["pct"]}</div><div class="sector-name">{s["name"]}</div></div>'
        for s in sectors
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Sector-wise Breakdown</h2></div><div class="sector-grid">{cards}</div></div>'


def section_active_jobs(industry):
    jobs = [
        {"title": "Software Engineer — Google", "meta": "₹45 LPA", "deadline": "Aug 20"},
        {"title": "Data Analyst — Amazon", "meta": "₹28 LPA", "deadline": "Aug 22"},
        {"title": "Product Manager — Microsoft", "meta": "₹38 LPA", "deadline": "Aug 25"},
        {"title": "Consultant — Deloitte", "meta": "₹22 LPA", "deadline": "Sep 01"},
        {"title": "SDE — Adobe", "meta": "₹32 LPA", "deadline": "Sep 05"},
        {"title": "Analyst — Goldman Sachs", "meta": "₹35 LPA", "deadline": "Sep 10"},
    ]
    cards = "".join(
        f'<div class="card"><div class="card-body"><div class="card-meta">Deadline: {j["deadline"]}</div><div class="card-title">{j["title"]}</div><div class="card-excerpt">Package: {j["meta"]}</div></div></div>'
        for j in jobs
    )
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Active Job Openings</h2><a class="section-link" href="#">View All Jobs →</a></div><div class="cards-grid">{cards}</div></div></div>'


def section_for_recruiters(industry):
    return f'<div class="section"><div class="mentor-banner"><div class="mentor-icon">🏢</div><div class="mentor-text"><h3>For Recruiters</h3><p>Hire from our talent pool of 10,000+ students. Access resumes, schedule interviews, and manage the entire placement process online.</p></div><a class="btn btn-primary" href="#">Register as Recruiter</a></div></div>'


def section_for_students(industry):
    return f'<div class="section-bg"><div class="section"><div class="mentor-banner"><div class="mentor-icon">🎓</div><div class="mentor-text"><h3>For Students</h3><p>Register for placements, build your resume, track upcoming drives, and access preparation resources all in one place.</p></div><a class="btn btn-primary" href="#">Student Portal</a></div></div></div>'


def section_placement_reports(industry):
    reports = [
        {"emoji": "📊", "meta": "2025-26", "title": "Annual Placement Report", "excerpt": "Complete placement statistics, recruiter data, and sector analysis."},
        {"emoji": "📊", "meta": "2024-25", "title": "Previous Year Report", "excerpt": "Historical placement data for trend analysis and comparison."},
        {"emoji": "📊", "meta": "Sector Report", "title": "Industry-wise Breakdown", "excerpt": "Detailed analysis of placement trends across sectors."},
    ]
    cards = "".join(
        f'<div class="card"><div class="card-img">{r["emoji"]}</div><div class="card-body"><div class="card-meta">{r["meta"]}</div><div class="card-title">{r["title"]}</div><div class="card-excerpt">{r["excerpt"]}</div></div></div>'
        for r in reports
    )
    return f'<div class="section"><div class="section-header"><h2 class="section-title">Placement Reports</h2></div><div class="cards-grid">{cards}</div></div>'


def section_institution_overview(industry, story):
    return f'<div class="section"><div class="mentor-banner"><div class="mentor-icon">{industry["visual"]["imagery_emoji"]}</div><div class="mentor-text"><h3>Institution Overview</h3><p>{story["narrative"]} Our alumni and placement strength together create a virtuous cycle of success — graduates who give back, students who achieve, and industry partners who return year after year.</p></div></div></div>'


def section_placement_highlights(industry):
    stats = [
        {"value": "₹1.2 Cr", "label": "Highest Package"},
        {"value": "₹19 LPA", "label": "Average Package"},
        {"value": "742", "label": "Companies"},
        {"value": "92%", "label": "Placement Rate"},
    ]
    cards = "".join(
        f'<div class="pd-card"><div class="pd-value">{s["value"]}</div><div class="pd-label">{s["label"]}</div></div>'
        for s in stats
    )
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Placement Highlights</h2><a class="section-link" href="#">Full Report →</a></div><div class="placement-dashboard">{cards}</div></div></div>'


def section_alumni_student_mentorship(industry):
    return f'<div class="section"><div class="mentor-banner"><div class="mentor-icon">🤝</div><div class="mentor-text"><h3>Alumni-Student Mentorship</h3><p>The bridge between past and future. 300+ senior alumni mentoring current students for careers, guiding them through industry transitions, and opening doors to opportunities.</p></div><a class="btn btn-primary" href="#">Join Mentorship</a></div></div>'


def section_industry_partnerships(industry):
    badges = "".join(f'<div class="recruiter-badge">{r}</div>' for r in industry["recruiters"][:8])
    return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">Industry Partnerships</h2></div><div class="recruiters-grid">{badges}</div></div></div>'


def section_dual_registration(industry, story):
    muted = industry["visual"]["text_muted"]
    return f'<div class="section" style="text-align:center; padding: 64px 24px;"><h2 class="section-title" style="margin-bottom: 16px;">Join Our Community</h2><p style="font-size: 18px; color: {muted}; margin-bottom: 28px;">Whether you\'re an alumni looking to reconnect or a student seeking placements, we have a place for you.</p><div class="dual-cta"><a class="btn btn-primary btn-lg" href="#">Join as Alumni</a><a class="btn btn-accent btn-lg" href="#">Register for Placements</a></div></div>'


def section_unique(industry, section_key):
    """Render industry-specific unique sections."""
    unique = industry.get("unique_sections", {})
    if section_key == "research_publications" and "research_publications" in unique:
        data = unique["research_publications"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2><a class="section-link" href="#">View All →</a></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "hospital_partnerships" and "hospital_partnerships" in unique:
        data = unique["hospital_partnerships"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">🏥</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    if section_key == "startups_patents" and "startups_patents" in unique:
        data = unique["startups_patents"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2><a class="section-link" href="#">View All →</a></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "innovation_lab" and "innovation_lab" in unique:
        data = unique["innovation_lab"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">🔬</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    if section_key == "leadership_council" and "leadership_council" in unique:
        data = unique["leadership_council"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "entrepreneurship_network" and "entrepreneurship_network" in unique:
        data = unique["entrepreneurship_network"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">🚀</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    if section_key == "pro_bono_legal_aid" and "pro_bono_legal_aid" in unique:
        data = unique["pro_bono_legal_aid"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "judicial_appointments" and "judicial_appointments" in unique:
        data = unique["judicial_appointments"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">⚖️</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    if section_key == "portfolio_showcase" and "portfolio_showcase" in unique:
        data = unique["portfolio_showcase"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2><a class="section-link" href="#">View Gallery →</a></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "design_awards" and "design_awards" in unique:
        data = unique["design_awards"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">🏆</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    if section_key == "global_fleet_map" and "global_fleet_map" in unique:
        data = unique["global_fleet_map"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "maritime_partnerships" and "maritime_partnerships" in unique:
        data = unique["maritime_partnerships"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">🚢</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    if section_key == "department_spotlight" and "department_spotlight" in unique:
        data = unique["department_spotlight"]
        cards = "".join(
            f'<div class="card"><div class="card-img">{item["emoji"]}</div><div class="card-body"><div class="card-meta">{item["meta"]}</div><div class="card-title">{item["title"]}</div></div></div>'
            for item in data["items"]
        )
        return f'<div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2><a class="section-link" href="#">Explore Departments →</a></div><div class="cards-grid">{cards}</div></div>'

    if section_key == "campus_heritage" and "campus_heritage" in unique:
        data = unique["campus_heritage"]
        cards = "".join(
            f'<div class="chapter-card"><div class="chapter-emoji">🏛️</div><div class="chapter-name">{item["name"]}</div><div class="chapter-count">{item["count"]}</div></div>'
            for item in data["items"]
        )
        return f'<div class="section-bg"><div class="section"><div class="section-header"><h2 class="section-title">{data["title"]}</h2></div><div class="chapters-grid">{cards}</div></div></div>'

    return ""


def section_footer(industry, story):
    return f'''<div class="footer"><div class="footer-inner">
  <div><div class="footer-brand">ForgeCircle</div><div class="footer-desc">The alumni and placement platform for {industry["name"].lower()} institutions. Connecting past, present, and future.</div></div>
  <div><h4>Alumni</h4><a href="#">Directory</a><a href="#">Events</a><a href="#">Chapters</a><a href="#">Mentorship</a></div>
  <div><h4>Students</h4><a href="#">Placements</a><a href="#">Jobs</a><a href="#">Resume Builder</a><a href="#">Calendar</a></div>
  <div><h4>Recruiters</h4><a href="#">Register</a><a href="#">Talent Pool</a><a href="#">Schedule Drive</a><a href="#">Reports</a></div>
  </div><div class="footer-bottom">© 2026 ForgeCircle. {story["name"]} template — {industry["name"]} adaptation. Powered by ForgeCircle.</div></div>'''


# Section renderer dispatch
SECTION_RENDERERS = {
    "hero": None,  # handled specially
    "accreditation": lambda i, s: section_accreditation(i),
    "stats": lambda i, s: section_stats(i),
    "distinguished_alumni": lambda i, s: section_distinguished_alumni(i),
    "events": lambda i, s: section_events(i),
    "alumni_stories": lambda i, s: section_alumni_stories(i),
    "mentorship": lambda i, s: section_mentorship(i),
    "chapters": lambda i, s: section_chapters(i),
    "giving_back": lambda i, s: section_giving_back(i),
    "news": lambda i, s: section_news(i),
    "placement_stats": lambda i, s: section_placement_stats(i),
    "top_recruiters": lambda i, s: section_top_recruiters(i),
    "placement_process": lambda i, s: section_placement_process(i),
    "success_stories": lambda i, s: section_success_stories(i),
    "sector_breakdown": lambda i, s: section_sector_breakdown(i),
    "active_jobs": lambda i, s: section_active_jobs(i),
    "for_recruiters": lambda i, s: section_for_recruiters(i),
    "for_students": lambda i, s: section_for_students(i),
    "placement_reports": lambda i, s: section_placement_reports(i),
    "institution_overview": lambda i, s: section_institution_overview(i, s),
    "placement_highlights": lambda i, s: section_placement_highlights(i),
    "alumni_student_mentorship": lambda i, s: section_alumni_student_mentorship(i),
    "industry_partnerships": lambda i, s: section_industry_partnerships(i),
    "dual_registration": lambda i, s: section_dual_registration(i, s),
    "footer": lambda i, s: section_footer(i, s),
    # Industry-specific unique sections
    "research_publications": lambda i, s: section_unique(i, "research_publications"),
    "hospital_partnerships": lambda i, s: section_unique(i, "hospital_partnerships"),
    "startups_patents": lambda i, s: section_unique(i, "startups_patents"),
    "innovation_lab": lambda i, s: section_unique(i, "innovation_lab"),
    "leadership_council": lambda i, s: section_unique(i, "leadership_council"),
    "entrepreneurship_network": lambda i, s: section_unique(i, "entrepreneurship_network"),
    "pro_bono_legal_aid": lambda i, s: section_unique(i, "pro_bono_legal_aid"),
    "judicial_appointments": lambda i, s: section_unique(i, "judicial_appointments"),
    "portfolio_showcase": lambda i, s: section_unique(i, "portfolio_showcase"),
    "design_awards": lambda i, s: section_unique(i, "design_awards"),
    "global_fleet_map": lambda i, s: section_unique(i, "global_fleet_map"),
    "maritime_partnerships": lambda i, s: section_unique(i, "maritime_partnerships"),
    "department_spotlight": lambda i, s: section_unique(i, "department_spotlight"),
    "campus_heritage": lambda i, s: section_unique(i, "campus_heritage"),
}


def get_industry_unique_sections(industry_key):
    """Return the unique section keys for a given industry."""
    mapping = {
        "medical": ["research_publications", "hospital_partnerships"],
        "engineering": ["startups_patents", "innovation_lab"],
        "management": ["leadership_council", "entrepreneurship_network"],
        "law": ["pro_bono_legal_aid", "judicial_appointments"],
        "design": ["portfolio_showcase", "design_awards"],
        "maritime": ["global_fleet_map", "maritime_partnerships"],
        "university": ["department_spotlight", "campus_heritage"],
    }
    return mapping.get(industry_key, [])


def generate_hero(story, industry):
    v = industry["visual"]
    is_dark = v["theme"] == "dark"
    primary = v["primary"]

    if story["sections"][0] == "hero":
        # Story-specific hero
        if "alumni_connect" in story.get("_key", ""):
            hero_h1 = f'{industry["hero_message"]}'
            hero_sub = f'{industry["hero_subtext"]}'
            ctas = f'<a class="btn btn-primary btn-lg" href="#">{story["primary_cta"]}</a><a class="btn btn-ghost btn-lg" href="#">{story["secondary_cta"]}</a>'
        elif "placements" in story.get("_key", ""):
            hero_h1 = f'{industry["hero_message"]}'
            hero_sub = f'₹19 LPA Average | 742 Companies | 10,000+ Offers — {industry["hero_subtext"]}'
            ctas = f'<a class="btn btn-primary btn-lg" href="#">{story["primary_cta"]}</a><a class="btn btn-ghost btn-lg" href="#">{story["secondary_cta"]}</a>'
        else:  # complete_campus
            hero_h1 = f'Where Legacy Meets Opportunity'
            hero_sub = f'{industry["hero_message"]} — {industry["hero_subtext"]}'
            ctas = f'<a class="btn btn-primary btn-lg" href="#">{story["primary_cta"]}</a><a class="btn btn-accent btn-lg" href="#">{story["secondary_cta"]}</a>'

        return f'''<div class="hero">
  <span class="hero-badge">{story["name"]} — {story["tagline"]}</span>
  <h1>{hero_h1}</h1>
  <p>{hero_sub}</p>
  <div class="hero-ctas">{ctas}</div>
</div>'''
    return ""


def generate_page(story_key, industry_key, config):
    story = config["stories"][story_key].copy()
    story["_key"] = story_key
    industry = config["industries"][industry_key]
    v = industry["visual"]

    # Build sections list — add industry-specific unique sections after stats
    sections = story["sections"].copy()

    # Insert unique sections after the stats section (position 3, after accreditation)
    unique_sections = get_industry_unique_sections(industry_key)
    if unique_sections:
        # Insert after "stats" or "placement_stats"
        insert_after = "stats" if "stats" in sections else "placement_stats"
        if insert_after in sections:
            idx = sections.index(insert_after) + 1
            for us in reversed(unique_sections):
                sections.insert(idx, us)

    # Generate CSS
    css = generate_css(v, story_key)

    # Generate hero
    hero_html = generate_hero(story, industry)

    # Generate all sections
    body_parts = [hero_html]
    for section_key in sections:
        if section_key == "hero":
            continue  # already rendered
        renderer = SECTION_RENDERERS.get(section_key)
        if renderer:
            html = renderer(industry, story)
            if html:
                body_parts.append(html)

    body = "\n".join(body_parts)

    # Page title
    page_title = f'{story["name"]} — {industry["name"]} | ForgeCircle'

    html = f'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>{page_title}</title>
<style>{css}</style>
</head>
<body>
{body}
</body>
</html>'''

    return html


def main():
    config = load_config()
    generated = []

    for story_key in STORIES:
        for industry_key in INDUSTRIES:
            html = generate_page(story_key, industry_key, config)
            filename = f"{story_key}__{industry_key}.html"
            filepath = os.path.join(OUTPUT_DIR, filename)
            with open(filepath, "w") as f:
                f.write(html)
            size = os.path.getsize(filepath)
            generated.append((filename, size))
            print(f"  ✓ {filename} ({size:,} bytes)")

    print(f"\n✅ Generated {len(generated)} HTML files")
    return generated


if __name__ == "__main__":
    main()
