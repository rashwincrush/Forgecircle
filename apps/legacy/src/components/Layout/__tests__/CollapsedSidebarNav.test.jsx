/**
 * @fileoverview Tests for CollapsedSidebarNav component.
 * Covers: role-aware icon rendering, flyout behavior, active state, keyboard a11y.
 * Personas: @QAEngineer + @UIUXAudit + @SecurityAudit
 */

import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import CollapsedSidebarNav from '../CollapsedSidebarNav';

// ─── Mock nav groups matching sidebarNav.js structure ───
const { HomeIcon, BriefcaseIcon, ShieldCheckIcon, BuildingOffice2Icon } = require('@heroicons/react/24/outline');

// Pre-filtered groups per role (simulates what useSidebarNavigation returns)
const studentGroups = [
  { id: 'home', label: 'Home', icon: HomeIcon, items: [{ path: '/dashboard', label: 'Dashboard', icon: HomeIcon, testId: 'nav-dashboard' }] },
  { id: 'opportunities', label: 'Opportunities', icon: BriefcaseIcon, items: [
    { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, testId: 'nav-jobs' },
    { path: '/my-applications', label: 'Applications', icon: BriefcaseIcon, testId: 'nav-applications' },
  ]},
];

const alumniGroups = [
  { id: 'home', label: 'Home', icon: HomeIcon, items: [{ path: '/dashboard', label: 'Dashboard', icon: HomeIcon, testId: 'nav-dashboard' }] },
  { id: 'opportunities', label: 'Opportunities', icon: BriefcaseIcon, items: [
    { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, testId: 'nav-jobs' },
    { path: '/my-applications', label: 'Applications', icon: BriefcaseIcon, testId: 'nav-applications' },
    { path: '/jobs/post', label: 'Post job', icon: BriefcaseIcon, testId: 'nav-post-job' },
  ]},
];

const placementGroups = [
  { id: 'home', label: 'Home', icon: HomeIcon, items: [{ path: '/dashboard', label: 'Dashboard', icon: HomeIcon, testId: 'nav-dashboard' }] },
  { id: 'opportunities', label: 'Opportunities', icon: BriefcaseIcon, items: [
    { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, testId: 'nav-jobs' },
  ]},
  { id: 'placement', label: 'Placement', icon: BuildingOffice2Icon, items: [
    { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon, testId: 'nav-admin-companies' },
    { path: '/admin/placement-drives', label: 'Drives', icon: BuildingOffice2Icon, testId: 'nav-admin-placement-drives' },
  ]},
];

const adminGroups = [
  { id: 'home', label: 'Home', icon: HomeIcon, items: [{ path: '/dashboard', label: 'Dashboard', icon: HomeIcon, testId: 'nav-dashboard' }] },
  { id: 'opportunities', label: 'Opportunities', icon: BriefcaseIcon, items: [
    { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, testId: 'nav-jobs' },
  ]},
  { id: 'placement', label: 'Placement', icon: BuildingOffice2Icon, items: [
    { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon, testId: 'nav-admin-companies' },
  ]},
  { id: 'admin', label: 'Admin Console', icon: ShieldCheckIcon, items: [
    { path: '/admin/worklist', label: 'Worklist', icon: ShieldCheckIcon, testId: 'nav-admin-worklist' },
    { path: '/admin/settings', label: 'Settings', icon: ShieldCheckIcon, testId: 'nav-admin-settings' },
  ]},
];

const renderCollapsed = (groups, { activeGroupId = null, pathname = '/dashboard' } = {}) => {
  const isActive = (path) => {
    const clean = path.split('?')[0];
    if (pathname === clean || pathname.startsWith(clean + '/')) return true;
    if (clean === '/jobs' && pathname === '/my-applications') return true;
    return false;
  };
  return render(
    <MemoryRouter initialEntries={[pathname]}>
      <CollapsedSidebarNav
        visibleGroups={groups}
        activeGroupId={activeGroupId}
        isActive={isActive}
        onLogout={jest.fn()}
      />
    </MemoryRouter>
  );
};

// ─── Tests ───

describe('CollapsedSidebarNav — role-aware icon rendering', () => {
  test('student sees Home and Opportunities icons; NOT Placement or Admin', () => {
    renderCollapsed(studentGroups);
    expect(screen.getByTestId('collapsed-nav-home')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-nav-opportunities')).toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-placement')).not.toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-admin')).not.toBeInTheDocument();
  });

  test('alumni sees Home and Opportunities icons; NOT Placement or Admin', () => {
    renderCollapsed(alumniGroups);
    expect(screen.getByTestId('collapsed-nav-home')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-nav-opportunities')).toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-placement')).not.toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-admin')).not.toBeInTheDocument();
  });

  test('placement_officer sees Placement icon', () => {
    renderCollapsed(placementGroups);
    expect(screen.getByTestId('collapsed-nav-placement')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-nav-home')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-nav-opportunities')).toBeInTheDocument();
  });

  test('admin sees Admin Console icon', () => {
    renderCollapsed(adminGroups);
    expect(screen.getByTestId('collapsed-nav-admin')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-nav-placement')).toBeInTheDocument();
  });

  test('super_admin would see Admin Console icon (same as admin groups)', () => {
    // super_admin has same visible groups as admin in this test setup
    renderCollapsed(adminGroups);
    expect(screen.getByTestId('collapsed-nav-admin')).toBeInTheDocument();
  });

  test('employer does NOT see Placement or Admin icons', () => {
    // Employer groups would only have home + opportunities + events
    const employerGroups = [
      { id: 'home', label: 'Home', icon: HomeIcon, items: [{ path: '/dashboard', label: 'Dashboard', icon: HomeIcon, testId: 'nav-dashboard' }] },
      { id: 'opportunities', label: 'Opportunities', icon: BriefcaseIcon, items: [
        { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon, testId: 'nav-jobs' },
        { path: '/jobs/post', label: 'Post job', icon: BriefcaseIcon, testId: 'nav-post-job' },
      ]},
    ];
    renderCollapsed(employerGroups);
    expect(screen.getByTestId('collapsed-nav-home')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-nav-opportunities')).toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-placement')).not.toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-admin')).not.toBeInTheDocument();
  });
});

describe('CollapsedSidebarNav — leaf vs parent behavior', () => {
  test('leaf module (single item) renders as Link, not button', () => {
    renderCollapsed(studentGroups);
    const homeNav = screen.getByTestId('collapsed-nav-home');
    expect(homeNav.tagName).toBe('A'); // Link renders as <a>
    expect(homeNav).toHaveAttribute('href', '/dashboard');
  });

  test('parent module (multiple items) renders as button with aria-haspopup', () => {
    renderCollapsed(studentGroups);
    const oppNav = screen.getByTestId('collapsed-nav-opportunities');
    expect(oppNav.tagName).toBe('BUTTON');
    expect(oppNav).toHaveAttribute('aria-haspopup', 'menu');
    expect(oppNav).toHaveAttribute('aria-expanded', 'false');
  });
});

describe('CollapsedSidebarNav — flyout behavior', () => {
  test('clicking parent icon opens flyout with child links', () => {
    renderCollapsed(alumniGroups);
    const oppBtn = screen.getByTestId('collapsed-nav-opportunities');
    fireEvent.click(oppBtn);
    // Flyout should appear with child items
    expect(screen.getByTestId('collapsed-flyout-opportunities')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-flyout-item-nav-jobs')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-flyout-item-nav-applications')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-flyout-item-nav-post-job')).toBeInTheDocument();
  });

  test('flyout child links are permission-filtered (only visible items shown)', () => {
    // Student groups only have Jobs + Applications (no Post job)
    renderCollapsed(studentGroups);
    const oppBtn = screen.getByTestId('collapsed-nav-opportunities');
    fireEvent.click(oppBtn);
    expect(screen.getByTestId('collapsed-flyout-item-nav-jobs')).toBeInTheDocument();
    expect(screen.getByTestId('collapsed-flyout-item-nav-applications')).toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-flyout-item-nav-post-job')).not.toBeInTheDocument();
  });

  test('clicking parent again closes flyout', () => {
    renderCollapsed(alumniGroups);
    const oppBtn = screen.getByTestId('collapsed-nav-opportunities');
    fireEvent.click(oppBtn);
    expect(screen.getByTestId('collapsed-flyout-opportunities')).toBeInTheDocument();
    fireEvent.click(oppBtn);
    expect(screen.queryByTestId('collapsed-flyout-opportunities')).not.toBeInTheDocument();
  });
});

describe('CollapsedSidebarNav — active state', () => {
  test('active child route highlights parent icon', () => {
    renderCollapsed(alumniGroups, { activeGroupId: 'opportunities', pathname: '/jobs' });
    const oppBtn = screen.getByTestId('collapsed-nav-opportunities');
    expect(oppBtn).toHaveClass('active');
  });

  test('non-active parent icon does not have active class', () => {
    renderCollapsed(alumniGroups, { activeGroupId: 'opportunities', pathname: '/jobs' });
    const homeNav = screen.getByTestId('collapsed-nav-home');
    expect(homeNav).not.toHaveClass('active');
  });

  test('leaf active link has active class and aria-current', () => {
    renderCollapsed(studentGroups, { activeGroupId: 'home', pathname: '/dashboard' });
    const homeNav = screen.getByTestId('collapsed-nav-home');
    expect(homeNav).toHaveClass('active');
    expect(homeNav).toHaveAttribute('aria-current', 'page');
  });
});

describe('CollapsedSidebarNav — accessibility', () => {
  test('parent button has aria-expanded that toggles', () => {
    renderCollapsed(alumniGroups);
    const oppBtn = screen.getByTestId('collapsed-nav-opportunities');
    expect(oppBtn).toHaveAttribute('aria-expanded', 'false');
    fireEvent.click(oppBtn);
    expect(oppBtn).toHaveAttribute('aria-expanded', 'true');
  });

  test('all collapsed nav buttons have aria-label', () => {
    renderCollapsed(adminGroups);
    const home = screen.getByTestId('collapsed-nav-home');
    const opp = screen.getByTestId('collapsed-nav-opportunities');
    const placement = screen.getByTestId('collapsed-nav-placement');
    const admin = screen.getByTestId('collapsed-nav-admin');
    // Leaf modules (single item) use the item's label as aria-label
    expect(home).toHaveAttribute('aria-label', 'Dashboard');
    // adminGroups opportunities has only 1 item (Jobs) → leaf → aria-label is "Jobs"
    expect(opp).toHaveAttribute('aria-label', 'Jobs');
    // adminGroups placement has only 1 item (Companies) → leaf → aria-label is "Companies"
    expect(placement).toHaveAttribute('aria-label', 'Companies');
    // Parent modules (multiple items) use the group's label as aria-label
    expect(admin).toHaveAttribute('aria-label', 'Admin Console');
  });

  test('logout button has aria-label', () => {
    renderCollapsed(studentGroups);
    const logout = screen.getByTestId('collapsed-logout-button');
    expect(logout).toHaveAttribute('aria-label', 'Logout');
  });
});

describe('CollapsedSidebarNav — same filtered tree', () => {
  test('collapsed nav renders exactly the groups passed in (no extra hardcoding)', () => {
    const customGroups = [
      { id: 'custom1', label: 'Custom 1', icon: HomeIcon, items: [{ path: '/c1', label: 'C1', icon: HomeIcon, testId: 'nav-c1' }] },
    ];
    renderCollapsed(customGroups);
    expect(screen.getByTestId('collapsed-nav-custom1')).toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-home')).not.toBeInTheDocument();
    expect(screen.queryByTestId('collapsed-nav-opportunities')).not.toBeInTheDocument();
  });
});
