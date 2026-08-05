import React, { useState, useEffect } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { getFriendlyErrorMessage } from '../../../utils/errors';
import logger from '../../../utils/logger';
import {
  getEmailTemplateById,
  createEmailTemplate,
  updateEmailTemplate,
  getEmailTemplateVersions,
  rollbackEmailTemplateVersion,
} from '../../../api/emailTemplates';
import {
  ArrowLeftIcon,
  CheckIcon,
  EyeIcon,
  ClockIcon,
  UserIcon,
  DocumentTextIcon,
} from '@heroicons/react/24/outline';
import EmailTemplatePreview from './EmailTemplatePreview';
import { ConfirmationDialog } from '../../../components/shared/ConfirmationDialog';

const TEMPLATE_CATEGORIES = ['transactional', 'marketing', 'notification', 'system'];

const AVAILABLE_VARIABLES = [
  { name: 'first_name', description: 'User first name' },
  { name: 'last_name', description: 'User last name' },
  { name: 'email', description: 'User email address' },
  { name: 'verification_link', description: 'Email verification link' },
  { name: 'reset_link', description: 'Password reset link' },
  { name: 'dashboard_url', description: 'Dashboard URL' },
  { name: 'login_url', description: 'Login URL' },
  { name: 'app_name', description: 'Application name' },
  { name: 'invite_link', description: 'Invitation link' },
  { name: 'invited_by', description: 'Name of person who sent invite' },
  { name: 'expiry_hours', description: 'Link expiry in hours' },
  { name: 'contact_url', description: 'Contact/support URL' },
  { name: 'security_url', description: 'Security settings URL' },
];

export default function EmailTemplateEditor() {
  const navigate = useNavigate();
  const location = useLocation();
  const templateId = location.pathname.split('/').pop();
  const isNew = templateId === 'new';

  const [loading, setLoading] = useState(!isNew);
  const [saving, setSaving] = useState(false);
  const [showPreview, setShowPreview] = useState(false);
  const [showVersions, setShowVersions] = useState(false);

  const [formData, setFormData] = useState({
    template_key: '',
    subject: '',
    html_content: '',
    text_content: '',
    from_email: 'noreply@forgecircle.com',
    from_name: 'ForgeCircle Platform',
    category: 'transactional',
    is_active: true,
  });

  const [changeNotes, setChangeNotes] = useState('');
  const [versions, setVersions] = useState([]);
  const [loadingVersions, setLoadingVersions] = useState(false);

  // Confirmation dialog state
  const [confirmDialog, setConfirmDialog] = useState(null);

  useEffect(() => {
    if (!isNew) {
      loadTemplate();
    } else if (location.state?.cloneFrom) {
      // Clone from existing template
      const clone = location.state.cloneFrom;
      setFormData({
        ...formData,
        template_key: location.state.newKey || `${clone.template_key}_copy`,
        subject: clone.subject,
        html_content: clone.html_content,
        text_content: clone.text_content,
        from_email: clone.from_email,
        from_name: clone.from_name,
        category: clone.category,
        is_active: false, // Cloned templates start inactive
      });
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [isNew, templateId, location.state]); // intentionally omitting formData and loadTemplate — stable references

  const loadTemplate = async () => {
    setLoading(true);
    try {
      const template = await getEmailTemplateById(templateId);
      if (template) {
        setFormData({
          template_key: template.template_key,
          subject: template.subject,
          html_content: template.html_content,
          text_content: template.text_content || '',
          from_email: template.from_email,
          from_name: template.from_name,
          category: template.category,
          is_active: template.is_active,
        });
      }
    } catch (err) {
      logger.error('Error loading template:', err);
      toast.error(
        `Failed to load template: ${getFriendlyErrorMessage(
          err,
          'Unable to load email template.'
        )}`
      );
    } finally {
      setLoading(false);
    }
  };

  const loadVersions = async () => {
    setLoadingVersions(true);
    try {
      const data = await getEmailTemplateVersions({ templateId });
      setVersions(data || []);
    } catch (err) {
      logger.error('Error loading versions:', err);
      toast.error('Failed to load version history');
    } finally {
      setLoadingVersions(false);
    }
  };

  const handleSave = async () => {
    if (!formData.template_key || !formData.subject || !formData.html_content) {
      toast.error('Template key, subject, and HTML content are required');
      return;
    }

    setSaving(true);
    try {
      if (isNew) {
        await createEmailTemplate({
          templateKey: formData.template_key,
          subject: formData.subject,
          htmlContent: formData.html_content,
          textContent: formData.text_content || null,
          fromEmail: formData.from_email,
          fromName: formData.from_name,
          category: formData.category,
          isActive: formData.is_active,
        });
        toast.success('Template created successfully');
      } else {
        await updateEmailTemplate({
          templateId,
          subject: formData.subject,
          htmlContent: formData.html_content,
          textContent: formData.text_content || null,
          fromEmail: formData.from_email,
          fromName: formData.from_name,
          category: formData.category,
          isActive: formData.is_active,
          changeNotes: changeNotes || null,
        });
        toast.success('Template updated successfully');
        // Reload versions after update
        if (showVersions) {
          await loadVersions();
        }
      }
      navigate('/admin/email-templates');
    } catch (err) {
      logger.error('Error saving template:', err);
      toast.error(
        `Failed to save template: ${getFriendlyErrorMessage(
          err,
          'Unable to save email template.'
        )}`
      );
    } finally {
      setSaving(false);
    }
  };

  const handleRollback = (versionNumber) => {
    setConfirmDialog({
      title: 'Rollback Version',
      description: `Rollback to version ${versionNumber}? This will create a new version.`,
      confirmText: 'Rollback',
      variant: 'warning',
      onConfirm: async () => {
        setConfirmDialog(null);
        try {
          await rollbackEmailTemplateVersion({ templateId, versionNumber });
          toast.success('Template rolled back successfully');
          await loadTemplate();
          await loadVersions();
        } catch (err) {
          logger.error('Error rolling back:', err);
          toast.error('Failed to rollback template');
        }
      },
    });
  };

  const insertVariable = (variableName) => {
    const variable = `{{${variableName}}}`;
    setFormData({
      ...formData,
      html_content: formData.html_content + variable,
      text_content: formData.text_content + variable,
    });
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-screen">
        <div className="spinner spinner-lg" aria-hidden="true" />
      </div>
    );
  }

  return (
    <div className="bg-[var(--fc-surface-soft)] min-h-screen p-4 sm:p-6 lg:p-8">
      <div className="max-w-7xl mx-auto">
        {/* Header */}
        <div className="mb-6 sm:mb-8 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div className="flex items-center gap-4">
            <button
              onClick={() => navigate('/admin/email-templates')}
              className="p-2 text-[var(--fc-text-body)] hover:text-[var(--fc-text-heading)] hover:bg-[var(--fc-border-soft)] rounded-lg transition-colors"
            >
              <ArrowLeftIcon className="w-5 h-5" />
            </button>
            <div>
              <h1 className="text-2xl sm:text-3xl font-bold text-[var(--fc-text-heading)]">
                {isNew ? 'New Email Template' : 'Edit Email Template'}
              </h1>
              <p className="mt-1 text-[var(--fc-text-body)] text-sm sm:text-base">
                {formData.template_key || 'Untitled Template'}
              </p>
            </div>
          </div>
          <div className="flex gap-3">
            <button
              onClick={() => setShowPreview(!showPreview)}
              className="inline-flex items-center px-4 py-2 border border-[var(--fc-border-strong)] text-[var(--fc-text-body)] rounded-lg hover:bg-[var(--fc-surface-soft)] transition-colors font-medium"
            >
              <EyeIcon className="w-5 h-5 mr-2" />
              {showPreview ? 'Hide Preview' : 'Preview'}
            </button>
            <button
              onClick={handleSave}
              disabled={saving}
              className="inline-flex items-center px-4 py-2 bg-ocean-600 text-[var(--fc-text-on-primary)] rounded-lg hover:bg-ocean-700 transition-colors font-medium disabled:opacity-50 disabled:cursor-not-allowed"
            >
              <CheckIcon className="w-5 h-5 mr-2" />
              {saving ? 'Saving...' : 'Save'}
            </button>
          </div>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
          {/* Main Form */}
          <div className="lg:col-span-2 space-y-6">
            <div className="bg-[var(--fc-surface)] p-4 sm:p-6 rounded-2xl shadow-lg">
              <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-4">Template Details</h2>

              <div className="space-y-4">
                <div>
                  <label className="block text-sm font-medium text-[var(--fc-text-body)] mb-1">
                    Template Key *
                  </label>
                  <input
                    type="text"
                    value={formData.template_key}
                    onChange={(e) => setFormData({ ...formData, template_key: e.target.value })}
                    disabled={!isNew}
                    className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 disabled:bg-[var(--fc-border-soft)] font-mono"
                    placeholder="welcome_email"
                  />
                  <p className="text-xs text-[var(--fc-text-muted)] mt-1">Unique identifier for the template (cannot be changed after creation)</p>
                </div>

                <div>
                  <label className="block text-sm font-medium text-[var(--fc-text-body)] mb-1">
                    Subject Line *
                  </label>
                  <input
                    type="text"
                    value={formData.subject}
                    onChange={(e) => setFormData({ ...formData, subject: e.target.value })}
                    className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
                    placeholder="Welcome to our platform!"
                  />
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-[var(--fc-text-body)] mb-1">
                      From Email
                    </label>
                    <input
                      type="email"
                      value={formData.from_email}
                      onChange={(e) => setFormData({ ...formData, from_email: e.target.value })}
                      className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
                      placeholder="noreply@forgecircle.com"
                    />
                  </div>
                  <div>
                    <label className="block text-sm font-medium text-[var(--fc-text-body)] mb-1">
                      From Name
                    </label>
                    <input
                      type="text"
                      value={formData.from_name}
                      onChange={(e) => setFormData({ ...formData, from_name: e.target.value })}
                      className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
                      placeholder="ForgeCircle Platform"
                    />
                  </div>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-sm font-medium text-[var(--fc-text-body)] mb-1">
                      Category
                    </label>
                    <select
                      value={formData.category}
                      onChange={(e) => setFormData({ ...formData, category: e.target.value })}
                      className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
                    >
                      {TEMPLATE_CATEGORIES.map((cat) => (
                        <option key={cat} value={cat}>
                          {cat.charAt(0).toUpperCase() + cat.slice(1)}
                        </option>
                      ))}
                    </select>
                  </div>
                  <div className="flex items-center pt-6">
                    <label className="flex items-center cursor-pointer">
                      <input
                        type="checkbox"
                        checked={formData.is_active}
                        onChange={(e) => setFormData({ ...formData, is_active: e.target.checked })}
                        className="w-4 h-4 text-ocean-600 border-[var(--fc-border-strong)] rounded focus:ring-ocean-500"
                      />
                      <span className="ml-2 text-sm text-[var(--fc-text-body)]">Active</span>
                    </label>
                  </div>
                </div>
              </div>
            </div>

            <div className="bg-[var(--fc-surface)] p-4 sm:p-6 rounded-2xl shadow-lg">
              <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-4">HTML Content *</h2>
              <textarea
                value={formData.html_content}
                onChange={(e) => setFormData({ ...formData, html_content: e.target.value })}
                rows={15}
                className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 font-mono text-sm"
                placeholder="<html><body><h1>Hello {{first_name}}</h1>...</body></html>"
              />
            </div>

            <div className="bg-[var(--fc-surface)] p-4 sm:p-6 rounded-2xl shadow-lg">
              <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-4">Plain Text Content</h2>
              <textarea
                value={formData.text_content}
                onChange={(e) => setFormData({ ...formData, text_content: e.target.value })}
                rows={5}
                className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 font-mono text-sm"
                placeholder="Hello {{first_name}}, welcome to our platform..."
              />
              <p className="text-xs text-[var(--fc-text-muted)] mt-1">Optional fallback for email clients that don't support HTML</p>
            </div>

            {!isNew && (
              <div className="bg-[var(--fc-surface)] p-4 sm:p-6 rounded-2xl shadow-lg">
                <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-4">Change Notes</h2>
                <textarea
                  value={changeNotes}
                  onChange={(e) => setChangeNotes(e.target.value)}
                  rows={2}
                  className="w-full px-3 py-2 border border-[var(--fc-border-strong)] rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 text-sm"
                  placeholder="Describe what changed in this version..."
                />
              </div>
            )}
          </div>

          {/* Sidebar */}
          <div className="space-y-6">
            {/* Available Variables */}
            <div className="bg-[var(--fc-surface)] p-4 sm:p-6 rounded-2xl shadow-lg">
              <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] mb-4 flex items-center">
                <DocumentTextIcon className="w-5 h-5 mr-2 text-ocean-500" />
                Available Variables
              </h2>
              <p className="text-sm text-[var(--fc-text-body)] mb-4">
                Click to insert into template
              </p>
              <div className="space-y-2">
                {AVAILABLE_VARIABLES.map((variable) => (
                  <button
                    key={variable.name}
                    onClick={() => insertVariable(variable.name)}
                    className="w-full text-left px-3 py-2 text-sm bg-[var(--fc-surface-soft)] hover:bg-ocean-50 rounded-lg transition-colors group"
                  >
                    <code className="text-ocean-600 font-mono">{`{{${variable.name}}}`}</code>
                    <p className="text-xs text-[var(--fc-text-muted)] mt-1">{variable.description}</p>
                  </button>
                ))}
              </div>
            </div>

            {/* Version History */}
            {!isNew && (
              <div className="bg-[var(--fc-surface)] p-4 sm:p-6 rounded-2xl shadow-lg">
                <div className="flex items-center justify-between mb-4">
                  <h2 className="text-lg font-semibold text-[var(--fc-text-heading)] flex items-center">
                    <ClockIcon className="w-5 h-5 mr-2 text-ocean-500" />
                    Version History
                  </h2>
                  <button
                    onClick={() => {
                      if (showVersions) {
                        setShowVersions(false);
                      } else {
                        setShowVersions(true);
                        loadVersions();
                      }
                    }}
                    className="text-sm text-ocean-600 hover:text-ocean-800"
                  >
                    {showVersions ? 'Hide' : 'Show'}
                  </button>
                </div>
                {showVersions ? (
                  loadingVersions ? (
                    <div className="flex items-center justify-center py-4">
                      <div className="spinner" aria-hidden="true" />
                    </div>
                  ) : versions.length === 0 ? (
                    <div>
                      <p className="text-sm text-[var(--fc-text-muted)]">No version history available</p>
                      <div style={{ fontSize: '13px', marginTop: '4px', color: '#6b7280' }}>
                        Save changes to this template to create the first version.
                      </div>
                    </div>
                  ) : (
                    <div className="space-y-3 max-h-96 overflow-y-auto">
                      {versions.map((version) => (
                        <div
                          key={version.id}
                          className="p-3 bg-[var(--fc-surface-soft)] rounded-lg text-sm"
                        >
                          <div className="flex items-center justify-between mb-1">
                            <span className="font-medium text-[var(--fc-text-heading)]">
                              Version {version.version_number}
                            </span>
                            <button
                              onClick={() => handleRollback(version.version_number)}
                              className="text-xs text-ocean-600 hover:text-ocean-800"
                            >
                              Rollback
                            </button>
                          </div>
                          {version.change_notes && (
                            <p className="text-[var(--fc-text-body)] text-xs mb-1">{version.change_notes}</p>
                          )}
                          <div className="flex items-center gap-2 text-xs text-[var(--fc-text-muted)]">
                            <UserIcon className="w-3 h-3" />
                            <span>{version.changed_by_name || 'Unknown'}</span>
                            <span>•</span>
                            <span>{new Date(version.created_at).toLocaleString()}</span>
                          </div>
                        </div>
                      ))}
                    </div>
                  )
                ) : (
                  <p className="text-sm text-[var(--fc-text-muted)]">Click "Show" to view version history</p>
                )}
              </div>
            )}
          </div>
        </div>

        {/* Preview Panel */}
        {showPreview && (
          <div className="mt-6">
            <EmailTemplatePreview
              subject={formData.subject}
              htmlContent={formData.html_content}
              textContent={formData.text_content}
              onClose={() => setShowPreview(false)}
            />
          </div>
        )}

        <ConfirmationDialog
          isOpen={!!confirmDialog}
          onClose={() => setConfirmDialog(null)}
          onConfirm={confirmDialog?.onConfirm}
          title={confirmDialog?.title || ''}
          description={confirmDialog?.description || ''}
          confirmText={confirmDialog?.confirmText || 'Confirm'}
          variant={confirmDialog?.variant || 'danger'}
          itemName={confirmDialog?.itemName}
          loading={confirmDialog?.loading}
        >
          {confirmDialog?.children}
        </ConfirmationDialog>
      </div>
    </div>
  );
}

