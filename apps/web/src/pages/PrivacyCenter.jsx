import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { useAuth } from '../contexts/AuthContext';
import { useFeatureFlag } from '../hooks/useFeatureFlag';
import useDataActionGuard from '../hooks/useDataActionGuard';
import {
  Shield, Download, Trash2, FileText, AlertCircle,
  Clock, ExternalLink, Cookie, Lock, UserCheck,
  Eye, EyeOff, Mail, Phone, Search, Settings,
} from 'lucide-react';
import {
  submitDataSubjectRequest,
  getMyDataSubjectRequests,
  requestMyDataExport,
  getMyDeletionRequests,
  requestAccountDeletion,
  getMyCookieConsentHistory,
  getSubProcessors,
  getRetentionPolicies,
  getMyPrivacySettings,
  updateMyPrivacySettings,
  getMyConsentPreferences,
  updateMyConsentPreference,
} from '../api/privacy';
import { exportDmData } from '../api/dm';
import { exportMentorshipData } from '../api/mentorshipApi';

const REQUEST_TYPES = [
  { value: 'access', label: 'Access my data', desc: 'Get a copy of all data we hold about you', icon: Download },
  { value: 'correction', label: 'Correct my data', desc: 'Request correction of inaccurate data', icon: FileText },
  { value: 'deletion', label: 'Delete my data', desc: 'Request erasure of your personal data', icon: Trash2 },
  { value: 'portability', label: 'Data portability', desc: 'Export data in a machine-readable format', icon: ExternalLink },
  { value: 'restriction', label: 'Restrict processing', desc: 'Request restriction of processing', icon: Lock },
  { value: 'objection', label: 'Object to processing', desc: 'Object to certain processing activities', icon: AlertCircle },
  { value: 'withdraw_consent', label: 'Withdraw consent', desc: 'Withdraw consent for specific processing', icon: UserCheck },
];

const STATUS_COLORS = {
  pending: 'bg-slate-100 text-slate-800',
  in_review: 'bg-blue-100 text-blue-800',
  completed: 'bg-green-100 text-green-800',
  rejected: 'bg-red-100 text-red-800',
};

export default function PrivacyCenter() {
  const { user } = useAuth();
  const { canExport, blockReason } = useDataActionGuard();
  const privacyCenterEnabled = useFeatureFlag('privacy_center_enabled');
  // gdprRightsEnabled flag reserved for future GDPR-specific UI gating
  const gdprRightsEnabled = useFeatureFlag('gdpr_rights_enabled'); // eslint-disable-line no-unused-vars
  const [activeTab, setActiveTab] = useState('overview');
  const [loading, setLoading] = useState(false);
  const [requests, setRequests] = useState([]);
  const [deletionRequests, setDeletionRequests] = useState([]);
  const [consentHistory, setConsentHistory] = useState([]);
  const [subProcessors, setSubProcessors] = useState([]);
  const [retentionPolicies, setRetentionPolicies] = useState([]);
  const [showRequestForm, setShowRequestForm] = useState(false);
  const [requestType, setRequestType] = useState('access');
  const [requestDetails, setRequestDetails] = useState('');
  const [exportLoading, setExportLoading] = useState(false);
  const [dmExportLoading, setDmExportLoading] = useState(false);
  const [mentorshipExportLoading, setMentorshipExportLoading] = useState(false);
  const [privacySettings, setPrivacySettings] = useState({});
  const [consentPreferences, setConsentPreferences] = useState([]);
  const [settingsLoading, setSettingsLoading] = useState(false);

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      const [reqs, delReqs, consent, subs, retention, privSettings, consentPrefs] = await Promise.allSettled([
        getMyDataSubjectRequests(),
        getMyDeletionRequests(),
        getMyCookieConsentHistory(),
        getSubProcessors(),
        getRetentionPolicies(),
        getMyPrivacySettings(),
        getMyConsentPreferences(),
      ]);
      if (reqs.status === 'fulfilled') setRequests(reqs.value);
      if (delReqs.status === 'fulfilled') setDeletionRequests(delReqs.value);
      if (consent.status === 'fulfilled') setConsentHistory(consent.value);
      if (subs.status === 'fulfilled') setSubProcessors(subs.value);
      if (retention.status === 'fulfilled') setRetentionPolicies(retention.value);
      if (privSettings.status === 'fulfilled') setPrivacySettings(privSettings.value);
      if (consentPrefs.status === 'fulfilled') setConsentPreferences(consentPrefs.value);
    } catch (err) {
      toast.error('Failed to load privacy data');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    if (privacyCenterEnabled && user?.id) {
      loadData();
    }
  }, [privacyCenterEnabled, user?.id, loadData]);

  const handleSubmitRequest = async () => {
    if (!requestDetails.trim()) {
      toast.error('Please provide details for your request');
      return;
    }
    setLoading(true);
    try {
      await submitDataSubjectRequest(requestType, requestDetails);
      toast.success('Your data subject request has been submitted');
      setShowRequestForm(false);
      setRequestDetails('');
      loadData();
    } catch (err) {
      toast.error(err.message || 'Failed to submit request');
    } finally {
      setLoading(false);
    }
  };

  const handleDataExport = async () => {
    setExportLoading(true);
    try {
      const result = await requestMyDataExport();
      if (result.success) {
        toast.success(result.message || 'Data export requested successfully');
      } else {
        toast.error(result.error || 'Failed to request export');
      }
    } catch (err) {
      toast.error(err.message || 'Failed to request data export');
    } finally {
      setExportLoading(false);
    }
  };

  const handleDmDataExport = async () => {
    setDmExportLoading(true);
    try {
      const data = await exportDmData();
      const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `dm_data_export_${new Date().toISOString().split('T')[0]}.json`;
      a.click();
      URL.revokeObjectURL(url);
      toast.success('DM data exported successfully');
    } catch (err) {
      toast.error(err.message || 'Failed to export DM data');
    } finally {
      setDmExportLoading(false);
    }
  };

  const handleMentorshipDataExport = async () => {
    setMentorshipExportLoading(true);
    try {
      const data = await exportMentorshipData();
      const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `mentorship_data_export_${new Date().toISOString().split('T')[0]}.json`;
      a.click();
      URL.revokeObjectURL(url);
      toast.success('Mentorship data exported successfully');
    } catch (err) {
      toast.error(err.message || 'Failed to export mentorship data');
    } finally {
      setMentorshipExportLoading(false);
    }
  };

  const handleDeletionRequest = async () => {
    if (!window.confirm('Are you sure you want to request account deletion? This will initiate the GDPR Article 17 / DPDP Section 12 erasure process.')) {
      return;
    }
    const reason = window.prompt('Please provide a reason for deletion (optional):', '');
    setLoading(true);
    try {
      await requestAccountDeletion(reason || 'User-initiated deletion request');
      toast.success('Account deletion request submitted. An admin will review it.');
      loadData();
    } catch (err) {
      toast.error(err.message || 'Failed to submit deletion request');
    } finally {
      setLoading(false);
    }
  };

  if (!privacyCenterEnabled) {
    return (
      <div className="max-w-4xl mx-auto px-4 py-14">
        <div className="text-center">4
          <Shield className="w-12 h-12 text-gray-400 mx-auto mb-4" />
          <h1 className="text-2xl font-bol5 text-gray-900 mb-2">Privacy Center</h1>
          <p className="text-gray-600">The5Privacy Center is not currently enabled for your institution.</p>
          <p className="text-sm text-gray-500 mt-2">Please contact your administrator for privacy-related requests.</p>
        </div>
      </div>
    );
  }

  const tabs = [
    { id: 'overview', label: 'Overview', icon: Shield },
    { id: 'privacy_settings', label: 'Privacy Settings', icon: Settings },
    { id: 'requests', label: 'My Requests', icon: FileText },
    { id: 'export', label: 'Data Export', icon: Download },
    { id: 'deletion', label: 'Account Deletion', icon: Trash2 },
    { id: 'consent', label: 'Consent Management', icon: Cookie },
    { id: 'processors', label: 'Sub-Processors', icon: Lock },
    { id: 'retention', label: 'Retention', icon: Clock },
  ];

  const handlePrivacySettingToggle = async (field, value) => {
    setSettingsLoading(true);
    try {
      const updated = await updateMyPrivacySettings({ [field]: value });
      setPrivacySettings(updated);
      toast.success('Privacy setting updated');
    } catch (err) {
      toast.error(err.message || 'Failed to update privacy setting');
    } finally {
      setSettingsLoading(false);
    }
  };

  const handleConsentToggle = async (consentType, granted) => {
    setSettingsLoading(true);
    try {
      await updateMyConsentPreference(consentType, granted);
      setConsentPreferences((prev) =>
        prev.map((c) => ( c.consent_type === consentType ? { ...c, granted } : c ))
      );
      toast.success(`Consent ${granted ? 'granted' : 'withdrawn'} for ${consentType}`);
    } catch (err) {
      toast.error(err.message || 'Failed to update consent preference');
    } finally {
      setSettingsLoading(false);
    }
  };

  return (
    <div className="max-w-5xl mx-auto px-4 py-8 sm:px-6 lg:px-8">
      {/* Header */}
      <div className="mb-8">
        <div className="flex items-center gap-3 mb-2">
          <div className="w-10 h-10 rounded-xl bg-ocean-100 flex items-center justify-center">
            <Shield className="w-5 h-5 text-ocean-600" />
          </div>
          <div>
            <h1 className="text-2xl font-bold text-gray-900 font-serif">Privacy Center</h1>
            <p className="text-sm text-gray-600">GDPR & DPDP Act — Your data rights</p>
          </div>
        </div>
      </div>

      {/* Tabs */}
      <div className="flex flex-wrap gap-2 mb-6 border-b border-gray-200 pb-2">
        {tabs.map((tab) => {
          const Icon = tab.icon;
          return (
            <button
              key={tab.id}
              onClick={() => setActiveTab(tab.id)}
              className={`flex items-center gap-2 px-3 py-2 text-sm font-medium rounded-lg transition-colors ${
                activeTab === tab.id
                  ? 'bg-ocean-50 text-ocean-700'
                  : 'text-gray-600 hover:bg-gray-50'
              }`}
            >
              <Icon className="w-4 h-4" />
              {tab.label}
            </button>
          );
        })}
      </div>

      {/* Tab Content */}
      <div className="bg-white rounded-2xl border border-gray-100 p-6 shadow-sm">
        {/* Overview */}
        {activeTab === 'overview' && (
          <div className="space-y-6">
            <div>
              <h2 className="text-lg font-bold text-gray-900 mb-3">Your Privacy Rights</h2>
              <p className="text-sm text-gray-600 mb-4">
                Under the GDPR (EU) and DPDP Act 2023 (India), you have the following rights regarding your personal data:
              </p>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {REQUEST_TYPES.map((rt) => {
                  const Icon = rt.icon;
                  return (
                    <button
                      key={rt.value}
                      onClick={() => { setRequestType(rt.value); setShowRequestForm(true); setActiveTab('requests'); }}
                      className="flex items-start gap-3 p-4 rounded-xl border border-gray-100 hover:border-ocean-200 hover:bg-ocean-50/50 transition-colors text-left"
                    >
                      <Icon className="w-5 h-5 text-ocean-600 flex-shrink-0 mt-0.5" />
                      <div>
                        <p className="text-sm font-semibold text-gray-900">{rt.label}</p>
                        <p className="text-xs text-gray-500 mt-0.5">{rt.desc}</p>
                      </div>
                    </button>
                  );
                })}
              </div>
            </div>
            <div className="rounded-xl bg-blue-50 border border-blue-100 p-4">
              <p className="text-sm text-blue-800">
                <strong>DPDP Act Notice:</strong> Grievance requests are processed within 90 days.
                You may nominate a contact person for grievance redressal in your data subject requests.
              </p>
            </div>
          </div>
        )}

        {/* Privacy Settings */}
        {activeTab === 'privacy_settings' && (
          <div className="space-y-6">
            <div>
              <h2 className="text-lg font-bold text-gray-900 mb-1">Privacy Settings</h2>
              <p className="text-sm text-gray-600 mb-4">
                Control who can see your profile and contact information across the platform.
              </p>
            </div>

            {/* Profile Visibility */}
            <div className="rounded-xl border border-gray-200 p-4 space-y-4">
              <h3 className="text-sm font-semibold text-gray-900 flex items-center gap-2">
                <Eye className="w-4 h-4 text-ocean-600" /> Profile Visibility
              </h3>
              <div className="space-y-3">
                <label className="flex items-center justify-between p-3 rounded-lg hover:bg-gray-50 cursor-pointer">
                  <div className="flex items-center gap-3">
                    {privacySettings.is_private ? <EyeOff className="w-4 h-4 text-gray-400" /> : <Eye className="w-4 h-4 text-ocean-600" />}
                    <div>
                      <p className="text-sm font-medium text-gray-900">Public Profile</p>
                      <p className="text-xs text-gray-500">Allow other alumni to view your profile in the directory</p>
                    </div>
                  </div>
                  <input
                    type="checkbox"
                    checked={!privacySettings.is_private}
                    onChange={(e) => handlePrivacySettingToggle('is_private', !e.target.checked)}
                    disabled={settingsLoading}
                    className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                  />
                </label>

                <label className="flex items-center justify-between p-3 rounded-lg hover:bg-gray-50 cursor-pointer">
                  <div className="flex items-center gap-3">
                    <Search className="w-4 h-4 text-gray-400" />
                    <div>
                      <p className="text-sm font-medium text-gray-900">Searchable in Directory</p>
                      <p className="text-xs text-gray-500">Allow your profile to appear in directory search results</p>
                    </div>
                  </div>
                  <input
                    type="checkbox"
                    checked={privacySettings.searchable_in_directory !== false}
                    onChange={(e) => handlePrivacySettingToggle('searchable_in_directory', e.target.checked)}
                    disabled={settingsLoading}
                    className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                  />
                </label>

                <div className="p-3 rounded-lg">
                  <label className="block text-sm font-medium text-gray-700 mb-2">Profile Visibility Level</label>
                  <select
                    value={privacySettings.profile_visibility || 'all_alumni'}
                    onChange={(e) => handlePrivacySettingToggle('profile_visibility', e.target.value)}
                    disabled={settingsLoading}
                    className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
                  >
                    <option value="all_alumni">All Alumni (visible to all approved alumni)</option>
                    <option value="connections_only">Connections Only (visible only to your connections)</option>
                    <option value="same_batch">Same Batch Only (visible only to your batchmates)</option>
                    <option value="private">Private (hidden from everyone except admins)</option>
                  </select>
                </div>
              </div>
            </div>

            {/* Contact Visibility */}
            <div className="rounded-xl border border-gray-200 p-4 space-y-4">
              <h3 className="text-sm font-semibold text-gray-900 flex items-center gap-2">
                <Mail className="w-4 h-4 text-ocean-600" /> Contact Information Visibility
              </h3>
              <div className="space-y-3">
                <label className="flex items-center justify-between p-3 rounded-lg hover:bg-gray-50 cursor-pointer">
                  <div className="flex items-center gap-3">
                    <Mail className="w-4 h-4 text-gray-400" />
                    <div>
                      <p className="text-sm font-medium text-gray-900">Show Email Address</p>
                      <p className="text-xs text-gray-500">Allow other users to see your email</p>
                    </div>
                  </div>
                  <input
                    type="checkbox"
                    checked={privacySettings.show_email !== false}
                    onChange={(e) => handlePrivacySettingToggle('show_email', e.target.checked)}
                    disabled={settingsLoading}
                    className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                  />
                </label>

                <label className="flex items-center justify-between p-3 rounded-lg hover:bg-gray-50 cursor-pointer">
                  <div className="flex items-center gap-3">
                    <Phone className="w-4 h-4 text-gray-400" />
                    <div>
                      <p className="text-sm font-medium text-gray-900">Show Phone Number</p>
                      <p className="text-xs text-gray-500">Allow other users to see your phone number</p>
                    </div>
                  </div>
                  <input
                    type="checkbox"
                    checked={privacySettings.show_phone !== false}
                    onChange={(e) => handlePrivacySettingToggle('show_phone', e.target.checked)}
                    disabled={settingsLoading}
                    className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                  />
                </label>

                <label className="flex items-center justify-between p-3 rounded-lg hover:bg-gray-50 cursor-pointer">
                  <div className="flex items-center gap-3">
                    <UserCheck className="w-4 h-4 text-gray-400" />
                    <div>
                      <p className="text-sm font-medium text-gray-900">Show Contact Info Card</p>
                      <p className="text-xs text-gray-500">Display the contact info card on your public profile</p>
                    </div>
                  </div>
                  <input
                    type="checkbox"
                    checked={privacySettings.show_contact_info !== false}
                    onChange={(e) => handlePrivacySettingToggle('show_contact_info', e.target.checked)}
                    disabled={settingsLoading}
                    className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                  />
                </label>
              </div>
            </div>

            <div className="rounded-xl bg-blue-50 border border-blue-100 p-4">
              <p className="text-sm text-blue-800">
                <strong>Note:</strong> These settings control your visibility across the entire platform including
                directory, groups, events, and mentorship. Admins can always see your full profile for moderation purposes.
              </p>
            </div>
          </div>
        )}

        {/* My Requests */}
        {activeTab === 'requests' && (
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <h2 className="text-lg font-bold text-gray-900">Data Subject Requests</h2>
              <button
                onClick={() => setShowRequestForm(!showRequestForm)}
                className="px-3 py-1.5 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700"
              >
                {showRequestForm ? 'Cancel' : 'New Request'}
              </button>
            </div>

            {showRequestForm && (
              <div className="rounded-xl border border-gray-200 p-4 space-y-3">
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Request Type</label>
                  <select
                    value={requestType}
                    onChange={(e) => setRequestType(e.target.value)}
                    className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
                  >
                    {REQUEST_TYPES.map((rt) => (
                      <option key={rt.value} value={rt.value}>{rt.label}</option>
                    ))}
                  </select>
                </div>
                <div>
                  <label className="block text-sm font-medium text-gray-700 mb-1">Details</label>
                  <textarea
                    value={requestDetails}
                    onChange={(e) => setRequestDetails(e.target.value)}
                    rows={4}
                    placeholder="Describe your request in detail..."
                    className="w-full px-3 py-2 text-sm border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500"
                  />
                </div>
                <button
                  onClick={handleSubmitRequest}
                  disabled={loading}
                  className="px-4 py-2 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700 disabled:opacity-50"
                >
                  {loading ? 'Submitting...' : 'Submit Request'}
                </button>
              </div>
            )}

            {requests.length === 0 ? (
              <p className="text-sm text-gray-500 text-center py-8">No data subject requests yet.</p>
            ) : (
              <div className="space-y-2">
                {requests.map((req) => (
                  <div key={req.id} className="flex items-center justify-between p-3 rounded-xl border border-gray-100">
                    <div>
                      <p className="text-sm font-medium text-gray-900 capitalize">{req.request_type}</p>
                      <p className="text-xs text-gray-500">{new Date(req.created_at).toLocaleDateString()}</p>
                    </div>
                    <span className={`px-2 py-1 text-xs font-medium rounded-full ${STATUS_COLORS[req.status] || 'bg-gray-100 text-gray-700'}`}>
                      {req.status}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {/* Data Export */}
        {activeTab === 'export' && (
          <div className="space-y-4">
            <h2 className="text-lg font-bold text-gray-900">Data Export (GDPR Article 15)</h2>
            <p className="text-sm text-gray-600">
              Download a copy of all personal data we hold about you. The export includes your profile,
              job applications, connections, event registrations, mentorships, group memberships, messages,
              comments, support tickets, session history, contributions, and consent records.
            </p>
            <div className="rounded-xl bg-slate-50 border border-slate-100 p-4">
              <p className="text-sm text-slate-800">
                <strong>Note:</strong> You can request one export per 24 hours. The download link expires after 7 days.
              </p>
            </div>
            <button
              onClick={canExport ? handleDataExport : undefined}
              disabled={exportLoading || !canExport}
              title={!canExport ? blockReason : ''}
              className="flex items-center gap-2 px-4 py-2 text-sm font-medium text-white bg-ocean-600 rounded-lg hover:bg-ocean-700 disabled:opacity-50"
            >
              <Download className="w-4 h-4" />
              {exportLoading ? 'Processing...' : 'Request Data Export'}
            </button>

            <div className="mt-4 space-y-2">
              <p className="text-sm font-medium text-gray-700">Specific Data Exports:</p>
              <div className="flex flex-wrap gap-2">
                <button
                  onClick={canExport ? handleDmDataExport : undefined}
                  disabled={dmExportLoading || !canExport}
                  title={!canExport ? blockReason : ''}
                  className="flex items-center gap-2 px-3 py-1.5 text-xs font-medium text-white bg-indigo-600 rounded-lg hover:bg-indigo-700 disabled:opacity-50"
                >
                  <Download className="w-3.5 h-3.5" />
                  {dmExportLoading ? 'Exporting...' : 'Export DM Data'}
                </button>
                <button
                  onClick={canExport ? handleMentorshipDataExport : undefined}
                  disabled={mentorshipExportLoading || !canExport}
                  title={!canExport ? blockReason : ''}
                  className="flex items-center gap-2 px-3 py-1.5 text-xs font-medium text-white bg-indigo-600 rounded-lg hover:bg-indigo-700 disabled:opacity-50"
                >
                  <Download className="w-3.5 h-3.5" />
                  {mentorshipExportLoading ? 'Exporting...' : 'Export Mentorship Data'}
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Account Deletion */}
        {activeTab === 'deletion' && (
          <div className="space-y-4">
            <h2 className="text-lg font-bold text-gray-900">Account Deletion (GDPR Article 17 / DPDP Section 12)</h2>
            <p className="text-sm text-gray-600">
              Request permanent erasure of your personal data. This will:
            </p>
            <ul className="text-sm text-gray-600 space-y-1 ml-4">
              <li>• Anonymize your profile (name, email, phone, bio, social links)</li>
              <li>• Delete your messages, comments, posts, and connections</li>
              <li>• Remove PII from job applications, mentorship records, and contributions</li>
              <li>• Delete your privacy consents and cookie consent logs</li>
              <li>• Retain anonymized financial records for 7 years (legal compliance)</li>
            </ul>
            <div className="rounded-xl bg-red-50 border border-red-100 p-4">
              <p className="text-sm text-red-800">
                <strong>Warning:</strong> This action is irreversible. An administrator will review and execute your request.
              </p>
            </div>
            <button
              onClick={handleDeletionRequest}
              disabled={loading}
              className="flex items-center gap-2 px-4 py-2 text-sm font-medium text-white bg-red-600 rounded-lg hover:bg-red-700 disabled:opacity-50"
            >
              <Trash2 className="w-4 h-4" />
              {loading ? 'Submitting...' : 'Request Account Deletion'}
            </button>
            {deletionRequests.length > 0 && (
              <div className="mt-4">
                <p className="text-sm font-medium text-gray-700 mb-2">Your Deletion Requests:</p>
                {deletionRequests.map((dr) => (
                  <div key={dr.id} className="flex items-center justify-between p-3 rounded-xl border border-gray-100 mb-2">
                    <div>
                      <p className="text-sm text-gray-500">{dr.reason || 'No reason provided'}</p>
                      <p className="text-xs text-gray-500">{new Date(dr.created_at).toLocaleDateString()}</p>
                    </div>
                    <span className={`px-2 py-1 text-xs font-medium rounded-full ${STATUS_COLORS[dr.status] || 'bg-gray-100'}`}>
                      {dr.status}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {/* Consent Management */}
        {activeTab === 'consent' && (
          <div className="space-y-6">
            <div>
              <h2 className="text-lg font-bold text-gray-900 mb-1">Consent Management</h2>
              <p className="text-sm text-gray-600">
                Manage your consent for data processing activities and view your cookie consent history.
              </p>
            </div>

            {/* Granular Data Processing Consent */}
            <div className="rounded-xl border border-gray-200 p-4 space-y-4">
              <h3 className="text-sm font-semibold text-gray-900 flex items-center gap-2">
                <UserCheck className="w-4 h-4 text-ocean-600" /> Data Processing Consent
              </h3>
              <p className="text-xs text-gray-500">
                Control which types of data processing you consent to. Essential processing cannot be withdrawn
                as it is required for the platform to function.
              </p>
              {consentPreferences.length === 0 ? (
                <div className="space-y-3">
                  {[
                    { type: 'essential', label: 'Essential Processing', desc: 'Account, authentication, security — cannot be withdrawn', locked: true, granted: true },
                    { type: 'profile_display', label: 'Profile Display', desc: 'Show your profile to other alumni in directory and groups', locked: false, granted: true },
                    { type: 'marketing_emails', label: 'Marketing Emails', desc: 'Receive promotional emails about events and features', locked: false, granted: false },
                    { type: 'analytics_tracking', label: 'Analytics Tracking', desc: 'Anonymous usage analytics to improve the platform', locked: false, granted: true },
                    { type: 'third_party_sharing', label: 'Third-Party Sharing', desc: 'Share your data with trusted sub-processors for specific services', locked: false, granted: false },
                    { type: 'alumni_outreach', label: 'Alumni Outreach', desc: 'Allow the institution to contact you for alumni activities', locked: false, granted: true },
                  ].map((c) => (
                    <label key={c.type} className={`flex items-center justify-between p-3 rounded-lg ${c.locked ? 'bg-gray-50' : 'hover:bg-gray-50'} cursor-pointer`}>
                      <div className="flex items-center gap-3">
                        <div>
                          <p className="text-sm font-medium text-gray-900">{c.label}</p>
                          <p className="text-xs text-gray-500">{c.desc}</p>
                        </div>
                      </div>
                      {c.locked ? (
                        <span className="text-xs text-gray-400 px-2 py-1 bg-gray-100 rounded-full">Required</span>
                      ) : (
                        <input
                          type="checkbox"
                          checked={c.granted}
                          onChange={(e) => handleConsentToggle(c.type, e.target.checked)}
                          disabled={settingsLoading}
                          className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                        />
                      )}
                    </label>
                  ))}
                </div>
              ) : (
                <div className="space-y-3">
                  {consentPreferences.map((c) => (
                    <label key={c.consent_type} className={`flex items-center justify-between p-3 rounded-lg ${c.consent_type === 'essential' ? 'bg-gray-50' : 'hover:bg-gray-50'} cursor-pointer`}>
                      <div className="flex items-center gap-3">
                        <div>
                          <p className="text-sm font-medium text-gray-900 capitalize">{c.consent_type.replace(/_/g, ' ')}</p>
                          <p className="text-xs text-gray-500">{c.description || 'Data processing consent'}</p>
                        </div>
                      </div>
                      {c.consent_type === 'essential' ? (
                        <span className="text-xs text-gray-400 px-2 py-1 bg-gray-100 rounded-full">Required</span>
                      ) : (
                        <input
                          type="checkbox"
                          checked={c.granted}
                          onChange={(e) => handleConsentToggle(c.consent_type, e.target.checked)}
                          disabled={settingsLoading}
                          className="w-5 h-5 rounded text-ocean-600 focus:ring-ocean-500"
                        />
                      )}
                    </label>
                  ))}
                </div>
              )}
            </div>

            {/* Cookie Consent History */}
            <div className="rounded-xl border border-gray-200 p-4 space-y-3">
              <h3 className="text-sm font-semibold text-gray-900 flex items-center gap-2">
                <Cookie className="w-4 h-4 text-ocean-600" /> Cookie Consent History
              </h3>
              <p className="text-xs text-gray-500">
                A record of your cookie consent decisions, retained for 2 years per DPDP Section 8(2).
              </p>
              {consentHistory.length === 0 ? (
                <p className="text-sm text-gray-500 text-center py-6">No cookie consent records yet.</p>
              ) : (
                <div className="space-y-2">
                  {consentHistory.map((ch) => (
                    <div key={ch.id} className="p-3 rounded-xl border border-gray-100">
                      <div className="flex items-center justify-between mb-1">
                        <p className="text-sm font-medium text-gray-900">
                          {ch.categories_accepted?.length > 1 ? 'Accepted All' : 'Essential Only'}
                        </p>
                        <span className="text-xs text-gray-500">{new Date(ch.created_at).toLocaleString()}</span>
                      </div>
                      <p className="text-xs text-gray-500">
                        Version: {ch.consent_version} | Source: {ch.source_page}
                      </p>
                      {ch.categories_accepted?.length > 0 && (
                        <div className="flex flex-wrap gap-1 mt-2">
                          {ch.categories_accepted.map((cat) => (
                            <span key={cat} className="px-2 py-0.5 text-xs bg-ocean-50 text-ocean-700 rounded-full">{cat}</span>
                          ))}
                        </div>
                      )}
                    </div>
                  ))}
                </div>
              )}
            </div>
          </div>
        )}

        {/* Sub-Processors */}
        {activeTab === 'processors' && (
          <div className="space-y-4">
            <h2 className="text-lg font-bold text-gray-900">Sub-Processors (GDPR Article 28)</h2>
            <p className="text-sm text-gray-600">
              Third-party processors that may access your personal data:
            </p>
            <div className="space-y-2">
              {subProcessors.map((sp) => (
                <div key={sp.id} className="p-3 rounded-xl border border-gray-100">
                  <div className="flex items-center justify-between mb-1">
                    <p className="text-sm font-semibold text-gray-900">{sp.name}</p>
                    <span className={`px-2 py-0.5 text-xs font-medium rounded-full ${sp.dpa_signed ? 'bg-green-100 text-green-800' : 'bg-slate-100 text-slate-800'}`}>
                      {sp.dpa_signed ? 'DPA Signed' : 'DPA Pending'}
                    </span>
                  </div>
                  <p className="text-xs text-gray-500">{sp.category} | {sp.location}</p>
                  <p className="text-xs text-gray-600 mt-1">{sp.description}</p>
                  {sp.dpa_url && (
                    <a href={sp.dpa_url} target="_blank" rel="noopener noreferrer" className="text-xs text-ocean-600 hover:underline mt-1 inline-flex items-center gap-1">
                      Privacy Policy <ExternalLink className="w-3 h-3" />
                    </a>
                  )}
                </div>
              ))}
            </div>
          </div>
        )}

        {/* Retention */}
        {activeTab === 'retention' && (
          <div className="space-y-4">
            <h2 className="text-lg font-bold text-gray-900">Data Retention Policies (GDPR Article 5(1)(e))</h2>
            <p className="text-sm text-gray-600">
              How long we retain each category of data:
            </p>
            <div className="overflow-x-auto">
              <table className="w-full text-sm">
                <thead>
                  <tr className="border-b border-gray-200">
                    <th className="text-left py-2 px-3 font-semibold text-gray-700">Module</th>
                    <th className="text-left py-2 px-3 font-semibold text-gray-700">Retention</th>
                    <th className="text-left py-2 px-3 font-semibold text-gray-700">Action</th>
                    <th className="text-left py-2 px-3 font-semibold text-gray-700">Legal Basis</th>
                  </tr>
                </thead>
                <tbody>
                  {retentionPolicies.map((rp) => (
                    <tr key={rp.id} className="border-b border-gray-50">
                      <td className="py-2 px-3 text-gray-900 capitalize">{rp.module.replace(/_/g, ' ')}</td>
                      <td className="py-2 px-3 text-gray-600">{rp.retention_period}</td>
                      <td className="py-2 px-3">
                        <span className={`px-2 py-0.5 text-xs font-medium rounded-full ${rp.deletion_action === 'delete' ? 'bg-red-100 text-red-800' : 'bg-blue-100 text-blue-800'}`}>
                          {rp.deletion_action}
                        </span>
                      </td>
                      <td className="py-2 px-3 text-gray-600 text-xs">{rp.legal_basis}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>

      {/* Footer link */}
      <div className="mt-6 text-center">
        <Link to="/privacy-policy" className="text-sm text-ocean-600 hover:underline">
          View full Privacy Policy →
        </Link>
      </div>
    </div>
  );
}
