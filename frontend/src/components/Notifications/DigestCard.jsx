import React from 'react';
import { Link } from 'react-router-dom';

export default function DigestCard({ digest, onDismiss }) {
  if (!digest || !digest.top3 || digest.top3.length === 0) return null;

  const { greeting, top3, closing } = digest;

  return (
    <div className="bg-gradient-to-br from-indigo-50 via-white to-purple-50 rounded-xl border border-indigo-100 p-5 mb-6 shadow-sm">
      {/* Header */}
      <div className="flex items-center justify-between mb-4">
        <h2 className="text-lg font-semibold text-gray-900">{greeting || "Good morning!"}</h2>
        <span className="text-xs font-medium text-indigo-600 bg-indigo-100 px-2 py-1 rounded-full">
          AI Digest
        </span>
      </div>

      {/* Top 3 Items */}
      <div className="space-y-3">
        {top3.map((item, index) => (
          <div
            key={index}
            className="bg-white rounded-lg border border-gray-100 p-3 shadow-sm"
          >
            <div className="flex items-start gap-3">
              <span className="flex-shrink-0 w-6 h-6 bg-indigo-100 text-indigo-700 rounded-full flex items-center justify-center text-xs font-semibold">
                {index + 1}
              </span>
              <div className="flex-1 min-w-0">
                <h3 className="text-sm font-medium text-gray-900 truncate">
                  {item.title}
                </h3>
                <p className="text-sm text-gray-600 mt-1 leading-relaxed">
                  {item.summary}
                </p>
                {item.actionUrl && (
                  <Link
                    to={item.actionUrl}
                    className="inline-block mt-2 text-xs font-medium text-indigo-600 hover:text-indigo-800 border border-indigo-200 rounded-md px-3 py-1 hover:bg-indigo-50 transition-colors"
                  >
                    {item.actionText || "View"}
                  </Link>
                )}
              </div>
            </div>
          </div>
        ))}
      </div>

      {/* Footer */}
      <div className="mt-4 pt-3 border-t border-indigo-100 flex items-center justify-between">
        <p className="text-xs text-gray-500 italic">{closing || "Have a great day!"}</p>
        {onDismiss && (
          <button
            onClick={onDismiss}
            className="text-xs text-gray-400 hover:text-gray-600"
          >
            Dismiss
          </button>
        )}
      </div>
    </div>
  );
}
