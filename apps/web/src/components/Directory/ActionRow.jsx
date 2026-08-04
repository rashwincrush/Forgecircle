import React, { useMemo, useState } from 'react';
import PropTypes from 'prop-types';
import { useNavigate } from 'react-router-dom';

import { idempotentConnect, cancelPending, acceptPending, declinePending, removeConnection } from '../../utils/connections';
import ShareProfileModal from './ShareProfileModal';
import { useAuth } from '../../contexts/AuthContext';
import { buildDirectoryProfilePath, buildMessagesPath } from '../../utils/canonicalRoutes';

export default function ActionRow({ meId, otherId, rel, onChanged }) {
  const [busy, setBusy] = useState(false);
  const [shareOpen, setShareOpen] = useState(false);
  const navigate = useNavigate();
  const { isFullyApproved, approvalStatus } = useAuth();
  const profileUrl = useMemo(() => `${window.location.origin}${buildDirectoryProfilePath(otherId)}`, [otherId]);
  const rawStatus = rel?.status ?? null;
  const side = rel?.pending_side ?? null;
  // Treat 'removed' and 'declined' as no active connection (idle)
  const status = (rawStatus === 'removed' || rawStatus === 'declined') ? null : rawStatus;

  const safeRun = async (fn) => {
    try {
      setBusy(true);
      await fn();
    } finally {
      setBusy(false);
      onChanged?.();
    }
  };

  const connect = async () => safeRun(async () => {
    await idempotentConnect(meId, otherId, rel);
  });

  const cancel = async () => safeRun(async () => {
    await cancelPending(meId, otherId);
  });

  const accept = async () => safeRun(async () => {
    await acceptPending(meId, otherId);
  });

  const decline = async () => safeRun(async () => {
    await declinePending(meId, otherId);
  });

  const remove = async () => safeRun(async () => {
    await removeConnection(meId, otherId);
  });

  const message = () => {
    navigate(buildMessagesPath({ peer: otherId }));
  };

  const share = async () => {
    setShareOpen(true);
  };

  return (
    <div className="flex flex-wrap gap-2 mt-3">
      {!status && (
        <button
          data-testid="connection-request-button"
          className="btn-ocean px-3 py-1.5 rounded-lg"
          disabled={busy || !isFullyApproved}
          onClick={isFullyApproved ? connect : undefined}
        >
          {isFullyApproved
            ? 'Connect'
            : approvalStatus === 'pending'
              ? 'Pending approval – cannot connect'
              : 'Cannot connect'}
        </button>
      )}

      {status === 'pending' && side === 'sent' && (
        <>
          <button data-testid="connection-pending-badge" className="btn-ghost px-3 py-1.5 rounded-lg disabled:opacity-50" disabled>Pending…</button>
          <button data-testid="connection-cancel-button" className="btn-outline px-3 py-1.5 rounded-lg" disabled={busy} onClick={cancel}>Cancel</button>
        </>
      )}

      {status === 'pending' && side === 'received' && (
        <>
          <button data-testid="connection-accept-button" className="btn-success px-3 py-1.5 rounded-lg" disabled={busy} onClick={accept}>Accept</button>
          <button data-testid="connection-reject-button" className="btn-outline px-3 py-1.5 rounded-lg" disabled={busy} onClick={decline}>Decline</button>
        </>
      )}

      {['accepted','connected'].includes(status) && (
        <>
          <button data-testid="connection-message-button" className="btn-ocean px-3 py-1.5 rounded-lg" onClick={message}>Message</button>
          <button data-testid="connection-remove-button" className="btn-outline px-3 py-1.5 rounded-lg" disabled={busy} onClick={remove}>Remove</button>
        </>
      )}

      <button data-testid="connection-share-button" className="btn-ghost px-3 py-1.5 rounded-lg" onClick={share}>Share</button>
      <ShareProfileModal open={shareOpen} onClose={() => setShareOpen(false)} url={profileUrl} />
      {!isFullyApproved && !status && (
        <p className="w-full text-xs text-slate-700" role="note">
          {approvalStatus === 'pending'
            ? 'Your account is pending approval. You can browse profiles but cannot send new connection requests yet.'
            : 'You are not allowed to send new connection requests.'}
        </p>
      )}
    </div>
  );
}

ActionRow.propTypes = {
  meId: PropTypes.string.isRequired,
  otherId: PropTypes.string.isRequired,
  rel: PropTypes.shape({
    status: PropTypes.string,
    pending_side: PropTypes.string,
  }),
  onChanged: PropTypes.func,
};

ActionRow.defaultProps = {
  rel: null,
  onChanged: null,
};
