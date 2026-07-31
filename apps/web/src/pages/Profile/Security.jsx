import React, { useState, useEffect } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import {
  LockClosedIcon,
  ShieldCheckIcon,
  ArrowDownTrayIcon,
  ExclamationTriangleIcon,
  UserMinusIcon,
  ArrowRightIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import logger from '../../utils/logger';
import { toast } from 'react-hot-toast';
import SecurityPasswordForm from '../../components/Profile/SecurityPasswordForm';
import SecurityQuestionForm from '../../components/Profile/SecurityQuestionForm';
import SessionManager from '../../components/Settings/SessionManager';
import { profileAnalytics } from '../../utils/profileAnalytics';
import useDataActionGuard from '../../hooks/useDataActionGuard';
import { ConfirmationDialog } from '../../components/shared';

const FIELD_CLASS =
  'w-full rounded-2xl border border-[var(--fc-border)] bg-[var(--fc-surface)] px-4 py-3 text-sm text-[var(--fc-text-heading)] placeholder-[var(--fc-text-light)] shadow-sm focus:border-[var(--fc-primary)] focus:outline-none focus:ring-4 focus:ring-[rgba(65,101,225,0.12)] min-h-[44px]';

const SectionCard = ({ icon: Icon, title, description, children, variant = 'default' }) => {
  const borderColor = variant === 'danger'
    ? 'border-red-200'
    : 'border-[var(--fc-border)]';
  const bgClass = variant === 'danger'
    ? 'bg-red-50'
    : 'bg-[var(--fc-surface)]';
  return (
    <div className={`fc-card ${bgClass} ${borderColor}`}>
      <div className="flex items-start gap-4 mb-4">
        <div className={`w-11 h-11 rounded-xl flex items-center justify-center flex-shrink-0 ${variant === 'danger' ? 'bg-red-100' : 'bg-[var(--fc-primary-soft)]'}`}>
          <Icon className={`w-6 h-6 ${variant === 'danger' ? 'text-red-600' : 'text-[var(--fc-primary-text)]'}`} />
        </div>
        <div>
          <h2 className="text-lg font-bold fc-heading">{title}</h2>
          <p className="text-sm fc-body mt-0.5">{description}</p>
        </div>
      </div>
      <div className="pl-[60px]">{children}</div>
    </div>
  );
};

export default function Security() {
  const { t } = useTranslation();
  const { user } = useAuth();
  const [deleteDialogOpen, setDeleteDialogOpen] = useState(false);

  if (!user) {
    return (
      <main className="max-w-7xl mx-auto px-4 py-6" role="main">
        <p className="fc-body">{t('security.pleaseLogin')}</p>
      </main>
    );
  }

  return (
    <main className="max-w-7xl mx-auto px-4 py-6" role="main">
      <header className="mb-8">
        <p className="text-sm fc-muted mb-2">{t('security.accountSettings')}</p>
        <h1 className="text-3xl sm:text-4xl font-bold fc-heading tracking-tight">{t('security.securityPrivacy')}</h1>
        <p className="text-base fc-body mt-2 max-w-2xl">
          {t('security.securityPrivacyDesc')}
        </p>
      </header>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Main settings */}
        <div className="lg:col-span-2 space-y-6">
          <SectionCard
            icon={LockClosedIcon}
            title={t('security.password')}
            description={t('security.passwordDesc')}
          >
            <SecurityPasswordForm
              user={user}
              providers={user?.app_metadata?.providers || []}
            />
          </SectionCard>

          <SectionCard
            icon={ShieldCheckIcon}
            title={t('security.securityQuestion')}
            description={t('security.securityQuestionDesc')}
          >
            <SecurityQuestionForm />
          </SectionCard>

          {/* P2-SEC: Active session management */}
          <SessionManager />

          <DataExportSection />

          <SectionCard
            icon={UserMinusIcon}
            title={t('security.deleteAccount')}
            description={t('security.deleteAccountDesc')}
            variant="danger"
          >
            <div className="space-y-4">
              <p className="text-sm fc-body">
                {t('security.deleteWarning')}
              </p>
              <button
                onClick={() => setDeleteDialogOpen(true)}
                className="inline-flex items-center justify-center gap-2 px-5 py-2.5 rounded-2xl border-2 border-red-600 text-red-600 text-sm font-semibold hover:bg-red-600 hover:text-white transition-colors min-h-[44px] focus:outline-none focus-visible:ring-2 focus-visible:ring-red-500 focus-visible:ring-offset-2"
              >
                <ExclamationTriangleIcon className="w-4 h-4" />
                {t('security.requestDeletion')}
              </button>
            </div>
          </SectionCard>
        </div>

        {/* Sidebar */}
        <aside className="space-y-5">
          <div className="fc-card p-6">
            <div className="w-12 h-12 rounded-2xl bg-[var(--fc-primary-soft)] flex items-center justify-center mb-4">
              <ShieldCheckIcon className="w-6 h-6 text-[var(--fc-primary-text)]" />
            </div>
            <h2 className="text-lg font-bold fc-heading mb-2">{t('security.privacyCenter')}</h2>
            <p className="text-sm fc-body mb-5">
              {t('security.privacyCenterDesc')}
            </p>
            <Link
              to="/privacy-center"
              className="fc-btn-secondary inline-flex items-center justify-center gap-2 w-full px-5 py-2.5 text-sm min-h-[44px]"
            >
              {t('security.goToPrivacyCenter')}
              <ArrowRightIcon className="w-4 h-4" />
            </Link>
          </div>
        </aside>
      </div>

      <DeleteAccountDialog
        isOpen={deleteDialogOpen}
        onClose={() => setDeleteDialogOpen(false)}
        user={user}
      />
    </main>
  );
}

function DataExportSection() {
  const { t } = useTranslation();
  const { canExport, canDownload, blockReason } = useDataActionGuard();
  const [loading, setLoading] = useState(false);
  const [exportData, setExportData] = useState(null);
  const [recentExport, setRecentExport] = useState(null);

  useEffect(() => {
    checkRecentExport();
  }, []);

  const checkRecentExport = async () => {
    try {
      const { data, error } = await supabase
        .from('user_data_exports')
        .select('*')
        .eq('status', 'ready')
        .gt('expires_at', new Date().toISOString())
        .order('requested_at', { ascending: false })
        .limit(1)
        .single();
      if (data && !error) setRecentExport(data);
    } catch (e) {
      // No recent export found, that's fine
    }
  };

  const handleRequestExport = async () => {
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('request_my_data_export');
      if (error) throw error;
      if (data?.existing) {
        toast.info(t('security.recentExportAvailable'));
        setRecentExport(data);
      } else if (data?.success) {
        toast.success(data.message || t('security.exportReady'));
        setExportData(data);
        setRecentExport(data);
        profileAnalytics.dataExportRequested();
      } else {
        toast.error(data?.error || t('security.failedToCreateExport'));
      }
    } catch (err) {
      toast.error(t('security.failedToExportData', { error: err.message }));
    } finally {
      setLoading(false);
    }
  };

  const handleDownload = async () => {
    const exportId = exportData?.export_id || recentExport?.id;
    if (!exportId) return;
    try {
      const { data, error } = await supabase.rpc('get_my_export_download_url', {
        p_export_id: exportId
      });
      if (error) throw error;
      if (data?.success && data?.data) {
        const jsonStr = JSON.stringify(data.data, null, 2);
        const blob = new Blob([jsonStr], { type: 'application/json' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = `forgecircle-data-export-${new Date().toISOString().split('T')[0]}.json`;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
        toast.success(t('security.downloadStarted'));
        profileAnalytics.dataExportDownloaded();
      } else {
        toast.error(data?.error || 'Export not available');
      }
    } catch (err) {
      toast.error(t('security.failedToDownload', { error: err.message }));
    }
  };

  const activeExport = exportData || recentExport;
  const canRequestNew = !recentExport || (
    new Date(recentExport.requested_at) < new Date(Date.now() - 24 * 60 * 60 * 1000)
  );

  return (
    <SectionCard
      icon={ArrowDownTrayIcon}
      title={t('security.exportMyData')}
      description={t('security.exportDataDesc')}
    >
      <div className="space-y-4">
        <p className="text-sm fc-body">
          {t('security.exportIncludes')}
        </p>
        {activeExport?.status === 'ready' && (
          <div className="rounded-xl border border-green-200 bg-green-50 px-4 py-3 text-sm text-green-900">
            <p>
              {t('security.yourExportReady')}
              {activeExport?.file_size_bytes && (
                <span> ({t('security.size', { size: (activeExport.file_size_bytes / 1024).toFixed(1) })})</span>
              )}
            </p>
            {activeExport?.expires_at && (
              <p className="text-xs mt-1 text-green-700">
                {t('security.linkExpiresOn', { date: new Date(activeExport.expires_at).toLocaleDateString() })}
              </p>
            )}
            <button
              onClick={canDownload ? handleDownload : undefined}
              disabled={!canDownload}
              title={!canDownload ? blockReason : ''}
              className="mt-2 fc-btn-primary inline-flex items-center gap-2 px-4 py-2 text-xs min-h-[36px] disabled:opacity-50 disabled:cursor-not-allowed"
            >
              <ArrowDownTrayIcon className="w-4 h-4" />
              {t('security.downloadJSON')}
            </button>
          </div>
        )}
        {recentExport && !canRequestNew && (
          <div className="rounded-xl border border-blue-200 bg-blue-50 px-4 py-3 text-sm text-blue-900">
            {t('security.requestedExportOn', { date: new Date(recentExport.requested_at).toLocaleDateString() })}
            {' '}
            {t('security.canRequestAfter24h')}
          </div>
        )}
        <button
          onClick={canExport ? handleRequestExport : undefined}
          disabled={loading || (recentExport && !canRequestNew) || !canExport}
          title={!canExport ? blockReason : ''}
          className="fc-btn-secondary inline-flex items-center justify-center gap-2 px-5 py-2.5 text-sm min-h-[44px] disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {loading ? t('security.creatingExport') : (activeExport?.status === 'ready' ? t('security.generateNewExport') : t('security.requestDataExport'))}
        </button>
        <p className="text-xs fc-muted">
          {t('security.exportNote')}
        </p>
      </div>
    </SectionCard>
  );
}

function DeleteAccountDialog({ isOpen, onClose, user }) {
  const { t } = useTranslation();
  const [confirmText, setConfirmText] = useState('');
  const [loading, setLoading] = useState(false);
  const [requested, setRequested] = useState(false);

  useEffect(() => {
    if (isOpen) setConfirmText('');
  }, [isOpen]);

  const handleDelete = async () => {
    if (confirmText !== 'DELETE') {
      toast.error(t('security.pleaseTypeDelete'));
      return;
    }
    setLoading(true);
    try {
      const { data, error } = await supabase.rpc('request_account_deletion', {
        p_reason: 'User self-requested deletion'
      });
      if (error) throw error;
      if (!data?.success) throw new Error(data?.error || 'Deletion request failed');
      toast.success(data.message || 'Account deletion requested');
      setRequested(true);
      onClose();
    } catch (err) {
      logger.error('Account deletion request failed:', err);
      toast.error(err.message || 'Failed to submit deletion request');
    } finally {
      setLoading(false);
    }
  };

  if (requested) {
    return (
      <div className="rounded-xl border border-yellow-200 bg-yellow-50 px-4 py-3 text-sm text-yellow-900 mt-6">
        {t('security.deletionSubmitted')}
        {' '}
        {t('security.contactSupportCancel')}
      </div>
    );
  }

  return (
    <ConfirmationDialog
      isOpen={isOpen}
      onClose={onClose}
      onConfirm={handleDelete}
      title={t('security.confirmDeletion')}
      description={t('security.confirmDeletionDesc')}
      confirmText={t('security.permanentlyDelete')}
      variant="danger"
      confirmDisabled={confirmText !== 'DELETE' || loading}
      loading={loading}
    >
      <div className="mt-4 space-y-4">
        <div className="rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-900">
          {t('security.cannotBeUndone')}
        </div>
        <div>
          <label htmlFor="delete-confirm" className="block text-sm font-medium text-[var(--fc-text-body)] mb-1.5">
            {t('security.typeDeleteConfirm')}
          </label>
          <input
            id="delete-confirm"
            type="text"
            value={confirmText}
            onChange={(e) => setConfirmText(e.target.value)}
            placeholder={t('security.typeDelete')}
            className={FIELD_CLASS}
            autoFocus
          />
        </div>
      </div>
    </ConfirmationDialog>
  );
}
