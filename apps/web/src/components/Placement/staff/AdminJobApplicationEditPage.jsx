import React, { useEffect, useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { adminRpc } from '../../../api/admin';
import { Button } from '../../../components/ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from '../../../components/ui/card';
import { usePermissions } from '../../../hooks/usePermissions';

const STATUS_OPTIONS = [
  { value: 'new', label: 'New' },
  { value: 'submitted', label: 'Submitted' },
  { value: 'under_review', label: 'Under review' },
  { value: 'shortlisted', label: 'Shortlisted' },
  { value: 'interviewing', label: 'Interviewing' },
  { value: 'offered', label: 'Offered' },
  { value: 'hired', label: 'Hired' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'withdrawn', label: 'Withdrawn' },
];

export default function AdminJobApplicationEditPage() {
  const { id } = useParams();
  const navigate = useNavigate();

  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [application, setApplication] = useState(null);
  const [status, setStatus] = useState('new');

  useEffect(() => {
    const fetchData = async () => {
      setLoading(true);
      try {
        const data = await adminRpc('get_admin_job_application', {
          p_application_id: id,
        });

        if (!data) {
          throw new Error('Application not found');
        }

        setApplication(data);
        setStatus(data.status || 'new');
      } catch (err) {
        toast.error(err.message || 'Failed to load application');
      } finally {
        setLoading(false);
      }
    };

    fetchData();
  }, [id]);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!application || !id) return;

    setSaving(true);
    const toastId = toast.loading('Updating application status...');
    try {
      const data = await adminRpc('set_admin_job_application_status', {
        p_application_id: id,
        p_status: status,
        p_notes: null,
      });

      if (!data?.success) {
        throw new Error(data?.error || 'Failed to update status');
      }

      toast.success('Application status updated.', { id: toastId });
      navigate('/placement-staff/drives');
    } catch (err) {
      toast.error(err.message || 'Failed to update status', { id: toastId });
    } finally {
      setSaving(false);
    }
  };

  // RCA-A3 fix: Defense-in-depth — verify placement staff role at component level.
  // Placement officers are NOT admins — check isPlacementStaff, not isAdminLike.
  const { isPlacementStaff } = usePermissions();
  if (!isPlacementStaff) {
    return <div className="p-6 text-center text-gray-500">You do not have permission to access this page.</div>;
  }

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-gray-600">Loading application...</div>
      </div>
    );
  }

  if (!application) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-center">
          <h2 className="text-lg font-semibold text-gray-900">Application not found</h2>
          <Link to="/placement-staff/drives" className="text-ocean-600 hover:underline mt-2 inline-block">
            Back to placement drives
          </Link>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50 p-6">
      <div className="max-w-2xl mx-auto">
        <Card>
          <CardHeader>
            <CardTitle>Update Application Status</CardTitle>
            <CardDescription>
              {application.job_title ? `Job: ${application.job_title}` : 'Job application'}
              {application.applicant_name ? ` — Applicant: ${application.applicant_name}` : ''}
            </CardDescription>
          </CardHeader>
          <CardContent>
            <form onSubmit={handleSubmit} className="space-y-4">
              <div>
                <label htmlFor="status" className="block text-sm font-medium text-gray-700 mb-1">
                  Status
                </label>
                <select
                  id="status"
                  name="status"
                  value={status}
                  onChange={(e) => setStatus(e.target.value)}
                  className="w-full rounded-md border border-gray-300 bg-white px-3 py-2 text-sm focus:border-ocean-500 focus:outline-none focus:ring-1 focus:ring-ocean-500"
                >
                  {STATUS_OPTIONS.map((opt) => (
                    <option key={opt.value} value={opt.value}>
                      {opt.label}
                    </option>
                  ))}
                </select>
              </div>

              {application.cover_letter && (
                <div className="bg-gray-50 rounded-md p-3 text-sm text-gray-700">
                  <span className="font-medium">Cover note:</span>
                  <p className="mt-1 whitespace-pre-wrap">{application.cover_letter}</p>
                </div>
              )}

              <div className="flex items-center gap-3 pt-2">
                <Button type="submit" disabled={saving}>
                  {saving ? 'Saving...' : 'Update status'}
                </Button>
                <Button
                  type="button"
                  variant="outline"
                  onClick={() => navigate('/placement-staff/drives')}
                  disabled={saving}
                >
                  Cancel
                </Button>
              </div>
            </form>
          </CardContent>
        </Card>
      </div>
    </div>
  );
}
