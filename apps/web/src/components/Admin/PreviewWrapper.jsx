/**
 * PreviewWrapper — Provides a mock platform_owner auth context for temporary
 * public preview routes. Remove before production.
 */

import React from 'react';
import AuthContext from '../../contexts/AuthContext';

const mockAuthValue = {
  user: { id: 'preview-user', email: 'preview@forgecircle.local' },
  profile: { role: 'platform_owner', plan: 'complete_campus', id: 'preview-user' },
  userRole: 'platform_owner',
  currentRole: 'platform_owner',
  getUserRole: () => 'platform_owner',
  isAdmin: () => true,
  isSuperAdmin: () => true,
  authLoading: false,
  initialized: true,
};

export default function PreviewWrapper({ children }) {
  return (
    <AuthContext.Provider value={mockAuthValue}>
      {children}
    </AuthContext.Provider>
  );
}
