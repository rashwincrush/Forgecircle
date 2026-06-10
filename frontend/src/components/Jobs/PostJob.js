import React, { useState, useEffect, useCallback, useRef } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { supabase } from '../../utils/supabase';
import { toast } from 'react-hot-toast';
import logger from '../../utils/logger';
import { useApproval } from '../../hooks/useApproval';
import { mapSupabaseErrorToToast } from '../../utils/mapSupabaseErrorToToast';
import { buildJobPayload } from '../../utils/jobPayloadBuilder';
import { toISODate } from '../../utils/dateClean';
import { isValidUrl, isValidEmail, validateJobUrls } from '../../utils/validators';
import { confirmJobPosted } from '../../utils/emailService';
import { callJobPostAI } from '../../services/aiJobService';
import {
  Box,
  Stepper,
  Step,
  StepLabel,
  Button,
  Typography,
  Paper,
  Grid,
  TextField,
  MenuItem,
  CircularProgress,
  Card,
  CardContent,
  Chip,
  Avatar,
  Divider
} from '@mui/material';
import {
  Work as WorkIcon,
  Description as DescriptionIcon,
  Business as BusinessIcon,
  LocationOn as LocationIcon,
  AttachMoney as SalaryIcon,
  Lightbulb as LightbulbIcon
} from '@mui/icons-material';

const steps = ['Core Info', 'Job Content', 'Details & Contact'];

// STATE INVENTORY
// Local state:
//   - activeStep: Number (0-2) for current step in 3-step wizard
//   - isSubmitting: Boolean preventing double-submit during API calls
//   - errors: Object mapping field names -> error messages
//   - publishIntent: Boolean tracking if user attempted to publish (for validation)
//   - logoFile: File object for job logo upload
//   - logoPreview: String URL for logo preview (blob URL)
//   - showSelectionScreen: Boolean showing 'Quick Link' vs 'Form' selection
//   - postingType: String 'link' or 'form' for chosen posting method
//   - draftBanner: Object { timestamp, formattedDate } or null for draft resume banner
//   - isDirty: Boolean tracking if form has unsaved changes
//   - formData: Object with all job form fields (title, company_name, location, etc.)
// Refs:
//   - lastSavedRef: Date object of last draft save time
//   - fieldRefs: Object mapping field names -> DOM refs (for focus-on-error)
//   - draftSaveIntervalRef: Interval ID for auto-save timer (30 seconds)
// Context consumed:
//   - useAuth: { user, profile, userRole, isAdmin } - Current user details
//   - useApproval: { loading: apprLoading, isApprovedEmployer } - Employer approval status
//   - useNavigate: navigate function for routing
// Side effects:
//   - useEffect [profile]: No-op (was for employer defaults, now removed)
//   - useEffect [formData]: Recalculates validation errors when form changes (if publishIntent)
//   - useEffect [user?.id, loadDraft]: Check for existing draft on mount, show resume banner
//   - useEffect [postingType, isDirty, saveDraft]: Auto-save draft every 30 seconds when dirty
//   - useEffect [activeStep, postingType, isDirty, saveDraft]: Save draft on step transition
//   - useEffect [blocker]: Handle navigation confirmation when leaving with unsaved changes
// Optimistic updates:
//   - None (all updates wait for API confirmation)
//   - Draft saving happens in background without blocking UI
//   - Navigation blocking prevents data loss when dirty

const PostJob = () => {
  const { user, profile, userRole, isAdmin } = useAuth();
  const { loading: apprLoading, isApprovedEmployer } = useApproval();
  const isJobLeadContributor = ['alumni', 'admin', 'super_admin'].includes(userRole);

  const navigate = useNavigate();
  const [activeStep, setActiveStep] = useState(0);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [errors, setErrors] = useState({});
  const [publishIntent, setPublishIntent] = useState(false);
  // Optional job-specific logo (stored only on jobs.logo_url, not tied to companies)
  const [logoFile, setLogoFile] = useState(null);
  const [logoPreview, setLogoPreview] = useState('');
  const [showSelectionScreen, setShowSelectionScreen] = useState(true);
  const [postingType, setPostingType] = useState(null); // 'link' or 'form'
  
  // Draft state
  const [draftBanner, setDraftBanner] = useState(null); // { timestamp, formattedDate } or null
  const [isDirty, setIsDirty] = useState(false);
  const lastSavedRef = useRef(null);
  
  // AI suggestions state
  const [jobText, setJobText] = useState('');
  const [loadingAiSuggestions, setLoadingAiSuggestions] = useState(false);
  const [showAiCard, setShowAiCard] = useState(true);
  const [aiSuggestions, setAiSuggestions] = useState(null);
  
  // Refs for focus-on-error behavior
  const fieldRefs = useRef({});
  const draftSaveIntervalRef = useRef(null);

  useEffect(() => {
    // No employer-derived defaults; all company fields are user-entered.
  }, [profile]);

  const [formData, setFormData] = useState({
    title: '',
    company_name: '',
    location: '',
    job_type: 'Full-time',
    experience_level: 'Entry',
    department: '',
    industry: '',
    salary_min: '',
    salary_max: '',
    deadline: '',
    description: '',
    requirements: '',
    nice_to_have_skills: '', // Will be mapped to skills array
    contact_email: '', // Renamed from hiring_contact_email
    // New fields for education requirements and contact info
    education_requirements: '', // Minimum education required
    contact_name: '', // Hiring manager name
    contact_phone: '', // Hiring contact phone
    // Internal fields
    company_id: null,
    logo_url: '',
    // Quick Link specific (unified)
    application_url: ''
  });

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
    setIsDirty(true);
    if (errors[name]) {
      setErrors(prev => ({ ...prev, [name]: '' }));
    }
  };

  const handleTestAiSuggestions = async () => {
    if (!jobText.trim()) {
      toast.error('Please paste job description text');
      return;
    }

    setLoadingAiSuggestions(true);
    
    // Get auth token
    const { data: { session } } = await supabase.auth.getSession();
    const token = session?.access_token;

    const result = await callJobPostAI(jobText, token);
    if (result.success && result.suggestions) {
      const suggestions = result.suggestions;
      
      // Store the full AI response for preview panel
      setAiSuggestions(suggestions);
      setShowAiCard(true);
      
      toast.success('AI analysis complete! Review the suggestions below.');
    } else {
      toast.error(result.error || 'Failed to analyze job description');
    }
    setLoadingAiSuggestions(false);
  };

  // Get draft key for current user
  const getDraftKey = useCallback(() => {
    if (!user?.id) return null;
    return `postjob_draft_${user.id}`;
  }, [user?.id]);

  // Save draft to localStorage
  const saveDraft = useCallback((showToast = false) => {
    const draftKey = getDraftKey();
    if (!draftKey || !postingType) return;
    
    const draft = {
      formData,
      postingType,
      activeStep,
      logoPreview,
      timestamp: new Date().toISOString(),
      version: '1.0'
    };
    
    try {
      localStorage.setItem(draftKey, JSON.stringify(draft));
      lastSavedRef.current = new Date();
      
      if (showToast) {
        toast.success('Draft saved', {
          duration: 2000,
          position: 'bottom-center',
          style: { fontSize: '14px', padding: '8px 16px' }
        });
      }
    } catch (err) {
      logger.error('Error saving draft:', err);
    }
  }, [formData, postingType, activeStep, logoPreview, getDraftKey]);

  // Load draft from localStorage
  const loadDraft = useCallback(() => {
    const draftKey = getDraftKey();
    if (!draftKey) return null;
    
    try {
      const saved = localStorage.getItem(draftKey);
      if (!saved) return null;
      
      const draft = JSON.parse(saved);
      return draft;
    } catch (err) {
      logger.error('Error loading draft:', err);
      return null;
    }
  }, [getDraftKey]);

  // Clear draft from localStorage
  const clearDraft = useCallback(() => {
    const draftKey = getDraftKey();
    if (!draftKey) return;
    
    try {
      localStorage.removeItem(draftKey);
      setDraftBanner(null);
      setIsDirty(false);
    } catch (err) {
      logger.error('Error clearing draft:', err);
    }
  }, [getDraftKey]);

  // Resume draft - populate form with saved values
  const resumeDraft = useCallback((draft) => {
    if (!draft) return;
    
    setFormData(draft.formData || formData);
    setPostingType(draft.postingType || null);
    setActiveStep(draft.activeStep || 0);
    setLogoPreview(draft.logoPreview || '');
    setShowSelectionScreen(false);
    setDraftBanner(null);
    setIsDirty(true);
    
    toast.success('Draft resumed');
  }, [formData]);

  // Check for draft on mount
  useEffect(() => {
    if (!user?.id) return;
    
    const draft = loadDraft();
    if (draft?.timestamp) {
      const date = new Date(draft.timestamp);
      const formattedDate = date.toLocaleDateString('en-US', {
        month: 'short',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit'
      });
      
      setDraftBanner({
        timestamp: draft.timestamp,
        formattedDate
      });
    }
  }, [user?.id, loadDraft]);

  // Auto-save draft every 30 seconds when dirty
  useEffect(() => {
    if (!postingType || !isDirty) {
      if (draftSaveIntervalRef.current) {
        clearInterval(draftSaveIntervalRef.current);
        draftSaveIntervalRef.current = null;
      }
      return;
    }
    
    // Save immediately when becoming dirty (silent, no toast)
    saveDraft(false);
    
    // Set up interval for auto-save with toast notification
    draftSaveIntervalRef.current = setInterval(() => {
      saveDraft(true);
    }, 30000); // 30 seconds
    
    return () => {
      if (draftSaveIntervalRef.current) {
        clearInterval(draftSaveIntervalRef.current);
      }
    };
  }, [postingType, isDirty, saveDraft]);

  // Save draft on step transition
  useEffect(() => {
    if (postingType && isDirty) {
      saveDraft(false);
    }
  }, [activeStep, postingType, isDirty, saveDraft]);

  // Navigation blocker for unsaved changes using beforeunload
  useEffect(() => {
    const handleBeforeUnload = (e) => {
      if (isDirty) {
        e.preventDefault();
        e.returnValue = ''; // Chrome requires returnValue to be set
        return ''; // Other browsers
      }
    };

    window.addEventListener('beforeunload', handleBeforeUnload);

    return () => {
      window.removeEventListener('beforeunload', handleBeforeUnload);
    };
  }, [isDirty]);

  // Helper to focus first field with error
  const focusFirstError = (errorObj) => {
    const firstErrorField = Object.keys(errorObj)[0];
    if (firstErrorField && fieldRefs.current[firstErrorField]) {
      const field = fieldRefs.current[firstErrorField];
      // For MUI TextField, focus the input element inside
      const input = field.querySelector('input, textarea, select') || field;
      if (input && input.focus) {
        input.focus();
      }
    }
  };

  const handleLogoChange = (e) => {
    const file = e.target.files && e.target.files[0];
    if (!file) return;

    const validTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/svg+xml', 'image/webp'];
    if (!validTypes.includes(file.type)) {
      toast.error('Invalid file type. Only PNG, JPG, GIF, SVG, or WebP files are allowed.');
      return;
    }

    const maxSize = 1 * 1024 * 1024; // 1MB
    if (file.size > maxSize) {
      toast.error('Your file is too large (max 1 MB). Please upload a smaller image.');
      return;
    }

    setLogoFile(file);
    setLogoPreview(URL.createObjectURL(file));
    setIsDirty(true);
  };

  const validateStep = () => {
    const newErrors = {};
    if (activeStep === 0) { // Core Info validation
      if (!formData.title.trim()) newErrors.title = 'Job Title is required.';
      if (!formData.company_name.trim()) newErrors.company_name = 'Company Name is required.';
      if (!formData.location.trim()) newErrors.location = 'Location is required.';
      // Work Mode, Job Type, and Experience Level have defaults, but you could add validation if needed.
    }
    if (activeStep === steps.length - 1) { // Final step: Details & Contact
      if (!formData.description || !formData.description.trim()) {
        newErrors.description = 'A short job summary is required.';
      }
      if (!formData.contact_email || !formData.contact_email.trim()) {
        newErrors.contact_email = 'Contact email is required.';
      }
    }
    // No validation for step 1 (Job Content) or step 2 (Details & Contact) as fields are optional.
    setErrors(newErrors);
    const isValid = Object.keys(newErrors).length === 0;
    if (!isValid) {
      // Focus first error field after state update
      setTimeout(() => focusFirstError(newErrors), 0);
    }
    return isValid;
  };

  const handleNext = () => {
    if (validateStep()) {
      // Save draft before step transition
      if (postingType) {
        saveDraft(false);
      }
      setActiveStep((prevActiveStep) => prevActiveStep + 1);
    }
  };

  const handleBack = () => {
    setActiveStep((prevActiveStep) => prevActiveStep - 1);
  };

  const validateFullForm = () => {
    const newErrors = {};
    if (!formData.title.trim()) newErrors.title = 'Job Title is required.';
    if (!formData.company_name.trim()) newErrors.company_name = 'Company Name is required.';
    if (!formData.location.trim()) newErrors.location = 'Location is required.';
    if (!formData.job_type) newErrors.job_type = 'Job Type is required.';
    if (!formData.description || !formData.description.trim()) newErrors.description = 'Job description is required.';
    if (!formData.contact_email || !formData.contact_email.trim()) {
      newErrors.contact_email = 'Contact email is required.';
    } else if (!isValidEmail(formData.contact_email)) {
      newErrors.contact_email = 'Enter a valid email.';
    }
    if (!formData.deadline || !String(formData.deadline).trim()) {
      newErrors.deadline = 'Application deadline is required.';
    }
    setErrors(newErrors);
    const isValid = Object.keys(newErrors).length === 0;
    if (!isValid) {
      setTimeout(() => focusFirstError(newErrors), 0);
    }
    return isValid;
  };

  const handleQuickLinkSubmit = async (e) => {
    e.preventDefault();
    if (!isApprovedEmployer && !isAdmin && !isJobLeadContributor) { toast.error('Your employer profile is not yet approved. Please contact the administrator.'); return; }

    const newErrors = {};
    if (!formData.title.trim()) newErrors.title = 'Job Title is required.';
    if (!formData.application_url.trim()) {
      newErrors.application_url = 'Application URL is required.';
    } else if (!isValidUrl(formData.application_url, ['https', 'mailto'])) {
      newErrors.application_url = 'Please enter a valid URL (https:// or mailto:).';
    }
    if (!formData.deadline || !String(formData.deadline).trim()) {
      newErrors.deadline = 'Deadline is required.';
    }

    const urlError = validateJobUrls({ application_url: formData.application_url });
    if (urlError) {
      newErrors.application_url = urlError;
    }

    setErrors(newErrors);
    if (Object.keys(newErrors).length > 0) {
      toast.error('Please fix the errors highlighted above.');
      setTimeout(() => focusFirstError(newErrors), 0);
      return;
    }

    setIsSubmitting(true);
    try {
      const { data: { session } } = await supabase.auth.getSession();
      if (!session?.user?.id) {
        toast.error('Please log in to post a job.');
        return;
      }

      let logoUrl = null;
      const companyNameTrim = String(formData.company_name || '').trim();

      // Optional job logo upload (job-specific, not tied to any company)
      if (logoFile) {
        try {
          const cleanFileName = logoFile.name.replace(/[^a-zA-Z0-9.]/g, '_');
          const fileName = `${session.user.id}/${Date.now()}_${cleanFileName}`;

          // eslint-disable-next-line no-console
          console.log('[STORAGE CALL]', 'logos.upload (quick link)', { fileName, fileSize: logoFile.size });
          const { error: uploadError } = await supabase.storage
            .from('logos')
            .upload(fileName, logoFile, {
              cacheControl: '3600',
              upsert: false
            });
          // eslint-disable-next-line no-console
          console.log('[STORAGE RESULT]', 'logos.upload (quick link)', { error: uploadError });

          if (uploadError) {
            throw new Error(`Failed to upload logo: ${uploadError.message}`);
          }

          // eslint-disable-next-line no-console
          console.log('[STORAGE CALL]', 'logos.getPublicUrl (quick link)', { fileName });
          const { data: urlData } = supabase.storage
            .from('logos')
            .getPublicUrl(fileName);
          // eslint-disable-next-line no-console
          console.log('[STORAGE RESULT]', 'logos.getPublicUrl (quick link)', { data: urlData });
          logoUrl = urlData.publicUrl;
        } catch (err) {
          logger.error('Logo upload failed (quick link):', err);
          toast.error(`We could not upload the logo: ${err.message || 'Unknown error'}`);
          setIsSubmitting(false);
          return;
        }
      }

      // Normalize date picker to YYYY-MM-DD
      const isoDate = toISODate(String(formData.deadline || '').trim());
      const jobOrigin = userRole === 'alumni' ? 'alumni_shared' : isAdmin ? 'admin_shared' : 'employer_posted';
      const insertPayload = {
        title: formData.title.trim(),
        company_name: companyNameTrim || null,
        application_url: formData.application_url.trim(),
        // Constraint requires application_deadline when using external URL
        deadline: isoDate,
        application_deadline: isoDate,
        // Optional job-specific logo URL
        logo_url: logoUrl || null,
        // Optional description if provided, but not required in this path
        description: formData.description?.trim() || null,
        status: 'active',
        is_active: false,
        is_approved: false,
        approval_status: 'pending',
        job_origin: jobOrigin,
        shared_by_profile_id: jobOrigin === 'employer_posted' ? null : (profile?.id || session.user.id),
        employer_owner_id: jobOrigin === 'employer_posted' ? (profile?.id || session.user.id) : null,
        application_management_enabled: jobOrigin === 'employer_posted',
        external_apply_url: formData.application_url.trim(),
        created_by: session.user.id,
        user_id: profile?.id || session.user.id,
      };
      const { error: jobError } = await supabase
        .from('jobs')
        .insert(insertPayload, { returning: 'minimal' });
      if (jobError) throw jobError;

      toast.success(jobOrigin === 'employer_posted' ? 'Quick link job posted successfully.' : 'Job lead submitted for admin review.');
      clearDraft(); // Clear draft on successful submission
      navigate('/jobs');

    } catch (err) {
      logger.error('Error submitting Quick Link job:', err);
      const code = err?.code;
      const msg = String(err?.message || err?.details || '');
      if (code === '42501' || /row-level security/i.test(msg) || /fc_is_fully_approved/i.test(msg)) {
        toast.error(isJobLeadContributor ? 'We could not submit this job lead for review.' : 'Your account must be an approved employer to post jobs. Please wait for admin approval or contact the administrator.');
      } else {
        mapSupabaseErrorToToast(err);
      }
    } finally {
      setPublishIntent(false);
      setIsSubmitting(false);
    }
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const submitter = e?.nativeEvent?.submitter;
    const isExplicitPublish = submitter && submitter.name === 'publish';
    logger.log('Job post handleSubmit', {
      activeStep,
      submitterName: submitter?.name,
      isExplicitPublish
    });
    // Prevent submission before final step; advance instead
    if (activeStep !== steps.length - 1) {
      handleNext();
      return;
    }
    // Only proceed on explicit Publish button click
    if (!isApprovedEmployer && !isAdmin && !isJobLeadContributor) { toast.error('Your employer profile is not yet approved. Please contact the administrator.'); return; }

    if (!validateFullForm()) {
      toast.error('Please fix the highlighted errors.');
      return;
    }

    const { salary_min, salary_max, deadline } = formData;
    if (salary_min && salary_max && parseFloat(salary_min) > parseFloat(salary_max)) {
      toast.error('Minimum salary cannot be greater than maximum salary.');
      setErrors(prev => ({ ...prev, salary_min: 'Invalid range', salary_max: 'Invalid range' }));
      return;
    }

    if (deadline) {
      const today = new Date();
      const deadlineDate = new Date(deadline);
      today.setHours(0, 0, 0, 0); 
      if (deadlineDate < today) {
        toast.error('The application deadline cannot be in the past.');
        setErrors(prev => ({ ...prev, deadline: 'Date cannot be in the past' }));
        return;
      }
    }

    const { data: { session } } = await supabase.auth.getSession();
    if (!session?.user?.id) {
      toast.error('Please log in to post a job.');
      return;
    }

    setIsSubmitting(true);
    try {
      // Optional job-specific logo upload (job-level only)
      let jobLogoUrl = formData.logo_url || null;
      if (logoFile) {
        try {
          const cleanFileName = logoFile.name.replace(/[^a-zA-Z0-9.]/g, '_');
          const fileName = `${session.user.id}/${Date.now()}_${cleanFileName}`;

          // eslint-disable-next-line no-console
          console.log('[STORAGE CALL]', 'logos.upload (full form)', { fileName, fileSize: logoFile.size });
          const { error: uploadError } = await supabase.storage
            .from('logos')
            .upload(fileName, logoFile, {
              cacheControl: '3600',
              upsert: false
            });
          // eslint-disable-next-line no-console
          console.log('[STORAGE RESULT]', 'logos.upload (full form)', { error: uploadError });

          if (uploadError) {
            throw new Error(`Failed to upload logo: ${uploadError.message}`);
          }

          // eslint-disable-next-line no-console
          console.log('[STORAGE CALL]', 'logos.getPublicUrl (full form)', { fileName });
          const { data: urlData } = supabase.storage
            .from('logos')
            .getPublicUrl(fileName);
          // eslint-disable-next-line no-console
          console.log('[STORAGE RESULT]', 'logos.getPublicUrl (full form)', { data: urlData });
          jobLogoUrl = urlData.publicUrl;
        } catch (err) {
          logger.error('Logo upload failed (full form):', err);
          toast.error(`We could not upload the logo: ${err.message || 'Unknown error'}`);
          setIsSubmitting(false);
          return;
        }
      }

      const jobOrigin = userRole === 'alumni' ? 'alumni_shared' : isAdmin ? 'admin_shared' : 'employer_posted';
      const payload = buildJobPayload({ ...formData, logo_url: jobLogoUrl }, 'form');
      // Enforce publish-ready status to trigger DB constraints (status='active')
      const insertPayload = {
        ...payload,
        status: 'active',
        is_approved: false,
        is_active: jobOrigin === 'employer_posted',
        approval_status: 'pending',
        job_origin: jobOrigin,
        shared_by_profile_id: jobOrigin === 'employer_posted' ? null : (profile?.id || session.user.id),
        employer_owner_id: jobOrigin === 'employer_posted' ? (profile?.id || session.user.id) : null,
        application_management_enabled: jobOrigin === 'employer_posted',
        external_apply_url: payload.apply_url || payload.external_url || payload.application_url || null,
        created_by: session.user.id,
        user_id: profile?.id || session.user.id,
      };
      logger.log("Submitting In-App job with payload:", insertPayload);
      const { data: newJob, error: jobError } = await supabase
        .from('jobs')
        .insert(insertPayload, { returning: 'representation' });
        
      if (jobError) {
        logger.error("Error creating job:", jobError);
        logger.error('Full job creation error:', JSON.stringify(jobError, null, 2));
        throw new Error(`Failed to create job: ${jobError.message || 'RLS/validation error'}`);
      }
      
      logger.log("Job created successfully");
      toast.success(jobOrigin === 'employer_posted' ? 'Your job has been posted successfully.' : 'Job lead submitted for admin review.');
      
      // Send confirmation email to employer
      try {
        const newJobId = Array.isArray(newJob) ? newJob[0]?.id : newJob?.id;
        if (newJobId && profile?.email) {
          await confirmJobPosted({
            employer_email: profile.email,
            employer_name: profile.full_name || profile.name,
            job_title: insertPayload.title,
            job_location: insertPayload.location,
            posted_at: new Date().toISOString(),
            job_id: newJobId
          });
        }
      } catch (emailErr) {
        logger.warn('Failed to send job posted confirmation:', emailErr);
      }
      
      clearDraft(); // Clear draft on successful submission
      setIsDirty(false);

      const newJobId = Array.isArray(newJob) ? newJob[0]?.id : newJob?.id;
      if (newJobId) {
        navigate(`/jobs/${newJobId}`);
      } else {
        navigate('/jobs');
      }
    } catch (err) {
      logger.error('Error submitting job:', err);
      const code = err?.code;
      const msg = String(err?.message || err?.details || '');
      if (code === '42501' || /row-level security/i.test(msg) || /fc_is_fully_approved/i.test(msg)) {
        toast.error(isJobLeadContributor ? 'We could not submit this job lead for review.' : 'Your account must be an approved employer to post jobs. Please wait for admin approval or contact the administrator.');
      } else {
        mapSupabaseErrorToToast(err);
      }
    } finally {
      setIsSubmitting(false);
    }
  };

  const getStepContent = (step) => {
    switch (step) {
      case 0: 
        return (
          <Grid container spacing={3}>
            <Grid item xs={12}>
              <div ref={(el) => fieldRefs.current.title = el}>
                <TextField 
                  required 
                  fullWidth 
                  name="title" 
                  label="Job Title" 
                  value={formData.title} 
                  onChange={handleChange} 
                  error={!!errors.title} 
                  helperText={errors.title}
                  placeholder="e.g., Mechanical Engineer – Shipyard" 
                  inputProps={{ 'aria-describedby': errors.title ? 'title-error' : undefined }}
                  InputProps={{ 'aria-required': true }}
                  FormHelperTextProps={{ id: 'title-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12}>
              <div ref={(el) => fieldRefs.current.company_name = el}>
                <TextField 
                  required 
                  fullWidth 
                  name="company_name" 
                  label="Company Name" 
                  value={formData.company_name} 
                  onChange={handleChange} 
                  error={!!errors.company_name} 
                  helperText={errors.company_name}
                  inputProps={{ 'aria-describedby': errors.company_name ? 'company_name-error' : undefined }}
                  InputProps={{ 'aria-required': true }}
                  FormHelperTextProps={{ id: 'company_name-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12}>
              <div ref={(el) => fieldRefs.current.location = el}>
                <TextField 
                  required 
                  fullWidth 
                  name="location" 
                  label="Location" 
                  value={formData.location} 
                  onChange={handleChange} 
                  error={!!errors.location} 
                  helperText={errors.location}
                  placeholder="e.g., Mumbai, Maharashtra, India"
                  inputProps={{ 'aria-describedby': errors.location ? 'location-error' : undefined }}
                  InputProps={{ 'aria-required': true }}
                  FormHelperTextProps={{ id: 'location-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12} sm={6}>
              <div ref={(el) => fieldRefs.current.job_type = el}>
                <TextField 
                  select 
                  fullWidth 
                  required 
                  name="job_type" 
                  label="Job Type" 
                  value={formData.job_type} 
                  onChange={handleChange}
                  inputProps={{ 'aria-describedby': errors.job_type ? 'job_type-error' : undefined, 'aria-required': true }}
                  FormHelperTextProps={{ id: 'job_type-error', 'aria-live': 'polite' }}
                  error={!!errors.job_type}
                  helperText={errors.job_type}
                >
                  <MenuItem value="Full-time">Full-time</MenuItem>
                  <MenuItem value="Part-time">Part-time</MenuItem>
                  <MenuItem value="Contract">Contract</MenuItem>
                  <MenuItem value="Internship">Internship</MenuItem>
                  <MenuItem value="Temporary">Temporary</MenuItem>
                </TextField>
              </div>
            </Grid>
            <Grid item xs={12} sm={6}>
              <div ref={(el) => fieldRefs.current.experience_level = el}>
                <TextField 
                  select 
                  fullWidth 
                  required 
                  name="experience_level" 
                  label="Experience Level" 
                  value={formData.experience_level} 
                  onChange={handleChange}
                  inputProps={{ 'aria-required': true }}
                >
                  <MenuItem value="Entry">Entry</MenuItem>
                  <MenuItem value="Mid">Mid-level</MenuItem>
                  <MenuItem value="Senior">Senior</MenuItem>
                  <MenuItem value="Director+">Director+</MenuItem>
                </TextField>
              </div>
            </Grid>
          </Grid>
        );
      case 1: 
        return (
          <Grid container spacing={3}>
            <Grid item xs={12}>
              <div ref={(el) => fieldRefs.current.description = el}>
                <TextField
                  fullWidth
                  multiline
                  rows={3}
                  name="description"
                  label="Job Description"
                  value={formData.description}
                  onChange={handleChange}
                  error={!!errors.description}
                  helperText={errors.description || 'Add your required qualification inside the description.'}
                  inputProps={{ 'aria-describedby': errors.description ? 'description-error' : undefined }}
                  FormHelperTextProps={{ id: 'description-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12}>
              <TextField 
                fullWidth 
                multiline 
                rows={5} 
                name="requirements" 
                label="Responsibilities" 
                value={formData.requirements} 
                onChange={handleChange} 
                placeholder="" 
              />
            </Grid>
            <Grid item xs={12}>
              <TextField 
                fullWidth 
                name="nice_to_have_skills" 
                label="Nice-to-have Skills (comma-separated)" 
                value={formData.nice_to_have_skills} 
                onChange={handleChange} 
                placeholder="e.g., AutoCAD, Project Management" 
              />
            </Grid>
          </Grid>
        );
      case 2: 
        return (
          <Grid container spacing={3}>
            <Grid item xs={12} sm={6}>
              <TextField 
                fullWidth 
                name="department" 
                label="Department" 
                value={formData.department} 
                onChange={handleChange} 
                placeholder="e.g., Engineering" 
              />
            </Grid>
            <Grid item xs={12} sm={6}>
              <TextField 
                fullWidth 
                name="industry" 
                label="Industry" 
                value={formData.industry} 
                onChange={handleChange} 
                placeholder="e.g., Industry" 
              />
            </Grid>
            <Grid item xs={12} sm={6}>
              <div ref={(el) => fieldRefs.current.salary_min = el}>
                <TextField 
                  fullWidth 
                  name="salary_min" 
                  label="Salary Minimum" 
                  type="number" 
                  value={formData.salary_min} 
                  onChange={handleChange}
                  error={!!errors.salary_min}
                  helperText={errors.salary_min}
                  inputProps={{ 'aria-describedby': errors.salary_min ? 'salary_min-error' : undefined }}
                  FormHelperTextProps={{ id: 'salary_min-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12} sm={6}>
              <div ref={(el) => fieldRefs.current.salary_max = el}>
                <TextField 
                  fullWidth 
                  name="salary_max" 
                  label="Salary Maximum" 
                  type="number" 
                  value={formData.salary_max} 
                  onChange={handleChange}
                  error={!!errors.salary_max}
                  helperText={errors.salary_max}
                  inputProps={{ 'aria-describedby': errors.salary_max ? 'salary_max-error' : undefined }}
                  FormHelperTextProps={{ id: 'salary_max-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12} sm={6}>
              <div ref={(el) => fieldRefs.current.deadline = el}>
                <TextField 
                  fullWidth 
                  type="date" 
                  name="deadline" 
                  label="Application Deadline" 
                  value={formData.deadline} 
                  onChange={handleChange} 
                  InputLabelProps={{ shrink: true }}
                  error={!!errors.deadline}
                  helperText={errors.deadline}
                  inputProps={{ 'aria-describedby': errors.deadline ? 'deadline-error' : undefined, 'aria-required': true }}
                  FormHelperTextProps={{ id: 'deadline-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12} sm={6}>
              <TextField 
                select 
                fullWidth 
                name="education_requirements" 
                label="Minimum Education Required" 
                value={formData.education_requirements} 
                onChange={handleChange}
              >
                <MenuItem value="">Not specified</MenuItem>
                <MenuItem value="other">High School</MenuItem>
                <MenuItem value="diploma">Diploma</MenuItem>
                <MenuItem value="bachelors">Bachelor's Degree</MenuItem>
                <MenuItem value="masters">Master's Degree</MenuItem>
                <MenuItem value="phd">Ph.D.</MenuItem>
                <MenuItem value="other">Professional Certification</MenuItem>
              </TextField>
            </Grid>
            <Grid item xs={12}>
              <Divider sx={{ my: 2 }}><Typography variant="overline">Job Logo</Typography></Divider>
            </Grid>
            <Grid item xs={12}>
              <Typography variant="subtitle1" gutterBottom>Job Logo (optional)</Typography>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                <Avatar
                  src={logoPreview || formData.logo_url || ''}
                  alt="Job Logo Preview"
                  sx={{ width: 60, height: 60, border: '1px solid #ddd' }}
                />
                <Button variant="outlined" component="label">
                  Upload Job Logo
                  <input
                    type="file"
                    hidden
                    accept="image/png, image/jpeg, image/jpg, image/gif, image/svg+xml, image/webp"
                    onChange={handleLogoChange}
                  />
                </Button>
                {logoPreview && (
                  <Button
                    size="small"
                    onClick={() => {
                      setLogoFile(null);
                      setLogoPreview('');
                    }}
                  >
                    Remove
                  </Button>
                )}
              </Box>
              <Typography variant="caption" color="text.secondary">
                This logo is stored only on this job post and is not linked to any company profile.
              </Typography>
            </Grid>
            <Grid item xs={12}>
              <Divider sx={{ my: 2 }}><Typography variant="overline">Contact Information</Typography></Divider>
            </Grid>
            <Grid item xs={12} sm={6}>
              <TextField 
                fullWidth 
                name="contact_name" 
                label="Hiring Manager Name" 
                value={formData.contact_name} 
                onChange={handleChange} 
                placeholder="e.g., John Smith" 
              />
            </Grid>
            <Grid item xs={12} sm={6}>
              <div ref={(el) => fieldRefs.current.contact_email = el}>
                <TextField 
                  fullWidth 
                  name="contact_email" 
                  type="email" 
                  label="Hiring Contact Email" 
                  value={formData.contact_email} 
                  onChange={handleChange} 
                  error={!!errors.contact_email} 
                  helperText={errors.contact_email}
                  inputProps={{ 'aria-describedby': errors.contact_email ? 'contact_email-error' : undefined, 'aria-required': true }}
                  FormHelperTextProps={{ id: 'contact_email-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12} sm={6}>
              <TextField 
                fullWidth 
                name="contact_phone" 
                type="tel" 
                label="Hiring Contact Phone" 
                value={formData.contact_phone} 
                onChange={handleChange} 
                placeholder="e.g., +91 9876543210" 
              />
            </Grid>
            <Grid item xs={12}>
              <Typography variant="caption" color="text.secondary">
                Contact information is for internal use and will only be shared with applicants when appropriate.
              </Typography>
            </Grid>
          </Grid>
        );
      default:
        return 'Unknown step';
    }
  };

  const getStepIcon = (step) => {
    const icons = {
      0: <WorkIcon />,
      1: <DescriptionIcon />,
      2: <BusinessIcon />
    };
    return icons[step] || <WorkIcon />;
  };

  // Handle option selection
  const handleOptionSelect = (type) => {
    setPostingType(type);
    setShowSelectionScreen(false);
    setIsDirty(true);
    
    // Reset form for link posting type
    if (type === 'link') {
      setFormData(prev => ({
        ...prev,
        application_url: '',
        title: '',
        company_name: '' // Changed from company_id
      }));
    }
  };

  // Handle back to selection
  const handleBackToSelection = () => {
    setShowSelectionScreen(true);
    setPostingType(null);
    setActiveStep(0);
    setIsDirty(false);
  };

  if (!apprLoading && !isApprovedEmployer && !isAdmin && !isJobLeadContributor) {
    return (
      <div className="p-6 rounded-lg bg-gradient-to-br from-red-50 to-orange-50 text-red-700 border border-red-200">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-10 h-10 rounded-full bg-red-100 flex items-center justify-center">
            <svg className="w-6 h-6 text-red-600" fill="none" stroke="currentColor" viewBox="0 0 24 24">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-2.5L13.732 4c-.77-.833-1.964-.833-2.732 0L3.732 16.5c-.77.833.192 2.5 1.732 2.5z" />
            </svg>
          </div>
          <div>
            <h3 className="text-lg font-semibold">Profile Approval Required</h3>
            <p className="text-red-600">Your employer profile needs to be approved before you can post jobs.</p>
          </div>
        </div>
        <div className="space-y-3">
          <p className="text-sm">To get approved:</p>
          <ul className="text-sm space-y-1 ml-4">
            <li>• Complete your profile with company details</li>
            <li>• Contact our administrators for approval</li>
            <li>• Check your email for approval status updates</li>
          </ul>
          <div className="pt-2">
            <p className="text-sm font-medium">Need help? Contact us at:</p>
            <a href="mailto:admin@alumni.edu" className="text-blue-600 hover:underline text-sm">admin@alumni.edu</a>
          </div>
        </div>
      </div>
    );
  }

  return (
    <Box sx={{ 
      minHeight: '100vh',
      background: '#f4f6f8', // Changed background to a light grey
      py: 4
    }}>
      <Box sx={{ maxWidth: '900px', mx: 'auto', px: 2 }}>
        {/* Header Section */}
        <Card sx={{ 
          mb: 4, 
          background: 'rgba(255, 255, 255, 0.95)',
          backdropFilter: 'blur(10px)',
          border: '1px solid rgba(255, 255, 255, 0.2)',
          borderRadius: 3,
          boxShadow: '0 8px 32px rgba(0, 0, 0, 0.1)'
        }}>
          <CardContent sx={{ p: 4, textAlign: 'center' }}>
            <Avatar sx={{ 
              width: 80, 
              height: 80, 
              mx: 'auto', 
              mb: 2,
              background: 'linear-gradient(45deg, #1976d2, #42a5f5)'
            }}>
              <WorkIcon sx={{ fontSize: 40 }} />
            </Avatar>
            <Typography variant="h4" component="h1" sx={{ 
              mb: 2, 
              fontWeight: 'bold',
              background: 'linear-gradient(45deg, #1976d2, #42a5f5)',
              backgroundClip: 'text',
              WebkitBackgroundClip: 'text',
              WebkitTextFillColor: 'transparent'
            }}>
              {showSelectionScreen ? 'Post a Job' : 'Post a Job Opening'}
            </Typography>
            <Typography variant="h6" color="text.secondary" sx={{ mb: 2 }}>
              {showSelectionScreen ? 'Select a posting method' : 'Connect with talented professionals'}
            </Typography>
            
            {/* AI Text Input Section */}
            {!showSelectionScreen && postingType === 'form' && showAiCard && (
              <Card sx={{
                mb: 3,
                background: 'linear-gradient(135deg, #f5f5f5 0%, #e8e8e8 100%)',
                border: '1px solid #bdbdbd',
                borderRadius: 2,
                boxShadow: '0 2px 8px rgba(0, 0, 0, 0.1)'
              }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', gap: 1, mb: 2 }}>
                    <LightbulbIcon fontSize="small" />
                    <Typography variant="subtitle1" sx={{ fontWeight: 'medium' }}>
                      AI Job Post Assistant
                    </Typography>
                  </Box>
                  <Typography variant="body2" sx={{ mb: 2 }}>
                    Paste any job description, hiring email, LinkedIn post, or rough notes. AI extracts, improves, and structures it for your review.
                  </Typography>
                  <TextField
                    multiline
                    rows={6}
                    fullWidth
                    value={jobText}
                    onChange={(e) => setJobText(e.target.value)}
                    placeholder={`Paste the full job description or rough hiring note here.

Include anything you know:
- Job title and company
- Location (onsite/remote/hybrid)
- Job type (full-time, internship, contract)
- Experience level and eligible departments/degrees
- Salary range
- Responsibilities and requirements
- Skills
- Application deadline
- Contact email or application URL

Example:
We are hiring a Trainee Shipping Operations Executive for our Chennai office. Freshers from Marine Engineering, Nautical Science, or Logistics can apply. Salary ₹25,000–₹35,000/month. Apply before 30 June 2026. Send resume to careers@example.com`}
                    sx={{ 
                      mb: 2,
                      '& .MuiOutlinedInput-root': { 
                        bgcolor: 'rgba(255,255,255,0.9)',
                        '& fieldset': { borderColor: 'rgba(0,0,0,0.23)' }
                      }
                    }}
                    disabled={loadingAiSuggestions}
                  />
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 1 }}>
                    <Box sx={{ display: 'flex', gap: 1, alignItems: 'center' }}>
                      <Typography variant="caption" sx={{ opacity: 0.8 }}>
                        Powered by Groq AI
                      </Typography>
                      <Button
                        size="small"
                        onClick={() => setJobText(`We are hiring a Trainee Shipping Operations Executive for our Chennai office. Freshers from Marine Engineering, Nautical Science, or Logistics can apply. Salary ₹25,000–₹35,000/month. Apply before 30 June 2026. Send resume to careers@example.com`)}
                        sx={{ textTransform: 'none', fontSize: '0.75rem' }}
                      >
                        Try an example
                      </Button>
                    </Box>
                    <Box sx={{ display: 'flex', gap: 1 }}>
                      <Button
                        size="small"
                        onClick={() => setJobText('')}
                        disabled={loadingAiSuggestions}
                        sx={{ textTransform: 'none' }}
                      >
                        Clear
                      </Button>
                      <Button
                        variant="contained"
                        onClick={handleTestAiSuggestions}
                        disabled={loadingAiSuggestions || !jobText.trim()}
                        startIcon={loadingAiSuggestions ? <CircularProgress size={16} /> : <LightbulbIcon />}
                        sx={{ 
                          bgcolor: '#1976d2', 
                          '&:hover': { bgcolor: '#1565c0' },
                          textTransform: 'none'
                        }}
                      >
                        {loadingAiSuggestions ? 'Extracting...' : 'Extract & Improve'}
                      </Button>
                    </Box>
                  </Box>
                </CardContent>
              </Card>
            )}

            {/* AI Preview Panel */}
            {!showSelectionScreen && postingType === 'form' && aiSuggestions && (
              <Card sx={{
                mb: 3,
                border: '2px solid #1976d2',
                borderRadius: 2,
                boxShadow: '0 4px 12px rgba(25, 118, 210, 0.2)'
              }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 2 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                      <LightbulbIcon fontSize="small" color="primary" />
                      <Typography variant="subtitle1" sx={{ fontWeight: 'medium' }}>
                        AI Suggestions Preview
                      </Typography>
                    </Box>
                    <Button
                      size="small"
                      onClick={() => setAiSuggestions(null)}
                      sx={{ textTransform: 'none' }}
                    >
                      Discard
                    </Button>
                  </Box>

                  {/* Readiness Status Banner */}
                  <Box sx={{
                    p: 2,
                    borderRadius: 1,
                    mb: 2,
                    bgcolor: aiSuggestions.readiness_status === 'ready_to_submit' ? '#e8f5e9' :
                              aiSuggestions.readiness_status === 'needs_minor_review' ? '#fff3e0' :
                              aiSuggestions.readiness_status === 'missing_important_details' ? '#fff3e0' : '#ffebee',
                    border: `1px solid ${aiSuggestions.readiness_status === 'ready_to_submit' ? '#4caf50' :
                                 aiSuggestions.readiness_status === 'needs_minor_review' ? '#ff9800' :
                                 aiSuggestions.readiness_status === 'missing_important_details' ? '#ff9800' : '#f44336'}`
                  }}>
                    <Typography variant="body2" sx={{ fontWeight: 'medium' }}>
                      {aiSuggestions.readiness_summary}
                    </Typography>
                  </Box>

                  {/* Field-by-field suggestions */}
                  <Box sx={{ maxHeight: 400, overflowY: 'auto', mb: 2 }}>
                    {[
                      { label: 'Job Title', field: 'job_title', confidence: aiSuggestions.field_confidence?.job_title },
                      { label: 'Company Name', field: 'company_name', confidence: aiSuggestions.field_confidence?.company_name },
                      { label: 'Location', field: 'location', confidence: aiSuggestions.field_confidence?.location },
                      { label: 'Job Type', field: 'job_type', confidence: aiSuggestions.field_confidence?.job_type },
                      { label: 'Experience Level', field: 'experience_level', confidence: aiSuggestions.field_confidence?.experience_level },
                      { label: 'Department', field: 'department', confidence: aiSuggestions.field_confidence?.department },
                      { label: 'Industry', field: 'industry', confidence: aiSuggestions.field_confidence?.industry },
                      { label: 'Salary', field: 'salary', confidence: aiSuggestions.field_confidence?.salary, display: `${aiSuggestions.salary_min || ''} - ${aiSuggestions.salary_max || ''} ${aiSuggestions.salary_currency || ''} ${aiSuggestions.salary_period || ''}` },
                      { label: 'Deadline', field: 'application_deadline', confidence: aiSuggestions.field_confidence?.deadline },
                      { label: 'Contact Email', field: 'contact_email', confidence: aiSuggestions.field_confidence?.contact_email },
                      { label: 'Application URL', field: 'application_url', confidence: aiSuggestions.field_confidence?.application_url },
                    ].map((item) => {
                      if (!aiSuggestions[item.field] && item.field !== 'salary') return null;
                      const confidence = item.confidence || 'missing';
                      const value = item.display || aiSuggestions[item.field];
                      const current = formData[item.field === 'job_title' ? 'title' : 
                                           item.field === 'job_type' ? 'job_type' :
                                           item.field === 'experience_level' ? 'experience_level' :
                                           item.field === 'department' ? 'department' :
                                           item.field === 'industry' ? 'industry' :
                                           item.field === 'salary' ? 'salary_min' :
                                           item.field === 'application_deadline' ? 'deadline' :
                                           item.field === 'contact_email' ? 'contact_email' :
                                           item.field === 'application_url' ? 'application_url' :
                                           item.field === 'location' ? 'location' :
                                           item.field === 'company_name' ? 'company_name' : item.field];
                      
                      return (
                        <Box key={item.field} sx={{ 
                          p: 1.5, 
                          mb: 1, 
                          borderRadius: 1, 
                          bgcolor: 'grey.50',
                          border: '1px solid #e0e0e0'
                        }}>
                          <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 1 }}>
                            <Typography variant="caption" sx={{ fontWeight: 'medium' }}>
                              {item.label}
                            </Typography>
                            <Chip
                              size="small"
                              label={confidence === 'high' ? 'High' : confidence === 'medium' ? 'Review' : confidence === 'low' ? 'Low' : 'Missing'}
                              color={confidence === 'high' ? 'success' : confidence === 'medium' ? 'warning' : 'default'}
                              sx={{ fontSize: '0.7rem', height: 20 }}
                            />
                          </Box>
                          {current && current !== value && (
                            <Box sx={{ mb: 1 }}>
                              <Typography variant="caption" sx={{ color: 'text.secondary' }}>
                                Current: {current}
                              </Typography>
                            </Box>
                          )}
                          <Typography variant="body2" sx={{ fontWeight: 'medium' }}>
                            AI: {value || 'Not found'}
                          </Typography>
                        </Box>
                      );
                    })}
                  </Box>

                  {/* Missing Fields */}
                  {aiSuggestions.missing_fields && aiSuggestions.missing_fields.length > 0 && (
                    <Box sx={{ mb: 2 }}>
                      <Typography variant="caption" sx={{ fontWeight: 'medium', color: 'warning.main' }}>
                        Missing Fields:
                      </Typography>
                      <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 0.5, mt: 0.5 }}>
                        {aiSuggestions.missing_fields.map((field, idx) => (
                          <Chip key={idx} label={field} size="small" variant="outlined" color="warning" />
                        ))}
                      </Box>
                    </Box>
                  )}

                  {/* Clarity Warnings */}
                  {aiSuggestions.clarity_warnings && aiSuggestions.clarity_warnings.length > 0 && (
                    <Box sx={{ mb: 2 }}>
                      <Typography variant="caption" sx={{ fontWeight: 'medium', color: 'warning.main' }}>
                        Clarity Warnings:
                      </Typography>
                      <Box sx={{ mt: 0.5 }}>
                        {aiSuggestions.clarity_warnings.map((warning, idx) => (
                          <Typography key={idx} variant="caption" sx={{ display: 'block', color: 'text.secondary' }}>
                            • {warning}
                          </Typography>
                        ))}
                      </Box>
                    </Box>
                  )}

                  {/* Action Buttons */}
                  <Box sx={{ display: 'flex', gap: 1, justifyContent: 'flex-end' }}>
                    <Button
                      variant="outlined"
                      onClick={() => setAiSuggestions(null)}
                      sx={{ textTransform: 'none' }}
                    >
                      Discard
                    </Button>
                    <Button
                      variant="contained"
                      onClick={() => {
                        // Apply all high and medium confidence fields
                        const updates = {};
                        if (aiSuggestions.job_title && aiSuggestions.field_confidence?.job_title !== 'low') updates.title = aiSuggestions.job_title;
                        if (aiSuggestions.company_name && aiSuggestions.field_confidence?.company_name !== 'low') updates.company_name = aiSuggestions.company_name;
                        if (aiSuggestions.location && aiSuggestions.field_confidence?.location !== 'low') updates.location = aiSuggestions.location;
                        if (aiSuggestions.job_type && aiSuggestions.field_confidence?.job_type !== 'low') updates.job_type = aiSuggestions.job_type === 'full_time' ? 'Full-time' : aiSuggestions.job_type === 'part_time' ? 'Part-time' : aiSuggestions.job_type === 'internship' ? 'Internship' : aiSuggestions.job_type;
                        if (aiSuggestions.experience_level && aiSuggestions.field_confidence?.experience_level !== 'low') updates.experience_level = aiSuggestions.experience_level === 'fresher' ? 'Entry' : aiSuggestions.experience_level === 'entry' ? 'Entry' : aiSuggestions.experience_level === 'mid' ? 'Mid' : aiSuggestions.experience_level === 'senior' ? 'Senior' : aiSuggestions.experience_level === 'leadership' ? 'Lead' : aiSuggestions.experience_level;
                        if (aiSuggestions.department && aiSuggestions.field_confidence?.department !== 'low') updates.department = aiSuggestions.department;
                        if (aiSuggestions.industry && aiSuggestions.field_confidence?.industry !== 'low') updates.industry = aiSuggestions.industry;
                        if (aiSuggestions.salary_min && aiSuggestions.field_confidence?.salary !== 'low') updates.salary_min = aiSuggestions.salary_min;
                        if (aiSuggestions.salary_max && aiSuggestions.field_confidence?.salary !== 'low') updates.salary_max = aiSuggestions.salary_max;
                        if (aiSuggestions.application_deadline && aiSuggestions.field_confidence?.deadline !== 'low') updates.deadline = aiSuggestions.application_deadline;
                        if (aiSuggestions.contact_email && aiSuggestions.field_confidence?.contact_email !== 'low') updates.contact_email = aiSuggestions.contact_email;
                        if (aiSuggestions.application_url && aiSuggestions.field_confidence?.application_url !== 'low') updates.application_url = aiSuggestions.application_url;
                        if (aiSuggestions.contact_name) updates.contact_name = aiSuggestions.contact_name;
                        if (aiSuggestions.contact_phone) updates.contact_phone = aiSuggestions.contact_phone;
                        if (aiSuggestions.improved_description) updates.description = aiSuggestions.improved_description;
                        if (aiSuggestions.improved_requirements) updates.requirements = aiSuggestions.improved_requirements.join('\n');
                        if (aiSuggestions.skills && aiSuggestions.skills.length > 0) updates.nice_to_have_skills = aiSuggestions.skills.join(', ');
                        
                        setFormData(prev => ({ ...prev, ...updates }));
                        setAiSuggestions(null);
                        toast.success('AI suggestions applied to form!');
                      }}
                      sx={{ textTransform: 'none' }}
                    >
                      Apply High & Medium Confidence
                    </Button>
                  </Box>
                </CardContent>
              </Card>
            )}

            {!showSelectionScreen && (
              <Box sx={{ display: 'flex', justifyContent: 'center', gap: 2, alignItems: 'center' }}>
                <Chip 
                  label={postingType === 'link' ? 'Quick Link Post' : 'Full Job Form'}
                  color="primary"
                  sx={{ fontSize: '0.9rem', px: 2 }}
                />
                {postingType === 'form' && (
                  <Chip 
                    label={`Step ${activeStep + 1} of ${steps.length}`}
                    color="primary"
                    variant="outlined"
                    sx={{ fontSize: '0.9rem', px: 2 }}
                  />
                )}
              </Box>
            )}
          </CardContent>
        </Card>

        {/* Draft Resume Banner */}
        {draftBanner && showSelectionScreen && (
          <Card sx={{
            mb: 3,
            background: 'linear-gradient(135deg, #e3f2fd 0%, #bbdefb 100%)',
            border: '1px solid #90caf9',
            borderRadius: 2,
            boxShadow: '0 2px 8px rgba(25, 118, 210, 0.15)'
          }}>
            <CardContent sx={{ p: 3, display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 2 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                <Box sx={{
                  width: 40,
                  height: 40,
                  borderRadius: '50%',
                  background: 'linear-gradient(45deg, #1976d2, #42a5f5)',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center'
                }}>
                  <DescriptionIcon sx={{ fontSize: 24, color: 'white' }} />
                </Box>
                <Box>
                  <Typography variant="subtitle1" sx={{ fontWeight: 600, color: '#1565c0' }}>
                    You have an unsaved draft
                  </Typography>
                  <Typography variant="body2" sx={{ color: '#1976d2' }}>
                    From {draftBanner.formattedDate}
                  </Typography>
                </Box>
              </Box>
              <Box sx={{ display: 'flex', gap: 2 }}>
                <Button
                  variant="contained"
                  onClick={() => resumeDraft(loadDraft())}
                  sx={{
                    background: 'linear-gradient(45deg, #1976d2, #42a5f5)',
                    '&:hover': { background: 'linear-gradient(45deg, #1565c0, #1976d2)' }
                  }}
                >
                  Resume Draft
                </Button>
                <Button
                  variant="outlined"
                  onClick={clearDraft}
                  sx={{
                    borderColor: '#1976d2',
                    color: '#1976d2',
                    '&:hover': { borderColor: '#1565c0', background: 'rgba(25, 118, 210, 0.04)' }
                  }}
                >
                  Discard
                </Button>
              </Box>
            </CardContent>
          </Card>
        )}

        {/* Selection Screen or Progress Stepper */}
        {showSelectionScreen ? (
          <Card sx={{ 
            mb: 4,
            background: 'rgba(255, 255, 255, 0.95)',
            backdropFilter: 'blur(10px)',
            border: '1px solid rgba(255, 255, 255, 0.2)',
            borderRadius: 3,
            boxShadow: '0 8px 32px rgba(0, 0, 0, 0.1)'
          }}>
            <CardContent sx={{ p: 4 }}>
              <Typography variant="h5" sx={{ mb: 4, textAlign: 'center', color: '#1976d2', fontWeight: 500 }}>
                How would you like to post your job?
              </Typography>
              
              <Grid container spacing={4}>
                {/* Quick Link Post Option */}
                <Grid item xs={12} md={6}>
                  <Card 
                    onClick={() => handleOptionSelect('link')} 
                    sx={{
                      cursor: 'pointer', 
                      p: 4, 
                      textAlign: 'center',
                      height: '100%',
                      transition: 'transform 0.2s, box-shadow 0.2s',
                      '&:hover': {
                        transform: 'translateY(-5px)',
                        boxShadow: '0 12px 40px rgba(0, 0, 0, 0.15)'
                      }
                    }}
                  >
                    <Avatar sx={{ width: 60, height: 60, mx: 'auto', mb: 2, bgcolor: '#3f51b5' }}>
                      <Typography variant="h5">1</Typography>
                    </Avatar>
                    <Typography variant="h6" gutterBottom>Quick Link Post</Typography>
                    <Divider sx={{ my: 2 }} />
                    <Typography color="text.secondary" sx={{ mb: 2 }}>
                      Simply provide a job title and link to an external application page
                    </Typography>
                    <Typography variant="body2" sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 1, mt: 2 }}>
                      <span>⏱️</span> Takes less than a minute
                    </Typography>
                  </Card>
                </Grid>

                {/* Full Form Post Option */}
                <Grid item xs={12} md={6}>
                  <Card 
                    onClick={() => handleOptionSelect('form')} 
                    sx={{
                      cursor: 'pointer', 
                      p: 4, 
                      textAlign: 'center',
                      height: '100%',
                      transition: 'transform 0.2s, box-shadow 0.2s',
                      '&:hover': {
                        transform: 'translateY(-5px)',
                        boxShadow: '0 12px 40px rgba(0, 0, 0, 0.15)'
                      }
                    }}
                  >
                    <Avatar sx={{ width: 60, height: 60, mx: 'auto', mb: 2, bgcolor: '#2196f3' }}>
                      <Typography variant="h5">2</Typography>
                    </Avatar>
                    <Typography variant="h6" gutterBottom>Complete Job Form</Typography>
                    <Divider sx={{ my: 2 }} />
                    <Typography color="text.secondary" sx={{ mb: 2 }}>
                      Create a detailed job posting with full information and employer details
                    </Typography>
                    <Typography variant="body2" sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 1, mt: 2 }}>
                      <span>📝</span> Comprehensive and professional
                    </Typography>
                  </Card>
                </Grid>
              </Grid>
            </CardContent>
          </Card>
        ) : postingType === 'form' ? (
          <Card sx={{ 
            mb: 4,
            background: 'rgba(255, 255, 255, 0.95)',
            backdropFilter: 'blur(10px)',
            border: '1px solid rgba(255, 255, 255, 0.2)',
            borderRadius: 3,
            boxShadow: '0 8px 32px rgba(0, 0, 0, 0.1)'
          }}>
            <CardContent sx={{ p: 3 }}>
              <Stepper activeStep={activeStep} alternativeLabel sx={{
                '& .MuiStepLabel-root .Mui-completed': {
                  color: '#1976d2'
                },
                '& .MuiStepLabel-root .Mui-active': {
                  color: '#42a5f5'
                }
              }}>
                {steps.map((label, index) => (
                  <Step key={label}>
                    <StepLabel 
                      StepIconComponent={() => (
                        <Avatar sx={{
                          width: 32,
                          height: 32,
                          bgcolor: activeStep >= index ? '#1976d2' : '#e0e0e0',
                          color: activeStep >= index ? 'white' : '#666'
                        }}>
                          {activeStep >= index ? getStepIcon(index) : index + 1}
                        </Avatar>
                      )}
                    >
                      <Typography variant="body2" sx={{ fontWeight: 500, mt: 1 }}>
                        {label}
                      </Typography>
                    </StepLabel>
                  </Step>
                ))}
              </Stepper>
            </CardContent>
          </Card>
        ) : null}

        {/* Main Content */}
        {!showSelectionScreen && (
          <Card sx={{ 
            background: 'rgba(255, 255, 255, 0.95)',
            backdropFilter: 'blur(10px)',
            border: '1px solid rgba(255, 255, 255, 0.2)',
            borderRadius: 3,
            boxShadow: '0 8px 32px rgba(0, 0, 0, 0.1)'
          }}>
            <CardContent sx={{ p: 4 }}>
              {postingType === 'link' ? (
                /* Quick Link Post Form */
                <form onSubmit={handleQuickLinkSubmit}>
                  <Box sx={{ mb: 4 }}>
                    <Typography variant="h5" sx={{ mb: 1, fontWeight: 'bold', color: '#1976d2' }}>
                      Post with a Link
                    </Typography>
                    <Typography variant="body1" color="text.secondary">Provide a job title, company, and a link to the external application page.</Typography>
                    <Divider sx={{ my: 2 }} />
                  </Box>
                  
                  <Grid container spacing={3}>
                    <Grid item xs={12}>
                      <div ref={(el) => fieldRefs.current.title = el}>
                        <TextField 
                          required 
                          fullWidth 
                          name="title" 
                          label="Job Title" 
                          value={formData.title} 
                          onChange={handleChange} 
                          error={!!errors.title} 
                          helperText={errors.title}
                          inputProps={{ 'aria-describedby': errors.title ? 'title-error' : undefined }}
                          InputProps={{ 'aria-required': true }}
                          FormHelperTextProps={{ id: 'title-error', 'aria-live': 'polite' }}
                        />
                      </div>
                    </Grid>
                    <Grid item xs={12}>
                      <div ref={(el) => fieldRefs.current.company_name = el}>
                        <TextField 
                          fullWidth 
                          name="company_name" 
                          label="Company Name (Optional)" 
                          value={formData.company_name} 
                          onChange={handleChange} 
                          error={!!errors.company_name} 
                          helperText={errors.company_name}
                          inputProps={{ 'aria-describedby': errors.company_name ? 'company_name-error' : undefined }}
                          FormHelperTextProps={{ id: 'company_name-error', 'aria-live': 'polite' }}
                        />
                      </div>
                    </Grid>
                    <Grid item xs={12}>
                      <div ref={(el) => fieldRefs.current.application_url = el}>
                        <TextField 
                          required 
                          fullWidth 
                          type="url" 
                          name="application_url" 
                          label="Application URL" 
                          value={formData.application_url} 
                          onChange={handleChange} 
                          error={!!errors.application_url} 
                          helperText={errors.application_url}
                          inputProps={{ 'aria-describedby': errors.application_url ? 'application_url-error' : undefined, 'aria-required': true }}
                          InputProps={{ 'aria-required': true }}
                          FormHelperTextProps={{ id: 'application_url-error', 'aria-live': 'polite' }}
                        />
                      </div>
                    </Grid>
                    <Grid item xs={12}>
                      <Typography variant="subtitle1" gutterBottom>Company Logo (Optional)</Typography>
                      <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                        <Avatar
                          src={logoPreview || formData.logo_url || profile.logo_url || profile.avatar_url || ''}
                          alt="Company Logo Preview"
                          sx={{ width: 60, height: 60, border: '1px solid #ddd' }}
                        />
                        <Button variant="outlined" component="label">
                          Upload Company Logo
                          <input
                            type="file"
                            hidden
                            accept="image/png, image/jpeg, image/jpg, image/svg+xml"
                            onChange={handleLogoChange}
                          />
                        </Button>
                        {logoPreview && (
                          <Button
                            size="small"
                            onClick={() => {
                              setLogoFile(null);
                              setLogoPreview('');
                            }}
                          >
                            Remove
                          </Button>
                        )}
                      </Box>
                      <Typography variant="caption" color="text.secondary">
                        Upload your official <strong>company logo</strong> (max 1 MB). This logo will be used for this company across all of
                        its jobs in the portal.
                      </Typography>
                    </Grid>
                    <Grid item xs={12} sm={6}>
                      <div ref={(el) => fieldRefs.current.deadline = el}>
                        <TextField
                          required
                          fullWidth
                          type="date"
                          name="deadline"
                          label="Deadline"
                          value={formData.deadline}
                          onChange={handleChange}
                          InputLabelProps={{ shrink: true }}
                          error={!!errors.deadline}
                          helperText={errors.deadline}
                          inputProps={{ 'aria-describedby': errors.deadline ? 'deadline-error' : undefined, 'aria-required': true }}
                          InputProps={{ 'aria-required': true }}
                          FormHelperTextProps={{ id: 'deadline-error', 'aria-live': 'polite' }}
                        />
                      </div>
                    </Grid>
                    <Grid item xs={12}>
                      <TextField 
                        fullWidth 
                        multiline 
                        rows={3} 
                        name="description" 
                        label="Summary (Optional)" 
                        value={formData.description} 
                        onChange={handleChange} 
                      />
                    </Grid>
                  </Grid>
                  
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', mt: 4, pt: 3, borderTop: '1px solid #e0e0e0' }}>
                    <Button 
                      type="button"
                      onClick={handleBackToSelection}
                      size="large"
                      sx={{ 
                        px: 4,
                        py: 1.5,
                        borderRadius: 2,
                        textTransform: 'none',
                        fontSize: '1rem'
                      }}
                    >
                      Back to Options
                    </Button>
                    
                    <Button 
                      variant="contained"
                      type="submit"
                      disabled={isSubmitting}
                      size="large"
                      sx={{ 
                        px: 4,
                        py: 1.5,
                        borderRadius: 2,
                        textTransform: 'none',
                        fontSize: '1rem',
                        background: 'linear-gradient(45deg, #1976d2, #42a5f5)',
                        '&:hover': {
                          background: 'linear-gradient(45deg, #1565c0, #1976d2)'
                        }
                      }}
                    >
                      {isSubmitting ? (
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                          <CircularProgress size={20} color="inherit" />
                          Publishing...
                        </Box>
                      ) : (
                        'Publish Quick Job Post'
                      )}
                    </Button>
                  </Box>
                </form>
              ) : (
                /* Full Job Post Form */
                <form
                  onSubmit={handleSubmit}
                  onKeyDown={(e) => {
                    if (e.key === 'Enter') {
                      e.preventDefault();
                    }
                  }}
                >
                  <Box sx={{ mb: 4 }}>
                    <Typography variant="h5" sx={{ 
                      mb: 1, 
                      fontWeight: 'bold',
                      color: '#1976d2',
                      display: 'flex',
                      alignItems: 'center',
                      gap: 1
                    }}>
                      {getStepIcon(activeStep)}
                      {steps[activeStep]}
                    </Typography>
                    <Divider sx={{ my: 2 }} />
                  </Box>
                  
                  {getStepContent(activeStep)}
                  
                  <Box sx={{ display: 'flex', justifyContent: 'space-between', mt: 4, pt: 3, borderTop: '1px solid #e0e0e0' }}>
                    <Button 
                      type="button"
                      onClick={activeStep === 0 ? handleBackToSelection : handleBack} 
                      size="large"
                      sx={{ 
                        px: 4,
                        py: 1.5,
                        borderRadius: 2,
                        textTransform: 'none',
                        fontSize: '1rem'
                      }}
                    >
                      {activeStep === 0 ? 'Back to Options' : 'Previous'}
                    </Button>
                    
                    {activeStep === steps.length - 1 ? (
                      <Button 
                        variant="contained" 
                        type="submit"
                        name="publish"
                        disabled={(() => {
                          const hasCore = formData.title.trim() && formData.company_name.trim() && formData.location.trim() && formData.job_type?.trim();
                          const hasFinal = (formData.description && formData.description.trim()) && (formData.contact_email && formData.contact_email.trim());
                          return isSubmitting || !(hasCore && hasFinal);
                        })()}
                        size="large"
                        sx={{ 
                          px: 4,
                          py: 1.5,
                          borderRadius: 2,
                          textTransform: 'none',
                          fontSize: '1rem',
                          background: 'linear-gradient(45deg, #1976d2, #42a5f5)',
                          '&:hover': {
                            background: 'linear-gradient(45deg, #1565c0, #1976d2)'
                          }
                        }}
                      >
                        {isSubmitting ? (
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                            <CircularProgress size={20} color="inherit" />
                            Publishing...
                          </Box>
                        ) : (
                          'Publish Job'
                        )}
                      </Button>
                    ) : (
                      <Button 
                        type="button"
                        variant="contained" 
                        onClick={handleNext}
                        size="large"
                        sx={{ 
                          px: 4,
                          py: 1.5,
                          borderRadius: 2,
                          textTransform: 'none',
                          fontSize: '1rem',
                          background: 'linear-gradient(45deg, #1976d2, #42a5f5)',
                          '&:hover': {
                            background: 'linear-gradient(45deg, #1565c0, #1976d2)'
                          }
                        }}
                      >
                        Next Step
                      </Button>
                    )}
                  </Box>
                </form>
              )}
            </CardContent>
          </Card>
        )}
      </Box>
    </Box>
  );
};

export default PostJob;