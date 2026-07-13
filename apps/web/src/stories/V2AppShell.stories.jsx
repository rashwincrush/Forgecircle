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
  BellIcon,
  PlusIcon,
  ClockIcon,
  ArrowTrendingUpIcon,
  MinusIcon,
  CheckCircleIcon,
  XMarkIcon,
} from '@heroicons/react/24/outline';
import '../components/Auth/authV2.css';

// ─── Mock nav groups ───
const NAV_GROUPS = [
  { id: 'home', label: 'Home', icon: HomeIcon, items: [
    { path: '/dashboard', label: 'Dashboard', icon: HomeIcon },
    { path: '/activity', label: 'Recent Activity', icon: ChartBarIcon },
  ]},
  { id: 'directory', label: 'Alumni Directory', icon: UsersIcon, items: [
    { path: '/directory', label: 'People search', icon: UsersIcon },
    { path: '/bookmarks', label: 'Bookmarks', icon: BookmarkIcon },
    { path: '/connections', label: 'Connections', icon: UserGroupIcon },
  ]},
  { id: 'opportunities', label: 'Opportunities', icon: BriefcaseIcon, items: [
    { path: '/jobs', label: 'Jobs', icon: BriefcaseIcon },
    { path: '/applications', label: 'Applications', icon: DocumentCheckIcon },
    { path: '/jobs/post', label: 'Post job', icon: PlusIcon },
  ]},
  { id: 'placement', label: 'Placement', icon: BuildingOffice2Icon, items: [
    { path: '/admin/companies', label: 'Companies', icon: BuildingOffice2Icon },
    { path: '/admin/drives', label: 'Drives', icon: RocketLaunchIcon },
    { path: '/admin/reports', label: 'Reports', icon: ChartBarIcon },
  ]},
  { id: 'mentorship', label: 'Mentorship', icon: AcademicCapIcon, items: [
    { path: '/mentorship', label: 'Find mentor', icon: AcademicCapIcon },
    { path: '/mentorship/requests', label: 'Requests', icon: DocumentCheckIcon },
    { path: '/mentorship/sessions', label: 'Sessions', icon: CalendarIcon },
  ]},
  { id: 'events', label: 'Events', icon: CalendarIcon, items: [
    { path: '/events', label: 'Discover', icon: CalendarIcon },
    { path: '/events/rsvp', label: 'RSVP', icon: DocumentCheckIcon },
  ]},
  { id: 'communities', label: 'Communities', icon: UserGroupIcon, items: [
    { path: '/groups', label: 'Groups', icon: UserGroupIcon },
    { path: '/news', label: 'News', icon: BookmarkIcon },
    { path: '/messages', label: 'Messages', icon: ChatBubbleLeftRightIcon },
  ]},
  { id: 'admin', label: 'Admin Console', icon: ShieldCheckIcon, items: [
    { path: '/admin/worklist', label: 'Worklist', icon: DocumentCheckIcon },
    { path: '/admin/invites', label: 'Invite Users', icon: UserPlusIcon },
    { path: '/admin/settings', label: 'Settings', icon: CogIcon },
  ]},
];

// ─── Full App Shell ───
const V2AppShell = ({ role = 'Super Admin', userName = 'Ashwin Kumar', activePath = '/dashboard' }) => {
  const [expandedGroups, setExpandedGroups] = React.useState({ home: true });
  const toggleGroup = (id) => setExpandedGroups(prev => ({ ...prev, [id]: !prev[id] }));
  const isActive = (path) => path === activePath;

  const stats = [
    { title: 'Total Alumni', value: 1247, change: '12 this week', changeType: 'up', icon: UsersIcon, color: 'teal' },
    { title: 'Pending Users', value: 8, change: 'Need review', changeType: 'up', icon: ClockIcon, color: 'amber' },
    { title: 'Active Mentorships', value: 34, change: '', changeType: 'neutral', icon: UserGroupIcon, color: 'teal' },
    { title: 'Jobs This Month', value: 56, change: '3 pending approval', changeType: 'up', icon: BriefcaseIcon, color: 'teal' },
  ];

  const pendingUsers = [
    { id: 1, name: 'Anika Rao', email: 'anika@example.com', role: 'alumni', batch: 2020, time: '2 hours ago' },
    { id: 2, name: 'Rohan Mehta', email: 'rohan@example.com', role: 'student', batch: 2024, time: '5 hours ago' },
    { id: 3, name: 'Priya Nair', email: 'priya@example.com', role: 'alumni', batch: 2018, time: '1 day ago' },
  ];

  return (
    <div className="flex vh-100dvh safe-top safe-bottom bg-[#F8FAFC]">
      {/* Sidebar */}
      <aside className="app-v2-sidebar" style={{ position: 'relative', height: '100dvh' }}>
        <div className="app-v2-sidebar-header">
          <div className="app-v2-sidebar-logo">FC</div>
          <div>
            <div className="app-v2-sidebar-name">ForgeCircle</div>
            <div className="app-v2-sidebar-tagline">Professional workspace</div>
          </div>
        </div>
        <div className="app-v2-sidebar-search">
          <MagnifyingGlassIcon className="app-v2-sidebar-search-icon" width={16} height={16} />
          <input type="text" className="app-v2-sidebar-search-input" placeholder="Search modules, people, jobs" />
        </div>
        <nav className="app-v2-sidebar-nav">
          {NAV_GROUPS.map((group) => {
            const GroupIcon = group.icon;
            const isExpanded = expandedGroups[group.id];
            const isGroupActive = group.items.some(i => isActive(i.path));
            return (
              <div key={group.id} className="app-v2-nav-group">
                <div
                  className={`app-v2-nav-group-header ${isGroupActive ? 'active' : ''}`}
                  onClick={() => toggleGroup(group.id)}
                  onKeyDown={(e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); toggleGroup(group.id); } }}
                  role="button"
                  tabIndex={0}
                  aria-label={`Toggle ${group.label} group`}
                  aria-expanded={isExpanded}
                >
                  <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                    <GroupIcon className="app-v2-nav-item-icon" />
                    <span className="app-v2-nav-group-label">{group.label}</span>
                  </div>
                  <span className="app-v2-nav-group-count">{group.items.length}</span>
                </div>
                {isExpanded && (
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
        <div className="app-v2-role-card">
          <div className="app-v2-role-card-label">Selected role</div>
          <div className="app-v2-role-card-value">{role}</div>
        </div>
      </aside>

      {/* Content */}
      <div className="app-v2-content-wrapper">
        {/* Header */}
        <header className="app-v2-header">
          <div className="app-v2-header-left" />
          <div className="app-v2-header-right">
            <button className="hidden sm:flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium bg-[#0D9488] hover:bg-[#0F8B7F] text-white">
              <PlusIcon className="w-4 h-4" />
              <span>Invite</span>
            </button>
            <BellIcon className="w-5 h-5 text-gray-500 cursor-pointer" />
            <div className="app-v2-header-user">
              <div className="text-right">
                <div className="app-v2-header-user-name">{userName}</div>
                <div className="app-v2-header-user-role">{role}</div>
              </div>
              <div className="app-v2-header-avatar flex items-center justify-center text-sm font-bold text-white" style={{ background: '#0D9488' }}>
                {userName.charAt(0)}
              </div>
            </div>
          </div>
        </header>

        {/* Main */}
        <main className="app-v2-main">
          <div className="dashboard-v2">
            {/* Header */}
            <div className="dashboard-v2-header">
              <div style={{ display: 'flex', alignItems: 'center', gap: '16px' }}>
                <div className="dashboard-v2-header-icon">
                  <RocketLaunchIcon className="w-6 h-6" />
                </div>
                <div>
                  <h1 className="dashboard-v2-header-title">Admin Dashboard</h1>
                  <p className="dashboard-v2-header-subtitle">Manage users, approvals, and platform activity</p>
                </div>
              </div>
            </div>

            {/* Stat Cards */}
            <div className="dashboard-v2-stat-grid">
              {stats.map((stat, i) => {
                const Icon = stat.icon;
                return (
                  <div key={i} className="dashboard-v2-stat-card">
                    <div className="flex items-center justify-between">
                      <div className="flex-1">
                        <p className="dashboard-v2-stat-label">{stat.title}</p>
                        <p className="dashboard-v2-stat-value">{stat.value}</p>
                        {stat.change && (
                          <div className={`dashboard-v2-stat-change ${stat.changeType}`}>
                            {stat.changeType === 'up' && <ArrowTrendingUpIcon className="w-4 h-4" />}
                            {stat.changeType === 'neutral' && <MinusIcon className="w-4 h-4" />}
                            <span>{stat.change}</span>
                          </div>
                        )}
                      </div>
                      <div className={`dashboard-v2-stat-icon ${stat.color}`}>
                        <Icon className="w-6 h-6 text-white" />
                      </div>
                    </div>
                  </div>
                );
              })}
            </div>

            {/* Pending Users */}
            <div className="dashboard-v2-grid">
              <div className="dashboard-v2-grid-left">
                <div className="dashboard-v2-card">
                  <div className="dashboard-v2-card-header">
                    <div>
                      <h2 className="dashboard-v2-card-title">Pending User Approvals</h2>
                      <p className="dashboard-v2-card-subtitle">Review and approve new registrations</p>
                    </div>
                  </div>
                  {pendingUsers.map((u) => (
                    <div key={u.id} className="dashboard-v2-list-item">
                      <div className="dashboard-v2-avatar">{u.name.charAt(0)}</div>
                      <div className="flex-1 min-w-0">
                        <p className="dashboard-v2-item-title truncate">{u.name}</p>
                        <p className="dashboard-v2-item-subtitle truncate">{u.email}</p>
                        <div className="dashboard-v2-item-meta">
                          <span className="dashboard-v2-tag">{u.role}</span>
                          <span className="dashboard-v2-item-subtitle">Batch {u.batch}</span>
                          <span className="dashboard-v2-item-subtitle">{u.time}</span>
                        </div>
                      </div>
                      <div className="flex items-center gap-2 flex-shrink-0">
                        <button className="dashboard-v2-btn-approve">
                          <CheckCircleIcon className="w-4 h-4" />
                          Approve
                        </button>
                        <button className="dashboard-v2-btn-reject">
                          <XMarkIcon className="w-4 h-4" />
                          Reject
                        </button>
                      </div>
                    </div>
                  ))}
                </div>
              </div>
              <div className="dashboard-v2-grid-right">
                <div className="dashboard-v2-card">
                  <div className="dashboard-v2-card-header">
                    <h3 className="dashboard-v2-card-title">Recent Activity</h3>
                  </div>
                  <div className="dashboard-v2-list-item">
                    <div className="dashboard-v2-activity-icon approve">
                      <CheckCircleIcon className="w-4 h-4" />
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="dashboard-v2-item-title">Approved profile</p>
                      <p className="dashboard-v2-item-subtitle">2 hours ago</p>
                    </div>
                  </div>
                  <div className="dashboard-v2-list-item">
                    <div className="dashboard-v2-activity-icon reject">
                      <XMarkIcon className="w-4 h-4" />
                    </div>
                    <div className="flex-1 min-w-0">
                      <p className="dashboard-v2-item-title">Rejected job posting</p>
                      <p className="dashboard-v2-item-subtitle">5 hours ago</p>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </main>
      </div>
    </div>
  );
};

export default {
  title: 'V2 Design System/AppShell',
  component: V2AppShell,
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
      options: ['Super Admin', 'Administrator', 'Alumni', 'Student', 'Employer'],
    },
    activePath: {
      control: 'select',
      options: ['/dashboard', '/directory', '/jobs', '/mentorship', '/events', '/admin/worklist'],
    },
  },
};

export const SuperAdminDashboard = {
  args: { role: 'Super Admin', userName: 'Ashwin Kumar', activePath: '/dashboard' },
};

export const DirectoryView = {
  args: { role: 'Super Admin', userName: 'Ashwin Kumar', activePath: '/directory' },
};

export const AdminConsole = {
  args: { role: 'Super Admin', userName: 'Ashwin Kumar', activePath: '/admin/worklist' },
};
