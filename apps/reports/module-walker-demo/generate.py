#!/usr/bin/env python3
"""Generate an interactive Module Walker browser demo from the markdown report."""

import re
import html
from pathlib import Path
from datetime import datetime
import markdown

REPO = Path("/Users/ashwin/Desktop/AI Projects/ForgeCircle")
MD_PATH = REPO / "reports" / "MODULE_WALKER_REPORT.md"
OUT_DIR = REPO / "apps" / "reports" / "module-walker-demo"
OUT_HTML = OUT_DIR / "index.html"


def slugify(text: str) -> str:
    s = re.sub(r"[^\w\s-]", "", text).strip().lower()
    return re.sub(r"[\s-]+", "-", s)


def parse_md_table(md: str, heading: str) -> list[dict]:
    """Find the first markdown table appearing after a heading and parse it."""
    lines = md.splitlines()
    start = -1
    for i, line in enumerate(lines):
        if heading in line:
            start = i
            break
    if start == -1:
        return []

    # advance to first table row
    j = start + 1
    while j < len(lines) and not lines[j].strip().startswith("|"):
        j += 1

    table_lines = []
    while j < len(lines) and lines[j].strip().startswith("|"):
        table_lines.append(lines[j])
        j += 1

    if len(table_lines) < 3:
        return []

    def split_row(line: str) -> list[str]:
        parts = line.split("|")[1:-1]
        return [p.strip() for p in parts]

    headers = split_row(table_lines[0])
    rows = []
    for line in table_lines[2:]:
        cells = split_row(line)
        if not any(cells):
            continue
        while len(cells) < len(headers):
            cells.append("")
        rows.append(dict(zip(headers, cells[: len(headers)])))
    return rows


def parse_all_tables(md: str) -> dict[str, list[dict]]:
    """Parse every markdown table keyed by its preceding H3 heading."""
    tables = {}
    lines = md.splitlines()
    current_heading = None
    table_lines = []
    in_table = False

    for line in lines:
        if line.startswith("### "):
            current_heading = line.replace("### ", "").strip()
            in_table = False
            table_lines = []
        if line.strip().startswith("|"):
            if not in_table:
                in_table = True
                table_lines = []
            table_lines.append(line)
        else:
            if in_table and table_lines:
                # close table
                rows = _rows_from_lines(table_lines)
                if rows and current_heading:
                    tables[current_heading] = rows
                table_lines = []
                in_table = False

    if in_table and table_lines and current_heading:
        rows = _rows_from_lines(table_lines)
        if rows:
            tables[current_heading] = rows
    return tables


def _rows_from_lines(table_lines: list[str]) -> list[dict]:
    def split_row(line: str) -> list[str]:
        return [p.strip() for p in line.split("|")[1:-1]]

    if len(table_lines) < 3:
        return []
    headers = split_row(table_lines[0])
    rows = []
    for line in table_lines[2:]:
        cells = split_row(line)
        if not any(cells):
            continue
        while len(cells) < len(headers):
            cells.append("")
        rows.append(dict(zip(headers, cells[: len(headers)])))
    return rows


def split_into_sections(md: str) -> list[tuple[str, str]]:
    """Split markdown into top-level ## sections. Returns list of (heading, body)."""
    pattern = re.compile(r"(?m)^## ", re.MULTILINE)
    parts = pattern.split(md)
    if not parts:
        return []
    sections = []
    # parts[0] is content before first ## (e.g. title + metadata)
    if parts[0].strip():
        sections.append(("Overview", parts[0].strip()))
    for part in parts[1:]:
        lines = part.splitlines()
        heading = lines[0].strip()
        body = "\n".join(lines[1:]).strip()
        sections.append((heading, body))
    return sections


def extract_stats(md: str, layer_rows: list[dict], dep_rows: list[dict]) -> dict:
    stats = {}
    # numeric stats via regex
    patterns = {
        "tables": r"(\d+)\s+tables",
        "rls_policies": r"(\d+)\s+RLS\s+policies",
        "rpc_functions": r"(\d+)\s+RPCs?",
        "rpc": r"(\d+)\s+RPC\s+functions",
        "edge_functions": r"(\d+)\s+edge\s+functions",
        "triggers": r"(\d+)\s+triggers",
        "unit_tests": r"(\d+)\s+unit\s+tests",
        "e2e_specs": r"(\d+)\s+E2E\s+specs",
        "k6_tests": r"(\d+)\s+k6\s+load\s+tests",
        "android_routes": r"(\d+)\+?\s+routes",
    }
    for key, pat in patterns.items():
        m = re.search(pat, md, re.I)
        if m:
            stats[key] = int(m.group(1))

    present = partial = absent = 0
    for row in layer_rows:
        status = row.get("Present?", "").strip().lower()
        if status == "present":
            present += 1
        elif status == "partial":
            partial += 1
        elif status == "absent":
            absent += 1
    stats["layers_present"] = present
    stats["layers_partial"] = partial
    stats["layers_absent"] = absent
    stats["layers_total"] = present + partial + absent
    stats["modules_count"] = len(dep_rows)
    return stats


def build_mermaid_graph(dep_rows: list[dict]) -> str:
    """Convert dependency table into a Mermaid flowchart."""
    lines = ["graph LR"]
    for row in dep_rows:
        module = slugify(row.get("Feature Module", ""))
        label = row.get("Feature Module", "").replace("_", " ")
        if not module:
            continue
        lines.append(f'  {module}("{label}")')
        requires = [r.strip() for r in row.get("Requires", "").split(",") if r.strip() and r.strip() != "—"]
        for req in requires:
            req_key = slugify(req)
            lines.append(f'  {req_key} -->|requires| {module}')
        recommends = [r.strip() for r in row.get("Recommends", "").split(",") if r.strip() and r.strip() != "—"]
        for rec in recommends:
            rec_key = slugify(rec)
            lines.append(f'  {rec_key} -.->|recommends| {module}')

    # define nodes that only appear as dependencies
    all_nodes = set()
    for line in lines[1:]:
        if " -->" in line or " -.->" in line:
            parts = line.split(" -->")[0].split(" -.")[0].strip()
            all_nodes.add(parts)
    # ensure labels for dependency-only nodes
    labels = {slugify(row.get("Feature Module", "")): row.get("Feature Module", "").replace("_", " ") for row in dep_rows}
    for node in all_nodes:
        if node not in [l.split("(")[1].split(")")[1] if "(" in l else None for l in lines[1:]]:
            label = labels.get(node, node.replace("_", " "))
            lines.append(f'  {node}("{label}")')
    return "\n".join(lines)


def render_section_body(body: str) -> str:
    """Render markdown body to HTML."""
    return markdown.markdown(body, extensions=["tables", "fenced_code"])


def build_html(md: str) -> str:
    sections = split_into_sections(md)
    layer_rows = parse_md_table(md, "30-Layer Inventory")
    dep_rows = parse_md_table(md, "Feature Module Dependency Graph")
    stats = extract_stats(md, layer_rows, dep_rows)

    graph = build_mermaid_graph(dep_rows)

    title = "ForgeCircle Module Walker Demo"

    html_parts = []
    html_parts.append("<!DOCTYPE html>")
    html_parts.append('<html lang="en" class="scroll-smooth">')
    html_parts.append("<head>")
    html_parts.append(f"  <meta charset=\"UTF-8\">")
    html_parts.append(f"  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">")
    html_parts.append(f"  <title>{html.escape(title)}</title>")
    html_parts.append('  <script src="https://cdn.tailwindcss.com"></script>')
    html_parts.append('  <script src="https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.min.js"></script>')
    html_parts.append("  <style>")
    html_parts.append("""
    body { font-family: ui-sans-serif, system-ui, -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
    .tab-active { background-color: #0f172a; color: white; }
    .tab-inactive { background-color: #f1f5f9; color: #334155; }
    .tab-inactive:hover { background-color: #e2e8f0; }
    .badge-present { background-color: #dcfce7; color: #166534; }
    .badge-partial { background-color: #fef9c3; color: #854d0e; }
    .badge-absent { background-color: #fee2e2; color: #991b1b; }
    .prose h1, .prose h2, .prose h3 { font-weight: 700; margin-top: 1.5rem; margin-bottom: .5rem; }
    .prose p { margin-bottom: .75rem; }
    .prose table { width: 100%; border-collapse: collapse; font-size: .875rem; }
    .prose th { background-color: #f8fafc; text-align: left; padding: .5rem; border: 1px solid #e2e8f0; }
    .prose td { padding: .5rem; border: 1px solid #e2e8f0; vertical-align: top; }
    .prose ul { list-style: disc; padding-left: 1.25rem; margin-bottom: .75rem; }
    .prose code { background: #f1f5f9; padding: .125rem .25rem; border-radius: .25rem; font-size: .875rem; }
    .mermaid { background: transparent; }
    """)
    html_parts.append("  </style>")
    html_parts.append("</head>")
    html_parts.append('<body class="bg-slate-50 text-slate-800">')

    # Header
    html_parts.append('  <header class="bg-slate-900 text-white sticky top-0 z-50 shadow">')
    html_parts.append('    <div class="max-w-7xl mx-auto px-4 py-4 flex flex-col md:flex-row md:items-center justify-between gap-3">')
    html_parts.append('      <div>')
    html_parts.append(f'        <h1 class="text-xl font-bold tracking-tight">{html.escape(title)}</h1>')
    html_parts.append(f'        <p class="text-xs text-slate-400">Generated {datetime.now().isoformat()[:19]} &bull; {html.escape(str(MD_PATH))}</p>')
    html_parts.append('      </div>')
    html_parts.append('      <div class="flex items-center gap-2">')
    html_parts.append('        <input id="searchInput" type="text" placeholder="Search report..." class="px-3 py-1.5 text-sm rounded-md text-slate-900 border-0 focus:ring-2 focus:ring-sky-500 outline-none w-full md:w-64">')
    html_parts.append('      </div>')
    html_parts.append('    </div>')
    html_parts.append('  </header>')

    # Main
    html_parts.append('  <main class="max-w-7xl mx-auto px-4 py-6">')

    # KPI cards
    html_parts.append('    <section id="overview" class="mb-8">')
    html_parts.append('      <div class="grid grid-cols-2 md:grid-cols-4 lg:grid-cols-6 gap-3 mb-6">')

    def card(label: str, value, color_class: str = "bg-white"):
        val = str(value) if value is not None else "—"
        html_parts.append(f'        <div class="{color_class} border border-slate-200 rounded-lg p-4 shadow-sm">')
        html_parts.append(f'          <div class="text-2xl font-bold text-slate-900">{html.escape(val)}</div>')
        html_parts.append(f'          <div class="text-xs text-slate-500 uppercase tracking-wide">{html.escape(label)}</div>')
        html_parts.append('        </div>')

    card("Layers", stats.get("layers_total", 30))
    card("Present", stats.get("layers_present", 0), "bg-emerald-50 border-emerald-200")
    card("Partial", stats.get("layers_partial", 0), "bg-amber-50 border-amber-200")
    card("Absent", stats.get("layers_absent", 0), "bg-rose-50 border-rose-200")
    card("Modules", stats.get("modules_count", 0))
    card("Tables", stats.get("tables", "—"))
    card("RLS Policies", stats.get("rls_policies", "—"))
    card("RPC Functions", stats.get("rpc_functions", stats.get("rpc", "—")))
    card("Edge Functions", stats.get("edge_functions", "—"))
    card("E2E Specs", stats.get("e2e_specs", "—"))
    card("Unit Tests", stats.get("unit_tests", "—"))
    card("Triggers", stats.get("triggers", "—"))
    html_parts.append('      </div>')

    # Dependency graph
    html_parts.append('      <div class="bg-white border border-slate-200 rounded-lg p-4 shadow-sm mb-6">')
    html_parts.append('        <h2 class="text-lg font-semibold mb-2">Feature Module Dependency Graph</h2>')
    html_parts.append('        <p class="text-sm text-slate-600 mb-3">Solid arrows = requires; dashed arrows = recommends.</p>')
    html_parts.append(f'        <div class="mermaid">{html.escape(graph)}</div>')
    html_parts.append('      </div>')
    html_parts.append('    </section>')

    # Tabs
    html_parts.append('    <nav class="flex flex-wrap gap-2 mb-4" id="tabBar">')
    html_parts.append('      <button data-target="overview" class="tab-active px-4 py-2 rounded-full text-sm font-medium transition">Overview</button>')
    for heading, _ in sections:
        if heading == "Overview":
            continue
        sid = slugify(heading)
        html_parts.append(f'      <button data-target="{sid}" class="tab-inactive px-4 py-2 rounded-full text-sm font-medium transition">{html.escape(heading)}</button>')
    html_parts.append('    </nav>')

    # Tab content
    html_parts.append('    <div id="tabContent">')

    # overview content (already shown above as cards, include first markdown section too)
    first_heading, first_body = sections[0] if sections else ("", "")
    rendered_first = render_section_body(first_body)
    html_parts.append(f'    <section data-tab="overview" class="prose max-w-none">{rendered_first}</section>')

    for heading, body in sections[1:]:
        sid = slugify(heading)
        rendered = render_section_body(body)
        html_parts.append(f'    <section data-tab="{sid}" class="prose max-w-none hidden">{rendered}</section>')

    html_parts.append('    </div>')
    html_parts.append('  </main>')

    # Footer
    html_parts.append('  <footer class="max-w-7xl mx-auto px-4 py-6 text-center text-xs text-slate-500">')
    html_parts.append('    <p>Module Walker Demo &bull; ForgeCircle &bull; Discovery Mode Only &bull; No edits or deploy</p>')
    html_parts.append('  </footer>')

    # Scripts
    html_parts.append('  <script>')
    html_parts.append("""
    mermaid.initialize({ startOnLoad: false, theme: 'neutral' });

    const tabs = document.querySelectorAll('#tabBar button');
    const sections = document.querySelectorAll('#tabContent > section');

    function showTab(target) {
      sections.forEach(s => {
        if (s.dataset.tab === target) {
          s.classList.remove('hidden');
        } else {
          s.classList.add('hidden');
        }
      });
      tabs.forEach(b => {
        if (b.dataset.target === target) {
          b.classList.remove('tab-inactive');
          b.classList.add('tab-active');
        } else {
          b.classList.remove('tab-active');
          b.classList.add('tab-inactive');
        }
      });
      if (target === 'overview') {
        mermaid.run({ querySelector: '.mermaid' }).catch(() => {});
      }
    }

    tabs.forEach(btn => {
      btn.addEventListener('click', () => showTab(btn.dataset.target));
    });

    function colorizeTables() {
      const tables = document.querySelectorAll('.prose table');
      tables.forEach(table => {
        const cells = table.querySelectorAll('td');
        cells.forEach(cell => {
          const text = cell.textContent.trim().toLowerCase();
          if (text === 'present') cell.innerHTML = '<span class="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium badge-present">Present</span>';
          if (text === 'partial') cell.innerHTML = '<span class="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium badge-partial">Partial</span>';
          if (text === 'absent') cell.innerHTML = '<span class="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium badge-absent">Absent</span>';
        });
      });
    }

    function filterContent(term) {
      const t = term.toLowerCase().trim();
      tabs.forEach(btn => {
        const target = btn.dataset.target;
        const sec = document.querySelector(`#tabContent > section[data-tab="${target}"]`);
        if (!sec) return;
        const matches = !t || sec.textContent.toLowerCase().includes(t);
        btn.style.display = matches ? '' : 'none';
      });
      if (!t) {
        sections.forEach(s => s.classList.remove('hidden'));
        showTab('overview');
        return;
      }
      const firstVisible = Array.from(tabs).find(b => b.style.display !== 'none');
      if (firstVisible) showTab(firstVisible.dataset.target);
    }

    document.getElementById('searchInput').addEventListener('input', e => filterContent(e.target.value));

    document.addEventListener('DOMContentLoaded', () => {
      colorizeTables();
      showTab('overview');
    });
    """)
    html_parts.append('  </script>')
    html_parts.append('</body>')
    html_parts.append('</html>')

    return "\n".join(html_parts)


def main():
    if not MD_PATH.exists():
        raise SystemExit(f"Report not found: {MD_PATH}")
    md = MD_PATH.read_text(encoding="utf-8")
    html_out = build_html(md)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    OUT_HTML.write_text(html_out, encoding="utf-8")
    print(f"Generated: {OUT_HTML}")


if __name__ == "__main__":
    main()
