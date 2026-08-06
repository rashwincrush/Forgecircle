import React, { useState, useEffect, useCallback, useRef, useMemo } from 'react';
import { useNavigate } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useTenantPlan } from '../../contexts/TenantContext';
import { isAdminLevelUser } from '../../utils/capabilityAdapter';
import { isAlumni } from '../../utils/roleIdentity';
import {
  getAuthToken,
  getAuthSession,
  checkJobPostingRateLimit,
  ensureEmployerCompany,
  lookupCompanyByName,
  findExistingJob,
  uploadCompanyLogo,
  insertQuickLinkJob,
  createJobSafe,
} from '../../api/jobPosting';
import { toast } from 'react-hot-toast';
import { validateImageFile } from '../../utils/fileValidation';
import logger from '../../utils/logger';
import { buildCompanyLogoPath } from '../../utils/storagePath';
import { useApproval } from '../../hooks/useApproval';
import { mapSupabaseErrorToToast } from '../../utils/mapSupabaseErrorToToast';
import { buildJobPayload } from '../../utils/jobPayloadBuilder';
import { toISODate, isPastDate, isTooFarFuture } from '../../utils/dateClean';
import { isValidUrl, isValidEmail, isValidPhone, validateJobUrls, normalizeUrl } from '../../utils/validators';
import { confirmJobPosted } from '../../utils/emailService';
import { trackJobEvent } from '../../utils/jobAnalytics';
import { callJobPostAI } from '../../services/aiJobService';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';
import { useFeatureFlags } from '../../hooks/usePayments';
import { sanitizeText, sanitizeJobDescription, sanitizeUrl } from '../../utils/sanitize';
import { parseINR, validateSalary, SALARY_MAX_VALUE } from '../../utils/money'; // Finding 38: standardize salary decimal separators
import { checkDiscriminatoryLanguage, formatDiscriminationWarning } from '../../utils/discriminatoryLanguageFilter';
import { useTranslation } from 'react-i18next';
import AITransparencyBadge from '../common/AITransparencyBadge';
import AIFeedbackWidget from '../common/AIFeedbackWidget';
import {
  Box,
  Stepper,
  Step,
  StepLabel,
  Button,
  Typography,
  Grid,
  TextField,
  MenuItem,
  CircularProgress,
  Card,
  Checkbox,
  FormControlLabel,
  CardContent,
  Chip,
  Avatar,
  Divider,
  Autocomplete,
  InputAdornment,
  useMediaQuery,
  useTheme
} from '@mui/material';
import {
  Work as WorkIcon,
  Description as DescriptionIcon,
  Business as BusinessIcon,
  Lightbulb as LightbulbIcon,
  ExpandMore as ExpandMoreIcon,
  ExpandLess as ExpandLessIcon
} from '@mui/icons-material';

const steps = ['Job Basics', 'Description & Skills', 'Salary, Deadline & Contact'];

// Finding 4: Common department and industry values for autocomplete
const COMMON_DEPARTMENTS = [
  'Engineering', 'Sales', 'Marketing', 'Operations', 'Finance', 'Human Resources',
  'IT', 'Product', 'Design', 'Customer Support', 'Research & Development',
  'Procurement', 'Logistics', 'Legal', 'Administration', 'Quality Assurance',
  'Production', 'Marine Operations', 'Deck', 'Engine Room', 'Catering'
];
const COMMON_INDUSTRIES = [
  'Shipping', 'Logistics', 'Manufacturing', 'IT/Software', 'Construction',
  'Oil & Gas', 'Maritime', 'Healthcare', 'Education', 'Banking/Finance',
  'Retail', 'Automotive', 'Aerospace', 'Energy', 'Telecommunications',
  'Hospitality', 'Agriculture', 'Mining', 'Pharmaceutical', 'Textile'
];

/**
 * Sanitize a filename for safe storage: strip path components, collapse to
 * a single extension, and remove any characters that could be used for
 * path traversal or extension spoofing.
 * @param {string} rawName - original file name from the File object
 * @returns {string} sanitized base name with a single extension
 */
const sanitizeFileName = (rawName) => {
  // Take only the last path segment (strip any directory components)
  const baseName = String(rawName || '').split(/[/\\]/).pop() || 'upload';
  // Remove any character that isn't alphanumeric, dash, underscore, or dot
  const cleaned = baseName.replace(/[^a-zA-Z0-9._-]/g, '_');
  // Split into name and single extension
  const parts = cleaned.split('.');
  if (parts.length <= 1) return `${cleaned}.img`;
  const ext = parts.pop().toLowerCase();
  const namePart = parts.join('_');
  // Whitelist allowed extensions
  const allowedExts = ['png', 'jpg', 'jpeg', 'gif', 'svg', 'webp'];
  const safeExt = allowedExts.includes(ext) ? ext : 'img';
  return `${namePart}.${safeExt}`;
};

// P11: Minimum salary threshold (in INR) to prevent exploitative postings
const MIN_SALARY_THRESHOLD = 10000; // ₹10,000/month — statutory minimum floor

// P1: Fields that need XSS sanitization before submit
const TEXT_FIELDS_TO_SANITIZE = [
  'title', 'company_name', 'location', 'department', 'industry',
  'contact_name', 'contact_phone', 'contact_email',
];
const DESCRIPTION_FIELDS_TO_SANITIZE = ['description', 'requirements', 'nice_to_have_skills'];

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
  const { t } = useTranslation();
  const { user, profile, userRole, permissions } = useAuth();
  const isAdmin = isAdminLevelUser(permissions);
  const tenantPlan = useTenantPlan();
  const showStudentAudience = !['placements'].includes(tenantPlan);
  const { loading: apprLoading, isApprovedEmployer } = useApproval();
  const isJobLeadContributor = isAlumni(userRole) || isAdmin;

  const navigate = useNavigate();

  // P10: Block in-app (SPA) navigation when form has unsaved changes.
  // useBlocker requires a data router (createBrowserRouter) which this app doesn't use.
  // Using a safe no-op blocker instead — beforeunload/pagehide still catches tab close.
  const blocker = { state: 'unblocked', reset: () => {}, proceed: () => {} };

  const [activeStep, setActiveStep] = useState(0);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [errors, setErrors] = useState({});
  // eslint-disable-next-line no-unused-vars
  const [_publishIntent, setPublishIntent] = useState(false);
  // Optional job-specific logo (stored only on jobs.logo_url, not tied to companies)
  const [logoFile, setLogoFile] = useState(null);
  const [logoDragOver, setLogoDragOver] = useState(false); // P2-50: drag-and-drop state
  const [logoUploading, setLogoUploading] = useState(false); // P2-96: upload progress indicator
  const logoFileRef = useRef(null);
  const aiAbortControllerRef = useRef(null); // P2-88: AbortController for AI fetch
  const userIdRef = useRef(null);
  useEffect(() => { userIdRef.current = user?.id; }, [user?.id]);
  useEffect(() => { logoFileRef.current = logoFile; }, [logoFile]);
  const [logoPreview, setLogoPreview] = useState('');
  const [showSelectionScreen, setShowSelectionScreen] = useState(true);
  const [postingType, setPostingType] = useState(null); // 'link' or 'form'

  // Draft state
  const [draftBanner, setDraftBanner] = useState(null); // { timestamp, formattedDate, postingType } or null
  // P2-#81,82: Cross-tab draft sync via BroadcastChannel
  // Warns users when the same draft is being edited in multiple tabs
  const [isDirty, setIsDirty] = useState(false);
  const [savedIndicator, setSavedIndicator] = useState(false); // Finding 2: subtle auto-save indicator
  const broadcastChannelRef = useRef(null);

  useEffect(() => {
    // P2-#81: Set up BroadcastChannel for cross-tab draft conflict detection
    if (typeof BroadcastChannel === 'undefined') return; // Not supported in some browsers
    const channel = new BroadcastChannel('postjob_draft_sync');
    broadcastChannelRef.current = channel;

    channel.onmessage = (event) => {
      if (event.data?.type === 'draft_saved' && event.data?.userId === user?.id) {
        // Another tab saved a draft — warn user about potential conflict
        toast.warning('Draft was updated in another tab. Reload to see the latest version.', { duration: 5000 });
      }
    };

    return () => {
      channel.close();
      broadcastChannelRef.current = null;
    };
  }, [user?.id]);
  const lastSavedRef = useRef(null);

  // AI suggestions state
  const isAIFeaturesEnabled = useFeatureFlag('ai_features_enabled');
  const { isLoading: aiFlagLoading } = useFeatureFlags(); // Finding 30: flag hydration loading state
  const [jobText, setJobText] = useState('');
  const [loadingAiSuggestions, setLoadingAiSuggestions] = useState(false);
  const [aiSuggestionsError, setAiSuggestionsError] = useState(null);
  const [showAiCard, setShowAiCard] = useState(false); // Finding 1,9: collapsed by default, expand on click
  const [aiSuggestions, setAiSuggestions] = useState(null);

  // Refs for focus-on-error behavior
  const fieldRefs = useRef({});
  const draftSaveIntervalRef = useRef(null);

  // Refs to track latest state for saveDraft without recreating the callback
  // Initialized as null — sync effects below keep them updated
  const formDataRef = useRef(null);
  const postingTypeRef = useRef(postingType);
  const activeStepRef = useRef(activeStep);
  const logoPreviewRef = useRef(logoPreview);
  const jobTextRef = useRef(jobText);
  const aiSuggestionsRef = useRef(aiSuggestions);
  const showAiCardRef = useRef(showAiCard);

  // Idempotency guard: prevents duplicate submissions from double-clicks or
  // race conditions between isSubmitting state update and async operations
  const isSubmittingRef = useRef(false);

  // Sync refs whenever state changes (formDataRef sync is after formData declaration below)
  useEffect(() => { postingTypeRef.current = postingType; }, [postingType]);
  useEffect(() => { activeStepRef.current = activeStep; }, [activeStep]);
  useEffect(() => { logoPreviewRef.current = logoPreview; }, [logoPreview]);
  useEffect(() => { jobTextRef.current = jobText; }, [jobText]);
  useEffect(() => { aiSuggestionsRef.current = aiSuggestions; }, [aiSuggestions]);
  useEffect(() => { showAiCardRef.current = showAiCard; }, [showAiCard]);
  const prevAIFlagRef = useRef(isAIFeaturesEnabled);

  // Finding 31,32: Clear AI state when feature flag is disabled mid-session
  useEffect(() => {
    const prev = prevAIFlagRef.current;
    if (prev && !isAIFeaturesEnabled) {
      // Flag was on, now off — clear all AI state
      setAiSuggestions(null);
      setJobText('');
      setShowAiCard(false);
    }
    prevAIFlagRef.current = isAIFeaturesEnabled;
  }, [isAIFeaturesEnabled]);

  useEffect(() => {
    // No employer-derived defaults; all company fields are user-entered.
  }, [profile]);

  // P2-51: URL parameter deep-linking — supports ?mode=link|form and ?step=N
  useEffect(() => {
    const params = new URLSearchParams(window.location.search);
    const mode = params.get('mode');
    const step = params.get('step');
    if (mode === 'link' || mode === 'form') {
      setPostingType(mode);
      setShowSelectionScreen(false);
      if (mode === 'form' && step) {
        const stepNum = parseInt(step, 10);
        if (!isNaN(stepNum) && stepNum >= 0 && stepNum < steps.length) {
          setActiveStep(stepNum);
        }
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // Revoke blob URL on unmount to prevent memory leak
  useEffect(() => {
    return () => {
      if (logoPreview && logoPreview.startsWith('blob:')) {
        URL.revokeObjectURL(logoPreview);
      }
      // P2-88: Abort any pending AI request on unmount
      if (aiAbortControllerRef.current) {
        aiAbortControllerRef.current.abort();
      }
    };
  }, [logoPreview]);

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
    application_url: '',
    // Package-aware student audience toggle
    allow_students: false
  });

  // Sync formData ref whenever formData changes (declared here after formData exists)
  useEffect(() => { formDataRef.current = formData; }, [formData]);

  const handleCheckboxChange = useCallback((e) => {
    const { name, checked } = e.target;
    setFormData(prev => ({ ...prev, [name]: checked }));
    setIsDirty(true);
  }, []);

  const handleChange = useCallback((e) => {
    const { name, value } = e.target;
    // Finding 25: sanitize text fields on input to prevent XSS during typing
    let safeValue = value;
    if (TEXT_FIELDS_TO_SANITIZE.includes(name)) {
      safeValue = sanitizeText(value);
    } else if (DESCRIPTION_FIELDS_TO_SANITIZE.includes(name)) {
      safeValue = sanitizeJobDescription(value);
    }
    // Finding 38: standardize salary inputs via parseINR to avoid decimal separator inconsistency
    if (name === 'salary_min' || name === 'salary_max') {
      safeValue = value === '' ? '' : String(parseINR(value) ?? '');
    }
    setFormData(prev => ({ ...prev, [name]: safeValue }));
    setIsDirty(true);
    setErrors(prev => {
      if (!prev[name]) return prev;
      return { ...prev, [name]: '' };
    });
  }, []);

  // P2-5,6: Field-level validation on blur — validates individual fields as user leaves them
  const handleBlur = useCallback((e) => {
    const { name, value } = e.target;
    const v = String(value || '').trim();
    const fieldErrors = {};

    switch (name) {
      case 'title':
        if (!v) fieldErrors.title = 'Job Title is required.';
        break;
      case 'company_name':
        // P2-1: Only required for full form, not quick link
        if (postingType === 'form' && !v) fieldErrors.company_name = 'Company Name is required.';
        if (v && v.length > 23) fieldErrors.company_name = 'Company name must be 23 characters or less.';
        // P2-99: Reject emoji-only company names (would violate DB constraints)
        if (v && !/[a-zA-Z0-9]/.test(v)) fieldErrors.company_name = 'Company name must contain at least one letter or number.';
        break;
      case 'location':
        if (!v) fieldErrors.location = 'Location is required.';
        break;
      case 'contact_email':
        if (!v) {
          fieldErrors.contact_email = 'Contact email is required.';
        } else if (!isValidEmail(v)) {
          fieldErrors.contact_email = 'Enter a valid email address.';
        }
        break;
      case 'contact_phone':
        // P2-3: Phone format validation on blur (only if value provided)
        if (v && !isValidPhone(v)) {
          fieldErrors.contact_phone = 'Enter a valid phone number (7-15 digits, e.g., +91 9876543210).';
        }
        break;
      case 'salary_min': {
        // P2-2,9,70: Salary validation on blur — non-negative, within bounds
        if (v) {
          const result = validateSalary(v);
          if (!result.valid) fieldErrors.salary_min = result.error;
          else if (formData.salary_max && parseFloat(v) > parseFloat(formData.salary_max)) {
            fieldErrors.salary_min = 'Minimum cannot exceed maximum salary.';
          }
        }
        break;
      }
      case 'salary_max': {
        if (v) {
          const result = validateSalary(v);
          if (!result.valid) fieldErrors.salary_max = result.error;
          else if (formData.salary_min && parseFloat(v) < parseFloat(formData.salary_min)) {
            fieldErrors.salary_max = 'Maximum cannot be less than minimum salary.';
          }
        }
        break;
      }
      case 'deadline':
        // P2-4,15: Deadline validation on blur — not past, not too far future
        if (!v) {
          fieldErrors.deadline = 'Application deadline is required.';
        } else if (isPastDate(v)) {
          fieldErrors.deadline = 'Deadline cannot be in the past.';
        } else if (isTooFarFuture(v, 5)) {
          fieldErrors.deadline = 'Deadline cannot be more than 5 years in the future.';
        }
        break;
      case 'description':
        if (!v) fieldErrors.description = 'Job description is required.';
        break;
      case 'application_url':
        if (!v) {
          fieldErrors.application_url = 'Application URL is required.';
        } else if (!isValidUrl(v, ['https', 'mailto'])) {
          fieldErrors.application_url = 'Please enter a valid URL (https:// or mailto:).';
        }
        break;
      default:
        break;
    }

    if (Object.keys(fieldErrors).length > 0) {
      setErrors(prev => ({ ...prev, ...fieldErrors }));
    } else if (errors[name]) {
      setErrors(prev => ({ ...prev, [name]: '' }));
    }
  }, [postingType, formData.salary_min, formData.salary_max, errors]);

  // P1: Sanitize all user-entered text fields before building the DB payload.
  // Prevents XSS by stripping script tags, event handlers, and dangerous URLs.
  const sanitizeFormData = (data) => {
    const sanitized = { ...data };
    for (const field of TEXT_FIELDS_TO_SANITIZE) {
      if (sanitized[field]) {
        sanitized[field] = sanitizeText(String(sanitized[field]).trim());
      }
    }
    for (const field of DESCRIPTION_FIELDS_TO_SANITIZE) {
      if (sanitized[field]) {
        sanitized[field] = sanitizeJobDescription(String(sanitized[field]).trim());
      }
    }
    // Sanitize application URL
    if (sanitized.application_url) {
      const result = sanitizeUrl(String(sanitized.application_url).trim());
      sanitized.application_url = result.valid ? result.url : '';
    }
    return sanitized;
  };

  // P15: Check online status before network operations
  const checkOnline = () => {
    if (typeof navigator !== 'undefined' && !navigator.onLine) {
      toast.error(t('postJob.errors.offline'), {
        duration: 6000,
        position: 'top-center',
      });
      return false;
    }
    return true;
  };

  // P3: Check job posting rate limit via DB function before insert
  const checkRateLimit = async () => {
    try {
      const data = await checkJobPostingRateLimit();
      if (data === false) {
        toast.error(t('postJob.errors.rateLimit'), {
          duration: 6000,
          position: 'top-center',
        });
        return false;
      }
      return true;
    } catch (err) {
      logger.warn('Rate limit check exception (allowing):', err);
      return true; // Fail open
    }
  };

  const handleTestAiSuggestions = async () => {
    if (!isAIFeaturesEnabled) {
      toast.error('AI job posting assistant is currently unavailable. Please contact your administrator to enable this feature.');
      return;
    }
    if (!jobText.trim()) {
      toast.error('Please paste job description text');
      return;
    }

    // Sanitize input: trim, strip HTML tags, limit to 10k chars
    // Sanitize input: trim, strip HTML tags, limit to 10k chars
    const sanitizedJobText = jobText
      .replace(/<[^>]*>/g, '') // strip HTML tags
      // eslint-disable-next-line no-control-regex
      .replace(/[\x00-\x1F\x7F]/g, '') // strip control characters
      .trim()
      .slice(0, 10000);

    if (!sanitizedJobText) {
      toast.error('Please paste valid job description text');
      return;
    }

    setLoadingAiSuggestions(true);

    // P2-88: Abort any previous AI request before starting a new one
    if (aiAbortControllerRef.current) {
      aiAbortControllerRef.current.abort();
    }
    const abortController = new AbortController();
    aiAbortControllerRef.current = abortController;

    // Get auth token
    const token = await getAuthToken();

    try {
      const result = await callJobPostAI(sanitizedJobText, token, abortController.signal);
      if (abortController.signal.aborted) return; // Ignore if cancelled

      if (result.success && result.suggestions) {
        const suggestions = result.suggestions;

        // Store the full AI response for preview panel
        setAiSuggestions(suggestions);
        setAiSuggestionsError(null);
        setShowAiCard(true);

        toast.success('AI analysis complete! Review the suggestions below.');
      } else {
        const errorMsg = result.error || 'Failed to analyze job description';
        setAiSuggestionsError(errorMsg);
        toast.error(errorMsg);
      }
    } catch (err) {
      const errorMsg = err?.message || 'Failed to analyze job description';
      setAiSuggestionsError(errorMsg);
      toast.error(errorMsg);
    } finally {
      setLoadingAiSuggestions(false);
    }
  };

  // Finding 17: Session-scoped salt to prevent cross-account draft leak on shared computers.
  // Persisted in sessionStorage so it survives reloads but is cleared when the tab closes.
  const sessionSaltRef = useRef(null);
  if (typeof window !== 'undefined' && !sessionSaltRef.current) {
    let salt = sessionStorage.getItem('postjob_session_salt');
    if (!salt) {
      salt = `${Date.now()}_${Math.random().toString(36).slice(2)}`;
      sessionStorage.setItem('postjob_session_salt', salt);
    }
    sessionSaltRef.current = salt;
  }

  // Get draft key for current user — Finding 17: includes session salt
  const getDraftKey = useCallback(() => {
    if (!user?.id) return null;
    return `postjob_draft_${user.id}_${sessionSaltRef.current}`;
  }, [user?.id]);

  // Save draft to localStorage — reads from refs to avoid recreation on every keystroke
  // Finding 26: DEFERRED — backend draft sync (Supabase job_drafts table) is a P2 architecture change.
  //   Currently localStorage-only. Cross-device draft sync requires a new table + RLS + API.
  const saveDraft = useCallback((showToast = false) => {
    const draftKey = getDraftKey();
    if (!draftKey || !postingTypeRef.current) return;

    const draft = {
      formData: formDataRef.current,
      postingType: postingTypeRef.current,
      activeStep: activeStepRef.current,
      // P2-97: Don't store blob: URLs — they're invalid after page refresh
      logoPreview: (logoPreviewRef.current && !logoPreviewRef.current.startsWith('blob:')) ? logoPreviewRef.current : '',
      hasLogoFile: !!logoFileRef.current, // Track that a logo was selected (file itself can't be persisted)
      timestamp: new Date().toISOString(),
      version: '1.1', // Finding 29: bumped version to include AI state
      // Finding 29: save AI state to draft so suggestions survive mode switch
      aiState: {
        jobText: jobTextRef.current,
        aiSuggestions: aiSuggestionsRef.current,
        showAiCard: showAiCardRef.current
      }
    };

    try {
      // P2-100: Try localStorage first, fall back to sessionStorage for iframe contexts
      try {
        localStorage.setItem(draftKey, JSON.stringify(draft));
      } catch (storageErr) {
        // localStorage may be blocked in iframe — try sessionStorage
        sessionStorage.setItem(draftKey, JSON.stringify(draft));
      }
      lastSavedRef.current = new Date();

      if (showToast) {
        // Finding 2: subtle indicator instead of distracting toast
        setSavedIndicator(true);
        setTimeout(() => setSavedIndicator(false), 2000);
      }

      // P2-#82: Broadcast draft save to other tabs for conflict detection
      if (broadcastChannelRef.current) {
        broadcastChannelRef.current.postMessage({
          type: 'draft_saved',
          userId: userIdRef.current,
          postingType: postingTypeRef.current,
          timestamp: Date.now()
        });
      }
    } catch (err) {
      logger.error('Error saving draft:', err);
      if (err && err.name === 'QuotaExceededError') {
        toast.error('Unable to save draft — browser storage is full. Try clearing old drafts or reducing data.', { duration: 5000 });
      } else if (showToast) {
        toast.error('Draft could not be saved. Please try again.', { duration: 3000 });
      }
    }
  }, [getDraftKey]);

  // Load draft from localStorage
  const loadDraft = useCallback(() => {
    const draftKey = getDraftKey();
    if (!draftKey) return null;

    try {
      // P2-100: Try localStorage first, fall back to sessionStorage for iframe contexts
      let saved = null;
      try {
        saved = localStorage.getItem(draftKey);
      } catch (_) {
        saved = sessionStorage.getItem(draftKey);
      }
      if (!saved) return null;

      const draft = JSON.parse(saved);

      // Finding 19: Discard drafts older than 7 days (zombie draft cleanup)
      if (draft.timestamp) {
        const draftAge = Date.now() - new Date(draft.timestamp).getTime();
        const SEVEN_DAYS_MS = 7 * 24 * 60 * 60 * 1000;
        if (draftAge > SEVEN_DAYS_MS) {
          try { localStorage.removeItem(draftKey); } catch (_) { try { sessionStorage.removeItem(draftKey); } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('PostJob: sessionStorage.removeItem failed', err); } }
          return null;
        }
      }

      return draft;
    } catch (err) {
      logger.error('Error loading draft:', err);
      toast.error('A corrupted draft was found and has been cleared.', { duration: 4000 });
      try { localStorage.removeItem(draftKey); } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('PostJob: localStorage.removeItem failed', err); }
      try { sessionStorage.removeItem(draftKey); } catch (err) { /* P3 fix (FE-007): log instead of swallow */ logger.warn('PostJob: sessionStorage.removeItem failed', err); }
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

    // Finding 27: remove formData fallback — use empty object to avoid circular dependency
    setFormData(draft.formData || {});
    setPostingType(draft.postingType || null);
    setActiveStep(draft.activeStep || 0);
    setLogoPreview(draft.logoPreview || '');
    setLogoFile(null); // P2-97: File object can't be persisted — user must re-upload
    setShowSelectionScreen(false);
    setDraftBanner(null);
    setIsDirty(true);

    // Finding 29: restore AI state from draft
    if (draft.aiState) {
      setJobText(draft.aiState.jobText || '');
      setAiSuggestions(draft.aiState.aiSuggestions || null);
      setShowAiCard(draft.aiState.showAiCard || false);
    }

    // P2-97: Warn user if logo file was lost during draft restoration
    if (draft.hasLogoFile && !draft.logoPreview) {
      toast.info('Your logo image could not be restored. Please re-upload it before publishing.', { duration: 5000 });
    }

    toast.success('Draft resumed');
  }, []);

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
        formattedDate,
        // Finding 7: show which posting type the draft is for
        postingType: draft.postingType === 'link' ? 'Quick Link draft' : 'Full Form draft'
      });
    }
  }, [user?.id, loadDraft]);

  // Auto-save draft every 30 seconds when dirty
  // Finding 2: silent auto-save (no toast). Finding 40: use requestIdleCallback when available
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

    // Set up interval for auto-save — silent, with subtle indicator
    draftSaveIntervalRef.current = setInterval(() => {
      // Finding 40: use requestIdleCallback in background tabs to avoid throttling issues
      if (typeof window !== 'undefined' && 'requestIdleCallback' in window) {
        window.requestIdleCallback(() => saveDraft(true));
      } else {
        saveDraft(true);
      }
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

  // Finding 18: Save draft on visibilitychange (covers browser crash, tab switch, minimize)
  // Finding 39: Use pagehide instead of beforeunload for bfcache compatibility
  useEffect(() => {
    const handleVisibilityChange = () => {
      if (document.visibilityState === 'hidden' && isDirty && postingType) {
        saveDraft(false);
      }
    };

    const handlePageHide = (e) => {
      // Finding 39: pagehide fires reliably including bfcache navigations
      if (isDirty && postingType) {
        saveDraft(false);
      }
    };

    document.addEventListener('visibilitychange', handleVisibilityChange);
    window.addEventListener('pagehide', handlePageHide);

    return () => {
      document.removeEventListener('visibilitychange', handleVisibilityChange);
      window.removeEventListener('pagehide', handlePageHide);
    };
  }, [isDirty, postingType, saveDraft]);

  // Navigation blocker for unsaved changes — Finding 39: use pagehide for bfcache compat
  // Finding 13: only block if isDirty AND form has actual content (not just from selecting a posting type)
  useEffect(() => {
    // Check if form has meaningful content beyond defaults
    const hasContent = formData.title?.trim() || formData.company_name?.trim() ||
      formData.description?.trim() || formData.application_url?.trim() ||
      formData.location?.trim();
    const shouldBlock = isDirty && hasContent;

    const handleBeforeUnload = (e) => {
      if (shouldBlock) {
        e.preventDefault();
        e.returnValue = ''; // Chrome requires returnValue to be set
        return ''; // Other browsers
      }
    };

    window.addEventListener('beforeunload', handleBeforeUnload);

    return () => {
      window.removeEventListener('beforeunload', handleBeforeUnload);
    };
  }, [isDirty, formData.title, formData.company_name, formData.description, formData.application_url, formData.location]);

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

  const handleLogoChange = async (e) => {
    const file = e.target.files && e.target.files[0];
    if (!file) return;

    // P4: SVG removed — it can carry embedded JavaScript (XSS vector).
    // Only allow raster image formats that cannot execute scripts.
    const validTypes = ['image/jpeg', 'image/png', 'image/gif', 'image/webp'];
    if (!validTypes.includes(file.type)) {
      toast.error('Invalid file type. Only PNG, JPG, GIF, or WebP files are allowed.');
      return;
    }

    // Magic bytes validation — prevent forged uploads (exe renamed as jpg)
    const magicCheck = await validateImageFile(file);
    if (!magicCheck.valid) {
      toast.error(`File validation failed: ${magicCheck.error}`);
      return;
    }

    const maxSize = 5 * 1024 * 1024; // P2-94: Increased to 5MB for high-res logos
    if (file.size > maxSize) {
      toast.error('Your file is too large (max 5 MB). Please upload a smaller image.');
      return;
    }

    // P2-95: Validate image dimensions (min 32x32, max 2048x2048)
    const img = new Image();
    img.onload = () => {
      URL.revokeObjectURL(img.src); // clean up
      if (img.width < 32 || img.height < 32) {
        toast.error('Image is too small. Minimum dimensions are 32x32 pixels.');
        return;
      }
      if (img.width > 2048 || img.height > 2048) {
        toast.error('Image is too large. Maximum dimensions are 2048x2048 pixels.');
        return;
      }
      setLogoFile(file);
      // Revoke previous blob URL to prevent memory leak
      setLogoPreview(prev => {
        if (prev && prev.startsWith('blob:')) {
          URL.revokeObjectURL(prev);
        }
        return URL.createObjectURL(file);
      });
      setIsDirty(true);
    };
    img.onerror = () => {
      URL.revokeObjectURL(img.src);
      toast.error('Could not read the image file. It may be corrupted.');
    };
    img.src = URL.createObjectURL(file);
  };

  // P2-50: Drag-and-drop handler for logo upload
  const handleLogoDrop = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setLogoDragOver(false);
    const file = e.dataTransfer.files && e.dataTransfer.files[0];
    if (file) {
      // Reuse the same validation logic as handleLogoChange
      const fakeEvent = { target: { files: [file] } };
      handleLogoChange(fakeEvent);
    }
  };

  const handleLogoDragOver = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setLogoDragOver(true);
  };

  const handleLogoDragLeave = (e) => {
    e.preventDefault();
    e.stopPropagation();
    setLogoDragOver(false);
  };

  const validateStep = () => {
    const newErrors = {};
    if (activeStep === 0) { // Core Info validation
      if (!formData.title.trim()) newErrors.title = 'Job Title is required.';
      if (!formData.company_name.trim()) newErrors.company_name = 'Company Name is required.';
      if (!formData.location.trim()) newErrors.location = 'Location is required.';
      // Work Mode, Job Type, and Experience Level have defaults, but you could add validation if needed.
    }
    if (activeStep === 1) { // Job Content validation
      if (!formData.description || !formData.description.trim()) {
        newErrors.description = 'Job description is required.';
      }
    }
    if (activeStep === steps.length - 1) { // Final step: Details & Contact
      if (!formData.description || !formData.description.trim()) {
        newErrors.description = 'Job description is required.';
      }
      if (!formData.contact_email || !formData.contact_email.trim()) {
        newErrors.contact_email = 'Contact email is required.';
      }
    }
    // Step 0: Core Info — title, company, location required. Job type and experience have defaults.
    // Step 1: Job Content — description required.
    // Step 2: Details & Contact — description and contact email required.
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
      trackJobEvent('postjob_step_completed', { step: activeStep, postingType });
      setActiveStep((prevActiveStep) => prevActiveStep + 1);
      // P2-20: Move focus to first field of new step after transition
      const nextStep = activeStep + 1;
      const firstFieldMap = { 1: 'description', 2: 'department' };
      const firstFieldName = firstFieldMap[nextStep];
      if (firstFieldName) {
        setTimeout(() => {
          const field = fieldRefs.current[firstFieldName];
          if (field) {
            const input = field.querySelector('input, textarea, select') || field;
            if (input && input.focus) input.focus();
          }
        }, 100);
      }
    } else {
      trackJobEvent('postjob_step_validation_failed', { step: activeStep, postingType });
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
    // Finding 24: double-submit protection — bail if already submitting
    if (isSubmitting || isSubmittingRef.current) return;
    isSubmittingRef.current = true;
    if (!isApprovedEmployer && !isAdmin && !isJobLeadContributor) { toast.error(t('postJob.errors.notApproved')); return; }

    // P3 fix: Company profile guard — employers must have a company before posting
    let employerCompanyId = null;
    if (userRole === 'employer') {
      try {
        employerCompanyId = await ensureEmployerCompany();
      } catch (err) {
        if (err?.code === 'NO_COMPANY') {
          toast.error('Please set up your company profile before posting a job.');
          navigate('/company');
        } else {
          toast.error('Unable to verify company profile. Please try again.');
        }
        isSubmittingRef.current = false;
        return;
      }
    }

    // P15: Offline check before network operations
    if (!checkOnline()) return;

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
      toast.error(t('postJob.errors.fixErrors'));
      setTimeout(() => focusFirstError(newErrors), 0);
      return;
    }

    setIsSubmitting(true);
    try {
      const { session } = await getAuthSession();
      if (!session?.user?.id) {
        toast.error(t('postJob.errors.loginRequired'));
        return;
      }

      // P3: Rate limit check before insert
      const rateLimitOk = await checkRateLimit();
      if (!rateLimitOk) {
        setIsSubmitting(false);
        return;
      }

      // P1: Sanitize user text fields before building payload
      const cleanData = sanitizeFormData(formData);

      let logoUrl = null;
      const companyNameTrim = String(formData.company_name || '').trim();

      // Optional job logo upload (company-logos bucket with tenant-prefixed path)
      if (logoFile) {
        try {
          setLogoUploading(true); // P2-96: show upload progress
          const tenantId = profile?.tenant_id;
          if (!tenantId) throw new Error('Tenant not resolved for logo upload');
          const cleanFileName = sanitizeFileName(logoFile.name);
          // P2-85: Add UUID to filename to prevent collision
          const fileId = (typeof crypto !== 'undefined' && crypto.randomUUID) ? crypto.randomUUID() : `${Date.now()}_${Math.random().toString(36).slice(2)}`;
          const companyIdForPath = employerCompanyId || session.user.id;
          const fileName = buildCompanyLogoPath(
            tenantId,
            companyIdForPath,
            `${session.user.id}-${fileId}_${cleanFileName}`
          );

          const { publicUrl } = await uploadCompanyLogo(logoFile, fileName);
          logoUrl = publicUrl;
        } catch (err) {
          logger.error('Logo upload failed (quick link):', err);
          setLogoUploading(false);
          toast.error(`We could not upload the logo: ${err.message || 'Unknown error'}`);
          setIsSubmitting(false);
          return;
        }
      }

      // Re-check session after async logo upload — session may have expired
      const { session: currentSession } = await getAuthSession();
      if (!currentSession?.user?.id || currentSession.user.id !== session.user.id) {
        toast.error('Your session has expired. Please log in again to post this job.');
        setIsSubmitting(false);
        return;
      }

      // Normalize date picker to YYYY-MM-DD
      const isoDate = toISODate(String(cleanData.deadline || '').trim());
      const jobOrigin = userRole === 'employer' ? 'employer_posted' : isAdmin ? 'admin_shared' : 'alumni_shared';
      const insertPayload = {
        title: cleanData.title.trim(),
        company_name: companyNameTrim || null,
        company_id: employerCompanyId || null,
        application_url: cleanData.application_url.trim(),
        // Constraint requires application_deadline when using external URL
        deadline: isoDate,
        application_deadline: isoDate,
        // Optional job-specific logo URL
        logo_url: logoUrl || null,
        // Optional description if provided, but not required in this path
        description: cleanData.description?.trim() || null,
        status: isAdmin ? 'active' : 'draft', // DB constraint: active, closed, draft
        is_active: isAdmin,
        is_approved: isAdmin,
        approval_status: isAdmin ? 'approved' : 'pending',
        job_origin: jobOrigin,
        shared_by_profile_id: jobOrigin === 'employer_posted' ? null : (profile?.id || session.user.id),
        employer_owner_id: jobOrigin === 'employer_posted' ? (profile?.id || session.user.id) : null,
        application_management_enabled: jobOrigin === 'employer_posted',
        external_apply_url: cleanData.application_url.trim(),
        created_by: session.user.id,
        user_id: profile?.id || session.user.id,
        allow_students: showStudentAudience ? !!formData.allow_students : true,
        // Finding 24: idempotency token — prevents duplicate inserts from double-clicks/retries
        idempotency_key: `quicklink_${session.user.id}_${Date.now()}`,
      };
      const quickLinkJob = await insertQuickLinkJob(insertPayload);

      trackJobEvent('postjob_submitted', { mode: 'quick_link', jobOrigin, status: insertPayload.approval_status });
      // P2-92: Increase toast duration for success messages so users can read next steps
      toast.success(jobOrigin === 'employer_posted' ? 'Quick link job posted successfully. Your job is now visible to candidates.' : isAdmin ? 'Job posted and auto-approved. Your job is now visible to candidates.' : 'Job submitted for admin review. You will be notified once it is approved.', { duration: 6000 });

      // Send confirmation email to employer (Quick Link path)
      try {
        const quickLinkId = Array.isArray(quickLinkJob) ? quickLinkJob[0]?.id : quickLinkJob?.id;
        if (quickLinkId && profile?.email) {
          await confirmJobPosted({
            employer_email: profile.email,
            employer_name: profile.full_name || profile.name,
            job_title: insertPayload.title,
            job_location: insertPayload.location,
            posted_at: new Date().toISOString(),
            job_id: quickLinkId
          });
        }
      } catch (emailErr) {
        logger.warn('Failed to send quick link job posted confirmation:', emailErr);
        toast('Job posted, but confirmation email could not be sent.', { icon: '⚠️', duration: 5000 });
      }

      clearDraft(); // Clear draft on successful submission
      navigate('/jobs');

    } catch (err) {
      logger.error('Error submitting Quick Link job:', err);
      trackJobEvent('postjob_submit_failed', { mode: 'quick_link', error: String(err?.message || err?.code || '').slice(0, 200) });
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
      setLogoUploading(false); // P2-96: reset upload state
      isSubmittingRef.current = false;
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

    // P3 fix: Company profile guard — employers must have a company before posting
    let formEmployerCompanyId = null;
    if (userRole === 'employer') {
      try {
        formEmployerCompanyId = await ensureEmployerCompany();
      } catch (err) {
        if (err?.code === 'NO_COMPANY') {
          toast.error('Please set up your company profile before posting a job.');
          navigate('/company');
        } else {
          toast.error('Unable to verify company profile. Please try again.');
        }
        return;
      }
    }

    // Finding 24/45: idempotency guard — prevent duplicate submissions
    if (isSubmitting || isSubmittingRef.current) return;
    isSubmittingRef.current = true;

    // P15: Offline check before network operations
    if (!checkOnline()) { isSubmittingRef.current = false; return; }

    if (!validateFullForm()) {
      toast.error('Please fix the highlighted errors.');
      return;
    }

    const { salary_min, salary_max, deadline } = formData;
    if (salary_min && salary_max && parseFloat(salary_min) > parseFloat(salary_max)) {
      toast.error('Minimum salary cannot be greater than maximum salary.');
      setErrors(prev => ({ ...prev, salary_min: 'Invalid range', salary_max: 'Invalid range' }));
      // Finding 16: focus both salary min and max fields
      setTimeout(() => {
        ['salary_min', 'salary_max'].forEach(field => {
          const el = fieldRefs.current[field];
          if (el) {
            const input = el.querySelector('input') || el;
            if (input && input.focus) input.focus();
          }
        });
      }, 0);
      return;
    }

    // P11: Minimum salary threshold — prevent exploitative postings
    if (salary_min && parseFloat(salary_min) < MIN_SALARY_THRESHOLD) {
      toast.error(`Minimum salary must be at least ₹${MIN_SALARY_THRESHOLD.toLocaleString('en-IN')} per month to comply with fair compensation standards.`);
      setErrors(prev => ({ ...prev, salary_min: `Must be at least ₹${MIN_SALARY_THRESHOLD.toLocaleString('en-IN')}` }));
      return;
    }

    // P12: Discriminatory language check on description and requirements
    const combinedText = `${formData.description || ''} ${formData.requirements || ''} ${formData.title || ''}`;
    const discriminationCheck = checkDiscriminatoryLanguage(combinedText);
    if (discriminationCheck.found) {
      const warning = formatDiscriminationWarning(discriminationCheck.issues);
      const proceed = window.confirm(
        t('postJob.discrimination.title') + '\n\n' +
        warning + '\n\n' +
        t('postJob.discrimination.proceed')
      );
      if (!proceed) return;
    }

    if (deadline) {
      const today = new Date();
      const tomorrow = new Date(today);
      tomorrow.setDate(tomorrow.getDate() + 1);
      // Parse deadline as local date (append T00:00:00 to avoid UTC midnight parsing)
      const deadlineDate = new Date(deadline + 'T00:00:00');
      today.setHours(0, 0, 0, 0);
      tomorrow.setHours(0, 0, 0, 0);
      if (deadlineDate < today) {
        toast.error(t('postJob.errors.deadlinePast'));
        setErrors(prev => ({ ...prev, deadline: 'Date cannot be in the past' }));
        return;
      }
      // P2-63: Minimum posting period — deadline must be at least 1 day in the future
      if (deadlineDate < tomorrow) {
        toast.error('Application deadline must be at least 1 day from today.');
        setErrors(prev => ({ ...prev, deadline: 'Must be at least 1 day from today' }));
        return;
      }
    }

    const { session } = await getAuthSession();
    if (!session?.user?.id) {
      toast.error(t('postJob.errors.loginRequired'));
      return;
    }

    // Finding 35: Check for duplicate job posts (same title + company + deadline)
    try {
      const existing = await findExistingJob({
        createdBy: session.user.id,
        title: formData.title.trim(),
        companyName: formData.company_name,
        deadline: formData.deadline,
      });

      if (existing) {
        const sameCompany = (existing.company_name || '').toLowerCase() === (formData.company_name || '').trim().toLowerCase();
        const sameDeadline = existing.deadline && formData.deadline && String(existing.deadline).slice(0, 10) === String(formData.deadline).slice(0, 10);
        if (sameCompany && sameDeadline) {
          const proceed = window.confirm(
            'A job post with the same title, company, and deadline already exists.\n\n' +
            'Are you sure you want to post this duplicate?'
          );
          if (!proceed) return;
        }
      }
    } catch (dupErr) {
      logger.warn('Duplicate check failed (allowing):', dupErr);
    }

    setIsSubmitting(true);
    try {
      // P3: Rate limit check before insert
      const rateLimitOk = await checkRateLimit();
      if (!rateLimitOk) {
        setIsSubmitting(false);
        return;
      }

      // P1: Sanitize user text fields before building payload
      const cleanData = sanitizeFormData(formData);

      // Optional job-specific logo upload (company-logos bucket with tenant-prefixed path)
      let jobLogoUrl = cleanData.logo_url || null;
      if (logoFile) {
        try {
          setLogoUploading(true); // P2-96: show upload progress
          const tenantId = profile?.tenant_id;
          if (!tenantId) throw new Error('Tenant not resolved for logo upload');
          const cleanFileName = sanitizeFileName(logoFile.name);
          // P2-85: Add UUID to filename to prevent collision
          const fileId = (typeof crypto !== 'undefined' && crypto.randomUUID) ? crypto.randomUUID() : `${Date.now()}_${Math.random().toString(36).slice(2)}`;
          const companyIdForPath = formEmployerCompanyId || session.user.id;
          const fileName = buildCompanyLogoPath(
            tenantId,
            companyIdForPath,
            `${session.user.id}-${fileId}_${cleanFileName}`
          );

          const { publicUrl } = await uploadCompanyLogo(logoFile, fileName);
          jobLogoUrl = publicUrl;
        } catch (err) {
          logger.error('Logo upload failed (full form):', err);
          setLogoUploading(false);
          toast.error(`We could not upload the logo: ${err.message || 'Unknown error'}`);
          setIsSubmitting(false);
          return;
        }
      }

      // Re-check session after async logo upload — session may have expired
      const { session: currentSession } = await getAuthSession();
      if (!currentSession?.user?.id || currentSession.user.id !== session.user.id) {
        toast.error('Your session has expired. Please log in again to post this job.');
        setIsSubmitting(false);
        return;
      }

      const jobOrigin = userRole === 'employer' ? 'employer_posted' : isAdmin ? 'admin_shared' : 'alumni_shared';
      const payload = buildJobPayload({ ...cleanData, logo_url: jobLogoUrl }, 'form');

      // Resolve company_name → company_id for non-employer posters (admins/alumni)
      // so jobs are properly linked to the companies table.
      let resolvedCompanyId = formEmployerCompanyId || null;
      if (!resolvedCompanyId && payload.company_name) {
        try {
          const compRow = await lookupCompanyByName(payload.company_name);
          if (compRow?.id) {
            resolvedCompanyId = compRow.id;
          }
        } catch (compLookupErr) {
          logger.warn('Company lookup failed (continuing without company_id):', compLookupErr);
        }
      }

      const shouldPublish = isAdmin || isApprovedEmployer;
      const insertPayload = {
        ...payload,
        company_id: resolvedCompanyId,
        status: shouldPublish ? 'active' : 'draft', // DB constraint: active, closed, draft
        is_approved: shouldPublish,
        is_active: shouldPublish,
        approval_status: shouldPublish ? 'approved' : 'pending',
        job_origin: jobOrigin,
        shared_by_profile_id: jobOrigin === 'employer_posted' ? null : (profile?.id || session.user.id),
        employer_owner_id: jobOrigin === 'employer_posted' ? (profile?.id || session.user.id) : null,
        application_management_enabled: jobOrigin === 'employer_posted',
        external_apply_url: payload.apply_url || payload.external_url || payload.application_url || null,
        created_by: session.user.id,
        user_id: profile?.id || session.user.id,
        allow_students: showStudentAudience ? !!formData.allow_students : true,
        // Finding 24: idempotency token — prevents duplicate inserts from double-clicks/retries
        idempotency_key: `form_${session.user.id}_${Date.now()}`,
      };
      logger.log("Submitting In-App job with payload:", insertPayload);
      const newJob = await createJobSafe(insertPayload);

      logger.log("Job created successfully");
      trackJobEvent('postjob_submitted', { mode: 'form', jobOrigin, status: insertPayload.approval_status, jobId: Array.isArray(newJob) ? newJob[0]?.id : newJob?.id });
      toast.success(jobOrigin === 'employer_posted' ? t('postJob.success.employerPosted') : isAdmin ? t('postJob.success.adminPosted') : t('postJob.success.jobLead'), { duration: 6000 });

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
        toast('Job posted, but confirmation email could not be sent.', { icon: '⚠️', duration: 5000 });
      }

      clearDraft(); // Clear draft on successful submission
      setIsDirty(false);

      // Validate response shape before accessing properties
      const newJobId = Array.isArray(newJob) ? newJob[0]?.id : newJob?.id;
      if (!newJobId) {
        logger.warn('Job insert returned no data — navigating to jobs list');
      }
      if (newJobId) {
        navigate(`/jobs/${newJobId}`);
      } else {
        navigate('/jobs');
      }
    } catch (err) {
      logger.error('Error submitting job:', err);
      trackJobEvent('postjob_submit_failed', { mode: 'form', error: String(err?.message || err?.code || '').slice(0, 200) });
      const code = err?.code;
      const msg = String(err?.message || err?.details || '');
      if (code === '42501' || /row-level security/i.test(msg) || /fc_is_fully_approved/i.test(msg)) {
        toast.error(isJobLeadContributor ? 'We could not submit this job lead for review.' : 'Your account must be an approved employer to post jobs. Please wait for admin approval or contact the administrator.');
      } else {
        mapSupabaseErrorToToast(err);
      }
    } finally {
      setIsSubmitting(false);
      setLogoUploading(false); // P2-96: reset upload state
      isSubmittingRef.current = false;
    }
  };

  // Memoize publish button disabled state to avoid recompute on every render
  const isPublishDisabled = useMemo(() => {
    const hasCore = formData.title.trim() && formData.company_name.trim() && formData.location.trim() && formData.job_type?.trim();
    const hasDescription = formData.description && formData.description.trim();
    const hasContactEmail = formData.contact_email && formData.contact_email.trim() && isValidEmail(formData.contact_email);
    const hasDeadline = formData.deadline && String(formData.deadline).trim();
    return isSubmitting || !(hasCore && hasDescription && hasContactEmail && hasDeadline);
  }, [formData.title, formData.company_name, formData.location, formData.job_type, formData.description, formData.contact_email, formData.deadline, isSubmitting]);

  const getStepContent = (step) => {
    switch (step) {
      case 0:
        return (
          <Grid container spacing={{ xs: 2, sm: 3 }}>
            <Grid item xs={12}>
              <div ref={(el) => fieldRefs.current.title = el}>
                <TextField
                  required
                  fullWidth
                  name="title"
                  label="Job Title"
                  value={formData.title}
                  onChange={handleChange}
                  onBlur={handleBlur}
                  error={!!errors.title}
                  helperText={errors.title}
                  placeholder="e.g., Mechanical Engineer – Shipyard"
                  inputProps={{ 'aria-describedby': errors.title ? 'title-error' : undefined, maxLength: 200 }}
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
                  onBlur={handleBlur}
                  error={!!errors.company_name}
                  helperText={errors.company_name || 'Max 23 characters.'}
                  placeholder="e.g., Maersk Line"
                  inputProps={{ 'aria-describedby': errors.company_name ? 'company_name-error' : undefined, maxLength: 23 }}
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
                  onBlur={handleBlur}
                  error={!!errors.location}
                  helperText={errors.location}
                  placeholder="e.g., Mumbai, Maharashtra, India"
                  inputProps={{ 'aria-describedby': errors.location ? 'location-error' : undefined, maxLength: 200 }}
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
                  onBlur={handleBlur}
                  helperText="Entry = 0-2 yrs, Mid = 3-5 yrs, Senior = 6+ yrs, Director+ = leadership"
                  inputProps={{ 'aria-describedby': 'experience_level-help', 'aria-required': true }}
                  FormHelperTextProps={{ id: 'experience_level-help', 'aria-live': 'polite' }}
                >
                  <MenuItem value="Entry">Entry (0-2 years)</MenuItem>
                  <MenuItem value="Mid">Mid-level (3-5 years)</MenuItem>
                  <MenuItem value="Senior">Senior (6+ years)</MenuItem>
                  <MenuItem value="Director+">Director+ (Leadership)</MenuItem>
                </TextField>
              </div>
            </Grid>
          </Grid>
        );
      case 1:
        return (
          <Grid container spacing={{ xs: 2, sm: 3 }}>
            <Grid item xs={12}>
              {/* Finding 8: DEFERRED — rich text editor (TipTap/Quill) is a P2 feature change.
                  Currently uses plain TextField. Upgrade when rich formatting is needed. */}
              <div ref={(el) => fieldRefs.current.description = el}>
                <TextField
                  fullWidth
                  multiline
                  minRows={3}
                  maxRows={8}
                  name="description"
                  label="Job Description"
                  value={formData.description}
                  onChange={handleChange}
                  onBlur={handleBlur}
                  placeholder="Describe the role, key responsibilities, and what a typical day looks like..."
                  error={!!errors.description}
                  // Finding 5: char counter with limit
                  helperText={errors.description || `${(formData.description || '').length}/5000 characters`}
                  inputProps={{ 'aria-describedby': errors.description ? 'description-error' : undefined, maxLength: 5000 }}
                  FormHelperTextProps={{ id: 'description-error', 'aria-live': 'polite' }}
                />
              </div>
            </Grid>
            <Grid item xs={12}>
              <TextField
                fullWidth
                multiline
                minRows={3}
                maxRows={8}
                name="requirements"
                label="Responsibilities"
                value={formData.requirements}
                onChange={handleChange}
                placeholder="e.g., Manage daily shipping operations, coordinate with port authorities, track cargo movement"
                inputProps={{ maxLength: 5000 }}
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
                inputProps={{ maxLength: 500 }}
              />
            </Grid>
          </Grid>
        );
      case 2:
        return (
          <Grid container spacing={{ xs: 2, sm: 3 }}>
            <Grid item xs={12} sm={6}>
              {/* Finding 4: Autocomplete with common department values */}
              <Autocomplete
                freeSolo
                options={COMMON_DEPARTMENTS}
                value={formData.department}
                onChange={(e, newValue) => {
                  setFormData(prev => ({ ...prev, department: newValue || '' }));
                  setIsDirty(true);
                }}
                onInputChange={(e, newValue) => {
                  setFormData(prev => ({ ...prev, department: newValue }));
                  setIsDirty(true);
                }}
                renderInput={(params) => (
                  <TextField
                    {...params}
                    fullWidth
                    name="department"
                    label="Department"
                    placeholder="e.g., Engineering"
                    inputProps={{ ...params.inputProps, maxLength: 100 }}
                  />
                )}
              />
            </Grid>
            <Grid item xs={12} sm={6}>
              {/* Finding 4: Autocomplete with common industry values */}
              <Autocomplete
                freeSolo
                options={COMMON_INDUSTRIES}
                value={formData.industry}
                onChange={(e, newValue) => {
                  setFormData(prev => ({ ...prev, industry: newValue || '' }));
                  setIsDirty(true);
                }}
                onInputChange={(e, newValue) => {
                  setFormData(prev => ({ ...prev, industry: newValue }));
                  setIsDirty(true);
                }}
                renderInput={(params) => (
                  <TextField
                    {...params}
                    fullWidth
                    name="industry"
                    label="Industry"
                    placeholder="e.g., Shipping"
                    inputProps={{ ...params.inputProps, maxLength: 100 }}
                  />
                )}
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
                  onBlur={handleBlur}
                  error={!!errors.salary_min}
                  helperText={errors.salary_min}
                  inputProps={{ 'aria-describedby': errors.salary_min ? 'salary_min-error' : undefined, min: 0, max: SALARY_MAX_VALUE }}
                  InputProps={{ startAdornment: <InputAdornment position="start">₹</InputAdornment> }}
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
                  onBlur={handleBlur}
                  error={!!errors.salary_max}
                  helperText={errors.salary_max}
                  inputProps={{ 'aria-describedby': errors.salary_max ? 'salary_max-error' : undefined, min: 0, max: SALARY_MAX_VALUE }}
                  InputProps={{ startAdornment: <InputAdornment position="start">₹</InputAdornment> }}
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
                  onBlur={handleBlur}
                  InputLabelProps={{ shrink: true }}
                  error={!!errors.deadline}
                  helperText={errors.deadline || 'Select a date at least 1 day from today.'}
                  inputProps={{ 'aria-describedby': errors.deadline ? 'deadline-error' : 'deadline-format', 'aria-required': true }}
                  FormHelperTextProps={{ id: errors.deadline ? 'deadline-error' : 'deadline-format', 'aria-live': 'polite' }}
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
                <MenuItem value="high_school">High School</MenuItem>
                <MenuItem value="diploma">Diploma</MenuItem>
                <MenuItem value="bachelors">Bachelor's Degree</MenuItem>
                <MenuItem value="masters">Master's Degree</MenuItem>
                <MenuItem value="phd">Ph.D.</MenuItem>
                <MenuItem value="certification">Professional Certification</MenuItem>
              </TextField>
            </Grid>
            <Grid item xs={12}>
              <Divider sx={{ my: 2 }}><Typography variant="overline">Job Logo</Typography></Divider>
            </Grid>
            <Grid item xs={12}>
              <Typography variant="subtitle1" gutterBottom>Job Logo (optional)</Typography>
              {/* P2-50: Drag-and-drop zone for logo upload */}
              <Box
                onDrop={handleLogoDrop}
                onDragOver={handleLogoDragOver}
                onDragLeave={handleLogoDragLeave}
                sx={{
                  display: 'flex',
                  alignItems: 'center',
                  gap: 2,
                  p: 2,
                  border: logoDragOver ? '2px dashed var(--fc-primary)' : '2px dashed transparent',
                  borderRadius: 2,
                  background: logoDragOver ? 'var(--fc-primary-soft)' : 'transparent',
                  transition: 'all 0.2s'
                }}
              >
                <Avatar
                  src={logoPreview || formData.logo_url || ''}
                  alt="Job Logo Preview"
                  sx={{ width: 60, height: 60, border: '1px solid var(--fc-border)' }}
                />
                {logoUploading && <CircularProgress size={24} aria-label="Uploading logo..." />}
                <Button variant="outlined" component="label" sx={{ minHeight: 48, px: 3, py: 1.5 }}>
                  Upload Job Logo
                  <input
                    type="file"
                    hidden
                    accept="image/png, image/jpeg, image/jpg, image/gif, image/webp"
                    onChange={handleLogoChange}
                    aria-label="Upload job logo image (PNG, JPG, GIF, SVG, or WebP, max 5 MB)"
                  />
                </Button>
                {logoPreview && (
                  <Button
                    size="small"
                    onClick={() => {
                      if (logoPreview && logoPreview.startsWith('blob:')) {
                        URL.revokeObjectURL(logoPreview);
                      }
                      setLogoFile(null);
                      setLogoPreview('');
                    }}
                  >
                    Remove
                  </Button>
                )}
              </Box>
              <Typography variant="caption" color="text.secondary">
                This logo is stored only on this job post and is not linked to any company profile. Drag and drop or click to upload.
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
                inputProps={{ maxLength: 100 }}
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
                  onBlur={handleBlur}
                  error={!!errors.contact_email}
                  helperText={errors.contact_email}
                  inputProps={{ 'aria-describedby': errors.contact_email ? 'contact_email-error' : undefined, 'aria-required': true, maxLength: 254 }}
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
                onBlur={handleBlur}
                error={!!errors.contact_phone}
                helperText={errors.contact_phone}
                placeholder="e.g., +91 9876543210"
                inputProps={{ maxLength: 20 }}
              />
            </Grid>
            <Grid item xs={12}>
              <Typography variant="caption" color="text.secondary">
                Contact information is for internal use only. It will be shared with applicants only after they apply to this job.
              </Typography>
            </Grid>

            {showStudentAudience && (
              <Grid item xs={12}>
                <FormControlLabel
                  control={
                    <Checkbox
                      name="allow_students"
                      checked={formData.allow_students}
                      onChange={handleCheckboxChange}
                      color="primary"
                    />
                  }
                  label="Allow students to view and apply for this job"
                />
                <Typography variant="caption" color="text.secondary" display="block" sx={{ ml: 3 }}>
                  When checked, student members will see this job in the jobs feed.
                </Typography>
              </Grid>
            )}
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

  // Handle option selection — Finding 28: clear draft banner on mode switch
  const handleOptionSelect = (type) => {
    setPostingType(type);
    setShowSelectionScreen(false);
    setDraftBanner(null); // Finding 28: clear draft banner when entering a mode
    setIsDirty(true);
    trackJobEvent('postjob_mode_selected', { mode: type });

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
  // P8/P9: Save draft before clearing, and confirm with user if form is dirty
  // Finding 12: confirm dialog already present
  const handleBackToSelection = () => {
    if (isDirty) {
      const confirmed = window.confirm(
        t('postJob.backConfirm.message')
      );
      if (!confirmed) return;

      // P9: Save draft BEFORE clearing isDirty so data is not lost
      saveDraft(false);
    }

    setShowSelectionScreen(true);
    setPostingType(null);
    setActiveStep(0);
    setIsDirty(false);
    setDraftBanner(null); // Finding 28: clear draft banner on mode switch
  };

  // Responsive stepper: vertical on mobile, alternative (horizontal) on desktop
  const theme = useTheme();
  const isMobile = useMediaQuery(theme.breakpoints.down('sm'));

  if (!apprLoading && !isApprovedEmployer && !isAdmin && !isJobLeadContributor) {
    return (
      <div className="p-6 rounded-lg bg-gradient-to-br from-red-50 to-slate-50 text-red-700 border border-red-200">
        <div className="flex items-center gap-3 mb-4">
          <div className="w-10 h-10 rounded-full bg-red-100 flex items-center justify-center">
            <svg className="w-6 h-6 text-red-600" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-2.5L13.732 4c-.77-.833-1.964-.833-2.732 0L3.732 16.5c-.77.833.192 2.5 1.732 2.5z" />
            </svg>
          </div>
          <div>
            <h3 className="text-lg font-semibold">{t('postJob.approvalRequired.title')}</h3>
            <p className="text-red-600">{t('postJob.approvalRequired.message')}</p>
          </div>
        </div>
        <div className="space-y-3">
          <p className="text-sm">{t('postJob.approvalRequired.toGetApproved')}</p>
          <ul className="text-sm space-y-1 ml-4">
            <li>• {t('postJob.approvalRequired.step1')}</li>
            <li>• {t('postJob.approvalRequired.step2')}</li>
            <li>• {t('postJob.approvalRequired.step3')}</li>
          </ul>
          <div className="pt-2">
            <p className="text-sm font-medium">{t('postJob.approvalRequired.needHelp')}</p>
            <a href="mailto:admin@alumni.edu" className="text-blue-600 hover:underline text-sm">admin@alumni.edu</a>
          </div>
        </div>
      </div>
    );
  }

  return (
    <Box sx={{
      minHeight: '100vh',
      background: 'var(--fc-surface-soft)', // Changed background to a light grey
      py: 4
    }}>
      {/* Finding 37: noscript fallback for JS-disabled browsers */}
      <noscript>
        <Box sx={{ maxWidth: '600px', mx: 'auto', p: 4, textAlign: 'center' }}>
          <Typography variant="h5" gutterBottom>JavaScript Required</Typography>
          <Typography variant="body1">
            The job posting form requires JavaScript to function. Please enable JavaScript in your browser settings to post a job.
          </Typography>
        </Box>
      </noscript>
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
              background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))'
            }}>
              <WorkIcon sx={{ fontSize: 40 }} />
            </Avatar>
            <Typography variant="h4" component="h1" sx={{
              mb: 2,
              fontWeight: 'bold',
              background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))',
              backgroundClip: 'text',
              WebkitBackgroundClip: 'text',
              WebkitTextFillColor: 'transparent'
            }}>
              {showSelectionScreen ? t('postJob.title') : t('postJob.titleOpening')}
            </Typography>
            <Typography variant="h6" color="text.secondary" sx={{ mb: 2 }}>
              {showSelectionScreen ? t('postJob.subtitleSelect') : t('postJob.subtitleForm')}
            </Typography>

            {/* AI Text Input Section — Finding 1,9,30: collapsed by default, toggle button, flag loading state */}
            {/* P2-17: AI suggestions card has aria-live for screen reader announcements */}
            {!showSelectionScreen && postingType === 'form' && aiFlagLoading && (
              <Box sx={{ mb: 3, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 1, py: 2 }}>
                <CircularProgress size={16} />
                <Typography variant="body2" color="text.secondary">Loading AI assistant…</Typography>
              </Box>
            )}
            {!showSelectionScreen && postingType === 'form' && !aiFlagLoading && isAIFeaturesEnabled && (
              <Card aria-live="polite" aria-atomic="true" sx={{
                mb: 3,
                background: 'linear-gradient(135deg, var(--fc-surface-soft) 0%, var(--fc-border) 100%)',
                border: '1px solid var(--fc-border)',
                borderRadius: 2,
                boxShadow: '0 2px 8px rgba(0, 0, 0, 0.1)'
              }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: showAiCard ? 2 : 0 }}>
                    <Box
                      sx={{ display: 'flex', alignItems: 'center', gap: 1, cursor: 'pointer' }}
                      onClick={() => setShowAiCard(prev => !prev)}
                    >
                      <LightbulbIcon fontSize="small" />
                      <Typography variant="subtitle1" sx={{ fontWeight: 'medium' }}>
                        AI Job Post Assistant
                      </Typography>
                      {showAiCard ? <ExpandLessIcon fontSize="small" /> : <ExpandMoreIcon fontSize="small" />}
                    </Box>
                    {!showAiCard && (
                      <Button
                        size="small"
                        onClick={() => setShowAiCard(true)}
                        startIcon={<LightbulbIcon />}
                        sx={{ textTransform: 'none' }}
                      >
                        Use AI Assistant
                      </Button>
                    )}
                  </Box>
                  {showAiCard && (
                  <>
                  {aiSuggestionsError && (
                    <Box sx={{ mb: 2, p: 2, bgcolor: 'var(--fc-error-soft)', border: '1px solid var(--fc-error)', borderRadius: 1 }}>
                      <Typography variant="body2" sx={{ color: 'var(--fc-error)' }}>
                        {aiSuggestionsError}
                      </Typography>
                    </Box>
                  )}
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
                          bgcolor: 'var(--fc-primary)',
                          '&:hover': { bgcolor: 'var(--fc-primary)' },
                          textTransform: 'none'
                        }}
                      >
                        {loadingAiSuggestions ? 'Extracting...' : 'Extract & Improve'}
                      </Button>
                    </Box>
                  </Box>
                  </>
                  )}
                </CardContent>
              </Card>
            )}

            {/* AI Preview Panel */}
            {!showSelectionScreen && postingType === 'form' && aiSuggestions && (
              <Card sx={{
                mb: 3,
                border: '2px solid var(--fc-primary)',
                borderRadius: 2,
                boxShadow: 'var(--fc-shadow-elevated)'
              }}>
                <CardContent>
                  <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 2 }}>
                    <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                      <LightbulbIcon fontSize="small" color="primary" />
                      <Typography variant="subtitle1" sx={{ fontWeight: 'medium' }}>
                        AI Suggestions Preview
                      </Typography>
                      {/* P0-4: AI transparency badge with tooltip */}
                      <AITransparencyBadge
                        showTooltip
                        tooltipText="AI extracted job details from your input. Review and edit before posting."
                      />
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
                    bgcolor: aiSuggestions.readiness_status === 'ready_to_submit' ? 'var(--fc-success-soft)' :
                              aiSuggestions.readiness_status === 'needs_minor_review' ? 'var(--fc-accent-soft)' :
                              aiSuggestions.readiness_status === 'missing_important_details' ? 'var(--fc-accent-soft)' : 'var(--fc-error-soft)',
                    border: `1px solid ${aiSuggestions.readiness_status === 'ready_to_submit' ? 'var(--fc-success)' :
                                 aiSuggestions.readiness_status === 'needs_minor_review' ? 'var(--fc-accent)' :
                                 aiSuggestions.readiness_status === 'missing_important_details' ? 'var(--fc-accent)' : 'var(--fc-error)'}`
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
                          border: '1px solid var(--fc-border)'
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

                  {/* P0-4: AI feedback widget */}
                  <Box sx={{ mt: 2, pt: 2, borderTop: '1px solid var(--fc-border)' }}>
                    <AIFeedbackWidget featureName="job-post-assistant" />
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
                {/* Finding 2: subtle auto-save indicator */}
                {savedIndicator && (
                  <Typography variant="caption" sx={{ color: 'success.main', fontSize: '0.8rem' }}>
                    ✓ {t('postJob.success.draftSaved')}
                  </Typography>
                )}
              </Box>
            )}
          </CardContent>
        </Card>

        {/* Draft Resume Banner — P2-19: role="alert", P2-59: "saved" not "unsaved" */}
        {draftBanner && showSelectionScreen && (
          <Card role="alert" aria-live="polite" sx={{
            mb: 3,
            background: 'linear-gradient(135deg, var(--fc-primary-soft) 0%, var(--fc-primary-soft) 100%)',
            border: '1px solid var(--fc-primary-soft)',
            borderRadius: 2,
            boxShadow: 'var(--fc-shadow-hover)'
          }}>
            <CardContent sx={{ p: 3, display: 'flex', alignItems: 'center', justifyContent: 'space-between', flexWrap: 'wrap', gap: 2 }}>
              <Box sx={{ display: 'flex', alignItems: 'center', gap: 2 }}>
                <Box sx={{
                  width: 40,
                  height: 40,
                  borderRadius: '50%',
                  background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center'
                }}>
                  <DescriptionIcon sx={{ fontSize: 24, color: 'var(--fc-text-on-primary)' }} aria-hidden="true" />
                </Box>
                <Box>
                  <Typography variant="subtitle1" sx={{ fontWeight: 600, color: 'var(--fc-primary)' }}>
                    {t('postJob.draftSaved')}
                  </Typography>
                  <Typography variant="body2" sx={{ color: 'var(--fc-primary)' }}>
                    {t('postJob.draftFrom')} {draftBanner.formattedDate}
                  </Typography>
                </Box>
              </Box>
              <Box sx={{ display: 'flex', gap: 2 }}>
                <Button
                  variant="contained"
                  onClick={() => resumeDraft(loadDraft())}
                  sx={{
                    background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))',
                    '&:hover': { background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary))' }
                  }}
                >
                  {t('postJob.resumeDraft')}
                </Button>
                <Button
                  variant="outlined"
                  onClick={() => {
                    // P2-38: Confirm before clearing draft
                    if (window.confirm('Are you sure you want to discard this draft? This action cannot be undone.')) {
                      clearDraft();
                    }
                  }}
                  sx={{
                    borderColor: 'var(--fc-primary)',
                    color: 'var(--fc-primary)',
                    '&:hover': { borderColor: 'var(--fc-primary)', background: 'var(--fc-primary-soft)' }
                  }}
                >
                  {t('postJob.discard')}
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
              <Typography variant="h5" sx={{ mb: 4, textAlign: 'center', color: 'var(--fc-primary)', fontWeight: 500 }}>
                {t('postJob.selectionPrompt')}
              </Typography>

              <Grid container spacing={4}>
                {/* Quick Link Post Option */}
                <Grid item xs={12} md={6}>
                  <Card
                    role="button"
                    tabIndex={0}
                    aria-label="Quick Link Post — provide a job title and external application link"
                    onClick={() => handleOptionSelect('link')}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter' || e.key === ' ') {
                        e.preventDefault();
                        handleOptionSelect('link');
                      }
                    }}
                    sx={{
                      cursor: 'pointer',
                      p: 4,
                      textAlign: 'center',
                      height: '100%',
                      outline: 'none',
                      transition: 'transform 0.2s, box-shadow 0.2s',
                      '&:hover': {
                        transform: 'translateY(-5px)',
                        boxShadow: '0 12px 40px rgba(0, 0, 0, 0.15)'
                      },
                      '&:focus-visible': {
                        outline: '2px solid var(--fc-primary)',
                        outlineOffset: '2px',
                      },
                      // P2-34: touch feedback for mobile
                      '&:active': {
                        transform: 'translateY(-2px) scale(0.98)',
                        boxShadow: '0 4px 16px rgba(0, 0, 0, 0.1)'
                      }
                    }}
                  >
                    <Avatar sx={{ width: 60, height: 60, mx: 'auto', mb: 2, bgcolor: 'var(--fc-primary)' }}>
                      <Typography variant="h5">1</Typography>
                    </Avatar>
                    <Typography variant="h6" gutterBottom>{t('postJob.quickLinkTitle')}</Typography>
                    <Divider sx={{ my: 2 }} />
                    <Typography color="text.secondary" sx={{ mb: 2 }}>
                      {t('postJob.quickLinkDesc')}
                    </Typography>
                    <Typography variant="body2" sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 1, mt: 2 }}>
                      <span>⏱️</span> {t('postJob.quickLinkTime')}
                    </Typography>
                  </Card>
                </Grid>

                {/* Full Form Post Option */}
                <Grid item xs={12} md={6}>
                  <Card
                    role="button"
                    tabIndex={0}
                    aria-label="Complete Job Form — detailed job posting with full information"
                    onClick={() => handleOptionSelect('form')}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter' || e.key === ' ') {
                        e.preventDefault();
                        handleOptionSelect('form');
                      }
                    }}
                    sx={{
                      cursor: 'pointer',
                      p: 4,
                      textAlign: 'center',
                      height: '100%',
                      outline: 'none',
                      transition: 'transform 0.2s, box-shadow 0.2s',
                      '&:hover': {
                        transform: 'translateY(-5px)',
                        boxShadow: '0 12px 40px rgba(0, 0, 0, 0.15)'
                      },
                      '&:focus-visible': {
                        outline: '2px solid var(--fc-primary)',
                        outlineOffset: '2px',
                      },
                      // P2-34: touch feedback for mobile
                      '&:active': {
                        transform: 'translateY(-2px) scale(0.98)',
                        boxShadow: '0 4px 16px rgba(0, 0, 0, 0.1)'
                      }
                    }}
                  >
                    <Avatar sx={{ width: 60, height: 60, mx: 'auto', mb: 2, bgcolor: 'var(--fc-primary)' }}>
                      <Typography variant="h5">2</Typography>
                    </Avatar>
                    <Typography variant="h6" gutterBottom>{t('postJob.fullFormTitle')}</Typography>
                    <Divider sx={{ my: 2 }} />
                    <Typography color="text.secondary" sx={{ mb: 2 }}>
                      {t('postJob.fullFormDesc')}
                    </Typography>
                    <Typography variant="body2" sx={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 1, mt: 2 }}>
                      <span>📝</span> {t('postJob.fullFormFeature')}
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
              <Stepper activeStep={activeStep} orientation={isMobile ? 'vertical' : 'horizontal'} alternativeLabel={!isMobile} sx={{
                '& .MuiStepLabel-root .Mui-completed': {
                  color: 'var(--fc-primary)'
                },
                '& .MuiStepLabel-root .Mui-active': {
                  color: 'var(--fc-primary-soft)'
                }
              }}>
                {steps.map((label, index) => (
                  <Step key={label}>
                    <StepLabel
                      aria-current={activeStep === index ? 'step' : undefined}
                      StepIconComponent={() => (
                        <Avatar
                          role="img"
                          aria-label={`Step ${index + 1}: ${label}${activeStep === index ? ' (current)' : activeStep > index ? ' (completed)' : ''}`}
                          sx={{
                            width: 32,
                            height: 32,
                            bgcolor: activeStep >= index ? 'var(--fc-primary)' : 'var(--fc-border)',
                            color: activeStep >= index ? 'var(--fc-text-on-primary)' : 'var(--fc-text-muted)'
                          }}
                        >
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
                    <Typography variant="h5" sx={{ mb: 1, fontWeight: 'bold', color: 'var(--fc-primary)' }}>
                      {t('postJob.quickLinkHeader')}
                    </Typography>
                    <Typography variant="body1" color="text.secondary">{t('postJob.quickLinkSubheader')}</Typography>
                    <Divider sx={{ my: 2 }} />
                  </Box>

                  <Grid container spacing={{ xs: 2, sm: 3 }}>
                    <Grid item xs={12}>
                      <div ref={(el) => fieldRefs.current.title = el}>
                        <TextField
                          required
                          fullWidth
                          name="title"
                          label="Job Title"
                          value={formData.title}
                          onChange={handleChange}
                          onBlur={handleBlur}
                          error={!!errors.title}
                          helperText={errors.title}
                          placeholder="e.g., Mechanical Engineer – Shipyard"
                          inputProps={{ 'aria-describedby': errors.title ? 'title-error' : undefined, maxLength: 200 }}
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
                          onBlur={handleBlur}
                          error={!!errors.company_name}
                          helperText={errors.company_name || 'Max 23 characters.'}
                          placeholder="e.g., Maersk Line"
                          inputProps={{ 'aria-describedby': errors.company_name ? 'company_name-error' : undefined, maxLength: 23 }}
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
                          onBlur={(e) => {
                            const normalized = normalizeUrl(e.target.value);
                            if (normalized !== e.target.value) {
                              setFormData(prev => ({ ...prev, application_url: normalized }));
                            }
                            handleBlur(e);
                          }}
                          error={!!errors.application_url}
                          helperText={errors.application_url}
                          inputProps={{ 'aria-describedby': errors.application_url ? 'application_url-error' : undefined, 'aria-required': true, maxLength: 2048 }}
                          InputProps={{ 'aria-required': true }}
                          FormHelperTextProps={{ id: 'application_url-error', 'aria-live': 'polite' }}
                        />
                      </div>
                    </Grid>
                    <Grid item xs={12}>
                      <Typography variant="subtitle1" gutterBottom>Company Logo (Optional)</Typography>
                      {/* P2-50: Drag-and-drop zone for logo upload */}
                      <Box
                        onDrop={handleLogoDrop}
                        onDragOver={handleLogoDragOver}
                        onDragLeave={handleLogoDragLeave}
                        sx={{
                          display: 'flex',
                          alignItems: 'center',
                          gap: 2,
                          p: 2,
                          border: logoDragOver ? '2px dashed var(--fc-primary)' : '2px dashed transparent',
                          borderRadius: 2,
                          background: logoDragOver ? 'var(--fc-primary-soft)' : 'transparent',
                          transition: 'all 0.2s'
                        }}
                      >
                        <Avatar
                          src={logoPreview || formData.logo_url || profile.logo_url || profile.avatar_url || ''}
                          alt="Company Logo Preview"
                          sx={{ width: 60, height: 60, border: '1px solid var(--fc-border)' }}
                        />
                        <Button variant="outlined" component="label" sx={{ minHeight: 48, px: 3, py: 1.5 }}>
                          Upload Company Logo
                          <input
                            type="file"
                            hidden
                            accept="image/png, image/jpeg, image/jpg, image/gif, image/webp"
                            onChange={handleLogoChange}
                            aria-label="Upload company logo image (PNG, JPG, GIF, SVG, or WebP, max 5 MB)"
                          />
                        </Button>
                        {logoPreview && (
                          <Button
                            size="small"
                            onClick={() => {
                              if (logoPreview && logoPreview.startsWith('blob:')) {
                                URL.revokeObjectURL(logoPreview);
                              }
                              setLogoFile(null);
                              setLogoPreview('');
                            }}
                          >
                            Remove
                          </Button>
                        )}
                      </Box>
                      <Typography variant="caption" color="text.secondary">
                        Upload a logo for this job post (max 5 MB). This logo is stored only on this job and is not linked to any company profile.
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
                          onBlur={handleBlur}
                          InputLabelProps={{ shrink: true }}
                          error={!!errors.deadline}
                          helperText={errors.deadline || 'Select a date at least 1 day from today.'}
                          inputProps={{ 'aria-describedby': errors.deadline ? 'deadline-error' : 'deadline-format', 'aria-required': true }}
                          InputProps={{ 'aria-required': true }}
                          FormHelperTextProps={{ id: errors.deadline ? 'deadline-error' : 'deadline-format', 'aria-live': 'polite' }}
                        />
                      </div>
                    </Grid>
                    <Grid item xs={12}>
                      <TextField
                        fullWidth
                        multiline
                        minRows={3}
                        maxRows={6}
                        name="description"
                        label="Summary (Optional)"
                        value={formData.description}
                        onChange={handleChange}
                        inputProps={{ maxLength: 5000 }}
                      />
                    </Grid>
                  </Grid>

                  <Box sx={{ display: 'flex', justifyContent: 'space-between', mt: 4, pt: 3, borderTop: '1px solid var(--fc-border)', position: { xs: 'sticky', sm: 'static' }, bottom: { xs: 0, sm: 'auto' }, background: { xs: 'rgba(255,255,255,0.95)', sm: 'transparent' }, backdropFilter: { xs: 'blur(8px)', sm: 'none' }, py: { xs: 2, sm: 0 }, zIndex: { xs: 10, sm: 'auto' } }}>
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
                      {t('postJob.backToOptions')}
                    </Button>

                    <Button
                      variant="contained"
                      type="submit"
                      disabled={isSubmitting || logoUploading}
                      aria-busy={isSubmitting || logoUploading}
                      aria-describedby="publish-helper"
                      size="large"
                      sx={{
                        px: 4,
                        py: 1.5,
                        borderRadius: 2,
                        textTransform: 'none',
                        fontSize: '1rem',
                        background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))',
                        '&:hover': {
                          background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary))'
                        }
                      }}
                    >
                      {isSubmitting ? (
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                          <CircularProgress size={20} color="inherit" aria-hidden="true" />
                          {t('postJob.publishing')}
                        </Box>
                      ) : (
                        t('postJob.quickLinkPublish')
                      )}
                    </Button>
                  </Box>
                </form>
              ) : (
                /* Full Job Post Form */
                <form
                  onSubmit={handleSubmit}
                  onKeyDown={(e) => {
                    // Allow Ctrl+Enter to submit the form
                    if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) {
                      return; // Let the form submit naturally
                    }
                    // Finding 14: Allow Enter in textareas (multiline fields)
                    const tag = e.target?.tagName?.toLowerCase();
                    const isMultiline = tag === 'textarea' || e.target?.getAttribute('multiline') === 'true';
                    if (isMultiline) return;
                    // Block plain Enter to prevent accidental submission from single-line text fields
                    if (e.key === 'Enter') {
                      e.preventDefault();
                    }
                  }}
                >
                  <Box sx={{ mb: 4 }}>
                    <Typography variant="h5" sx={{
                      mb: 1,
                      fontWeight: 'bold',
                      color: 'var(--fc-primary)',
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

                  <Box sx={{ display: 'flex', justifyContent: 'space-between', mt: 4, pt: 3, borderTop: '1px solid var(--fc-border)', position: { xs: 'sticky', sm: 'static' }, bottom: { xs: 0, sm: 'auto' }, background: { xs: 'rgba(255,255,255,0.95)', sm: 'transparent' }, backdropFilter: { xs: 'blur(8px)', sm: 'none' }, py: { xs: 2, sm: 0 }, zIndex: { xs: 10, sm: 'auto' } }}>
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
                      {activeStep === 0 ? t('postJob.backToOptions') : t('postJob.previous')}
                    </Button>

                    {activeStep === steps.length - 1 ? (
                      <Button
                        variant="contained"
                        type="submit"
                        name="publish"
                        disabled={isPublishDisabled || logoUploading}
                        aria-busy={isSubmitting || logoUploading}
                        aria-describedby="publish-helper"
                        size="large"
                        sx={{
                          px: 4,
                          py: 1.5,
                          borderRadius: 2,
                          textTransform: 'none',
                          fontSize: '1rem',
                          background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))',
                          '&:hover': {
                            background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary))'
                          }
                        }}
                      >
                        {isSubmitting ? (
                          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                            <CircularProgress size={20} color="inherit" aria-hidden="true" />
                            {t('postJob.publishing')}
                          </Box>
                        ) : (
                          t('postJob.fullFormPublish')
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
                          background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary-soft))',
                          '&:hover': {
                            background: 'linear-gradient(45deg, var(--fc-primary), var(--fc-primary))'
                          }
                        }}
                      >
                        {t('postJob.nextStep')}
                      </Button>
                    )}
                  </Box>
                </form>
              )}
            </CardContent>
          </Card>
        )}

        {/* P10: React Router navigation blocker dialog — prevents silent data loss on SPA navigation */}
        {blocker.state === 'blocked' && (
          <Card sx={{
            position: 'fixed',
            top: '50%',
            left: '50%',
            transform: 'translate(-50%, -50%)',
            zIndex: 1300,
            maxWidth: 480,
            width: '90%',
            background: 'var(--fc-surface)',
            border: '1px solid var(--fc-border)',
            borderRadius: 2,
            boxShadow: '0 8px 32px rgba(0, 0, 0, 0.2)'
          }}>
            <CardContent sx={{ p: 4, textAlign: 'center' }}>
              <Typography variant="h6" sx={{ mb: 2 }}>
                {t('postJob.navBlocker.title')}
              </Typography>
              <Typography variant="body2" color="text.secondary" sx={{ mb: 3 }}>
                {t('postJob.navBlocker.body')}
              </Typography>
              <Box sx={{ display: 'flex', gap: 2, justifyContent: 'center' }}>
                <Button
                  variant="outlined"
                  onClick={() => blocker.reset()}
                  sx={{ textTransform: 'none' }}
                >
                  {t('postJob.navBlocker.stay')}
                </Button>
                <Button
                  variant="contained"
                  color="error"
                  onClick={() => blocker.proceed()}
                  sx={{ textTransform: 'none' }}
                >
                  {t('postJob.navBlocker.leave')}
                </Button>
              </Box>
            </CardContent>
          </Card>
        )}
      </Box>
    </Box>
  );
};

export default PostJob;
