import React from 'react';
import {
  UsersIcon,
  ClockIcon,
  UserGroupIcon,
  BriefcaseIcon,
  ArrowTrendingUpIcon,
  ArrowTrendingDownIcon,
  MinusIcon,
} from '@heroicons/react/24/outline';
import '../components/Auth/authV2.css';

// ─── V2 StatCard Component ───
const V2StatCard = ({ title, value, change, changeType = 'neutral', icon: Icon, color = 'teal', loading = false }) => (
  <div className="dashboard-v2-stat-card" role="status">
    <div className="flex items-center justify-between">
      <div className="flex-1">
        <p className="dashboard-v2-stat-label">{title}</p>
        <p className="dashboard-v2-stat-value">{loading ? '…' : value}</p>
        {change !== undefined && (
          <div className={`dashboard-v2-stat-change ${changeType}`}>
            {changeType === 'up' && <ArrowTrendingUpIcon className="w-4 h-4" />}
            {changeType === 'down' && <ArrowTrendingDownIcon className="w-4 h-4" />}
            {changeType === 'neutral' && <MinusIcon className="w-4 h-4" />}
            <span>{change}</span>
          </div>
        )}
      </div>
      <div className={`dashboard-v2-stat-icon ${color}`}>
        <Icon className="w-6 h-6 text-white" />
      </div>
    </div>
  </div>
);

// ─── V2 Stat Grid ───
const V2StatGrid = ({ stats }) => (
  <div className="dashboard-v2-stat-grid">
    {stats.map((stat, i) => <V2StatCard key={i} {...stat} />)}
  </div>
);

export default {
  title: 'V2 Design System/StatCard',
  component: V2StatCard,
  parameters: {
    layout: 'centered',
    backgrounds: {
      default: 'light',
      values: [{ name: 'light', value: '#F8FAFC' }],
    },
  },
  tags: ['autodocs'],
  argTypes: {
    color: {
      control: 'select',
      options: ['teal', 'blue', 'amber', 'green', 'purple'],
    },
    changeType: {
      control: 'select',
      options: ['up', 'down', 'neutral'],
    },
  },
};

// ─── Single card stories ───
export const TotalAlumni = {
  args: {
    title: 'Total Alumni',
    value: 1247,
    change: '12 this week',
    changeType: 'up',
    icon: UsersIcon,
    color: 'teal',
  },
};

export const PendingUsers = {
  args: {
    title: 'Pending Users',
    value: 8,
    change: 'Need review',
    changeType: 'up',
    icon: ClockIcon,
    color: 'amber',
  },
};

export const ActiveMentorships = {
  args: {
    title: 'Active Mentorships',
    value: 34,
    change: '',
    changeType: 'neutral',
    icon: UserGroupIcon,
    color: 'teal',
  },
};

export const JobsThisMonth = {
  args: {
    title: 'Jobs This Month',
    value: 56,
    change: '3 pending approval',
    changeType: 'up',
    icon: BriefcaseIcon,
    color: 'teal',
  },
};

export const Loading = {
  args: {
    title: 'Total Alumni',
    value: '…',
    loading: true,
    icon: UsersIcon,
    color: 'teal',
  },
};

// ─── Full grid story ───
export const SuperAdminGrid = {
  render: () => (
    <V2StatGrid
      stats={[
        { title: 'Total Alumni', value: 1247, change: '12 this week', changeType: 'up', icon: UsersIcon, color: 'teal' },
        { title: 'Pending Users', value: 8, change: 'Need review', changeType: 'up', icon: ClockIcon, color: 'amber' },
        { title: 'Active Mentorships', value: 34, change: '', changeType: 'neutral', icon: UserGroupIcon, color: 'teal' },
        { title: 'Jobs This Month', value: 56, change: '3 pending approval', changeType: 'up', icon: BriefcaseIcon, color: 'teal' },
      ]}
    />
  ),
};
