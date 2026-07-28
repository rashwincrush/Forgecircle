// Auto-generated contract coverage test: verifies each table/view is declared in the backend SQL.
import index from './contract-index.json';

const tables = [
  "admin_analytics_audit_log",
  "contact_submissions",
  "content_approvals",
  "email_templates",
  "news_comments",
  "package_features",
  "security_events",
  "tenant_entitlements",
  "tenant_memberships",
  "user_activity_logs"
];

const views = [
  "profiles_with_roles",
  "v_degree_department_groups",
  "v_degrees"
];

describe('Table contract definitions', () => {
  test.each(tables)('%s is defined in backend SQL', (name) => {
    expect(index.tables).toContain(name);
  });
});

describe('View contract definitions', () => {
  test.each(views)('%s is defined in backend SQL', (name) => {
    expect(index.views).toContain(name);
  });
});
