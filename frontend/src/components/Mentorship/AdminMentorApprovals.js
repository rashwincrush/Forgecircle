import React, { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import {
  ShieldCheck,
  GraduationCap,
  Clock,
  MapPin,
  Briefcase,
  CheckCircle,
  XCircle,
  Loader2,
  AlertCircle,
  Inbox,
  ChevronLeft,
  Award,
  Users,
  BookOpen,
  Timer,
  Star,
} from 'lucide-react';
import { supabase } from '../../utils/supabase';
import { useAuth } from '../../contexts/AuthContext';
import { adminUpdateMentorStatus } from '../../services/adminMentorship';
import { toast } from 'react-hot-toast';
import logger from '../../utils/logger';

const TABS = [
  { key: 'alumni', label: 'Alumni Applicants', icon: GraduationCap },
  { key: 'admin', label: 'Admin Applicants', icon: ShieldCheck },
];

function formatWaitingTime(isoDate) {
  if (!isoDate) return '';
  const diff = Date.now() - new Date(isoDate).getTime();
  const hours = Math.floor(diff / (1000 * 60 * 60));
  if (hours < 1) return 'Just now';
  if (hours < 24) return `${hours}h ago`;
  const days = Math.floor(hours / 24);
  return `${days}d ago`;
}

function Avatar({ src, alt, size = 48 }) {
  const initials = alt
    ? alt.split(' ').map((n) => n[0]).join('').toUpperCase().slice(0, 2)
    : '?';
  return (
    <div
      className="rounded-full bg-ocean-100 flex items-center justify-center text-ocean-700 font-bold flex-shrink-0 overflow-hidden"
      style={{ width: size, height: size, fontSize: size * 0.4 }}
    >
      {src ? (
        <img src={src} alt={alt} className="w-full h-full object-cover" />
      ) : (
        initials
      )}
    </div>
  );
}

const AdminMentorApprovals = () => {
  const { userRole } = useAuth();
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [pending, setPending] = useState([]);
  const [activeTab, setActiveTab] = useState('alumni');
  const [mutatingId, setMutatingId] = useState(null);

  const fetchPending = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const { data, error } = await supabase
        .from('mentors')
        .select(
          `id, status, expertise, mentoring_experience_years, max_mentees,
           mentoring_capacity_hours_per_month, mentoring_preferences,
           mentoring_statement, mentoring_experience_description, created_at,
           applicant:profiles!mentors_user_id_fkey (
             id, full_name, first_name, last_name, role, avatar_url,
             is_approved, alumni_verification_status, current_job_title,
             company_name, location, graduation_year, degree_code, about, email
           )`
        )
        .eq('status', 'pending')
        .order('created_at', { ascending: true });
      if (error) throw error;
      setPending(data || []);
    } catch (e) {
      logger.error('Failed to load pending mentor approvals:', e);
      setError('Failed to load pending mentor approvals');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchPending();
  }, [fetchPending]);

  const handleDecision = async (userId, decision) => {
    setMutatingId(`${userId}:${decision}`);
    try {
      await adminUpdateMentorStatus(userId, decision);
      toast.success(`Mentor ${decision === 'approved' ? 'approved' : 'rejected'} successfully.`);
      fetchPending();
    } catch (e) {
      const friendlyMessage = e?.message || 'Unknown error';
      logger.error('Mentor approval error:', e);
      setError(`Failed to update: ${friendlyMessage}`);
      toast.error(`Unable to update: ${friendlyMessage}`);
    } finally {
      setMutatingId(null);
    }
  };

  const alumniRequests = pending.filter(
    (p) => !['admin', 'super_admin'].includes(p.applicant?.role)
  );
  const adminRequests = pending.filter(
    (p) => ['admin', 'super_admin'].includes(p.applicant?.role)
  );

  const canApprove = userRole === 'admin' || userRole === 'super_admin';

  const currentQueue = activeTab === 'alumni' ? alumniRequests : adminRequests;
  const totalPending = alumniRequests.length + adminRequests.length;

  if (loading) {
    return (
      <div className="max-w-5xl mx-auto px-4 sm:px-6 py-8">
        <div className="animate-pulse space-y-6">
          <div className="h-8 bg-gray-200 rounded w-1/3" />
          <div className="h-4 bg-gray-200 rounded w-1/2" />
          <div className="grid gap-4">
            {[1, 2].map((i) => (
              <div key={i} className="h-40 bg-gray-200 rounded-xl" />
            ))}
          </div>
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="max-w-5xl mx-auto px-4 sm:px-6 py-12">
        <div className="rounded-xl border border-red-200 bg-red-50 p-6 flex items-start gap-3">
          <AlertCircle className="w-5 h-5 text-red-600 mt-0.5 flex-shrink-0" />
          <div>
            <p className="text-sm font-medium text-red-800">{error}</p>
            <button
              onClick={fetchPending}
              className="mt-2 text-sm text-red-700 underline hover:text-red-900"
            >
              Try again
            </button>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-5xl mx-auto px-4 sm:px-6 py-6">
      {/* Header */}
      <div className="mb-6">
        <Link
          to="/admin/settings"
          className="inline-flex items-center gap-1 text-sm text-gray-500 hover:text-gray-800 mb-2"
        >
          <ChevronLeft className="w-4 h-4" />
          Back to Admin Settings
        </Link>
        <div className="flex items-center justify-between flex-wrap gap-3">
          <div>
            <h1 className="text-2xl font-bold text-gray-900">Mentor Approvals</h1>
            <p className="text-sm text-gray-500 mt-1">
              Review and approve mentor applications from alumni and admin staff.
            </p>
          </div>
          <div className="flex items-center gap-2">
            <span className="inline-flex items-center gap-1.5 rounded-full bg-amber-50 border border-amber-200 px-3 py-1 text-sm font-medium text-amber-700">
              <Clock className="w-4 h-4" />
              {totalPending} pending
            </span>
          </div>
        </div>
      </div>

      {/* Tabs */}
      {adminRequests.length > 0 && (
        <div className="flex gap-2 mb-6 border-b border-gray-200">
          {TABS.map((tab) => {
            const count =
              tab.key === 'alumni' ? alumniRequests.length : adminRequests.length;
            const isActive = activeTab === tab.key;
            const Icon = tab.icon;
            return (
              <button
                key={tab.key}
                onClick={() => setActiveTab(tab.key)}
                className={`
                  flex items-center gap-2 px-4 py-3 text-sm font-medium border-b-2 transition-colors
                  ${isActive
                    ? 'border-ocean-500 text-ocean-700'
                    : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300'
                  }
                `}
              >
                <Icon className="w-4 h-4" />
                {tab.label}
                {count > 0 && (
                  <span
                    className={`
                      inline-flex items-center justify-center rounded-full text-xs font-bold min-w-[20px] h-5 px-1
                      ${isActive ? 'bg-ocean-100 text-ocean-700' : 'bg-gray-100 text-gray-600'}
                    `}
                  >
                    {count}
                  </span>
                )}
              </button>
            );
          })}
        </div>
      )}

      {/* Queue content */}
      {currentQueue.length === 0 ? (
        <div className="text-center py-16">
          <div className="inline-flex items-center justify-center w-16 h-16 rounded-full bg-green-50 mb-4">
            <Inbox className="w-8 h-8 text-green-500" />
          </div>
          <h3 className="text-lg font-semibold text-gray-900">
            All caught up!
          </h3>
          <p className="text-sm text-gray-500 mt-1 max-w-sm mx-auto">
            No pending {activeTab} mentor applications. Check back later or review already approved mentors.
          </p>
        </div>
      ) : (
        <div className="space-y-4">
          {currentQueue.map((row) => {
            const applicant = row.applicant || {};
            const displayName = applicant.full_name?.trim() || `${applicant.first_name || ''} ${applicant.last_name || ''}`.trim() || applicant.email || 'Unknown';
            const waitingSince = formatWaitingTime(row.created_at);
            const isProcessing = mutatingId !== null;
            const processingThis =
              mutatingId === `${applicant.id}:approved` ||
              mutatingId === `${applicant.id}:rejected`;

            return (
              <div
                key={row.id}
                className="bg-white rounded-xl border border-gray-200 shadow-sm hover:shadow-md transition-shadow overflow-hidden"
              >
                {/* Card header */}
                <div className="p-5 sm:p-6">
                  <div className="flex flex-col sm:flex-row sm:items-start gap-4">
                    {/* Avatar + basic info */}
                    <div className="flex items-start gap-4 flex-1 min-w-0">
                      <Avatar src={applicant.avatar_url} alt={displayName} size={56} />
                      <div className="flex-1 min-w-0">
                        <div className="flex items-center gap-2 flex-wrap">
                          <h3 className="text-base font-semibold text-gray-900">
                            {displayName}
                          </h3>
                          <span
                            className={`inline-flex items-center rounded-full px-2 py-0.5 text-xs font-medium ${
                              applicant.role === 'alumni'
                                ? 'bg-blue-50 text-blue-700 border border-blue-200'
                                : applicant.role === 'admin'
                                ? 'bg-purple-50 text-purple-700 border border-purple-200'
                                : 'bg-gray-50 text-gray-700 border border-gray-200'
                            }`}
                          >
                            {applicant.role || 'alumni'}
                          </span>
                          <span className="inline-flex items-center gap-1 rounded-full bg-amber-50 border border-amber-200 px-2 py-0.5 text-xs font-medium text-amber-700">
                            <Clock className="w-3 h-3" />
                            {waitingSince}
                          </span>
                        </div>

                        {/* Job / company / location */}
                        <div className="flex items-center gap-3 mt-1.5 flex-wrap text-sm text-gray-500">
                          {(applicant.current_job_title || applicant.company_name) && (
                            <span className="flex items-center gap-1">
                              <Briefcase className="w-3.5 h-3.5" />
                              {applicant.current_job_title}
                              {applicant.current_job_title && applicant.company_name && ' at '}
                              {applicant.company_name}
                            </span>
                          )}
                          {applicant.location && (
                            <span className="flex items-center gap-1">
                              <MapPin className="w-3.5 h-3.5" />
                              {applicant.location}
                            </span>
                          )}
                          {applicant.graduation_year && (
                            <span className="flex items-center gap-1">
                              <Award className="w-3.5 h-3.5" />
                              Class of {applicant.graduation_year}
                            </span>
                          )}
                          {applicant.degree_code && (
                            <span>{applicant.degree_code}</span>
                          )}
                        </div>

                        {/* Mentoring statement */}
                        {row.mentoring_statement && (
                          <div className="mt-3 p-3 bg-gray-50 rounded-lg border border-gray-100">
                            <p className="text-sm text-gray-700 italic">
                              &ldquo;{row.mentoring_statement}&rdquo;
                            </p>
                          </div>
                        )}

                        {/* Expertise chips */}
                        {Array.isArray(row.expertise) && row.expertise.length > 0 && (
                          <div className="flex flex-wrap gap-1.5 mt-3">
                            {row.expertise.map((tag, i) => (
                              <span
                                key={i}
                                className="inline-flex items-center rounded-full bg-ocean-50 border border-ocean-100 px-2.5 py-0.5 text-xs font-medium text-ocean-700"
                              >
                                <Star className="w-3 h-3 mr-1" />
                                {tag}
                              </span>
                            ))}
                          </div>
                        )}

                        {/* Mentoring details */}
                        <div className="flex flex-wrap gap-4 mt-3 text-sm text-gray-600">
                          {row.mentoring_experience_years !== null && (
                            <span className="flex items-center gap-1">
                              <BookOpen className="w-4 h-4 text-gray-400" />
                              {row.mentoring_experience_years} years experience
                            </span>
                          )}
                          {row.max_mentees !== null && (
                            <span className="flex items-center gap-1">
                              <Users className="w-4 h-4 text-gray-400" />
                              Up to {row.max_mentees} mentees
                            </span>
                          )}
                          {row.mentoring_capacity_hours_per_month !== null && (
                            <span className="flex items-center gap-1">
                              <Timer className="w-4 h-4 text-gray-400" />
                              {row.mentoring_capacity_hours_per_month} hrs/month
                            </span>
                          )}
                        </div>

                        {/* Experience description */}
                        {row.mentoring_experience_description && (
                          <p className="text-sm text-gray-600 mt-2">
                            {row.mentoring_experience_description}
                          </p>
                        )}
                      </div>
                    </div>

                    {/* Actions */}
                    <div className="flex sm:flex-col gap-2 flex-shrink-0">
                      <button
                        onClick={() => handleDecision(applicant.id, 'approved')}
                        disabled={!canApprove || isProcessing}
                        className={`
                          inline-flex items-center justify-center gap-1.5 px-4 py-2 rounded-lg text-sm font-medium
                          transition-colors min-w-[100px]
                          ${processingThis && mutatingId === `${applicant.id}:approved`
                            ? 'bg-green-100 text-green-700 cursor-wait'
                            : canApprove
                            ? 'bg-green-600 text-white hover:bg-green-700 active:bg-green-800'
                            : 'bg-gray-100 text-gray-400 cursor-not-allowed'
                          }
                        `}
                      >
                        {processingThis && mutatingId === `${applicant.id}:approved` ? (
                          <Loader2 className="w-4 h-4 animate-spin" />
                        ) : (
                          <CheckCircle className="w-4 h-4" />
                        )}
                        {processingThis && mutatingId === `${applicant.id}:approved`
                          ? 'Approving...'
                          : 'Approve'}
                      </button>
                      <button
                        onClick={() => handleDecision(applicant.id, 'rejected')}
                        disabled={!canApprove || isProcessing}
                        className={`
                          inline-flex items-center justify-center gap-1.5 px-4 py-2 rounded-lg text-sm font-medium
                          border transition-colors min-w-[100px]
                          ${processingThis && mutatingId === `${applicant.id}:rejected`
                            ? 'bg-red-50 text-red-700 cursor-wait'
                            : canApprove
                            ? 'border-red-200 text-red-700 hover:bg-red-50 active:bg-red-100'
                            : 'border-gray-200 text-gray-400 cursor-not-allowed'
                          }
                        `}
                      >
                        {processingThis && mutatingId === `${applicant.id}:rejected` ? (
                          <Loader2 className="w-4 h-4 animate-spin" />
                        ) : (
                          <XCircle className="w-4 h-4" />
                        )}
                        {processingThis && mutatingId === `${applicant.id}:rejected`
                          ? 'Rejecting...'
                          : 'Reject'}
                      </button>
                    </div>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </div>
  );
};

export default AdminMentorApprovals;
