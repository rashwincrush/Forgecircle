import React, { useMemo } from 'react';
import PropTypes from 'prop-types';
import { useAuth } from '../../contexts/AuthContext';
import { getActionsForRole } from '../../constants/supportActions';
import { useNavigate } from 'react-router-dom';

export default function SupportQuickActions({ onOpenForm, onChangeTab }) {
  const { getUserRole } = useAuth();
  const navigate = useNavigate();
  const role = getUserRole?.() || 'alumni';
  const route = typeof window !== 'undefined' ? window.location.pathname : '/';

  const actions = useMemo(() => getActionsForRole(role, route), [role, route]);

  const handleAction = (action) => {
    if (action.actionType === 'route' && action.payload) {
      navigate(action.payload);
    } else if (action.actionType === 'form' && onOpenForm) {
      onOpenForm(action.payload);
    } else if (action.actionType === 'form' && onChangeTab) {
      onChangeTab('report', action.payload);
    }
  };

  if (actions.length === 0) {
    return (
      <div className="text-sm text-gray-500 py-4 text-center">
        No quick actions available for your current page.
      </div>
    );
  }

  return (
    <div className="space-y-2 max-h-80 overflow-y-auto pr-1" aria-label="Quick actions">
      {actions.map((action) => (
        <button
          key={action.id}
          type="button"
          onClick={() => handleAction(action)}
          className="w-full text-left rounded-md border border-gray-200 bg-white px-3 py-2.5 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-1 transition"
        >
          <span className="text-sm font-medium text-gray-900">{action.label}</span>
          {action.actionType === 'route' && (
            <span className="ml-2 text-xs text-gray-400">→</span>
          )}
        </button>
      ))}
    </div>
  );
}

SupportQuickActions.propTypes = {
  onOpenForm: PropTypes.func,
  onChangeTab: PropTypes.func,
};
