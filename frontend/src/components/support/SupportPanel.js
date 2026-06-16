import React, { useState, useRef, useEffect } from 'react';
import PropTypes from 'prop-types';
import {
  QuestionMarkCircleIcon,
  BoltIcon,
  FlagIcon,
  TicketIcon,
  XMarkIcon,
  ArrowLeftIcon,
} from '@heroicons/react/24/outline';
import SupportHelpSearch from './SupportHelpSearch';
import SupportQuickActions from './SupportQuickActions';
import SupportTicketForm from './SupportTicketForm';
import SupportTicketsList from './SupportTicketsList';
import SupportTicketDetail from './SupportTicketDetail';

const TABS = [
  { id: 'help', label: 'Help', icon: QuestionMarkCircleIcon },
  { id: 'actions', label: 'Actions', icon: BoltIcon },
  { id: 'report', label: 'Report', icon: FlagIcon },
  { id: 'tickets', label: 'Tickets', icon: TicketIcon },
];

export default function SupportPanel({ onClose }) {
  const [activeTab, setActiveTab] = useState('help');
  const [selectedTicketId, setSelectedTicketId] = useState(null);
  const [reportFormType, setReportFormType] = useState(null);
  const panelRef = useRef(null);

  // Focus first interactive element when panel opens
  useEffect(() => {
    const timer = setTimeout(() => {
      const el = panelRef.current?.querySelector('button, input, select, textarea');
      if (el) el.focus();
    }, 10);
    return () => clearTimeout(timer);
  }, []);

  // Esc closes panel (but not detail)
  useEffect(() => {
    const handleKey = (e) => {
      if (e.key === 'Escape') {
        if (selectedTicketId) {
          setSelectedTicketId(null);
        } else {
          onClose();
        }
      }
    };
    window.addEventListener('keydown', handleKey);
    return () => window.removeEventListener('keydown', handleKey);
  }, [onClose, selectedTicketId]);

  const handleTabChange = (tabId) => {
    setActiveTab(tabId);
    setSelectedTicketId(null);
    setReportFormType(null);
  };

  const handleSelectTicket = (ticketId) => {
    setSelectedTicketId(ticketId);
  };

  const handleOpenReport = (type) => {
    setReportFormType(type || null);
    setActiveTab('report');
    setSelectedTicketId(null);
  };

  const handleFormSuccess = (result) => {
    // Switch to tickets tab after a short delay so user sees success message
    setTimeout(() => {
      setActiveTab('tickets');
      setSelectedTicketId(null);
      setReportFormType(null);
    }, 1200);
  };

  const currentTabLabel = TABS.find((t) => t.id === activeTab)?.label || '';

  return (
    <div
      ref={panelRef}
      role="dialog"
      aria-modal="true"
      aria-label="Help and Feedback"
      className="bg-white rounded-xl shadow-2xl w-80 sm:w-96 overflow-hidden border border-gray-200 flex flex-col max-h-[80vh]"
    >
      {/* Header */}
      <div className="bg-indigo-600 px-4 py-3 flex items-center justify-between shrink-0">
        <div className="flex items-center gap-2">
          {selectedTicketId && (
            <button
              type="button"
              onClick={() => setSelectedTicketId(null)}
              className="text-white hover:text-indigo-100 focus:outline-none focus:ring-2 focus:ring-white rounded p-0.5"
              aria-label="Back to tickets list"
            >
              <ArrowLeftIcon className="h-4 w-4" />
            </button>
          )}
          <h2 className="text-white font-semibold text-sm">
            {selectedTicketId ? 'Ticket Detail' : 'Help & Feedback'}
          </h2>
        </div>
        <button
          type="button"
          onClick={onClose}
          className="text-white hover:text-indigo-100 focus:outline-none focus:ring-2 focus:ring-white rounded p-0.5"
          aria-label="Close Help and Feedback"
        >
          <XMarkIcon className="h-5 w-5" />
        </button>
      </div>

      {/* Tabs (hidden when viewing ticket detail) */}
      {!selectedTicketId && (
        <div className="border-b border-gray-200 shrink-0">
          <nav className="flex" aria-label="Help tabs">
            {TABS.map((tab) => {
              const Icon = tab.icon;
              const isActive = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => handleTabChange(tab.id)}
                  className={`flex-1 flex items-center justify-center gap-1 px-2 py-2 text-xs font-medium border-b-2 transition focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-1 ${
                    isActive
                      ? 'border-indigo-600 text-indigo-700'
                      : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
                  }`}
                  aria-selected={isActive}
                  role="tab"
                >
                  <Icon className="h-4 w-4" />
                  <span className="hidden sm:inline">{tab.label}</span>
                </button>
              );
            })}
          </nav>
        </div>
      )}

      {/* Content */}
      <div className="p-4 overflow-y-auto flex-1 min-h-0">
        {selectedTicketId ? (
          <SupportTicketDetail
            ticketId={selectedTicketId}
            onBack={() => setSelectedTicketId(null)}
          />
        ) : (
          <>
            {activeTab === 'help' && (
              <SupportHelpSearch onOpenReport={handleOpenReport} />
            )}
            {activeTab === 'actions' && (
              <SupportQuickActions
                onOpenForm={(type) => handleOpenReport(type)}
                onChangeTab={(tab, type) => {
                  setActiveTab(tab);
                  setReportFormType(type);
                }}
              />
            )}
            {activeTab === 'report' && (
              <SupportTicketForm
                onSuccess={handleFormSuccess}
                initialType={reportFormType}
              />
            )}
            {activeTab === 'tickets' && (
              <SupportTicketsList
                onSelectTicket={handleSelectTicket}
                onOpenReport={() => handleOpenReport()}
              />
            )}
          </>
        )}
      </div>

      {/* Status region */}
      <div aria-live="polite" className="sr-only" id="support-widget-status">
        {currentTabLabel && `Viewing ${currentTabLabel} tab`}
      </div>
    </div>
  );
}

SupportPanel.propTypes = {
  onClose: PropTypes.func.isRequired,
};
