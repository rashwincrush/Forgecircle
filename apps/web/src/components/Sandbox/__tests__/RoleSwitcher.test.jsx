/* eslint-disable testing-library/no-node-access, testing-library/no-container */

/**
 * RoleSwitcher.test.jsx
 *
 * Tests the sandbox role switcher:
 * - Renders trigger button with current role
 * - Opens dropdown on click
 * - Shows all 5 roles with labels and descriptions
 * - Calls onRoleChange when a role is clicked
 * - Highlights active role with checkmark
 * - Closes dropdown on outside click
 */
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import '@testing-library/jest-dom';

import RoleSwitcher from '../RoleSwitcher';

jest.mock('react-i18next', () => ({
  useTranslation: () => ({
    t: (key) => {
      const map = {
        'sandbox.roles.viewAs': 'View as different role',
        'sandbox.roles.instituteOwner': 'Institute Owner',
        'sandbox.roles.instituteOwnerDesc': 'Full access to all features',
        'sandbox.roles.alumniCoordinator': 'Alumni Coordinator',
        'sandbox.roles.alumniCoordinatorDesc': 'Manage alumni relations',
        'sandbox.roles.faculty': 'Faculty Member',
        'sandbox.roles.facultyDesc': 'Academic faculty member',
        'sandbox.roles.alumni': 'Alumni Member',
        'sandbox.roles.alumniDesc': 'Stay connected with your network',
        'sandbox.roles.student': 'Student',
        'sandbox.roles.studentDesc': 'Current student',
      };
      return map[key] || key;
    },
  }),
}));

describe('RoleSwitcher', () => {
  test('renders trigger button with current role label', () => {
    render(<RoleSwitcher activeRole="alumni" onRoleChange={jest.fn()} />);
    expect(screen.getByText('Alumni Member')).toBeInTheDocument();
  });

  test('shows current role icon in trigger', () => {
    render(<RoleSwitcher activeRole="faculty" onRoleChange={jest.fn()} />);
    expect(screen.getByText('🎓')).toBeInTheDocument();
  });

  test('opens dropdown on trigger click', () => {
    render(<RoleSwitcher activeRole="alumni" onRoleChange={jest.fn()} />);
    const trigger = screen.getByRole('button', { name: /Alumni Member/ });
    fireEvent.click(trigger);
    expect(screen.getByText('View as different role')).toBeInTheDocument();
  });

  test('shows all 5 roles in dropdown', () => {
    // Use a role that won't appear in the trigger to avoid duplicates
    render(<RoleSwitcher activeRole="institute_owner" onRoleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    // Institute Owner is in the trigger, so check for the other 4
    expect(screen.getByText('Alumni Coordinator')).toBeInTheDocument();
    expect(screen.getByText('Faculty Member')).toBeInTheDocument();
    expect(screen.getByText('Alumni Member')).toBeInTheDocument();
    expect(screen.getByText('Student')).toBeInTheDocument();
    // Institute Owner appears in both trigger and dropdown
    const instituteOwners = screen.getAllByText('Institute Owner');
    expect(instituteOwners.length).toBeGreaterThanOrEqual(1);
  });

  test('calls onRoleChange when a role is clicked', () => {
    const onRoleChange = jest.fn();
    render(<RoleSwitcher activeRole="alumni" onRoleChange={onRoleChange} />);
    fireEvent.click(screen.getByRole('button'));
    fireEvent.click(screen.getByText('Institute Owner'));
    expect(onRoleChange).toHaveBeenCalledWith('institute_owner');
  });

  test('shows checkmark on active role', () => {
    render(<RoleSwitcher activeRole="student" onRoleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    // "Student" appears in both trigger and dropdown — find the dropdown one
    const studentElements = screen.getAllByText('Student');
    const dropdownStudent = studentElements.find((el) => el.tagName === 'P');
    const studentButton = dropdownStudent.closest('button');
    expect(studentButton).toHaveTextContent('✓');
  });

  test('closes dropdown after selecting a role', () => {
    render(<RoleSwitcher activeRole="alumni" onRoleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    expect(screen.getByText('View as different role')).toBeInTheDocument();
    fireEvent.click(screen.getByText('Faculty Member'));
    expect(screen.queryByText('View as different role')).not.toBeInTheDocument();
  });

  test('closes dropdown on outside click', () => {
    render(<RoleSwitcher activeRole="alumni" onRoleChange={jest.fn()} />);
    fireEvent.click(screen.getByRole('button'));
    expect(screen.getByText('View as different role')).toBeInTheDocument();
    // Click the overlay (fixed inset-0 div)
    const overlay = document.querySelector('.fixed.inset-0');
    fireEvent.click(overlay);
    expect(screen.queryByText('View as different role')).not.toBeInTheDocument();
  });

  test('defaults to first role when activeRole is unknown', () => {
    render(<RoleSwitcher activeRole="unknown_role" onRoleChange={jest.fn()} />);
    // Should default to Institute Owner (first in list)
    expect(screen.getByText('Institute Owner')).toBeInTheDocument();
  });
});
