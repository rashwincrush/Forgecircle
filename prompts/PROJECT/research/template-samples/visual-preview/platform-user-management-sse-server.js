/**
 * Backend-driven visual demo for ForgeCircle platform users & tenant config.
 * - Serves platform-user-management-sse-demo.html
 * - Exposes /events (SSE) that auto-advances one slide every 4 seconds
 * - Exposes /api/slides (JSON) so the client can fetch the backend logic flow
 *
 * Run: node platform-user-management-sse-server.js
 * Open: http://localhost:8083
 */
const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 8083;
const HTML_FILE = path.join(__dirname, 'platform-user-management-sse-demo.html');
const CSS_INLINE = `
  :root {
    --bg: #f4f6f8;
    --surface: #ffffff;
    --sidebar: #111b2e;
    --text: #1f2937;
    --muted: #6b7280;
    --border: #e5e7eb;
    --primary: #1d4ed8;
    --primary-soft: #dbeafe;
    --success: #16a34a;
    --warning: #f59e0b;
    --danger: #dc2626;
  }
  * { box-sizing: border-box; }
  body { margin: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif; background: #0f172a; color: var(--text); overflow: hidden; }
  .stage { display: flex; flex-direction: column; align-items: center; justify-content: center; height: 100vh; padding: 1rem; }
  .screen { display: none; width: 100%; max-width: 1200px; height: calc(100vh - 180px); background: var(--bg); border-radius: 0.75rem; box-shadow: 0 20px 60px rgba(0,0,0,0.35); overflow: hidden; flex-direction: column; }
  .screen.active { display: flex; }
  .app { display: flex; height: 100%; }
  .sidebar { width: 220px; background: var(--sidebar); color: #fff; display: flex; flex-direction: column; }
  .brand { padding: 1rem; font-weight: 700; border-bottom: 1px solid rgba(255,255,255,0.1); }
  .nav { flex: 1; padding: 0.5rem 0; }
  .nav-item { padding: 0.6rem 1rem; font-size: 0.8rem; color: #cbd5e1; }
  .nav-item.active { background: #1c2a47; border-left: 3px solid var(--primary); color: #fff; }
  .main { flex: 1; display: flex; flex-direction: column; overflow: hidden; }
  .topbar { height: 50px; background: var(--surface); border-bottom: 1px solid var(--border); display: flex; align-items: center; padding: 0 1rem; justify-content: space-between; font-size: 0.8rem; }
  .content { flex: 1; padding: 1.25rem; overflow-y: auto; }
  .card { background: var(--surface); border: 1px solid var(--border); border-radius: 0.5rem; padding: 1rem; margin-bottom: 0.75rem; }
  h2 { margin: 0 0 0.25rem; font-size: 0.95rem; }
  p.sub { margin: 0 0 0.75rem; font-size: 0.75rem; color: var(--muted); }
  .badge { display: inline-block; padding: 0.12rem 0.4rem; border-radius: 0.2rem; font-size: 0.65rem; background: #e5e7eb; color: #374151; }
  .badge.locked { background: #dcfce7; color: #166534; }
  .badge.draft { background: #fef3c7; color: #92400e; }
  .btn { padding: 0.35rem 0.7rem; border-radius: 0.25rem; border: 1px solid var(--border); background: #fff; font-size: 0.75rem; }
  .btn-primary { background: var(--primary); color: #fff; border-color: var(--primary); }
  table { width: 100%; border-collapse: collapse; font-size: 0.75rem; }
  th, td { border-bottom: 1px solid var(--border); padding: 0.45rem; text-align: left; }
  th { background: #f9fafb; }
  .info-panel { width: 100%; max-width: 1200px; background: #0f172a; border: 1px solid #1e293b; border-radius: 0.5rem; padding: 0.75rem 1rem; margin-top: 0.75rem; color: #e2e8f0; }
  .info-row { display: flex; gap: 1rem; align-items: flex-start; font-size: 0.8rem; }
  .info-label { color: #94a3b8; min-width: 90px; }
  .info-code { font-family: ui-monospace, SFMono-Regular, Menlo, Monaco, Consolas, monospace; background: #1e293b; padding: 0.5rem; border-radius: 0.25rem; white-space: pre-wrap; font-size: 0.75rem; color: #e2e8f0; flex: 1; }
  .controls { display: flex; gap: 0.5rem; align-items: center; margin-top: 0.75rem; }
  .controls button { background: #1e293b; color: #e2e8f0; border: 1px solid #334155; padding: 0.35rem 0.7rem; border-radius: 0.25rem; font-size: 0.75rem; cursor: pointer; }
  .controls button:hover { background: #334155; }
  .status { color: #94a3b8; font-size: 0.75rem; margin-left: auto; }
  .persona-bar { position: fixed; top: 0; left: 0; right: 0; background: #0f172a; color: #e2e8f0; padding: 0.5rem 1rem; display: flex; align-items: center; justify-content: center; gap: 0.75rem; font-size: 0.8rem; border-bottom: 1px solid #1e293b; z-index: 50; }
  .persona { display: flex; align-items: center; gap: 0.35rem; background: #1e293b; padding: 0.2rem 0.5rem; border-radius: 0.2rem; border: 1px solid #334155; }
  .persona-dot { width: 6px; height: 6px; border-radius: 50%; background: var(--success); }
`;

const slides = [
  {
    caption: 'Super admin submits credentials.',
    persona: 'FounderCEO',
    backend: 'Auth endpoint',
    code: `supabase.auth.signInWithPassword({
  email: 'ashwin@forgecircle.com',
  password: '***'
})`,
  },
  {
    caption: 'Tenant list is resolved for the platform view.',
    persona: 'ProductManager',
    backend: 'RLS-safe query',
    code: `SELECT *
FROM tenants
WHERE is_active = true
ORDER BY name`,
  },
  {
    caption: 'Platform users and their tenant memberships are loaded.',
    persona: 'SecurityAudit',
    backend: 'Restricted to super_admin',
    code: `SELECT p.id, p.email, p.role, tm.tenant_id, tm.role
FROM profiles p
LEFT JOIN tenant_memberships tm ON tm.user_id = p.id
WHERE p.role IN ('admin', 'super_admin')`,
  },
  {
    caption: 'Find user by email before role assignment.',
    persona: 'AdminBurdenPersona',
    backend: 'Lookup',
    code: `SELECT id, email, role
FROM profiles
WHERE email = 'ravi@forgecircle.com'
LIMIT 1`,
  },
  {
    caption: 'Assign platform role with last-super-admin guard.',
    persona: 'FounderCTO',
    backend: 'RPC',
    code: `SELECT safe_change_user_role(
  p_user_id := 'ravi-uuid',
  p_new_role := 'admin'
)`,
  },
  {
    caption: 'Add the platform user to a tenant with a scoped tenant role.',
    persona: 'DatabaseRLS',
    backend: 'RPC',
    code: `SELECT add_tenant_member(
  p_tenant_id := 'srm-uuid',
  p_user_id := 'ravi-uuid',
  p_role := 'admin'
)`,
  },
  {
    caption: 'Load the field catalog for the selected discipline pack.',
    persona: 'ProductManager',
    backend: 'Discipline pack + overrides',
    code: `SELECT *
FROM tenant_profile_field_overrides
WHERE tenant_id = 'srm-uuid'
ORDER BY field_order`,
  },
  {
    caption: 'Toggle placement portfolio sections per tenant.',
    persona: 'FounderCEO',
    backend: 'Update tenant feature flags',
    code: `UPDATE tenant_feature_flags
SET enabled = true
WHERE tenant_id = 'srm-uuid'
  AND flag_key = 'placement_work_experience'`,
  },
  {
    caption: 'Enable modules and feature flags per tenant.',
    persona: 'FounderCFO',
    backend: 'Entitlement check + update',
    code: `SELECT enable_tenant_module(
  p_tenant_id := 'srm-uuid',
  p_module_key := 'mentorship'
)`,
  },
  {
    caption: 'CSV dry-run maps columns to active catalog fields.',
    persona: 'SupportOps',
    backend: 'Temp validation',
    code: `SELECT import_csv_dry_run(
  p_tenant_id := 'srm-uuid',
  p_csv_url := 's3://uploads/srm_students.csv'
)`,
  },
  {
    caption: 'Configuration is locked and an audit log is written.',
    persona: 'DataGovernanceEngineer',
    backend: 'Transaction + audit insert',
    code: `UPDATE tenants
SET settings = settings || '{"locked": true}'::jsonb
WHERE id = 'srm-uuid';

INSERT INTO activity_log
  (user_id, activity_type, metadata)
VALUES
  (auth.uid(), 'tenant_config_locked', '{"tenant_id": "srm-uuid"}');`,
  },
];

let slideIndex = 0;
let interval = null;
const clients = new Set();

function broadcast() {
  const payload = JSON.stringify({
    type: 'slide',
    index: slideIndex,
    total: slides.length,
    ...slides[slideIndex],
  });
  for (const res of clients) {
    res.write(`data: ${payload}\n\n`);
  }
  slideIndex = (slideIndex + 1) % slides.length;
}

function startTicker() {
  if (interval) return;
  interval = setInterval(broadcast, 4000);
}

function generateHTML() {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>ForgeCircle — Backend-Driven Demo</title>
  <style>${CSS_INLINE}</style>
</head>
<body>
  <div class="persona-bar" id="personaBar">Waiting for backend…</div>

  <div class="stage">
    <div class="screen active" data-slide="0">
      <div class="app"><div style="flex:1;display:flex;align-items:center;justify-content:center;background:var(--bg)"><div class="card" style="width:320px"><h2>Platform Login</h2><p class="sub">Sign in as super admin</p><div style="margin:0.5rem 0"><input style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem" value="ashwin@forgecircle.com" /></div><div style="margin:0.5rem 0"><input type="password" style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem" value="••••••••" /></div><button class="btn btn-primary" style="width:100%;margin-top:0.5rem">Sign In</button></div></div></div>
    </div>

    <div class="screen" data-slide="1">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item active">Tenants</div><div class="nav-item">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Tenants</div><div class="badge">4 tenants</div></header><div class="content"><div class="card"><h2>Tenant Directory</h2><p class="sub">Select a tenant to configure</p><table><thead><tr><th>Tenant</th><th>Discipline</th><th>Plan</th><th>Status</th></tr></thead><tbody><tr><td><strong>SRM Engineering</strong></td><td>engineering</td><td>growth</td><td><span class="badge draft">configuring</span></td></tr><tr><td><strong>Stanley Medical</strong></td><td>medical</td><td>starter</td><td><span class="badge">draft</span></td></tr><tr><td><strong>Symbiosis Law</strong></td><td>law</td><td>enterprise</td><td><span class="badge locked">live</span></td></tr></tbody></table></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="2">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item">Tenants</div><div class="nav-item active">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Users & Roles</div></header><div class="content"><div class="card"><h2>Platform Users & Roles</h2><p class="sub">Manage implementation team, support staff, and tenant memberships.</p><div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:0.75rem;margin-top:0.75rem"><div class="card" style="margin-bottom:0"><div style="font-size:1.25rem;font-weight:700">3</div><div style="font-size:0.75rem;color:var(--muted)">Super Admins</div></div><div class="card" style="margin-bottom:0"><div style="font-size:1.25rem;font-weight:700">2</div><div style="font-size:0.75rem;color:var(--muted)">Implementation</div></div><div class="card" style="margin-bottom:0"><div style="font-size:1.25rem;font-weight:710">1</div><div style="font-size:0.75rem;color:var(--muted)">Support</div></div></div></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="3">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item">Tenants</div><div class="nav-item active">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Users & Roles</div></header><div class="content"><div class="card"><h2>Add or Update Platform User</h2><p class="sub">Find user by email and assign a platform role.</p><div style="display:flex;gap:0.5rem;align-items:flex-end"><div style="flex:1"><input style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem" value="ravi@forgecircle.com" /></div><div style="width:140px"><select style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem"><option>Admin</option><option>Super Admin</option></select></div><div><button class="btn">Find</button><button class="btn btn-primary">Assign</button></div></div><div class="card" style="margin-top:0.75rem;background:#f9fafb"><strong>Ravi Kumar</strong> <span style="font-size:0.75rem;color:var(--muted)">ravi@forgecircle.com</span> <span class="badge">alumni</span></div></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="4">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item">Tenants</div><div class="nav-item active">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Users & Roles</div></header><div class="content"><div class="card" style="background:#eff6ff;border-left:4px solid var(--primary);border-radius:0 0.4rem 0.4rem 0"><h2>Role Assigned</h2><p class="sub">Ravi Kumar is now Admin. The backend uses a safe RPC with guards.</p></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="5">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item">Tenants</div><div class="nav-item active">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Users & Roles</div></header><div class="content"><div class="card"><h2>Assign Tenant Membership</h2><p class="sub">Add Ravi to SRM Engineering as Tenant Admin.</p><div style="display:grid;grid-template-columns:1fr 1fr 1fr auto;gap:0.5rem;align-items:end"><div><select style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem"><option>Ravi Kumar (admin)</option></select></div><div><select style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem"><option>SRM Engineering</option></select></div><div><select style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem"><option>Tenant Admin</option></select></div><button class="btn btn-primary">Add to Tenant</button></div></div><div class="card"><h2>User Card</h2><div style="display:flex;justify-content:space-between;align-items:center;padding:0.5rem 0;border-bottom:1px solid var(--border)"><div><strong>Ravi Kumar</strong><div style="font-size:0.75rem;color:var(--muted)">ravi@forgecircle.com</div></div><span class="badge" style="background:var(--primary-soft);color:var(--primary)">admin</span></div><div style="margin-top:0.5rem"><strong style="font-size:0.75rem">Tenant memberships</strong><ul style="font-size:0.75rem;color:var(--muted);margin:0.25rem 0 0 1rem"><li>SRM Engineering — admin</li></ul></div></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="6">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item active">Tenants</div><div class="nav-item">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Tenants / SRM Engineering</div><div class="badge draft">configuring</div></header><div class="main"><section class="content" style="flex:1"><div class="card"><div style="display:flex;justify-content:space-between;align-items:center"><h2>Customize Form — SRM Engineering</h2><button class="btn">Reset</button></div><p class="sub">Active discipline: <strong>engineering</strong></p><table><thead><tr><th>Field Key</th><th>Label</th><th>Type</th><th>Active</th><th>Required</th><th>Order</th></tr></thead><tbody><tr><td>full_name</td><td><input value="Full Name" style="width:100%" /></td><td>text</td><td style="text-align:center">✓</td><td style="text-align:center">✓</td><td>0</td></tr><tr><td>student_id</td><td><input value="USN / Roll No" style="width:100%" /></td><td>text</td><td style="text-align:center">✓</td><td style="text-align:center">✓</td><td>3</td></tr><tr><td>github_url</td><td><input value="GitHub URL" style="width:100%" /></td><td>text</td><td style="text-align:center">✓</td><td style="text-align:center">—</td><td>8</td></tr></tbody></table></div></section><aside style="width:260px;background:var(--surface);border-left:1px solid var(--border);padding:1rem;overflow-y:auto"><h3>Profile Preview</h3><div style="font-size:0.75rem;margin:0.5rem 0"><strong>Full Name *</strong><input style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem" /></div><div style="font-size:0.75rem;margin:0.5rem 0"><strong>USN / Roll No *</strong><input style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem" /></div><div style="font-size:0.75rem;margin:0.5rem 0"><strong>GitHub URL</strong><input style="width:100%;padding:0.35rem;border:1px solid var(--border);border-radius:0.25rem" /></div></aside></div></div></div>
    </div>

    <div class="screen" data-slide="7">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item active">Tenants</div><div class="nav-item">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Tenants / SRM Engineering</div><div class="badge draft">configuring</div></header><div class="content"><div class="card"><h2>Placement Portfolio Sections</h2><p class="sub">Toggle sections that appear on the student placement profile.</p><div style="font-size:0.8rem"><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Academics</span><span>✓ Active</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Skills</span><span>✓ Active</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Projects</span><span>✓ Active</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Internships</span><span>✓ Active</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Certifications</span><span>— Inactive</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0"><span>IPRS CTC Breakdown</span><span>— Inactive</span></div></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="8">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item active">Tenants</div><div class="nav-item">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Tenants / SRM Engineering</div><div class="badge draft">configuring</div></header><div class="content"><div class="card"><h2>Modules & Feature Flags</h2><p class="sub">Tenant-scoped feature flags. Plan-locked modules are greyed out.</p><div style="font-size:0.8rem"><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Alumni Directory</span><span>✓ Enabled</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Jobs Board</span><span>✓ Enabled</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Placement Cell</span><span>✓ Enabled</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0;border-bottom:1px solid var(--border)"><span>Mentorship</span><span>✓ Enabled</span></div><div style="display:flex;justify-content:space-between;padding:0.5rem 0"><span>Giving</span><span style="color:var(--danger)">PLAN LOCKED</span></div></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="9">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item active">Tenants</div><div class="nav-item">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Tenants / SRM Engineering</div><div class="badge draft">configuring</div></header><div class="content"><div class="card"><h2>Data Import Dry-Run</h2><p class="sub">Upload a sample CSV. No live data is written until confirmed.</p><button class="btn" style="margin-bottom:0.75rem">Choose file</button><table><thead><tr><th>CSV Column</th><th>Mapped Catalog Field</th><th>Status</th></tr></thead><tbody><tr><td>Student Name</td><td>full_name</td><td><span class="badge" style="background:#dcfce7;color:#166534">OK</span></td></tr><tr><td>Reg. No</td><td>student_id</td><td><span class="badge" style="background:#dcfce7;color:#166534">OK</span></td></tr><tr><td>Batch</td><td>graduation_year</td><td><span class="badge" style="background:#fef3c7;color:#92400e">REVIEW</span></td></tr></tbody></table></div></div></div></div></div>
    </div>

    <div class="screen" data-slide="10">
      <div class="app"><aside class="sidebar"><div class="brand">ForgeCircle</div><div class="nav"><div class="nav-item active">Tenants</div><div class="nav-item">Users & Roles</div><div class="nav-item">Feature Flags</div><div class="nav-item">Audit Logs</div></div></aside><div class="main"><header class="topbar"><div>Platform Admin / Tenants / SRM Engineering</div><div class="badge locked">locked</div></header><div class="content"><div class="card" style="background:#eff6ff;border-left:4px solid var(--primary)"><h2>Tenant Configuration Locked</h2><p class="sub">SRM Engineering is now read-only for field and module changes. College admins can still edit branding and content.</p><button class="btn btn-primary" disabled>Locked — Read Only</button></div><div class="card"><h2>Configuration Audit Log</h2><table><thead><tr><th>Time</th><th>User</th><th>Action</th></tr></thead><tbody><tr><td>09:12</td><td>ravi@forgecircle.com</td><td>Changed label: usn → USN / Roll No</td></tr><tr><td>09:15</td><td>ravi@forgecircle.com</td><td>Toggled: mentorship → enabled</td></tr><tr><td>09:45</td><td>ashwin@forgecircle.com</td><td>Locked configuration</td></tr></tbody></table></div></div></div></div></div>
    </div>

    <div class="info-panel">
      <div class="info-row"><div class="info-label">Backend:</div><div class="info-code" id="backendCode">Waiting for server…</div></div>
      <div class="info-row" style="margin-top:0.5rem"><div class="info-label">Caption:</div><div id="caption" style="color:#e2e8f0">Connecting to backend event stream…</div></div>
      <div class="controls">
        <button onclick="prev()">← Prev</button>
        <button onclick="togglePause()" id="pauseBtn">Pause</button>
        <button onclick="next()">Next →</button>
        <span class="status" id="counter">1 / 11</span>
      </div>
    </div>
  </div>

  <script>
    const screens = document.querySelectorAll('.screen');
    let paused = false;
    let current = 0;

    function show(i) {
      screens.forEach((s, idx) => s.classList.toggle('active', idx === i));
      current = i;
      document.getElementById('counter').textContent = \`\${i + 1} / \${screens.length}\`;
    }

    function updateMeta(data) {
      document.getElementById('caption').textContent = data.caption;
      document.getElementById('backendCode').textContent = data.code || '';
      document.getElementById('personaBar').innerHTML = \`<div class="persona"><span class="persona-dot"></span>\${data.persona}</div><div>\${data.backend || ''}</div>\`;
      show(data.index);
    }

    function next() { if (current < screens.length - 1) show(current + 1); }
    function prev() { if (current > 0) show(current - 1); }
    function togglePause() { paused = !paused; document.getElementById('pauseBtn').textContent = paused ? 'Resume' : 'Pause'; }

    // Polling fallback for headless browsers
    async function pollBackend() {
      try {
        const res = await fetch('/api/current');
        const data = await res.json();
        if (!paused) updateMeta(data);
      } catch (e) {
        console.error('Poll failed:', e);
      }
    }

    // Try EventSource first, fall back to polling
    let usePolling = false;
    const es = new EventSource('/events');
    es.onmessage = (e) => {
      if (paused) return;
      const data = JSON.parse(e.data);
      if (data.type === 'slide') updateMeta(data);
    };
    es.onerror = () => {
      usePolling = true;
      setInterval(pollBackend, 500);
    };
  </script>
</body>
</html>`;
}

const server = http.createServer((req, res) => {
  const url = new URL(req.url, `http://localhost:${PORT}`);

  if (url.pathname === '/' || url.pathname === '/index.html') {
    fs.readFile(path.join(__dirname, 'platform-user-management-manual-demo.html'), (err, data) => {
      if (err) {
        res.writeHead(200, { 'Content-Type': 'text/html' });
        res.end(generateHTML());
      } else {
        res.writeHead(200, { 'Content-Type': 'text/html' });
        res.end(data);
      }
    });
    return;
  }

  if (url.pathname === '/api/slides') {
    res.writeHead(200, {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
    });
    res.end(JSON.stringify(slides));
    return;
  }

  if (url.pathname === '/api/current') {
    res.writeHead(200, {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
    });
    res.end(JSON.stringify({
      type: 'slide',
      index: slideIndex,
      total: slides.length,
      ...slides[slideIndex],
    }));
    return;
  }

  if (url.pathname === '/events') {
    res.writeHead(200, {
      'Content-Type': 'text/event-stream',
      'Cache-Control': 'no-cache',
      'Connection': 'keep-alive',
      'Access-Control-Allow-Origin': '*',
    });
    res.write(`data: ${JSON.stringify({ type: 'connected', total: slides.length, index: slideIndex })}\n\n`);
    clients.add(res);
    req.on('close', () => clients.delete(res));
    return;
  }

  res.writeHead(404);
  res.end('Not found');
});

server.listen(PORT, () => {
  console.log(`Backend-driven demo server running at http://localhost:${PORT}`);
  startTicker();
});
