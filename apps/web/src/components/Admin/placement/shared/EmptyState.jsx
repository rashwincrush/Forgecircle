import React from 'react';

export default function EmptyState({ title, description, icon, action }) {
  return (
    <div className="text-center py-8 px-4">
      {icon && <div className="mx-auto h-12 w-12 text-gray-400 mb-3">{icon}</div>}
      <h3 className="text-sm font-medium text-gray-900">{title}</h3>
      {description && <p className="mt-1 text-sm text-gray-500 max-w-sm mx-auto">{description}</p>}
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
