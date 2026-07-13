import React from 'react';
import {
  HomeIcon,
  UsersIcon,
  CalendarIcon,
  BriefcaseIcon,
  AcademicCapIcon,
  UserGroupIcon,
  ShieldCheckIcon,
  DocumentCheckIcon,
  BookmarkIcon,
  ChatBubbleLeftRightIcon,
  CogIcon,
  UserPlusIcon,
  ChartBarIcon,
  BuildingOffice2Icon,
  RocketLaunchIcon,
  MagnifyingGlassIcon,
  ChevronDoubleLeftIcon,
  ArrowRightOnRectangleIcon,
} from '@heroicons/react/24/outline';
import '../components/Auth/authV2.css';

// ─── Mock data ───
const NAV_GROUPS = [
  {
    id: 'home',
    label: 'Home',
    icon: HomeIcon,
    items: [
      { path: '/dashboard', label: 'Dashboard', icon: HomeIcon },
      { path: '/activity', label: 'Recent Activity', icon: ChartBarIcon },
    ],
  },
  {
    id: 'directory',
    label: 'Alumni Directory',
    icon: UsersIcon,
    items: [
      { path: '/directory', label: 'People search', icon: UsersIcon },
      { path: '/bookmarks', label: 'Bookmarks', icon: BookmarkIcon },
      { path: '/connections', label: 'Connections', icon: UserGroupIcon },
    ],
  },
  {
    id: 'opportunities',
    label: 'Opportunities',
    icon: BriefcaseIcon,
    items: [
      { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon },
      { path: '/applications', label: 'Applications', icon: DocumentCheckIcon },
      { path: '/jobs/post', label: 'Post job', icon: BriefcaseIcon },
    ],
  },
  {
    id: 'placement',
    label: 'Placement',
    icon: BuildingOffice2Icon,
    items: [
      { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon },
      { path: '/admin/drives', label: 'Drives', icon: RocketLaunchIcon },
      { path: '/admin/reports', label: 'Reports', icon: ChartBarIcon },
    ],
  },
  {
    id: 'mentorship',
    label: 'Mentorship',
    icon: AcademicCapIcon,
    items: [
      { path: '/mentorship', label: 'Find mentor', icon: AcademicCapIcon },
      { path: '/mentorship/requests', label: 'Requests', icon: DocumentCheckIcon },
      { path: '/mentorship/sessions', label: 'Sessions', icon: CalendarIcon },
    ],
  },
  {
    id: 'events',
    label: 'Events',
    icon: CalendarIcon,
    items: [
      { path: '/events', label: 'Discover', icon: CalendarIcon },
      { path: '/events/rsvp', label: 'RSVP', icon: DocumentCheckIcon },
    ],
  },
  {
    id: 'communities',
    label: 'Communities',
    icon: UserGroupIcon,
    items: [
      { path: '/groups', label: 'Groups', icon: UserGroupIcon },
      { path: '/news', label: 'News', icon: BookmarkIcon },
      { path: '/messages', label: 'Messages', icon: ChatBubbleLeftRightIcon },
    ],
  },
  {
    id: 'admin',
    label: 'Admin Console',
    icon: ShieldCheckIcon,
    items: [
      { path: '/admin/worklist', label: 'Worklist', icon: DocumentCheckIcon },
      { path: '/admin/invites', label: 'Invite Users', icon: UserPlusIcon },
      { path: '/admin/settings', label: 'Settings', icon: CogIcon },
      { path: '/admin/support', label: 'Bugs & Issues', icon: ShieldCheckIcon },
    ],
  },
];

// ─── V2 Sidebar Component (Storybook standalone) ───
const V2Sidebar = ({ role = 'Super Admin', activePath = '/dashboard', collapsed = false }) => {
  const [expandedGroups, setExpandedGroups] = React.useState({ home: true });

  const toggleGroup = (id) => setExpandedGroups(prev => ({ ...prev, [id]: !prev[id] }));

  const isActive = (path) => path === activePath;

  return (
    <aside className={`app-v2-sidebar ${collapsed ? 'collapsed' : ''}`} style={{ position: 'relative', height: '100dvh' }}>
      <div className="app-v2-sidebar-header">
        <div className="app-v2-sidebar-logo">FC</div>
        {!collapsed && (
          <div>
            <div className="app-v2-sidebar-name">ForgeCircle</div>
            <div className="app-v2-sidebar-tagline">Professional workspace</div>
          </div>
        )}
      </div>

      {!collapsed && (
        <div className="app-v2-sidebar-search">
          <MagnifyingGlassIcon className="app-v2-sidebar-search-icon" width={16} height={16} />
          <input type="text" className="app-v2-sidebar-search-input" placeholder="Search modules, people, jobs" />
        </div>
      )}

      <nav className="app-v2-sidebar-nav">
        {NAV_GROUPS.map((group) => {
          const GroupIcon = group.icon;
          const isExpanded = collapsed || expandedGroups[group.id];
          const isGroupActive = group.items.some(i => isActive(i.path));
          return (
            <div key={group.id} className="app-v2-nav-group">
              <div
                className={`app-v2-nav-group-header ${isGroupActive ? 'active' : ''}`}
                onClick={() => !collapsed && toggleGroup(group.id)}
                onKeyDown={(e) => { if (!collapsed && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); toggleGroup(group.id); } }}
                role="button"
                tabIndex={0}
                aria-label={`Toggle ${group.label} group`}
                aria-expanded={isExpanded}
              >
                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                  <GroupIcon className="app-v2-nav-item-icon" />
                  {!collapsed && <span className="app-v2-nav-group-label">{group.label}</span>}
                </div>
                {!collapsed && <span className="app-v2-nav-group-count">{group.items.length}</span>}
              </div>
              {isExpanded && !collapsed && (
                <div className="app-v2-nav-items">
                  {group.items.map((item) => {
                    const Icon = item.icon;
                    return (
                      <a key={item.path} className={`app-v2-nav-item ${isActive(item.path) ? 'active' : ''}`} href="#">
                        <Icon className="app-v2-nav-item-icon" />
                        <span>{item.label}</span>
                      </a>
                    );
                  })}
                </div>
              )}
            </div>
          );
        })}
      </nav>

      {!collapsed && (
        <div className="app-v2-role-card">
          <div className="app-v2-role-card-label">Selected role</div>
          <div className="app-v2-role-card-value">{role}</div>
        </div>
      )}
    </aside>
  );
};

// ─── Stories ───
export default {
  title: 'V2 Design System/Sidebar',
  component: V2Sidebar,
  parameters: {
    layout: 'fullscreen',
    backgrounds: {
      default: 'light',
      values: [{ name: 'light', value: '#F8FAFC' }],
    },
  },
  tags: ['autodocs'],
  argTypes: {
    role: {
      control: 'select',
      options: ['Super Admin', 'Administrator', 'Alumni', 'Student', 'Employer', 'Placement Officer'],
    },
    activePath: {
      control: 'select',
      options: ['/dashboard', '/directory', '/jobs', '/mentorship', '/events', '/admin/worklist'],
    },
    collapsed: { control: 'boolean' },
  },
};

export const SuperAdmin = {
  args: {
    role: 'Super Admin',
    activePath: '/dashboard',
    collapsed: false,
  },
};

export const Alumni = {
  args: {
    role: 'Alumni',
    activePath: '/directory',
    collapsed: false,
  },
};

export const Student = {
  args: {
    role: 'Student',
    activePath: '/jobs',
    collapsed: false,
  },
};

export const Employer = {
  args: {
    role: 'Employer',
    activePath: '/jobs',
    collapsed: false,
  },
};

export const Collapsed = {
  args: {
    role: 'Super Admin',
    activePath: '/dashboard',
    collapsed: true,
  },
};

export const AdminConsoleActive = {
  args: {
    role: 'Super Admin',
    activePath: '/admin/worklist',
    collapsed: false,
  },
};
