import React, { useEffect, useRef, useState } from 'react';
import PropTypes from 'prop-types';

export default function ChipBar({ counts, active, onChange, showEmployers = false, showConnections = false }) {
  const [openMenu, setOpenMenu] = useState(null); // 'roles' | 'connections' | null
  const containerRef = useRef(null);

  // Close any open dropdown when clicking anywhere outside the chip bar
  useEffect(() => {
    const handlePointerDown = (event) => {
      if (!openMenu) return; // nothing open
      if (!containerRef.current) return;
      if (!containerRef.current.contains(event.target)) {
        setOpenMenu(null);
      }
    };

    // Use capture phase so we fire even if inner elements stop propagation
    document.addEventListener('pointerdown', handlePointerDown, true);
    return () => {
      document.removeEventListener('pointerdown', handlePointerDown, true);
    };
  }, [openMenu]);

  const roleItems = [
    { id: 'alumni', label: 'Alumni', count: counts?.alumni, breakdown: counts?.alumniBreakdown },
    { id: 'students', label: 'Students', count: counts?.students, breakdown: counts?.studentBreakdown },
  ];
  if (showEmployers) {
    roleItems.push({ id: 'employers', label: 'Employers', count: counts?.employers, breakdown: counts?.employerBreakdown });
  }

  const connectionItems = showConnections
    ? [
        { id: 'connected', label: 'Connections', count: counts?.connected ?? 0 },
        { id: 'received', label: 'Requests received', count: counts?.received ?? 0 },
        { id: 'sent', label: 'Requests sent', count: counts?.sent ?? 0 },
      ]
    : [];

  const isRolesActive = roleItems.some(item => item.id === active);
  const isMyConnectionsActive = connectionItems.some(item => item.id === active);

  const handleSelect = (id) => {
    onChange(id);
    setOpenMenu(null);
  };

  return (
    <div ref={containerRef} className="flex flex-wrap gap-3 items-center">
      {/* Roles group: Alumni / Students / Employers */}
      <GroupChip
        groupId="roles"
        label="Members"
        items={roleItems}
        isActive={isRolesActive}
        activeLeafId={active}
        openMenu={openMenu}
        setOpenMenu={setOpenMenu}
        onSelect={handleSelect}
      />
      {/* Connections section: single dropdown under "My Connections" (admin only) */}
      {showConnections && (
        <GroupChip
          groupId="connections"
          label="My Connections"
          items={connectionItems}
          isActive={isMyConnectionsActive}
          activeLeafId={active}
          openMenu={openMenu}
          setOpenMenu={setOpenMenu}
          onSelect={handleSelect}
        />
      )}
    </div>
  );
}

function GroupChip({
  groupId,
  label,
  items,
  isActive,
  activeLeafId,
  openMenu,
  setOpenMenu,
  onSelect,
}) {
  if (!items || items.length === 0) return null;

  const isOpen = openMenu === groupId;
  const selectedItem = items.find(i => i.id === activeLeafId) || items[0];

  // Use solid white chips for both active and inactive states so the
  // "My Connections" chip doesn't look greyed out against the gradient.
  const baseClasses = isActive
    ? 'border-white shadow-lg'
    : 'border-white hover:shadow-md';

  const baseStyle = isActive
    ? { background: 'var(--fc-surface)', color: 'var(--fc-primary)', borderColor: 'var(--fc-surface)' }
    : { background: 'var(--fc-surface)', color: 'var(--fc-text-body)', borderColor: 'var(--fc-surface)' };

  return (
    <div className="relative inline-flex items-stretch">
      <button
        type="button"
        data-testid={`chip-${groupId}`}
        aria-pressed={isActive}
        aria-expanded={isOpen}
        className={`min-h-[40px] px-5 py-2 rounded-xl border-2 font-semibold text-sm flex items-center gap-2.5 transition-all duration-200 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-ocean-600 ${baseClasses}`}
        style={baseStyle}
        onClick={() => setOpenMenu(isOpen ? null : groupId)}
      >
        <span>{label}</span>
        <span className={`text-xs font-medium`} style={{ color: isActive ? 'var(--fc-primary)' : 'var(--fc-text-body)' }}>
          {/* show current selection label inside the chip */}
          {selectedItem.label}
        </span>
        <span className={`ml-1 text-xs`} style={{ color: isActive ? 'var(--fc-primary)' : 'var(--fc-text-muted)' }}>
          ▾
        </span>
      </button>
      <div
        className={`absolute right-0 top-full mt-2 w-64 max-w-[90vw] rounded-xl border shadow-2xl transform origin-top transition-all duration-150 z-30 ${
          isOpen ? 'opacity-100 scale-100 pointer-events-auto' : 'opacity-0 scale-95 pointer-events-none'
        }`}
        style={{ borderColor: 'var(--fc-border)', background: 'var(--fc-surface)' }}
      >
        <ul className="py-1 text-sm" style={{ color: 'var(--fc-text-body)' }}>
          {items.map(item => {
            const itemActive = item.id === activeLeafId;
            const bd = item.breakdown && typeof item.breakdown === 'object' ? item.breakdown : null;
            const hasBd = !!(bd && ('approved' in bd || 'pending' in bd || 'rejected' in bd || 'total' in bd));
            return (
              <li key={item.id}>
                <button
                  type="button"
                  data-testid="chip-dropdown-item"
                  className={`w-full px-4 py-2 text-left flex items-center justify-between transition-colors rounded-lg ${itemActive ? 'font-semibold' : ''}`}
                  style={itemActive ? { background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' } : undefined}
                  onClick={() => onSelect(item.id)}
                >
                  <span className="flex flex-col">
                    <span>{item.label}</span>
                    {hasBd && (
                      <span className={`mt-0.5 text-[11px]`} style={{ color: itemActive ? 'var(--fc-primary-text)' : 'var(--fc-text-muted)' }}>
                        Approved: {Number(bd.approved || 0)} · Pending: {Number(bd.pending || 0)} · Rejected: {Number(bd.rejected || 0)}
                      </span>
                    )}
                  </span>
                  {typeof item.count === 'number' && (
                    <span className={`ml-2 text-xs font-bold px-2 py-0.5 rounded-full`} style={itemActive ? { background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' } : { background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}>
                      {item.count}
                    </span>
                  )}
                </button>
              </li>
            );
          })}
        </ul>
      </div>
    </div>
  );
}

ChipBar.propTypes = {
  counts: PropTypes.shape({
    alumni: PropTypes.number,
    students: PropTypes.number,
    employers: PropTypes.number,
    connected: PropTypes.number,
    received: PropTypes.number,
    sent: PropTypes.number,
    alumniBreakdown: PropTypes.object,
    studentBreakdown: PropTypes.object,
    employerBreakdown: PropTypes.object,
  }),
  active: PropTypes.string.isRequired,
  onChange: PropTypes.func.isRequired,
  showEmployers: PropTypes.bool,
  showConnections: PropTypes.bool,
};
