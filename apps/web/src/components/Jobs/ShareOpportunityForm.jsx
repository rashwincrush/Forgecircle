import React, { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { useNotification } from '../../hooks/useNotification';
import { createJob } from '../../services/jobService';
import { useJobTierAccess } from '../../hooks/useJobTierAccess';
import { useTenantPlan } from '../../contexts/TenantContext';
import {
  ArrowLeftIcon,
  LinkIcon,
  DocumentTextIcon,
  UserCircleIcon,
  CheckCircleIcon,
} from '@heroicons/react/24/outline';

const ShareOpportunityForm = () => {
  const navigate = useNavigate();
  const { showError } = useNotification();
  const { canPostAlumniJobLead, canPostEmployerJob } = useJobTierAccess();
  const tenantPlan = useTenantPlan();
  const showStudentAudience = !['placements'].includes(tenantPlan);

  const [title, setTitle] = useState('');
  const [companyName, setCompanyName] = useState('');
  const [link, setLink] = useState('');
  const [details, setDetails] = useState('');
  const [contactName, setContactName] = useState('');
  const [contactEmail, setContactEmail] = useState('');
  const [contactPhone, setContactPhone] = useState('');
  const [showContact, setShowContact] = useState(false);
  const [allowStudents, setAllowStudents] = useState(false);
  const [loading, setLoading] = useState(false);
  const [submitted, setSubmitted] = useState(false);

  const canPost = canPostAlumniJobLead || canPostEmployerJob;

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!title.trim()) {
      showError('Please add a job title.');
      return;
    }
    setLoading(true);
    try {
      const jobData = {
        title: title.trim(),
        company_name: companyName.trim() || null,
        application_url: link.trim() || null,
        description: details.trim() || null,
        contact_name: contactName.trim() || null,
        contact_email: contactEmail.trim() || null,
        contact_phone: contactPhone.trim() || null,
        allow_students: showStudentAudience ? allowStudents : true,
      };
      const result = await createJob(jobData);
      if (result.success) {
        setSubmitted(true);
      } else {
        showError(result.error || 'Failed to share opportunity.');
      }
    } catch (err) {
      showError(err.message || 'Something went wrong.');
    } finally {
      setLoading(false);
    }
  };

  if (!canPost) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center py-12 px-4">
        <div className="max-w-md w-full bg-white p-8 rounded-xl shadow-lg text-center">
          <h2 className="text-xl font-bold text-gray-900 mb-2">Posting not available</h2>
          <p className="text-gray-600 text-sm mb-6">
            Job posting is not enabled for your account. Please contact your administrator.
          </p>
          <button onClick={() => navigate('/jobs')} className="text-ocean-600 hover:text-ocean-700 text-sm font-medium">
            Back to Jobs
          </button>
        </div>
      </div>
    );
  }

  if (submitted) {
    return (
      <div className="min-h-screen bg-gray-50 flex items-center justify-center py-12 px-4">
        <div className="max-w-md w-full bg-white p-8 rounded-xl shadow-lg text-center">
          <CheckCircleIcon className="h-16 w-16 text-green-500 mx-auto mb-4" />
          <h2 className="text-2xl font-bold text-gray-900 mb-2">Submitted!</h2>
          <p className="text-gray-600 text-sm mb-6">
            Your opportunity has been submitted for admin approval.
            You'll get a notification when it's approved.
          </p>
          <div className="flex gap-3 justify-center">
            <button
              onClick={() => navigate('/jobs/my-postings')}
              className="px-4 py-2 bg-ocean-600 text-white rounded-lg text-sm font-medium hover:bg-ocean-700"
            >
              View My Posts
            </button>
            <button
              onClick={() => navigate('/jobs')}
              className="px-4 py-2 border border-gray-300 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-50"
            >
              Done
            </button>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50 py-8 px-4 sm:px-6 lg:px-8">
      <div className="max-w-lg mx-auto">
        <button onClick={() => navigate(-1)} className="text-gray-600 hover:text-gray-900 mb-4 flex items-center gap-1 text-sm">
          <ArrowLeftIcon className="h-5 w-5" /> Back
        </button>

        <div className="bg-white rounded-xl shadow-lg p-6 sm:p-8">
          <h1 className="text-2xl font-bold text-gray-900 mb-1">Share an Opportunity</h1>
          <p className="text-gray-500 text-sm mb-6">
            Found a job opening? Share it with your community. Only the title is required — add whatever details you have.
          </p>

          <form onSubmit={handleSubmit} className="space-y-5">
            {/* Title — required */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                Job Title <span className="text-red-500">*</span>
              </label>
              <input
                type="text"
                required
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="e.g., Python Developer at Infosys"
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 text-sm"
                maxLength={200}
              />
            </div>

            {/* Company — optional */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">Company</label>
              <input
                type="text"
                value={companyName}
                onChange={(e) => setCompanyName(e.target.value)}
                placeholder="e.g., Infosys"
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 text-sm"
                maxLength={100}
              />
            </div>

            {/* Link — optional */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                <LinkIcon className="h-4 w-4 inline mr-1 text-gray-400" />
                Link (if any)
              </label>
              <input
                type="url"
                value={link}
                onChange={(e) => setLink(e.target.value)}
                placeholder="https://careers.infosys.com/..."
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 text-sm"
              />
              <p className="text-xs text-gray-400 mt-1">Paste a link from LinkedIn, Naukri, or any company careers page.</p>
            </div>

            {/* Details — optional, large text area */}
            <div>
              <label className="block text-sm font-medium text-gray-700 mb-1">
                <DocumentTextIcon className="h-4 w-4 inline mr-1 text-gray-400" />
                Details (paste anything)
              </label>
              <textarea
                value={details}
                onChange={(e) => setDetails(e.target.value)}
                placeholder="Paste job description, email forward, WhatsApp message, or anything you want to share..."
                rows={5}
                className="w-full px-3 py-2 border border-gray-300 rounded-lg focus:ring-2 focus:ring-ocean-500 focus:border-ocean-500 text-sm resize-y"
              />
            </div>

            {/* Contact — collapsible */}
            <div>
              <button
                type="button"
                onClick={() => setShowContact(!showContact)}
                className="flex items-center gap-1 text-sm text-ocean-600 hover:text-ocean-700 font-medium"
              >
                <UserCircleIcon className="h-4 w-4" />
                {showContact ? 'Hide contact details' : 'Add contact details (optional)'}
              </button>

              {showContact && (
                <div className="mt-3 space-y-3 p-4 bg-gray-50 rounded-lg">
                  <div>
                    <label className="block text-xs font-medium text-gray-600 mb-1">Contact Name</label>
                    <input
                      type="text"
                      value={contactName}
                      onChange={(e) => setContactName(e.target.value)}
                      placeholder="e.g., Priya Nair (HR)"
                      className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:ring-2 focus:ring-ocean-500"
                    />
                  </div>
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-xs font-medium text-gray-600 mb-1">Email</label>
                      <input
                        type="text"
                        value={contactEmail}
                        onChange={(e) => setContactEmail(e.target.value)}
                        placeholder="priya@infosys.com"
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:ring-2 focus:ring-ocean-500"
                      />
                    </div>
                    <div>
                      <label className="block text-xs font-medium text-gray-600 mb-1">Phone</label>
                      <input
                        type="text"
                        value={contactPhone}
                        onChange={(e) => setContactPhone(e.target.value)}
                        placeholder="+91 98765 43210"
                        className="w-full px-3 py-2 border border-gray-300 rounded-lg text-sm focus:ring-2 focus:ring-ocean-500"
                      />
                    </div>
                  </div>
                </div>
              )}
            </div>

            {/* Student audience toggle */}
            {showStudentAudience && (
              <div className="bg-ocean-50/50 border border-ocean-100 rounded-xl p-4">
                <div className="flex items-start justify-between gap-4">
                  <div className="flex-1">
                    <h3 className="text-sm font-medium text-gray-900">Allow students to view this opportunity</h3>
                    <p className="text-xs text-gray-500 mt-1">
                      When enabled, current students can also see this shared opportunity.
                    </p>
                  </div>
                  <label htmlFor="allowStudents" className="relative inline-flex items-center cursor-pointer">
                    <input
                      type="checkbox"
                      id="allowStudents"
                      checked={allowStudents}
                      onChange={(e) => setAllowStudents(e.target.checked)}
                      className="sr-only peer"
                    />
                    <div className="w-11 h-6 bg-gray-200 peer-focus:outline-none peer-focus:ring-2 peer-focus:ring-ocean-300 rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-0.5 after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-ocean-600"></div>
                    <span className="ml-3 text-sm font-medium text-gray-900">{allowStudents ? 'Students allowed' : 'Alumni only'}</span>
                  </label>
                </div>
              </div>
            )}

            {/* Submit */}
            <div className="pt-2">
              <button
                type="submit"
                disabled={loading || !title.trim()}
                className="w-full py-2.5 px-4 bg-ocean-600 text-white rounded-lg text-sm font-semibold hover:bg-ocean-700 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                {loading ? 'Submitting...' : 'Submit for Approval'}
              </button>
              <p className="text-xs text-gray-400 text-center mt-2">
                Your post will be reviewed by the admin before it's visible to others.
              </p>
            </div>
          </form>
        </div>
      </div>
    </div>
  );
};

export default ShareOpportunityForm;
