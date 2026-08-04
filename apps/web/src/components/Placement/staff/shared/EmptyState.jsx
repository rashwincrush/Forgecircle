import React from 'react';

/**
 * Placement-specific EmptyState that mirrors the shared EmptyState styling
 * for visual consistency. Uses the same CSS classes (empty-state, empty-state-icon,
 * empty-state-title, empty-state-description) as the shared ListStates EmptyState.
 */
export default function EmptyState({ title, description, icon, action }) {
  return (
    <div className="empty-state py-8 px-4" role="status">
      {icon && <div className="empty-state-icon mx-auto" aria-hidden="true">{icon}</div>}
      <h3 className="empty-state-title">{title}</h3>
      {description && <p className="empty-state-description max-w-sm mx-auto">{description}</p>}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
