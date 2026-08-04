import logger from '../../utils/logger';
import React, { useState, useEffect } from 'react';
import Logo from '../common/Logo';
import { Link, useNavigate } from 'react-router-dom';
import { EyeIcon, EyeSlashIcon, CheckIcon } from '@heroicons/react/24/outline';
import {
  checkRegistrationIdentity,
  signUpUser,
  getCurrentUser,
  getAuthSession,
  refreshAuthSession,
  signOutAuth,
  getProfileById,
  upsertProfile,
} from '../../api/auth';
import { saveProfileSocialLinks } from '../../services/socialLinks';
import { sendWelcomeEmail } from '../../utils/emailService';
import { useAuth } from '../../contexts/AuthContext';
import toast from 'react-hot-toast';
import { getFriendlyErrorMessage } from '../../utils/errors';
import { isRole } from '../../utils/roleIdentity';
import { COUNTRY_CODE_OPTIONS, getCountryByCode } from '../../constants/countryCodes';
import { validatePassword, checkPasswordBreach } from '../../utils/passwordPolicy';
import AuthLayout from './AuthLayout';
import './authV2.css';
// Removed DegreeComboBox and DepartmentInput imports - using simple <select> dropdowns backed by Supabase views
import DegreeSelect from '../academics/DegreeSelect';
import DepartmentSelect from '../academics/DepartmentSelect';
import { useAcademicsCatalog } from '../../hooks/useAcademicsCatalog';
import {
  validateBatchYear,
  getProfileYearWriteFields
} from '../../utils/batchYear';

const EnhancedRegister = () => {
  const navigate = useNavigate();
  const { refreshProfile } = useAuth();
  const BANNER_DURATION_MS = 2500;                // 2–3s
  const REDIRECT_AFTER_REGISTER = '/';            // change to '/home' if you want
  const [showCompletionBanner, setShowCompletionBanner] = useState(false);

  // Shared academics catalog (degrees + grouped departments)
  const { isValidDegree, isValidDepartmentFor, loading: catalogLoading } = useAcademicsCatalog();
  const [currentStep, setCurrentStep] = useState(1);
  const [formData, setFormData] = useState({
    firstName: '',
    lastName: '',
    email: '',
    password: '',
    confirmPassword: '',
    phone: '',
    primaryRole: '', // alumni, student, employer
    graduationYear: '',
    expectedGraduationYear: '',
    degree_code: '',      // canonical degree code
    department_id: '',    // UUID from departments.id
    studentId: '',
    companyName: '',
    jobTitle: '',
    companySize: '',
    industry: '',
    linkedinProfile: '',
    facebookId: '',
    websiteUrl: '',
    companyWebsite: '',
    interestedInMentorship: false,
    mentorshipRole: '', // mentor, mentee, both
    experienceYears: '',
    skills: [],
    interests: [],
    mentorshipGoals: '',
    currentLocation: '',
    bio: '',
    dateOfBirth: '', // P1-SEC: DOB for age verification (GDPR Art. 8 / DPDP Sec. 9)
    agreeToTerms: false,
    confirmAge: false, // Age verification — must be 18+
    agreeToMentorship: false, // Specific to mentorship section
    // P0-6: Parental consent for minors (DPDP Act Section 9)
    parentName: '',
    parentEmail: '',
    parentPhone: '',
    parentConsent: false,
  });

  const [showPassword, setShowPassword] = useState(false);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [errors, setErrors] = useState({
    emailTouched: false  // Track if email field has been blurred
  });
  const [error, setError] = useState(''); // For general form errors or success messages
  const [showSuccessModal] = useState(false);
  const [roles, setRoles] = useState([]);
  const [phoneCountryCode, setPhoneCountryCode] = useState('+91');
  const [phoneLocal, setPhoneLocal] = useState('');
  const STORAGE_KEY = 'onboarding_registration_v1';

  const SAFE_PROFILE_FIELDS = [
    'id',
    'email',
    'first_name',
    'last_name',
    'phone',
    'avatar_url',
    'location',
    'graduation_year',
    'degree_code',
    'department_id',
    'expected_graduation_year',
    'student_id',
    'company_name',
    'current_job_title',
    'industry',
    'company_size',
    'company_website',
    'role',
    // Optional profile fields that have dedicated columns and are editable in Profile Settings
    'about',
    'experience',
    'skills',
    'interests',
    // Social links stored directly in profiles table
    'linkedin_url',
    'facebook_id',
    'website',
  ];

  // eslint-disable-next-line no-unused-vars
  const pickSafeProfileFields = (src) => {
    const out = {};
    for (const k of SAFE_PROFILE_FIELDS) if (k in src && src[k] !== undefined) out[k] = src[k];
    return out;
  };

  const normalizeHttpsUrl = (raw) => {
    if (!raw) return null;
    let v = String(raw).trim();
    if (!v) return null;
    if (/^http:\/\//i.test(v)) v = v.replace(/^http:\/\//i, 'https://');
    if (!/^https?:\/\//i.test(v)) v = `https://${v}`;
    return v;
  };

  const normalizePhoneForDb = (raw) => {
    if (!raw) return null;
    let v = String(raw).trim();
    if (!v) return null;

    v = v.replace(/[^0-9+]/g, '');

    if (v.includes('+')) {
      const plusIndex = v.indexOf('+');
      v = '+' + v.slice(plusIndex + 1).replace(/\+/g, '');
    } else {
      v = `+${v}`;
    }

    if (!/^\+[1-9][0-9]{6,14}$/.test(v)) {
      return null;
    }

    return v;
  };

  const isValidHttpsUrl = (v) => {
    if (!v) return true;
    try {
      const u = new URL(v);
      return u.protocol === 'https:' && !!u.hostname;
    } catch {
      return false;
    }
  };

  // Set roles for dropdown
  useEffect(() => {
    setRoles([
      { name: 'alumni', description: 'Alumni' },
      { name: 'student', description: 'Student' },
      { name: 'employer', description: 'Employer' },
    ]);
  }, []);

  // Degree program options (consolidated exact set provided)
  // Use canonical code/label pairs from hooks instead of free-text list

  // eslint-disable-next-line no-unused-vars
  const skillOptions = [
    'Engineering', 'Architecture', 'Operations', 'Management',
    'Offshore Engineering', 'Law', 'Logistics & Supply Chain', 'Project Management',
    'Leadership & Management', 'Business Development', 'Technical Sales & Marketing', 'Research & Development',
    'Operations', 'Broking', 'Surveying', 'HSEQ',
  ];

  // eslint-disable-next-line no-unused-vars
  const interestOptions = [
    'Career Advancement', 'Technical Skill Development', 'Leadership & Management Skills', 'Business & Entrepreneurship',
    'Networking Opportunities', 'Industry Trends & Insights', 'Further Education & Certifications', 'Innovation & Technology',
    'Sustainability', 'Policy & Regulation', 'Personal Development', 'International Markets',
  ];

  // Degree/Department catalogs are provided by useAcademicsCatalog via the reusable selects

  // Restore persisted onboarding state from localStorage and honor explicit step query
  useEffect(() => {
    try {
      let targetStep = 1;
      // P2-SEC: Read from sessionStorage (matches write change)
      const raw = sessionStorage.getItem(STORAGE_KEY);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && typeof parsed === 'object') {
          if (parsed.formData && typeof parsed.formData === 'object') {
            setFormData(prev => ({ ...prev, ...parsed.formData }));
          }
          if (parsed.currentStep && [1, 2].includes(parsed.currentStep)) {
            targetStep = parsed.currentStep;
          }
        }
      }

      try {
        const params = new URLSearchParams(window.location.search || '');
        const stepParam = parseInt(params.get('step') || '', 10);
        if (stepParam === 2) {
          targetStep = 2;
        }
      } catch (_) {
        // Ignore URL parsing errors
      }

      setCurrentStep(targetStep);
    } catch (e) {
      logger.warn('Failed to restore onboarding state:', e);
      // Clear corrupted state and fall back to defaults
      try { sessionStorage.removeItem(STORAGE_KEY); } catch (_) { /* ignore */ }
    }
  }, []);

  // Persist onboarding state to localStorage (PII-safe: exclude password, email, phone)
  useEffect(() => {
    try {
      const { password, email, phone, ...safeFormData } = formData;
      // P2-SEC: Use sessionStorage instead of localStorage — cleared on tab close, reduces XSS exposure
      sessionStorage.setItem(STORAGE_KEY, JSON.stringify({ formData: safeFormData, currentStep }));
    } catch (e) {
      // Ignore write errors (e.g., storage full)
    }
  }, [formData, currentStep]);

  // Warn on unsaved changes if navigating away
  useEffect(() => {
    const isDirty = () => {
      // Consider the form dirty if any input has a value or any array has length
      const { firstName, lastName, email, password, phone, primaryRole, graduationYear, expectedGraduationYear, degreeCode, departmentId, studentId, companyName, jobTitle, linkedinProfile, facebookId, websiteUrl, bio } = formData;
      return [firstName, lastName, email, password, phone, primaryRole, graduationYear, expectedGraduationYear, degreeCode, departmentId, studentId, companyName, jobTitle, linkedinProfile, facebookId, websiteUrl, bio].some(v => (Array.isArray(v) ? v.length > 0 : (v && String(v).trim() !== '')));
    };
    const beforeUnload = (e) => {
      if (!showSuccessModal && !showCompletionBanner && isDirty()) {
        e.preventDefault();
        e.returnValue = '';
      }
    };
    window.addEventListener('beforeunload', beforeUnload);
    return () => window.removeEventListener('beforeunload', beforeUnload);
  }, [formData, showSuccessModal, showCompletionBanner]);

  // Reset mentorship role when primaryRole changes to ensure compatibility
  useEffect(() => {
    if (formData.mentorshipRole) {
      // Define which mentorship roles are valid for each primary role
      const validRoles = {
        'alumni': ['mentor', 'mentee', 'both'],
        'employer': ['mentor', 'mentee', 'both'],
        'student': ['mentee']
      };

      const validForCurrentRole = validRoles[formData.primaryRole] || [];

      // If current mentorship role is not valid for selected primary role, reset it
      if (!validForCurrentRole.includes(formData.mentorshipRole)) {
        setFormData(prev => ({
          ...prev,
          mentorshipRole: ''
        }));
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [formData.primaryRole]); // intentionally omitting formData.mentorshipRole — only reading .primaryRole

  const handleBlur = (e) => {
    const { name, value } = e.target;

    if (name === 'email') {
      const email = value.toLowerCase().trim();
      setErrors(prev => ({ ...prev, emailTouched: true }));

      if (!email) {
        setErrors(prev => ({
          ...prev,
          [name]: 'Email is required.'
        }));
      } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        setErrors(prev => ({
          ...prev,
          [name]: 'Please enter a valid email address (e.g., example@domain.com)'
        }));
      } else if (/\.co$/.test(email)) {
        setErrors(prev => ({
          ...prev,
          [name]: '".co" domains are not accepted - did you mean ".com"?'
        }));
      } else if (email !== value) {
        setErrors(prev => ({
          ...prev,
          [name]: 'Email will be saved in lowercase format'
        }));
      } else if (errors[name]) {
        // Clear any existing error if the input is now valid
        setErrors(prev => {
          const newErrors = { ...prev };
          delete newErrors[name];
          return newErrors;
        });
      }
    }
  };

  const handleChange = (e) => {
    const { name, value, type, checked } = e.target;

    let processedValue = value;

    // Handle special validation cases
    if (name === 'firstName' || name === 'lastName') {
      // Only allow letters and spaces, no numbers or special characters
      processedValue = value.replace(/[^A-Za-z ]/g, '');

      if (processedValue !== value) {
        setErrors(prev => ({
          ...prev,
          [name]: 'Only letters and spaces are allowed.'
        }));
      } else if (errors[name]) {
        setErrors(prev => ({ ...prev, [name]: '' }));
      }
    } else if (name === 'email') {
      // Convert email to lowercase for consistency
      processedValue = value.toLowerCase();

      // Only show case warning if the user has finished typing (on blur)
      if (value !== value.toLowerCase() && errors.emailTouched) {
        setErrors(prev => ({
          ...prev,
          [name]: 'Email will be saved in lowercase format'
        }));
      } else if (errors.emailTouched) {
        // Only validate format if the field has been touched (on blur)
        const email = processedValue.trim();
        if (!email) {
          setErrors(prev => ({
            ...prev,
            [name]: 'Email is required.'
          }));
        } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
          setErrors(prev => ({
            ...prev,
            [name]: 'Please enter a valid email address (e.g., example@domain.com)'
          }));
        } else if (/\.co$/.test(email)) {
          setErrors(prev => ({
            ...prev,
            [name]: '".co" domains are not accepted - did you mean ".com"?'
          }));
        } else if (errors[name]) {
          // Clear any existing error if the input is now valid
          setErrors(prev => {
            const newErrors = { ...prev };
            delete newErrors[name];
            return newErrors;
          });
        }
      }
    } else if (name === 'primaryRole') {
      // When primary role changes, we may need to reset mentorship role
      // This is handled in the useEffect hook, but we should clear errors
      setErrors(prev => {
        const newErrors = {...prev};
        delete newErrors.mentorshipRole;
        return newErrors;
      });
    } else if (name === 'degree_code') {
      // When the degree changes, clear department_id so user must re-pick
      setFormData(prev => ({ ...prev, degree_code: processedValue, department_id: '' }));
      if (errors.degree_code) setErrors(prev => ({ ...prev, degree_code: '' }));
      if (errors.department_id) setErrors(prev => ({ ...prev, department_id: '' }));
      return;
    } else if (name === 'department_id') {
      if (errors.department_id) setErrors(prev => ({ ...prev, department_id: '' }));
    }

    setFormData((prev) => ({
      ...prev,
      [name]: type === 'checkbox' ? checked : processedValue,
    }));

    // Clear specific error when user starts typing/changing value and input is valid
    if (errors[name] && processedValue === value) {
      setErrors((prev) => ({ ...prev, [name]: '' }));
    }
  };

  // Prevent unintended form submission via Enter key across steps
  const handleFormKeyDown = (e) => {
    if (e.key === 'Enter') {
      const tag = (e.target?.tagName || '').toLowerCase();
      const isTextarea = tag === 'textarea';
      const isButtonOrLink = tag === 'button' || tag === 'a';
      if (!isTextarea && !isButtonOrLink) {
        e.preventDefault();
      }
    }
  };

  // eslint-disable-next-line no-unused-vars
  const handleSkillToggle = (skill) => {
    setFormData((prev) => ({
      ...prev,
      skills: prev.skills.includes(skill)
        ? prev.skills.filter((s) => s !== skill)
        : [...prev.skills, skill],
    }));
    if (errors.skills) {
      setErrors((prev) => ({ ...prev, skills: '' }));
    }
  };

  const [customSkill, setCustomSkill] = useState('');

  // eslint-disable-next-line no-unused-vars
  const handleCustomSkillChange = (e) => {
    setCustomSkill(e.target.value);
  };

  // eslint-disable-next-line no-unused-vars
  const handleCustomSkillAdd = () => {
    if (customSkill.trim()) {
      // Split by comma and/or space and filter out empty items
      const newSkills = customSkill.split(/[,\s]+/).filter(skill => skill.trim());

      // Add each new skill if not already included and if under the 5-skill limit
      setFormData(prev => {
        const updatedSkills = [...prev.skills];

        for (const skill of newSkills) {
          if (!updatedSkills.includes(skill) && updatedSkills.length < 5) {
            updatedSkills.push(skill);
          }
        }

        return {
          ...prev,
          skills: updatedSkills
        };
      });

      // Clear input after adding
      setCustomSkill('');

      if (errors.skills) {
        setErrors((prev) => ({ ...prev, skills: '' }));
      }
    }
  };

  // eslint-disable-next-line no-unused-vars
  const handleInterestToggle = (interest) => {
    setFormData((prev) => ({
      ...prev,
      interests: prev.interests.includes(interest)
        ? prev.interests.filter((i) => i !== interest)
        : [...prev.interests, interest],
    }));
  };

  const validateStep = async (stepToValidate) => {
    const newErrors = {};

    // Step 1: Basic info validation
    if (stepToValidate === 1) {
      // Name validations
      if (!formData.firstName.trim()) {
        newErrors.firstName = 'First name is required.';
      } else if (!/^[A-Za-z ]+$/.test(formData.firstName)) {
        newErrors.firstName = 'First name must contain only letters and spaces.';
      }

      if (!formData.lastName.trim()) {
        newErrors.lastName = 'Last name is required.';
      } else if (!/^[A-Za-z ]+$/.test(formData.lastName)) {
        newErrors.lastName = 'Last name must contain only letters and spaces.';
      }

      // Email validations
      if (!formData.email.trim()) {
        newErrors.email = 'Email is required.';
      } else if (!/\S+@\S+\.\S+/.test(formData.email)) {
        newErrors.email = 'Email address is invalid.';
      } else if (/\.co$/i.test(formData.email)) {
        newErrors.email = '".co" domains are not accepted. Please use a ".com" or other valid domain.';
      } else if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(formData.email)) {
        newErrors.email = 'Please enter a valid email address with a proper domain (e.g., example@domain.com)';
      } else if (formData.email !== formData.email.toLowerCase()) {
        // This is a safety check - the handleChange should already convert to lowercase
        newErrors.email = 'Email must be in lowercase format.';
      }

      // Password validations
      if (!formData.password) {
        newErrors.password = 'Password is required.';
      } else {
        const policy = validatePassword(formData.password, formData.email);
        if (!policy.ok) {
          newErrors.password = policy.message;
        } else {
          // Check if password has been found in known data breaches
          const breach = await checkPasswordBreach(formData.password);
          if (breach.breached) {
            newErrors.password = `This password has been found in ${breach.count.toLocaleString()} known data breaches. Please choose a different password.`;
          }
        }
      }
      if (formData.password !== formData.confirmPassword) {
        newErrors.confirmPassword = 'Passwords do not match.';
      }

      // Role and phone validations (phone is required)
      if (!formData.primaryRole) newErrors.primaryRole = 'Please select your primary role.';
      if (!formData.phone || !formData.phone.trim()) {
        newErrors.phone = 'Phone number is required.';
      } else {
        const normalized = normalizePhoneForDb(formData.phone);
        if (!normalized) {
          newErrors.phone = 'Phone must be in international format, e.g. +911234567890 (7-15 digits).';
        } else {
          // Per-country local length validation (best-effort, does not affect DB format)
          const codeMatch = normalized.match(/^(\+\d{1,4})/);
          const code = codeMatch ? codeMatch[1] : null;
          const meta = code ? getCountryByCode(code) : null;
          if (meta && (meta.localMin || meta.localMax)) {
            const digitsOnly = normalized.replace(/[^0-9]/g, '');
            const codeDigits = code.replace(/[^0-9]/g, '');
            const localDigits = digitsOnly.startsWith(codeDigits)
              ? digitsOnly.slice(codeDigits.length)
              : digitsOnly;
            const len = localDigits.length;
            if ((meta.localMin && len < meta.localMin) || (meta.localMax && len > meta.localMax)) {
              newErrors.phone = `Phone length looks off for ${meta.name}. Expected ${meta.localMin === meta.localMax ? meta.localMin : `${meta.localMin}-${meta.localMax}`} digits after the country code.`;
            }
          }
        }
      }
    }

    // Step 2: Role-specific details validation + Terms acceptance
    else if (stepToValidate === 2) {
      // Role-specific required fields to eliminate onboarding
      if (formData.primaryRole === 'alumni') {
        // Use centralized validation
        const yearValidation = validateBatchYear(formData.graduationYear, 'alumni');
        if (!yearValidation.isValid) {
          newErrors.graduationYear = yearValidation.error;
        }
        if (!formData.degree_code) {
          newErrors.degree_code = 'Please select your degree.';
        }
        if (!formData.department_id) {
          newErrors.department_id = 'Please select your department.';
        }
        if (!formData.companyName?.trim()) {
          newErrors.companyName = 'Current company is required.';
        }
        if (!formData.jobTitle?.trim()) {
          newErrors.jobTitle = 'Current position is required.';
        }
        if (!formData.currentLocation?.trim()) {
          newErrors.currentLocation = 'Location is required.';
        }
      }
      if (formData.primaryRole === 'student') {
        // Use centralized validation
        const yearValidation = validateBatchYear(formData.expectedGraduationYear, 'student');
        if (!yearValidation.isValid) {
          newErrors.expectedGraduationYear = yearValidation.error;
        }
        if (!formData.degree_code) {
          newErrors.degree_code = 'Please select your degree.';
        }
        if (!formData.department_id) {
          newErrors.department_id = 'Please select your department.';
        }
      }
      // Optional fields: LinkedIn / Facebook / Website are now free-text except basic https check for website
      if (formData.websiteUrl) {
        const normalized = normalizeHttpsUrl(formData.websiteUrl);
        if (!isValidHttpsUrl(normalized)) {
          newErrors.websiteUrl = 'Please enter a valid website (https).';
        }
      }

      if (!formData.agreeToTerms) newErrors.agreeToTerms = 'You must agree to the Terms of Service and Privacy Policy';
      // P1-SEC: DOB-based age verification instead of checkbox-only
      if (!formData.dateOfBirth) {
        newErrors.dateOfBirth = 'Date of birth is required for age verification';
      } else {
        const dob = new Date(formData.dateOfBirth);
        const today = new Date();
        const age = today.getFullYear() - dob.getFullYear();
        const monthDiff = today.getMonth() - dob.getMonth();
        const actualAge = monthDiff < 0 || (monthDiff === 0 && today.getDate() < dob.getDate()) ? age - 1 : age;
        if (dob > today) {
          newErrors.dateOfBirth = 'Date of birth cannot be in the future';
        } else if (dob.getFullYear() < 1900) {
          newErrors.dateOfBirth = 'Please enter a valid date of birth';
        } else if (actualAge < 18) {
          // P0-6: Do not block minors — require parental consent fields (DPDP Act Section 9)
          if (!formData.parentName || !formData.parentName.trim()) {
            newErrors.parentName = 'Parent/guardian full name is required for minors.';
          }
          if (!formData.parentEmail || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(formData.parentEmail.trim())) {
            newErrors.parentEmail = 'A valid parent/guardian email is required for minors.';
          }
          if (!formData.parentPhone || formData.parentPhone.replace(/[^0-9]/g, '').length < 7) {
            newErrors.parentPhone = 'Parent/guardian phone number is required for minors.';
          }
          if (!formData.parentConsent) {
            newErrors.parentConsent = 'Parental consent is required to register as a minor.';
          }
        }
      }
      // P0-6: confirmAge only required for adults (18+); minors use parental consent instead
      if (formData.dateOfBirth) {
        const dobCA = new Date(formData.dateOfBirth);
        const todayCA = new Date();
        const ageCA = todayCA.getFullYear() - dobCA.getFullYear();
        const mDiffCA = todayCA.getMonth() - dobCA.getMonth();
        const actualAgeCA = mDiffCA < 0 || (mDiffCA === 0 && todayCA.getDate() < dobCA.getDate()) ? ageCA - 1 : ageCA;
        if (actualAgeCA >= 18 && !formData.confirmAge) {
          newErrors.confirmAge = 'You must confirm that you are at least 18 years old';
        }
      } else if (!formData.confirmAge) {
        newErrors.confirmAge = 'You must confirm that you are at least 18 years old';
      }
    }

    setErrors(newErrors);
    const errorKeys = Object.keys(newErrors);
    const ok = errorKeys.length === 0;
    if (!ok) {
      const count = errorKeys.length;
      // If only the password is invalid, surface a clear password-specific message
      if (count === 1 && errorKeys[0] === 'password' && newErrors.password) {
        toast.error(newErrors.password || 'Password must be at least 12 characters long.');
      } else {
        toast.error(`${count} field${count > 1 ? 's are' : ' is'} required or invalid. Please fix and try again.`);
      }
    }
    return ok;
  };

  const handleNext = async () => {
    // First run local validation for the current step
    if (!(await validateStep(currentStep))) return;

    // On Step 1, proactively check for existing email/phone in profiles
    if (currentStep === 1) {
      const email = formData.email.trim().toLowerCase();
      const normalizedPhone = normalizePhoneForDb(formData.phone);

      try {
        const data = await checkRegistrationIdentity(email, normalizedPhone);

        if (error) {
          logger.error('registration_check_identity RPC error:', error.message || error);
        } else if (data) {
          const emailTaken = !!data.email_taken;
          const phoneTaken = !!data.phone_taken;

          if (emailTaken || phoneTaken) {
            setErrors(prev => ({
              ...prev,
              ...(emailTaken
                ? { email: 'This email address is already registered. Please log in instead.' }
                : {}),
              ...(phoneTaken
                ? { phone: 'This phone number is already registered to a different user. Please log in or use another number.' }
                : {}),
            }));

            const parts = [];
            if (emailTaken) parts.push('email');
            if (phoneTaken) parts.push('phone number');
            const label = parts.join(' and ');

            toast.error(
              `The ${label} you entered is already registered to another user. Please log in or use different details.`
            );
            return; // Do not advance to Step 2
          }
        }
      } catch (err) {
        logger.error('registration_check_identity unexpected error:', err?.message || err);
        // In case of RPC failure, fall through; backend unique constraints still enforce safety
      }
    }

    // Either not Step 1 or identity pre-check passed → advance
    setCurrentStep(currentStep + 1);
    setError(''); // Clear general error message when moving to next step
  };

  const handlePrevious = () => {
    // Keep the form data when going back a step
    setCurrentStep(currentStep - 1);
    setError(''); // Clear general error message when moving to previous step
  };


  const handleSubmit = async (e) => {
    e.preventDefault();
    if (isSubmitting) return; // Prevent double-submit

    if (!(await validateStep(2))) {
      setError('Please resolve the highlighted fields (make sure to accept Terms) and try again.');
      return;
    }

    // Determine selected role up front
    const selectedRole = isRole(formData.primaryRole) ? formData.primaryRole : 'alumni';

    if (process.env.NODE_ENV === 'development') {
      // eslint-disable-next-line no-console
      if (selectedRole === 'alumni' || selectedRole === 'student') {
        logger.debug('[Register] Submitting with degree_code:', formData.degree_code, 'department_id:', formData.department_id);
      }
    }

    setIsSubmitting(true);
    setError('');

    let didSignUp = false;

    try {
      // Debug: surface submit start in console for easier tracing
      // eslint-disable-next-line no-console
      logger.log('[Register] Submitting signup request...');

      // DB-driven validation for non-employer roles
      const isEmployer = selectedRole === 'employer';
      if (!isEmployer && catalogLoading) {
        toast.error('Degree data is still loading. Please wait and try again.');
        setIsSubmitting(false);
        return;
      }
      if (!isEmployer) {
        if (!isValidDegree(formData.degree_code)) {
          toast.error('Select a valid Degree');
          setIsSubmitting(false);
          return;
        }
        if (!isValidDepartmentFor(formData.degree_code, formData.department_id)) {
          toast.error('Select a valid Department');
          setIsSubmitting(false);
          return;
        }
      }

      // Stage-2 payload mapped to profile columns (avatar omitted intentionally)
      // Use centralized helper to determine which year fields to write
      const yearValue = selectedRole === 'student'
        ? formData.expectedGraduationYear
        : formData.graduationYear;
      const yearFields = getProfileYearWriteFields(selectedRole, yearValue);

      const stage2 = {
        first_name: formData.firstName.trim(),
        last_name: formData.lastName.trim(),
        phone: normalizePhoneForDb(formData.phone),
        ...yearFields, // Apply graduation_year and/or expected_graduation_year
        degree_code: (selectedRole === 'alumni' || selectedRole === 'student') ? (formData.degree_code || null) : null,
        department_id: (selectedRole === 'alumni' || selectedRole === 'student') ? (formData.department_id || null) : null,
        company_name: formData.companyName?.trim() || null,
        current_job_title: formData.jobTitle?.trim() || null,
        location: formData.currentLocation?.trim() || null,
        role: selectedRole,
      };

      if (selectedRole === 'student') {
        stage2.student_id = formData.studentId?.trim() || null;
      }
      if (selectedRole === 'employer') {
        stage2.industry = formData.industry?.trim() || null;
        stage2.company_size = formData.companySize || null;
        stage2.company_website = formData.companyWebsite?.trim() || null;
      }
      // Optional fields: send through auth metadata so server-side trigger can persist them
      stage2.about = formData.bio?.trim() || null;
      stage2.linkedin_url = formData.linkedinProfile?.trim() || null;
      stage2.facebook_id = formData.facebookId?.trim() || null;
      stage2.website = formData.websiteUrl?.trim() || null;

      // P0-6: Parental consent for minors (DPDP Act Section 9) — stored in user_metadata
      if (formData.dateOfBirth) {
        const dob = new Date(formData.dateOfBirth);
        const today = new Date();
        const age = today.getFullYear() - dob.getFullYear();
        const monthDiff = today.getMonth() - dob.getMonth();
        const actualAge = monthDiff < 0 || (monthDiff === 0 && today.getDate() < dob.getDate()) ? age - 1 : age;
        if (actualAge < 18 && formData.parentConsent && formData.parentName && formData.parentEmail) {
          stage2.parental_consent = {
            parent_name: formData.parentName.trim(),
            parent_email: formData.parentEmail.trim().toLowerCase(),
            parent_phone: normalizePhoneForDb(formData.parentPhone) || formData.parentPhone.trim(),
            consented_at: new Date().toISOString(),
            consent_given: true,
          };
        }
      }

      logger.log('[Register] Starting signup process');
      // P0 fix: AbortController timeout — prevent indefinite hang on slow network
      const signupController = new AbortController();
      const signupTimeout = setTimeout(() => signupController.abort(), 30000);
      let signUpData;
      try {
        signUpData = await signUpUser(
          formData.email.trim().toLowerCase(),
          formData.password,
          {
            data: stage2,
            emailRedirectTo: `${window.location.origin}/auth/callback`,
            options: { abortSignal: signupController.signal },
          }
        );
      } catch (signupErr) {
        if (signupErr.name === 'AbortError') {
          throw new Error('Registration timed out. Please check your connection and try again.');
        }
        throw signupErr;
      } finally {
        clearTimeout(signupTimeout);
      }

      didSignUp = true;

      const signupUser = signUpData?.user;
      if (!signupUser?.id) {
        throw new Error('Signup succeeded but no user ID returned. Please try again.');
      }
      const userId = signupUser.id;

      // Try to hydrate the session/user; if confirmation required, user may be null
      const hydratedUser = await getCurrentUser();

      try { sessionStorage.removeItem(STORAGE_KEY); } catch (e) { /* ignore */ }

      // eslint-disable-next-line no-unused-vars
      const isAlumni = selectedRole === 'alumni';
      // eslint-disable-next-line no-unused-vars
      const isStudent = selectedRole === 'student';
      // eslint-disable-next-line no-unused-vars
      const isEmployerRole = selectedRole === 'employer';

      // ── SESSION PRESENT (mailer_autoconfirm = true / email confirmation OFF) ──
      if (hydratedUser?.id) {
        // The on_auth_user_created trigger should have created the profile row
        // from raw_user_meta_data. Do a lightweight refresh to warm the cache.
        await refreshProfile(userId).catch(() => undefined);

        // Fallback: if the trigger didn't create a profile (e.g., trigger was
        // missing or errored), upsert a minimal profile row from the client.
        // RLS allows a user to insert their own profile row.
        try {
          const existingProfile = await getProfileById(userId);

          if (!existingProfile) {
            logger.warn('[Register] Profile row missing after signup — upserting from client as fallback');
            const yearFields = getProfileYearWriteFields(selectedRole, formData.graduationYear || formData.expectedGraduationYear);
            await upsertProfile({
              id: userId,
              email: formData.email.trim().toLowerCase(),
              first_name: formData.firstName.trim(),
              last_name: formData.lastName.trim(),
              phone: normalizePhoneForDb(formData.phone),
              role: selectedRole,
              // P1-SEC: Pass DOB for age verification (GDPR Art. 8 / DPDP Sec. 9)
              date_of_birth: formData.dateOfBirth || null,
              ...yearFields,
              degree_code: (selectedRole === 'alumni' || selectedRole === 'student') ? (formData.degree_code || null) : null,
              department_id: (selectedRole === 'alumni' || selectedRole === 'student') ? (formData.department_id || null) : null,
              company_name: formData.companyName?.trim() || null,
              current_job_title: formData.jobTitle?.trim() || null,
              location: formData.currentLocation?.trim() || null,
              ...(selectedRole === 'student' ? { student_id: formData.studentId?.trim() || null } : {}),
              ...(selectedRole === 'employer' ? {
                industry: formData.industry?.trim() || null,
                company_size: formData.companySize || null,
                company_website: formData.companyWebsite?.trim() || null,
              } : {}),
            });
            logger.log('[Register] Client profile upsert fallback succeeded');
            await refreshProfile(userId).catch(() => undefined);
          }
        } catch (profileCheckErr) {
          logger.warn('[Register] Profile existence check failed:', profileCheckErr);
        }

        // Send welcome email (non-fatal)
        try {
          logger.log('[Register] Sending welcome email');
          const welcomeResult = await sendWelcomeEmail({
            email: formData.email.trim().toLowerCase(),
            first_name: formData.firstName.trim(),
          });
          if (welcomeResult.success) {
            logger.log('[Register] Welcome email sent successfully');
          } else {
            logger.warn('[Register] Welcome email failed:', welcomeResult.error);
          }
        } catch (e) {
          logger.warn('[Register] Welcome email exception (non-fatal):', e);
        }

        // Seed social_links with optional URLs
        try {
          await saveProfileSocialLinks(userId, {
            linkedin: formData.linkedinProfile || null,
            facebook: formData.facebookId || null,
            website: formData.websiteUrl || null,
          });
        } catch (e) {
          logger.warn('Failed to seed social links during registration:', e);
        }

        // Ensure server-side role is set and JWT refreshed
        try {
          const endpoint = process.env.REACT_APP_SUPABASE_URL
            ? `${process.env.REACT_APP_SUPABASE_URL}/functions/v1/set-role`
            : '/functions/v1/set-role';
          const { session } = await getAuthSession();
          await fetch(endpoint, {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              ...(session?.access_token ? { 'Authorization': `Bearer ${session.access_token}` } : {}),
              ...(process.env.REACT_APP_SUPABASE_KEY ? { 'apikey': process.env.REACT_APP_SUPABASE_KEY } : {}),
            },
            body: JSON.stringify({ role: selectedRole }),
          }).catch(() => undefined);
          await refreshAuthSession().catch(() => undefined);
        } catch (_) { /* ignore */ }

        setShowCompletionBanner(true);
        setTimeout(() => {
          navigate(REDIRECT_AFTER_REGISTER, { replace: true });
        }, BANNER_DURATION_MS);
        return;
      }

      // ── NO SESSION (mailer_autoconfirm = false / email confirmation ON) ──
      // The on_auth_user_created trigger should have created the profile row
      // from raw_user_meta_data. No frontend upsert is attempted because there
      // is no active session and RLS would block it. If the trigger fails here,
      // the user will need to contact support or re-register.
      toast.success('Account created. Please check your email to verify your account.');
      navigate('/verify-email', {
        replace: true,
        state: { email: formData.email.trim().toLowerCase() }
      });
      return;

    } catch (err) {
      // eslint-disable-next-line no-console
      logger.error('Registration process error:', err?.message || err);

      // If signup succeeded but a later step (like profile upsert) failed,
      // treat this as a hard failure by signing the user back out so they
      // are not left in a partially-initialized state.
      if (didSignUp) {
        try {
          await signOutAuth();
        } catch (signOutErr) {
          logger.warn('Sign-out after failed registration also failed:', signOutErr);
        }
      }

      setError(getFriendlyErrorMessage(err, 'An unexpected error occurred during registration.'));
    } finally {
      setIsSubmitting(false);
    }
  };

  // eslint-disable-next-line no-unused-vars
  const handleSocialLogin = async (providerAction) => {
    setIsSubmitting(true);
    setError('');
    try {
      const { error: socialError } = await providerAction();
      if (socialError) throw socialError;
      // Supabase handles redirection or session creation.
      // If direct navigation is needed post-social-login (e.g. to a profile completion step), handle it here or in App.js based on auth state.
      // navigate('/dashboard'); // Example navigation
    } catch (err) {
      setError(getFriendlyErrorMessage(err, 'Social login failed. Please try again or use email registration.'));
      logger.error('Social login error:', err);
    } finally {
      setIsSubmitting(false);
    }
  };

  const renderStepIndicator = () => (
    <div className="flex items-center justify-between mb-8 max-w-md mx-auto">
      {[1, 2].map((stepNum, index, arr) => (
        <React.Fragment key={stepNum}>
          <div className="flex flex-col items-center">
            <div
              className={`w-10 h-10 rounded-full flex items-center justify-center text-lg font-semibold transition-all duration-300 ease-in-out
                ${stepNum <= currentStep ? 'bg-ocean-600 text-white ring-2 ring-ocean-600 ring-offset-2' : 'bg-gray-200 text-gray-500'}`}
            >
              {stepNum < currentStep ? <CheckIcon className="w-6 h-6" /> : stepNum}
            </div>
            <p className={`mt-2 text-xs ${stepNum <= currentStep ? 'text-ocean-600 font-medium' : 'text-gray-500'}`}>
              {stepNum === 1 && 'Basic Info'}
              {stepNum === 2 && 'Details'}
            </p>
          </div>
          {index < arr.length - 1 && (
            <div className={`flex-1 h-1 mx-2 transition-all duration-300 ease-in-out ${stepNum < currentStep ? 'bg-ocean-600' : 'bg-gray-200'}`} />
          )}
        </React.Fragment>
      ))}
    </div>
  );

  const commonInputClass = (hasError) =>
    `w-full px-3 py-2 border-2 ${hasError ? 'border-red-500' : 'border-ocean-200'} rounded-lg min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:border-ocean-500 placeholder:text-gray-500 shadow-sm`;
  const commonLabelClass = "block text-sm font-medium text-gray-700 mb-1";
  const commonErrorClass = "text-red-500 text-xs mt-1";

  const renderStep1 = () => (
    <div className="space-y-6">
      {/* Social login temporarily disabled - providers not configured */}
      {/* <div className="space-y-3">
        <button type="button" onClick={() => handleSocialLogin(signInWithGoogle)} aria-label="Continue with Google" className="w-full flex justify-center items-center py-3 px-4 border border-gray-300 rounded-lg shadow-sm bg-white text-sm font-medium text-gray-700 hover:bg-gray-50 min-h-[44px] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-offset-2 focus-visible:ring-ocean-500 transition-colors">
          <img src="https://upload.wikimedia.org/wikipedia/commons/c/c1/Google_%22G%22_logo.svg" alt="Google" className="w-5 h-5 mr-3" />
          Continue with Google
        </button>
      </div>
      <div className="relative">
        <div className="absolute inset-0 flex items-center" aria-hidden="true"><div className="w-full border-t border-gray-300" /></div>
        <div className="relative flex justify-center"><span className="px-3 bg-white text-sm text-gray-500">Or register with email</span></div>
      </div> */}

      <div className="grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4">
        <div>
          <label htmlFor="firstName" className={commonLabelClass}>First Name *</label>
          <input id="firstName" name="firstName" type="text" required value={formData.firstName} onChange={handleChange} placeholder="Suresh" className={commonInputClass(errors.firstName)} autoCapitalize="off" autoCorrect="off" style={{ textTransform: 'none' }} />
          {errors.firstName && <p className={commonErrorClass}>{errors.firstName}</p>}
        </div>
        <div>
          <label htmlFor="lastName" className={commonLabelClass}>Last Name *</label>
          <input id="lastName" name="lastName" type="text" required value={formData.lastName} onChange={handleChange} placeholder="Kumar" className={commonInputClass(errors.lastName)} autoCapitalize="off" autoCorrect="off" style={{ textTransform: 'none' }} />
          {errors.lastName && <p className={commonErrorClass}>{errors.lastName}</p>}
        </div>
      </div>
      <div>
        <label htmlFor="email" className={commonLabelClass}>Email Address *</label>
        <input
          id="email"
          name="email"
          type="email"
          autoComplete="email"
          required
          value={formData.email}
          onChange={handleChange}
          onBlur={handleBlur}
          placeholder="suresh.kumar@example.com"
          className={commonInputClass(errors.email)}
        />
        {errors.email && <p className={commonErrorClass}>{errors.email}</p>}
        <p className="text-xs text-gray-500 mt-1">Email will be stored in lowercase. '.co' domains are not allowed.</p>
      </div>
      <div>
        <label htmlFor="phone" className={commonLabelClass}>Phone Number *</label>
        <div className="grid grid-cols-[minmax(0,120px)_1fr] gap-3">
          <select
            id="phoneCountryCode"
            name="phoneCountryCode"
            value={phoneCountryCode}
            onChange={(e) => {
              const code = e.target.value;
              setPhoneCountryCode(code);
              const digits = phoneLocal.replace(/[^0-9]/g, '');
              const combined = digits ? `${code} ${digits}` : code;
              setFormData(prev => ({ ...prev, phone: combined.trim() }));
            }}
            className={`${commonInputClass(null)} bg-white`}
          >
            {COUNTRY_CODE_OPTIONS.map((opt) => (
              <option key={opt.code} value={opt.code}>{opt.label}</option>
            ))}
          </select>
          <input
            id="phone"
            name="phoneLocal"
            type="tel"
            autoComplete="tel"
            required
            value={phoneLocal}
            onChange={(e) => {
              const digitsOnly = e.target.value.replace(/[^0-9]/g, '');
              const codeDigits = phoneCountryCode.replace(/[^0-9]/g, '');
              let digits = digitsOnly;
              if (digits.startsWith(codeDigits)) {
                digits = digits.slice(codeDigits.length);
              }
              setPhoneLocal(digits);
              const combined = digits ? `${phoneCountryCode} ${digits}` : phoneCountryCode;
              setFormData(prev => ({ ...prev, phone: combined.trim() }));
            }}
            placeholder="9876543210"
            className={commonInputClass(errors.phone)}
          />
        </div>
        {errors.phone && <p className={commonErrorClass}>{errors.phone}</p>}
        <p className="text-xs text-gray-500 mt-1">Your number will be saved in international format, e.g. +91 9876543210.</p>
      </div>
      <div>
        <label htmlFor="primaryRole" className={commonLabelClass}>I am registering as a/an *</label>
        <select id="primaryRole" name="primaryRole" value={formData.primaryRole} onChange={handleChange} required className={`${commonInputClass(errors.primaryRole)} bg-white`}>
          <option value="" disabled>Select your role...</option>
          {roles.map((role) => (<option key={role.name} value={role.name}>{role.description}</option>))}
        </select>
        {errors.primaryRole && <p className={commonErrorClass}>{errors.primaryRole}</p>}
      </div>
      <div className="grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4">
        <div>
          <label htmlFor="password" className={commonLabelClass}>Password *</label>
          <div className="relative">
            <input id="password" name="password" type={showPassword ? 'text' : 'password'} autoComplete="new-password" required value={formData.password} onChange={handleChange} placeholder="••••••••" className={commonInputClass(errors.password)} aria-required="true" aria-invalid={!!errors.password} aria-describedby={errors.password ? 'password-error' : undefined} />
            <button type="button" onClick={() => setShowPassword(!showPassword)} className="absolute inset-y-0 right-0 px-3 flex items-center text-gray-500 hover:text-gray-700 focus:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 rounded-md" aria-label={showPassword ? 'Hide password' : 'Show password'}>
              {showPassword ? <EyeSlashIcon className="h-5 w-5" aria-hidden="true" /> : <EyeIcon className="h-5 w-5" aria-hidden="true" />}
            </button>
          </div>
          {errors.password && <p id="password-error" className={commonErrorClass} role="alert">{errors.password}</p>}
        </div>
        <div>
          <label htmlFor="confirmPassword" className={commonLabelClass}>Confirm Password *</label>
          <div className="relative">
            <input
              id="confirmPassword"
              name="confirmPassword"
              type="password"
              autoComplete="new-password"
              required
              value={formData.confirmPassword}
              onChange={handleChange}
              onPaste={(e) => {
                e.preventDefault();
                setErrors((prev) => ({
                  ...prev,
                  confirmPassword: 'Pasting is disabled for security reasons. Please type your password again.',
                }));
                // Clear error after 3 seconds
                setTimeout(() => {
                  setErrors((prev) => {
                    const newErrors = { ...prev };
                    if (newErrors.confirmPassword === 'Pasting is disabled for security reasons. Please type your password again.') {
                      delete newErrors.confirmPassword;
                    }
                    return newErrors;
                  });
                }, 3000);
              }}
              onDrop={(e) => {
                e.preventDefault();
                setErrors((prev) => ({
                  ...prev,
                  confirmPassword: 'Dropping text is disabled for security reasons.',
                }));
              }}
              onCopy={(e) => e.preventDefault()}
              onCut={(e) => e.preventDefault()}
              placeholder="••••••••"
              className={commonInputClass(errors.confirmPassword)}
            />
            {showPassword ? (
              <button type="button" onClick={() => setShowPassword(false)} className="absolute inset-y-0 right-0 px-3 flex items-center text-gray-500 hover:text-gray-700 focus:outline-none">
                <EyeSlashIcon className="h-5 w-5" />
              </button>
            ) : null}
          </div>
          {errors.confirmPassword && <p className={commonErrorClass}>{errors.confirmPassword}</p>}
          <div className="flex items-center text-xs text-slate-700 mt-1 bg-slate-50 p-1 rounded">
            <svg xmlns="http://www.w3.org/2000/svg" className="h-4 w-4 mr-1" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path strokeLinecap="round" strokeLinejoin="round" strokeWidth={2} d="M12 9v2m0 4h.01m-6.938 4h13.856c1.54 0 2.502-1.667 1.732-3L13.732 4c-.77-1.333-2.694-1.333-3.464 0L3.34 16c-.77 1.333.192 3 1.732 3z" />
            </svg>
            Copy-paste is disabled for security reasons - type your password again
          </div>
        </div>
      </div>
    </div>
  );

  const renderStep2 = () => (
    <div className="space-y-6">
      {formData.primaryRole === 'alumni' && (
        <>
          <h3 className="text-xl font-semibold text-gray-800 mb-4">Alumni Details</h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4">
            <div>
              <label htmlFor="graduationYear" className={commonLabelClass}>Graduation Year *</label>
              <input id="graduationYear" name="graduationYear" type="number" min="1950" max={new Date().getFullYear()} required value={formData.graduationYear} onChange={handleChange} placeholder="YYYY" className={commonInputClass(errors.graduationYear)} />
              {errors.graduationYear && <p className={commonErrorClass}>{errors.graduationYear}</p>}
            </div>
            <div>
              <DegreeSelect
                value={formData.degree_code}
                onChange={(v) => setFormData(prev => ({ ...prev, degree_code: v, department_id: '' }))}
                required
                error={errors.degree_code || null}
              />
            </div>
          </div>
          <div>
            <DepartmentSelect
              degreeCode={formData.degree_code}
              value={formData.department_id}
              onChange={(v) => setFormData(prev => ({ ...prev, department_id: v }))}
              required
              disabled={!formData.degree_code}
              error={errors.department_id || null}
            />
          </div>
          {/* Employment details for alumni */}
          <div className="grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4 mt-2">
            <div>
              <label htmlFor="companyName" className={commonLabelClass}>Current Company *</label>
              <input id="companyName" name="companyName" type="text" required value={formData.companyName} onChange={handleChange} placeholder="e.g., Maersk" className={commonInputClass(errors.companyName)} />
              {errors.companyName && <p className={commonErrorClass}>{errors.companyName}</p>}
            </div>
            <div>
              <label htmlFor="jobTitle" className={commonLabelClass}>Current Position *</label>
              <input id="jobTitle" name="jobTitle" type="text" required value={formData.jobTitle} onChange={handleChange} placeholder="e.g., Chief Officer" className={commonInputClass(errors.jobTitle)} />
              {errors.jobTitle && <p className={commonErrorClass}>{errors.jobTitle}</p>}
            </div>
          </div>
        </>
      )}
      {formData.primaryRole === 'student' && (
        <>
          <h3 className="text-xl font-semibold text-gray-800 mb-4">Student Details</h3>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4">
            <div>
              <label htmlFor="studentId" className={commonLabelClass}>Student ID</label>
              <input id="studentId" name="studentId" type="text" value={formData.studentId} onChange={handleChange} placeholder="Optional" className={commonInputClass(errors.studentId)} />
            </div>
            <div>
              <label htmlFor="expectedGraduationYear" className={commonLabelClass}>Expected Graduation Year *</label>
              <input id="expectedGraduationYear" name="expectedGraduationYear" type="number" min="1950" max={new Date().getFullYear() + 6} required value={formData.expectedGraduationYear} onChange={handleChange} placeholder="YYYY" className={commonInputClass(errors.expectedGraduationYear)} />
              {errors.expectedGraduationYear && <p className={commonErrorClass}>{errors.expectedGraduationYear}</p>}
            </div>
          </div>
          <div>
            <DegreeSelect
              value={formData.degree_code}
              onChange={(v) => setFormData(prev => ({ ...prev, degree_code: v, department_id: '' }))}
              required
              error={errors.degree_code || null}
            />
          </div>
          <div>
            <DepartmentSelect
              degreeCode={formData.degree_code}
              value={formData.department_id}
              onChange={(v) => setFormData(prev => ({ ...prev, department_id: v }))}
              required
              disabled={!formData.degree_code}
              error={errors.department_id || null}
            />
          </div>
        </>
      )}
      {formData.primaryRole === 'employer' && (
        <>
          <h3 className="text-xl font-semibold text-gray-800 mb-4">Company Details</h3>
          <div className="bg-ocean-50 border-l-4 border-ocean-400 p-4 mb-4 rounded-md">
            <p className="text-sm text-ocean-700">Employer registrations require admin approval. You will be notified by email once your account is active.</p>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4">
            <div>
              <label htmlFor="companyName" className={commonLabelClass}>Company Name *</label>
              <input id="companyName" name="companyName" type="text" required value={formData.companyName} onChange={handleChange} placeholder="Solutions Inc." className={commonInputClass(errors.companyName)} />
              {errors.companyName && <p className={commonErrorClass}>{errors.companyName}</p>}
            </div>
            <div>
              <label htmlFor="jobTitle" className={commonLabelClass}>Your Job Title *</label>
              <input id="jobTitle" name="jobTitle" type="text" required value={formData.jobTitle} onChange={handleChange} placeholder="HR Manager" className={commonInputClass(errors.jobTitle)} />
              {errors.jobTitle && <p className={commonErrorClass}>{errors.jobTitle}</p>}
            </div>
            <div>
              <label htmlFor="industry" className={commonLabelClass}>Industry *</label>
              <input id="industry" name="industry" type="text" required value={formData.industry} onChange={handleChange} placeholder="e.g., Industry" className={commonInputClass(errors.industry)} />
              {errors.industry && <p className={commonErrorClass}>{errors.industry}</p>}
            </div>
            <div>
              <label htmlFor="companySize" className={commonLabelClass}>Company Size</label>
              <select id="companySize" name="companySize" value={formData.companySize} onChange={handleChange} className={`${commonInputClass(false)} bg-white`}>
                <option value="">Select size...</option>
                <option value="1-10">1-10 employees</option>
                <option value="11-50">11-50 employees</option>
                <option value="51-200">51-200 employees</option>
                <option value="201-1000">201-1000 employees</option>
                <option value="1000+">1000+ employees</option>
              </select>
            </div>
          </div>
          <div>
            <label htmlFor="companyWebsite" className={commonLabelClass}>Company Website</label>
            <input id="companyWebsite" name="companyWebsite" type="url" value={formData.companyWebsite} onChange={handleChange} placeholder="https://www.solutions.com" className={commonInputClass(false)} />
          </div>
        </>
      )}
      {/* Common fields for Step 2 - can be placed outside role-specific blocks if applicable to all */}
      <div>
        <label htmlFor="linkedinProfile" className={commonLabelClass}>LinkedIn</label>
        <input
          id="linkedinProfile"
          name="linkedinProfile"
          type="text"
          value={formData.linkedinProfile}
          onChange={handleChange}
          placeholder="LinkedIn URL or ID (free text)"
          className={commonInputClass(errors.linkedinProfile)}
        />
        {errors.linkedinProfile && <p className={commonErrorClass}>{errors.linkedinProfile}</p>}
      </div>
      <div>
        <label htmlFor="facebookId" className={commonLabelClass}>Facebook</label>
        <input
          id="facebookId"
          name="facebookId"
          type="text"
          value={formData.facebookId}
          onChange={handleChange}
          placeholder="Facebook URL or ID (free text)"
          className={commonInputClass(errors.facebookId)}
        />
        {errors.facebookId && <p className={commonErrorClass}>{errors.facebookId}</p>}
      </div>
      {formData.primaryRole !== 'employer' && (
        <div>
          <label htmlFor="websiteUrl" className={commonLabelClass}>Personal Website</label>
          <input id="websiteUrl" name="websiteUrl" type="url" value={formData.websiteUrl} onChange={handleChange} placeholder="https://example.com" className={commonInputClass(errors.websiteUrl)} />
          <p className="text-xs text-gray-500 mt-1">Must be a valid https URL</p>
          {errors.websiteUrl && <p className={commonErrorClass}>{errors.websiteUrl}</p>}
        </div>
      )}
      <div>
        <label htmlFor="currentLocation" className={commonLabelClass}>
          {formData.primaryRole === 'alumni' ? 'Location *' : 'Current Location'}
        </label>
        <input
          id="currentLocation"
          name="currentLocation"
          type="text"
          value={formData.currentLocation}
          onChange={handleChange}
          placeholder="e.g., Industry"
          className={commonInputClass(errors.currentLocation)}
        />
        {errors.currentLocation && <p className={commonErrorClass}>{errors.currentLocation}</p>}
      </div>
      <div>
        <label htmlFor="bio" className={commonLabelClass}>Brief Bio (Optional)</label>
        <textarea id="bio" name="bio" rows={3} value={formData.bio} onChange={handleChange} placeholder="Tell us a bit about yourself, your experience, or interests..." className={`${commonInputClass(false)} min-h-[96px] max-h-[256px] resize-y`}></textarea>
      </div>

      {/* Terms and Conditions - Required for all users */}
      <div className="border-t border-gray-200 pt-6 mt-4">
        <div className="flex items-start">
          <input
            id="agreeToTerms"
            name="agreeToTerms"
            type="checkbox"
            checked={!!formData.agreeToTerms}
            onChange={handleChange}
            className="mt-1 h-4 w-4 text-ocean-600 border-gray-300 rounded focus-visible:ring-2 focus-visible:ring-ocean-500"
          />
          <label htmlFor="agreeToTerms" className="ml-2 text-sm text-gray-700">
            I agree to the
            {' '}<a href="/terms-of-service?from=registration" target="_blank" rel="noopener noreferrer" className="text-ocean-600 hover:underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 rounded">Terms of Service</a>
            {' '}and{' '}
            <a href="/privacy-policy?from=registration" target="_blank" rel="noopener noreferrer" className="text-ocean-600 hover:underline focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2 rounded">Privacy Policy</a>.
          </label>
        </div>
        {errors.agreeToTerms && <p className={commonErrorClass}>{errors.agreeToTerms}</p>}

        {/* Age Verification — GDPR Article 8 / DPDP Section 9 */}
        {/* P1-SEC: DOB field for actual age verification instead of checkbox-only */}
        <div className="mt-4">
          <label htmlFor="dateOfBirth" className="block text-sm font-medium text-gray-700 mb-1">
            Date of Birth <span className="text-red-500">*</span>
          </label>
          <input
            id="dateOfBirth"
            name="dateOfBirth"
            type="date"
            value={formData.dateOfBirth || ''}
            onChange={handleChange}
            max={new Date(new Date().setFullYear(new Date().getFullYear() - 13)).toISOString().split('T')[0]}
            min="1900-01-01"
            autoComplete="bday"
            className={`w-full px-3 py-2 border rounded-lg focus-visible:ring-2 focus-visible:ring-ocean-500 ${errors.dateOfBirth ? 'border-red-500' : 'border-gray-300'}`}
          />
          {errors.dateOfBirth && <p className={commonErrorClass}>{errors.dateOfBirth}</p>}
          <p className="text-xs text-gray-500 mt-1">Used only for age verification. Not displayed publicly.</p>
        </div>

        {/* P0-6: Parental Consent Required for minors (DPDP Act Section 9) */}
        {(() => {
          if (!formData.dateOfBirth) return null;
          const dob = new Date(formData.dateOfBirth);
          const today = new Date();
          const age = today.getFullYear() - dob.getFullYear();
          const monthDiff = today.getMonth() - dob.getMonth();
          const actualAge = monthDiff < 0 || (monthDiff === 0 && today.getDate() < dob.getDate()) ? age - 1 : age;
          if (actualAge >= 18) return null;
          return (
            <div className="mt-6 p-4 bg-slate-50 border-2 border-slate-300 rounded-lg">
              <h4 className="text-sm font-semibold text-slate-800 mb-1">Parental Consent Required</h4>
              <p className="text-xs text-slate-700 mb-4">
                You are under 18. A parent or legal guardian must provide consent to complete registration.
              </p>
              <div className="space-y-4">
                <div>
                  <label htmlFor="parentName" className={commonLabelClass}>Parent/Guardian Full Name *</label>
                  <input
                    id="parentName"
                    name="parentName"
                    type="text"
                    value={formData.parentName}
                    onChange={handleChange}
                    placeholder="e.g., Rajesh Kumar"
                    className={commonInputClass(errors.parentName)}
                    autoComplete="name"
                  />
                  {errors.parentName && <p className={commonErrorClass}>{errors.parentName}</p>}
                </div>
                <div>
                  <label htmlFor="parentEmail" className={commonLabelClass}>Parent/Guardian Email *</label>
                  <input
                    id="parentEmail"
                    name="parentEmail"
                    type="email"
                    value={formData.parentEmail}
                    onChange={handleChange}
                    placeholder="parent@example.com"
                    className={commonInputClass(errors.parentEmail)}
                    autoComplete="email"
                  />
                  {errors.parentEmail && <p className={commonErrorClass}>{errors.parentEmail}</p>}
                </div>
                <div>
                  <label htmlFor="parentPhone" className={commonLabelClass}>Parent/Guardian Phone *</label>
                  <input
                    id="parentPhone"
                    name="parentPhone"
                    type="tel"
                    value={formData.parentPhone}
                    onChange={handleChange}
                    placeholder="+91 9876543210"
                    className={commonInputClass(errors.parentPhone)}
                    autoComplete="tel"
                  />
                  {errors.parentPhone && <p className={commonErrorClass}>{errors.parentPhone}</p>}
                </div>
                <div className="flex items-start">
                  <input
                    id="parentConsent"
                    name="parentConsent"
                    type="checkbox"
                    checked={!!formData.parentConsent}
                    onChange={handleChange}
                    className="mt-1 h-4 w-4 text-ocean-600 border-gray-300 rounded focus-visible:ring-2 focus-visible:ring-ocean-500"
                  />
                  <label htmlFor="parentConsent" className="ml-2 text-sm text-gray-700">
                    By providing this information, you (the parent/guardian) consent to the processing of your child's data in accordance with the DPDP Act 2023.
                  </label>
                </div>
                {errors.parentConsent && <p className={commonErrorClass}>{errors.parentConsent}</p>}
              </div>
            </div>
          );
        })()}
        <div className="flex items-start mt-4">
          <input
            id="confirmAge"
            name="confirmAge"
            type="checkbox"
            checked={!!formData.confirmAge}
            onChange={handleChange}
            className="mt-1 h-4 w-4 text-ocean-600 border-gray-300 rounded focus-visible:ring-2 focus-visible:ring-ocean-500"
          />
          <label htmlFor="confirmAge" className="ml-2 text-sm text-gray-700">
            I confirm that I am at least 18 years of age.
          </label>
        </div>
        {errors.confirmAge && <p className={commonErrorClass}>{errors.confirmAge}</p>}
      </div>
    </div>
  );

  return (
    <AuthLayout
      tagline="Choose your role and create your account. Detailed profile comes after approval."
      currentStep={1}
      maxWidth={720}
    >
      <h1>{currentStep === 1 ? 'Create account' : 'Tell us more'}</h1>
      <p className="auth-v2-subtitle">
        {currentStep === 1 ? 'Step 1 — Choose your role and enter your details.' : 'Step 2 — Complete your profile details.'}
      </p>

      {renderStepIndicator()}

      <div className="flex items-center gap-2 mb-6 justify-center">
        <div className={`h-2 w-8 rounded-full ${currentStep === 1 ? 'bg-ocean-600' : 'bg-ocean-600'}`} />
        <div className={`h-2 w-8 rounded-full ${currentStep === 2 ? 'bg-ocean-600' : 'bg-gray-200'}`} />
        <span className="text-sm text-gray-500 ml-2">Step {currentStep} of 2</span>
      </div>

      {currentStep === 2 && (
        <div style={{ marginBottom: '8px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <button
            type="button"
            onClick={() => { handlePrevious(); setTimeout(() => { const el = document.querySelector('form input, form select, form textarea'); if (el && typeof el.focus === 'function') el.focus(); }, 50); }}
            aria-label="Back to Step 1"
            className="auth-v2-link"
          >
            {'\u2190 Back'}
          </button>
          <button
            type="button"
            onClick={() => {
              sessionStorage.removeItem(STORAGE_KEY);
              setFormData({
                firstName: '', lastName: '', email: '', password: '', confirmPassword: '',
                phone: '', primaryRole: '', graduationYear: '', expectedGraduationYear: '',
                degree_code: '', department_id: '', studentId: '', companyName: '', jobTitle: '',
                companySize: '', industry: '', linkedinProfile: '', facebookId: '', websiteUrl: '',
                companyWebsite: '', interestedInMentorship: false, mentorshipRole: '', experienceYears: '',
                skills: [], interests: [], mentorshipGoals: '', currentLocation: '', bio: '',
                agreeToTerms: false, confirmAge: false, agreeToMentorship: false, dateOfBirth: '',
                parentName: '', parentEmail: '', parentPhone: '', parentConsent: false,
              });
              setErrors({ emailTouched: false });
              setError('');
              setCurrentStep(1);
            }}
            className="text-sm text-gray-500 hover:text-gray-700 underline"
          >
            Start Over
          </button>
        </div>
      )}

      <form onSubmit={currentStep === 2 ? handleSubmit : (e) => { e.preventDefault(); handleNext(); }} onKeyDown={handleFormKeyDown}>
        {error && (
          <div className={`auth-v2-alert ${error.toLowerCase().includes('successful') || error.toLowerCase().includes('submitted') || error.toLowerCase().includes('verify') ? 'auth-v2-alert-success' : 'auth-v2-alert-error'}`} role="alert">
            <span className="auth-v2-alert-icon">{error.toLowerCase().includes('successful') ? '\u2713' : '\u26A0'}</span>
            <span>{error}</span>
          </div>
        )}

        {currentStep === 1 && renderStep1()}
        {currentStep === 2 && renderStep2()}

        <div className="flex flex-col sm:flex-row pt-6 gap-4">
          {currentStep > 1 && (
            <button
              type="button"
              onClick={handlePrevious}
              disabled={isSubmitting}
              className="auth-v2-btn-secondary"
              style={{ flex: 1, marginBottom: 0 }}
            >
              Previous
            </button>
          )}
          <button
            type={currentStep === 2 ? 'submit' : 'button'}
            onClick={currentStep < 2 ? handleNext : undefined}
            disabled={isSubmitting || showCompletionBanner}
            className="auth-v2-btn-primary"
            style={{ flex: 1, marginBottom: 0 }}
          >
            {isSubmitting && currentStep === 2 ? (
              <span style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px' }}>
                <span style={{ width: '16px', height: '16px', border: '2px solid #fff', borderTopColor: 'transparent', borderRadius: '50%', animation: 'spin 1s linear infinite', display: 'inline-block' }} />
                Creating account...
              </span>
            ) : currentStep < 2 ? 'Next' : 'Create account'}
          </button>
        </div>
      </form>

      <div className="auth-v2-footer">
        Already have an account? <Link to="/login">Log in</Link>
      </div>

      {showCompletionBanner && (
        <div className="fixed inset-0 z-[var(--fc-layer-modal-content)] flex items-center justify-center bg-black/50">
          <div
            role="status"
            aria-live="polite"
            className="mx-4 w-full max-w-md rounded-2xl bg-white p-6 text-center shadow-2xl"
          >
            <div className="mx-auto mb-3 flex h-14 w-14 items-center justify-center rounded-full bg-green-100">
              <svg xmlns="http://www.w3.org/2000/svg" className="h-7 w-7 text-green-600" viewBox="0 0 24 24" fill="none" stroke="currentColor">
                <path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M5 13l4 4L19 7" />
              </svg>
            </div>
            <h3 className="text-lg font-semibold text-gray-900">Registration Completed</h3>
            <p className="mt-1 text-sm text-gray-600">Your profile is waiting for approval.</p>

            <div className="mt-5 h-2 w-full overflow-hidden rounded-full bg-gray-200">
              <div className="h-full w-full animate-[progress_2.5s_linear_forwards] bg-green-500" />
            </div>
            <p className="mt-2 text-xs text-gray-500">Redirecting…</p>

            <button
              type="button"
              onClick={() => navigate(REDIRECT_AFTER_REGISTER, { replace: true })}
              className="mt-4 inline-flex items-center justify-center rounded-lg bg-green-600 px-4 py-2 text-sm font-medium text-white hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-green-500"
            >
              Go now
            </button>
          </div>

          {/* Tailwind keyframes for the progress bar */}
          <style>{`
            @keyframes progress { from { transform: translateX(-100%); } to { transform: translateX(0); } }
          `}</style>
        </div>
      )}

      {showSuccessModal && (
        <div className="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-[var(--fc-layer-modal-content)] flex items-center justify-center">
          <div className="mx-4 w-full max-w-md rounded-2xl bg-white p-6 shadow-2xl">
            <div className="flex items-center gap-3 mb-4">
              <Logo className="h-10 w-auto" />
              <h3 className="text-lg font-semibold text-gray-900">Registration Successful</h3>
            </div>
            <p className="text-sm text-gray-700 mb-4">Your account has been created. You can now sign in.</p>
            <button
              type="button"
              onClick={() => navigate('/login', { replace: true })}
              className="w-full inline-flex items-center justify-center rounded-lg bg-gradient-to-b from-ocean-500 to-ocean-600 px-4 py-2.5 text-sm font-semibold text-white shadow hover:from-ocean-600 hover:to-ocean-700 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
            >
              Go to Login
            </button>
          </div>
        </div>
      )}

    </AuthLayout>
  );
};

export default EnhancedRegister;