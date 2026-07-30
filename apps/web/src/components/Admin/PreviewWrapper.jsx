/**
 * PreviewWrapper — Provides a mock super_admin auth context for temporary
 * public preview routes. Remove before production.
 */

import React from 'react';
import AuthContext from '../../contexts/AuthContext';

const mockAuthValue = {
  user: { id: 'preview-user', email: 'preview@forgecircle.local' },
  profile: { role: 'super_admin', plan: 'complete_campus', id: 'preview-user' },
  userRole: 'super_admin',
  currentRole: 'super_admin',
  getUserRole: () => 'super_admin',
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
