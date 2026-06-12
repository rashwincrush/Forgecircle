import React, { useState } from 'react';
import { isQuickLink, coalesceAppUrl } from '../../utils/jobs';
import { isOpen } from '../../utils/deadlines';
import { disableJob } from '../../services/jobService';
import logger from '../../utils/logger';

export default function JobDetailsQuickLink({ job, viewerRole, isOwner, onChanged }: any) {
  const quick = isQuickLink(job);
  const open = isOpen(job);
  const appUrl = coalesceAppUrl(job);
  const canOwnerDisable = quick && (isOwner || viewerRole === 'admin' || viewerRole === 'super_admin');

  const [disabling, setDisabling] = useState(false);

  const handleDisable = async () => {
    if (disabling) return;
    setDisabling(true);
    const result = await disableJob(job.id);
    setDisabling(false);
    if (!result.success) {
      logger.error('Disable failed:', result.error);
    }
    onChanged?.();
  };

  return (
    <div className="max-w-3xl mx-auto flex flex-col gap-6">
      <header className="flex items-start justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold">{job.title}</h1>
          <div className="opacity-80">{job.company_name} • {job.location}</div>
        </div>
        {quick && <span className="text-xs px-2 py-1 rounded bg-gray-200">Quick Link</span>}
      </header>

      <div className="flex items-center gap-3">
        {quick && open ? (
          <a href={appUrl} target="_blank" rel="noopener noreferrer" className="inline-flex items-center px-4 py-2 rounded bg-black text-white">
            Apply Externally
          </a>
        ) : (
          <button className="px-4 py-2 rounded border" disabled>
            Applications Closed
          </button>
        )}

        {canOwnerDisable && (
          <button
            onClick={handleDisable}
            disabled={disabling}
            className={`px-4 py-2 rounded border ${disabling ? 'opacity-50 cursor-not-allowed' : ''}`}
          >
            {disabling ? 'Disabling...' : 'Disable'}
          </button>
        )}
      </div>

      {quick && (
        <p className="text-sm opacity-70">
          External listing. You will be redirected to the employer's site to apply. Availability depends on the external deadline.
        </p>
      )}

      {job?.description && String(job.description).trim() && (
        <article className="prose max-w-none whitespace-pre-wrap">{job.description}</article>
      )}
    </div>
  );
}
