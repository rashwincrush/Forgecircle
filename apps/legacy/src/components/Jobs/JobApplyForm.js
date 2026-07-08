import React, { useState } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useApproval } from '../../hooks/useApproval';
import { supabase } from '../../utils/supabase';
import { confirmJobApplicationToApplicant, notifyEmployerNewApplication } from '../../utils/emailService';
import logger from '../../utils/logger';
import { jobAnalytics } from '../../utils/jobAnalytics';
import { Box, Typography, Paper, TextField, Button, Alert, CircularProgress } from '@mui/material';

const JobApplyForm = () => {
  const { id } = useParams();
  const navigate = useNavigate();
  const { user, userRole, getUserRole } = useAuth();
  const { isApproved } = useApproval();
  const [resumeUrl, setResumeUrl] = useState('');
  const [coverLetter, setCoverLetter] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [file, setFile] = useState(null);

  const handleFileChange = (e) => {
    setFile(e.target.files[0]);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    setError('');
    setSuccess('');
    setLoading(true);
    if (!user) {
      setError('You must be logged in to apply.');
      setLoading(false);
      return;
    }
    const role = userRole || (typeof getUserRole === 'function' ? getUserRole() : null);
    if (role === 'employer') {
      setError('Employers cannot apply to jobs from this portal.');
      setLoading(false);
      return;
    }
    if (!isApproved) {
      setError('Your account is pending approval. You can browse jobs but cannot apply until approved.');
      setLoading(false);
      return;
    }
    try {
      let uploadedResumeUrl = resumeUrl;
      if (file) {
        // Upload file to Supabase Storage
        // eslint-disable-next-line no-unused-vars
        const fileExt = file.name.split('.').pop();
        const filePath = `resumes/${Date.now()}-${file.name}`;
        const { data, error: uploadError } = await supabase.storage.from('resumes').upload(filePath, file);
        if (uploadError) throw uploadError;
        uploadedResumeUrl = data.Key || data.path;
      }
      // Submit application
      const { data: applicationData, error: insertError } = await supabase.from('job_applications').insert([
        {
          job_id: id,
          applicant_id: user.id,
          resume_url: uploadedResumeUrl,
          cover_letter: coverLetter
        }
      ]).select('id, job_id, applicant_id, resume_url, cover_letter, status, created_at, updated_at').single();
      if (insertError) throw insertError;

      // Send confirmation email to applicant
      try {
        // Fetch job details for the email
        const { data: jobData } = await supabase.from('jobs')
          .select('title, company_name, location, employer_email, employer_name, employer_id')
          .eq('id', id)
          .single();

        if (jobData) {
          // Confirm to applicant
          await confirmJobApplicationToApplicant({
            applicant_email: user.email,
            applicant_name: user.full_name || user.name || user.email,
            job_title: jobData.title,
            company_name: jobData.company_name,
            job_location: jobData.location,
            applied_at: new Date().toISOString(),
            application_id: applicationData?.id
          });

          // Notify employer
          if (jobData.employer_email) {
            await notifyEmployerNewApplication({
              employer_email: jobData.employer_email,
              employer_name: jobData.employer_name,
              job_title: jobData.title,
              company_name: jobData.company_name,
              applicant_name: user.full_name || user.name || user.email,
              applicant_email: user.email,
              applied_at: new Date().toISOString(),
              job_id: id,
              application_id: applicationData?.id
            });
          }
        }
      } catch (emailErr) {
        logger.warn('Failed to send application emails:', emailErr);
        // Don't block the user flow if email fails
      }

      setSuccess('Application submitted successfully!');
      jobAnalytics.applied(id, null);
      setTimeout(() => navigate('/jobs'), 1500);
    } catch (err) {
      setError('Failed to submit application. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  return (
    <Box sx={{ maxWidth: 600, mx: 'auto', py: 4 }}>
      <Paper sx={{ p: 4, borderRadius: 2 }}>
        <Typography variant="h5" sx={{ mb: 2, fontWeight: 'bold' }}>Apply for this Job</Typography>
        <form onSubmit={handleSubmit}>
          <TextField
            label="Resume URL (or upload below)"
            value={resumeUrl}
            onChange={e => setResumeUrl(e.target.value)}
            fullWidth
            sx={{ mb: 2 }}
          />
          <Button variant="outlined" component="label" sx={{ mb: 2 }}>
            Upload Resume
            <input type="file" hidden onChange={handleFileChange} />
          </Button>
          {file && <Typography variant="body2">Selected file: {file.name}</Typography>}
          <TextField
            label="Cover Letter (optional)"
            value={coverLetter}
            onChange={e => setCoverLetter(e.target.value)}
            fullWidth
            multiline
            rows={4}
            sx={{ mb: 2 }}
          />
          <Button type="submit" variant="contained" color="primary" disabled={loading} fullWidth>
            {loading ? <CircularProgress size={24} /> : 'Submit Application'}
          </Button>
        </form>
        {error && <Alert severity="error" sx={{ mt: 2 }}>{error}</Alert>}
        {success && <Alert severity="success" sx={{ mt: 2 }}>{success}</Alert>}
      </Paper>
    </Box>
  );
};

export default JobApplyForm;
