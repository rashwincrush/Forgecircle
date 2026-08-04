/**
 * sidebarNav.test.js
 *
 * TST-07: Tests that the Placement sidebar parent has a path (P3-3 fix)
 * so clicking it navigates to /placement-staff/drives.
 */
import sidebarNav from '../sidebarNav';

describe('sidebarNav Placement group (P3-3)', () => {
  const placementGroup = sidebarNav.find((item) => item.id === 'placement');

  test('placement group exists', () => {
    expect(placementGroup).toBeDefined();
  });

  test('placement group has path property for clickable parent', () => {
    expect(placementGroup.path).toBeDefined();
    expect(placementGroup.path).toBe('/placement-staff/drives');
  });

  test('placement group has 5 sub-items', () => {
    expect(placementGroup.items).toHaveLength(5);
  });

  test('placement group items have correct paths', () => {
    const paths = placementGroup.items.map((i) => i.path);
    expect(paths).toContain('/placement-staff/companies');
    expect(paths).toContain('/placement-staff/drives');
    expect(paths).toContain('/placement-staff/outcomes');
    expect(paths).toContain('/placement-staff/referrals');
    expect(paths).toContain('/placement-staff/audit-trail');
  });

  test('placement group has placementOnly flag', () => {
    expect(placementGroup.placementOnly).toBe(true);
  });
});
