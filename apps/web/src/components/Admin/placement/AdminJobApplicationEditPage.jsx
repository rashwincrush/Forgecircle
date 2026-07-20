import React, { useEffect, useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { toast } from 'react-hot-toast';
import { supabase } from '../../../utils/supabase';
import { Button } from '../../../components/ui/button';
import {
  Card,
  CardHeader,
  CardTitle,
  CardDescription,
  CardContent,
} from '../../../components/ui/card';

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
        const { data, error } = await supabase.rpc('get_admin_job_application', {
          p_application_id: id,
        });

        if (error || !data) {
          throw new Error(error?.message || 'Application not found');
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
      const { data, error } = await supabase.rpc('set_admin_job_application_status', {
        p_application_id: id,
        p_status: status,
        p_notes: null,
      });

      if (error) throw error;
      if (!data?.success) {
        throw new Error(data?.error || 'Failed to update status');
      }

      toast.success('Application status updated.', { id: toastId });
      navigate('/admin/placement-drives');
    } catch (err) {
      toast.error(err.message || 'Failed to update status', { id: toastId });
    } finally {
      setSaving(false);
    }
  };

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
          <Link to="/admin/placement-drives" className="text-ocean-600 hover:underline mt-2 inline-block">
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
                  onClick={() => navigate('/admin/placement-drives')}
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
