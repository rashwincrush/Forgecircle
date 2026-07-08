import React from 'react';
import { BellIcon, PlusIcon } from '@heroicons/react/24/outline';
import '../components/Auth/authV2.css';

// ─── V2 Header Component (Storybook standalone) ───
const V2Header = ({ userName = 'Ashwin Kumar', role = 'Super Admin', showQuickAction = true }) => {
  const quickActionLabel = role === 'Super Admin' || role === 'Administrator' ? 'Invite' : role === 'Employer' ? 'Post Job' : null;

  return (
    <header className="app-v2-header" style={{ width: '100%' }}>
      <div className="app-v2-header-left">
        <button className="app-v2-header-mobile-toggle" style={{ display: 'none' }}>
          <BellIcon className="h-5 w-5" />
        </button>
      </div>
      <div className="app-v2-header-right">
        {showQuickAction && quickActionLabel && (
          <button className="hidden sm:flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium bg-[#0D9488] hover:bg-[#0F8B7F] text-white">
            <PlusIcon className="w-4 h-4" />
            <span>{quickActionLabel}</span>
          </button>
        )}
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
  );
};

export default {
  title: 'V2 Design System/Header',
  component: V2Header,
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
    userName: { control: 'text' },
    showQuickAction: { control: 'boolean' },
  },
};

export const SuperAdmin = {
  args: { userName: 'Ashwin Kumar', role: 'Super Admin', showQuickAction: true },
};

export const Alumni = {
  args: { userName: 'Priya Nair', role: 'Alumni', showQuickAction: false },
};

export const Employer = {
  args: { userName: 'Rohan Mehta', role: 'Employer', showQuickAction: true },
};

export const Student = {
  args: { userName: 'Anika Rao', role: 'Student', showQuickAction: false },
};
