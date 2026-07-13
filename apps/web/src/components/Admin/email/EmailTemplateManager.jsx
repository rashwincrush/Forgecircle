import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { getFriendlyErrorMessage } from '../../../utils/errors';
import logger from '../../../utils/logger';
import {
  getEmailTemplates,
  deleteEmailTemplate,
  testSendEmailTemplate,
} from '../../../api/emailTemplates';
import {
  EnvelopeIcon,
  PencilIcon,
  TrashIcon,
  DocumentDuplicateIcon,
  PlayIcon,
  PlusIcon,
  MagnifyingGlassIcon,
} from '@heroicons/react/24/outline';
import { ConfirmationDialog } from '../../../components/shared';

const TEMPLATE_CATEGORIES = ['transactional', 'marketing', 'notification', 'system'];

export default function EmailTemplateManager() {
  const navigate = useNavigate();

  const [templates, setTemplates] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('all');
  const [confirmDialog, setConfirmDialog] = useState(null);
  const [testDialog, setTestDialog] = useState(null);

  const fetchTemplates = async () => {
    setLoading(true);
    try {
      const data = await getEmailTemplates({
        search: search || null,
        category: categoryFilter === 'all' ? null : categoryFilter,
        isActive: statusFilter === 'all' ? null : statusFilter === 'active',
      });
      setTemplates(data || []);
    } catch (err) {
      logger.error('Error fetching email templates:', err);
      toast.error(
        `Failed to load templates: ${getFriendlyErrorMessage(
          err,
          'Unable to load email templates.'
        )}`
      );
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    fetchTemplates();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [search, categoryFilter, statusFilter]); // fetchTemplates defined in component body, stable

  const handleDelete = (template) => {
    setConfirmDialog({
      type: 'delete',
      template,
    });
  };

  const handleClone = (template) => {
    const newKey = prompt('Enter template key for the clone:', `${template.template_key}_copy`);
    if (!newKey) return;

    navigate('/admin/email-templates/new', {
      state: {
        cloneFrom: template,
        newKey,
      },
    });
  };

  const handleTest = (template) => {
    setTestDialog({
      template,
      testEmail: '',
      templateData: '{}',
    });
  };

  const runDelete = async () => {
    const template = confirmDialog?.template;
    if (!template) return;

    try {
      await deleteEmailTemplate(template.id);
      toast.success('Template deleted successfully');
      await fetchTemplates();
    } catch (err) {
      logger.error('Error deleting template:', err);
      toast.error(
        `Failed to delete template: ${getFriendlyErrorMessage(
          err,
          'Unable to delete template.'
        )}`
      );
    } finally {
      setConfirmDialog(null);
    }
  };

  const runTest = async () => {
    const { template, testEmail, templateData } = testDialog;
    if (!testEmail) {
      toast.error('Please enter a test email address');
      return;
    }

    try {
      let data = {};
      try {
        data = JSON.parse(templateData);
      } catch (e) {
        toast.error('Invalid JSON in template data');
        return;
      }

      await testSendEmailTemplate({
        templateKey: template.template_key,
        testEmail,
        templateData: data,
      });
      toast.success('Test email queued successfully');
      setTestDialog(null);
    } catch (err) {
      logger.error('Error sending test email:', err);
      toast.error(
        `Failed to send test email: ${getFriendlyErrorMessage(
          err,
          'Unable to send test email.'
        )}`
      );
    }
  };

  const filteredTemplates = templates.filter((t) => {
    if (categoryFilter !== 'all' && t.category !== categoryFilter) return false;
    if (statusFilter !== 'all') {
      if (statusFilter === 'active' && !t.is_active) return false;
      if (statusFilter === 'inactive' && t.is_active) return false;
    }
    return true;
  });

  return (
    <div className="bg-gray-50/50 min-h-screen p-4 sm:p-6 lg:p-8">
      <div className="max-w-7xl mx-auto">
        <div className="mb-6 sm:mb-8 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
          <div>
            <h1 className="text-2xl sm:text-3xl font-bold text-gray-900 flex items-center">
              <EnvelopeIcon className="w-7 h-7 sm:w-8 sm:h-8 mr-3 text-ocean-500" />
              Email Templates
            </h1>
            <p className="mt-1 text-gray-600 text-sm sm:text-base">
              Manage email templates for notifications and communications.
            </p>
          </div>
          <button
            onClick={() => navigate('/admin/email-templates/new')}
            className="inline-flex items-center px-4 py-2 bg-ocean-600 text-white rounded-lg hover:bg-ocean-700 transition-colors font-medium"
          >
            <PlusIcon className="w-5 h-5 mr-2" />
            New Template
          </button>
        </div>

        <div className="bg-white p-4 sm:p-6 rounded-2xl shadow-lg">
          {/* Filters */}
          <div className="mb-6 flex flex-col sm:flex-row gap-4">
            <div className="relative flex-1">
              <MagnifyingGlassIcon className="absolute left-3 top-1/2 -translate-y-1/2 w-5 h-5 text-gray-400" />
              <input
                type="text"
                placeholder="Search by name or subject..."
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                className="w-full pl-10 pr-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
              />
            </div>
            <div className="flex gap-4">
              <select
                value={categoryFilter}
                onChange={(e) => setCategoryFilter(e.target.value)}
                className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
              >
                <option value="all">All Categories</option>
                {TEMPLATE_CATEGORIES.map((cat) => (
                  <option key={cat} value={cat}>
                    {cat.charAt(0).toUpperCase() + cat.slice(1)}
                  </option>
                ))}
              </select>
              <select
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value)}
                className="px-4 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
              >
                <option value="all">All Status</option>
                <option value="active">Active</option>
                <option value="inactive">Inactive</option>
              </select>
            </div>
          </div>

          {/* Templates Table */}
          {loading ? (
            <div className="flex items-center justify-center py-12">
              <div className="spinner spinner-lg" aria-hidden="true" />
            </div>
          ) : filteredTemplates.length === 0 ? (
            <div className="text-center py-12">
              <EnvelopeIcon className="w-16 h-16 mx-auto text-gray-300 mb-4" />
              <p className="text-gray-500 text-lg">No email templates found</p>
              <p className="text-gray-400 text-sm mt-1">
                {search || categoryFilter !== 'all' || statusFilter !== 'all'
                  ? 'Try adjusting your filters'
                  : 'Create your first template to get started'}
              </p>
            </div>
          ) : (
            <div className="overflow-x-auto">
              <table className="w-full">
                <thead>
                  <tr className="border-b border-gray-200">
                    <th className="text-left py-3 px-4 font-semibold text-gray-700">Template Key</th>
                    <th className="text-left py-3 px-4 font-semibold text-gray-700">Subject</th>
                    <th className="text-left py-3 px-4 font-semibold text-gray-700">Category</th>
                    <th className="text-left py-3 px-4 font-semibold text-gray-700">Status</th>
                    <th className="text-left py-3 px-4 font-semibold text-gray-700">Versions</th>
                    <th className="text-left py-3 px-4 font-semibold text-gray-700">Last Updated</th>
                    <th className="text-right py-3 px-4 font-semibold text-gray-700">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredTemplates.map((template) => (
                    <tr key={template.id} className="border-b border-gray-100 hover:bg-gray-50">
                      <td className="py-3 px-4">
                        <span className="font-mono text-sm text-ocean-600">{template.template_key}</span>
                      </td>
                      <td className="py-3 px-4 text-gray-900">{template.subject}</td>
                      <td className="py-3 px-4">
                        <span className="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-gray-100 text-gray-800">
                          {template.category}
                        </span>
                      </td>
                      <td className="py-3 px-4">
                        <span
                          className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium ${
                            template.is_active
                              ? 'bg-green-100 text-green-800'
                              : 'bg-red-100 text-red-800'
                          }`}
                        >
                          {template.is_active ? 'Active' : 'Inactive'}
                        </span>
                      </td>
                      <td className="py-3 px-4 text-gray-600">{template.version_count || 0}</td>
                      <td className="py-3 px-4 text-gray-600 text-sm">
                        {new Date(template.updated_at).toLocaleDateString()}
                      </td>
                      <td className="py-3 px-4 text-right">
                        <div className="flex items-center justify-end gap-2">
                          <button
                            onClick={() => navigate(`/admin/email-templates/${template.id}`)}
                            className="p-1.5 text-gray-600 hover:text-ocean-600 hover:bg-ocean-50 rounded-lg transition-colors"
                            title="Edit"
                          >
                            <PencilIcon className="w-4 h-4" />
                          </button>
                          <button
                            onClick={() => handleClone(template)}
                            className="p-1.5 text-gray-600 hover:text-ocean-600 hover:bg-ocean-50 rounded-lg transition-colors"
                            title="Clone"
                          >
                            <DocumentDuplicateIcon className="w-4 h-4" />
                          </button>
                          <button
                            onClick={() => handleTest(template)}
                            className="p-1.5 text-gray-600 hover:text-green-600 hover:bg-green-50 rounded-lg transition-colors"
                            title="Test Send"
                          >
                            <PlayIcon className="w-4 h-4" />
                          </button>
                          <button
                            onClick={() => handleDelete(template)}
                            className="p-1.5 text-gray-600 hover:text-red-600 hover:bg-red-50 rounded-lg transition-colors"
                            title="Delete"
                          >
                            <TrashIcon className="w-4 h-4" />
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </div>
      </div>

      {/* Delete Confirmation Dialog */}
      <ConfirmationDialog
        isOpen={confirmDialog?.type === 'delete'}
        onClose={() => setConfirmDialog(null)}
        onConfirm={runDelete}
        title="Delete email template"
        description={`You are about to delete the template "${confirmDialog?.template?.template_key}".`}
        variant="danger"
      >
        <ul className="mt-3 text-sm text-gray-600 list-disc list-inside space-y-1">
          <li>This action cannot be undone.</li>
          <li>All version history will be permanently deleted.</li>
          <li>Any emails using this template will fail.</li>
        </ul>
      </ConfirmationDialog>

      {/* Test Send Dialog */}
      {testDialog && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
          <div className="bg-white rounded-xl shadow-xl max-w-md w-full p-6">
            <h3 className="text-lg font-semibold text-gray-900 mb-4">Test Send Email</h3>
            <p className="text-sm text-gray-600 mb-4">
              Send a test email using template <strong>{testDialog.template.template_key}</strong>
            </p>
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Test Email Address
                </label>
                <input
                  type="email"
                  value={testDialog.testEmail}
                  onChange={(e) => setTestDialog({ ...testDialog, testEmail: e.target.value })}
                  placeholder="admin@example.com"
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500"
                />
              </div>
              <div>
                <label className="block text-sm font-medium text-gray-700 mb-1">
                  Template Data (JSON)
                </label>
                <textarea
                  value={testDialog.templateData}
                  onChange={(e) => setTestDialog({ ...testDialog, templateData: e.target.value })}
                  placeholder='{"first_name": "John", "verification_link": "https://..."}'
                  rows={4}
                  className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 font-mono text-sm"
                />
              </div>
            </div>
            <div className="flex justify-end gap-3 mt-6">
              <button
                onClick={() => setTestDialog(null)}
                className="px-4 py-2 text-gray-700 hover:bg-gray-100 rounded-lg transition-colors"
              >
                Cancel
              </button>
              <button
                onClick={runTest}
                className="px-4 py-2 bg-ocean-600 text-white rounded-lg hover:bg-ocean-700 transition-colors"
              >
                Send Test Email
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

