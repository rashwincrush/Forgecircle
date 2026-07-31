/**
 * useDataActionGuard — Hook for blocking data exfiltration during view-as
 *
 * Returns guard functions that check both:
 *   1. The user's permissions (via capabilityAdapter)
 *   2. Whether view-as mode is active (via ViewAsRoleContext)
 *
 * When either check fails, the data action is blocked.
 *
 * Usage:
 *   const { canDownload, canUpload, canExport, canImport, blockReason } = useDataActionGuard();
 *   if (!canDownload) return <DisabledButton tooltip={blockReason} />;
 */

import { useContext } from 'react';
import { useAuth } from '../contexts/AuthContext';
import { ViewAsRoleContext } from '../contexts/ViewAsRoleContext';
import {
  canUploadData,
  canDownloadData,
  canExportData,
  canImportData,
} from '../utils/capabilityAdapter';

export function useDataActionGuard() {
  const { permissions } = useAuth();
  const viewAsCtx = useContext(ViewAsRoleContext);
  const isViewAsActive = viewAsCtx?.isViewAsActive ?? false;
  const isTenantViewAsMode = viewAsCtx?.isTenantViewAsMode ?? false;
  const isPreviewMode = viewAsCtx?.isPreviewMode ?? false;

  // Determine block reason for UI feedback
  let blockReason = null;
  if (isTenantViewAsMode) {
    blockReason = 'Data actions are blocked during tenant view-as (read-only access)';
  } else if (isPreviewMode) {
    blockReason = 'Data actions are blocked during role preview (read-only mode)';
  }

  return {
    canUpload: canUploadData(permissions, isViewAsActive),
    canDownload: canDownloadData(permissions, isViewAsActive),
    canExport: canExportData(permissions, isViewAsActive),
    canImport: canImportData(permissions, isViewAsActive),
    isViewAsActive,
    isTenantViewAsMode,
    isPreviewMode,
    blockReason,
  };
}

export default useDataActionGuard;
