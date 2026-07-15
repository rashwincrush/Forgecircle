import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';
import { getRoleHomePath } from '../../utils/roles';
import { useAuth } from '../../contexts/AuthContext';
import '../Auth/authV2.css';

// Step components
import OnboardingStep1Welcome from './OnboardingStep1Welcome';
import OnboardingStep2Basics from './OnboardingStep2Basics';
import OnboardingStep3Work from './OnboardingStep3Work';
import OnboardingStep4Mentorship from './OnboardingStep4Mentorship';
import OnboardingStep5Social from './OnboardingStep5Social';
import OnboardingStepAlumniAchievements from './OnboardingStepAlumniAchievements';
import OnboardingStepStudentAcademics from './OnboardingStepStudentAcademics';
import OnboardingStepEmployerCompany from './OnboardingStepEmployerCompany';
import OnboardingStepEmployerRole from './OnboardingStepEmployerRole';
import ProfileGenieStep from './ProfileGenieStep';

const STORAGE_KEY = 'onboarding_state';

// Role → step count (matches prototype V2)
const STEPS_BY_ROLE = {
  alumni: 5,            // Welcome → Basics → Work → Achievements → Social
  student: 4,           // Welcome → Basics → Academics → Social
  employer: 4,          // Welcome → Company Info → Your Role → Review
  mentor: 4,            // Welcome → Basics → Mentorship → Social
  placement_officer: 3, // Welcome → Basics → Social
};

// CamelCase onboarding field → snake_case DB column on profiles
const FIELD_MAP = {
  firstName: 'first_name',
  lastName: 'last_name',
  graduationYear: 'graduation_year',
  expectedGraduationYear: 'expected_graduation_year',
  degreeCode: 'degree_code',
  departmentId: 'department_id',
  companyName: 'company_name',
  jobTitle: 'current_job_title',
  location: 'location',
  industry: 'industry',
  companySize: 'company_size',
  linkedinProfile: 'linkedin_url',
  twitterProfile: 'twitter_url',
  websiteUrl: 'website_url',
  resumeUrl: 'resume_url',
  about: 'about',
  bio: 'bio',
  headline: 'headline',
  phone: 'phone',
  avatarUrl: 'avatar_url',
};

// Convert camelCase formData keys to snake_case for profiles.update()
function mapToProfileColumns(formData) {
  const mapped = {};
  Object.entries(formData).forEach(([key, value]) => {
    const dbKey = FIELD_MAP[key];
    if (dbKey) {
      mapped[dbKey] = value;
    } else if (key === 'achievements' || key === 'interests' || key === 'skills') {
      // jsonb arrays — pass through as-is
      mapped[key] = value;
    } else if (key === 'mentorshipTopics') {
      mapped['mentorship_topics'] = value;
    } else if (key === 'wantsJobAlerts') {
      mapped['wants_job_alerts'] = value;
    }
    // Skip keys that aren't profile columns (company fields, student_placement fields, etc.)
  });
  return mapped;
}

export default function OnboardingWizard() {
  const navigate = useNavigate();
  const { profile } = useAuth();
  const [currentStep, setCurrentStep] = useState(1);
  const [totalSteps, setTotalSteps] = useState(5);
  const [formData, setFormData] = useState({});
  const [userRole, setUserRole] = useState(null);
  const [userId, setUserId] = useState(null);
  const [submitting, setSubmitting] = useState(false);

  // Load persisted state
  useEffect(() => {
    try {
      const saved = localStorage.getItem(STORAGE_KEY);
      if (saved) {
        const { formData: savedData, currentStep: savedStep } = JSON.parse(saved);
        setFormData(savedData);
        setCurrentStep(savedStep);
      }
    } catch (e) {
      // Clear corrupted draft and fall back to defaults
      try { localStorage.removeItem(STORAGE_KEY); } catch (_) { /* ignore */ }
    }
  }, []);

  // Persist state
  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify({ formData, currentStep }));
    } catch (e) {
      // Ignore localStorage errors
    }
  }, [formData, currentStep]);

  // Fetch user role
  useEffect(() => {
    const fetchRole = async () => {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) {
        navigate('/login');
        return;
      }
      setUserId(user.id);

      const { data: profile } = await supabase
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

      setUserRole(profile?.role);
      setTotalSteps(STEPS_BY_ROLE[profile?.role] || 5);
    };
    fetchRole();
  }, [navigate]);

  const handleNext = async (data) => {
    setFormData(prev => ({ ...prev, ...data }));

    // Step 1 sends selectedRole + roleConfirmed.
    // If the user picked a different role than their DB role, call the set-role
    // Edge Function which uses the set_own_role SECURITY DEFINER RPC.
    // Direct profiles.role update is blocked by block_direct_role_updates trigger.
    if (data?.roleConfirmed && data?.selectedRole && data.selectedRole !== userRole) {
      try {
        const { data: sessionData } = await supabase.auth.getSession();
        const accessToken = sessionData?.session?.access_token;
        if (accessToken) {
          const resp = await fetch(
            `${import.meta.env.VITE_SUPABASE_URL || ''}/functions/v1/set-role`,
            {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${accessToken}`,
              },
              body: JSON.stringify({ role: data.selectedRole }),
            }
          );
          if (!resp.ok) {
            const errBody = await resp.json().catch(() => ({}));
            throw new Error(errBody.error || `set-role failed: ${resp.status}`);
          }
        }
        setUserRole(data.selectedRole);
        setTotalSteps(STEPS_BY_ROLE[data.selectedRole] || 5);
      } catch (err) {
        logger.warn('Role update during onboarding step 1 failed:', err);
        // Don't block onboarding — continue with the existing DB role
      }
    }

    if (currentStep < totalSteps) {
      setCurrentStep(prev => prev + 1);
    } else {
      await completeOnboarding({ ...formData, ...data });
    }
  };

  const handleBack = () => {
    if (currentStep > 1) {
      setCurrentStep(prev => prev - 1);
    }
  };

  const handleSkip = async () => {
    try {
      // Persist a skip marker so ProtectedRoute doesn't keep redirecting back
      if (userId) {
        await supabase
          .from('profiles')
          .update({ onboarding_skipped: true })
          .eq('id', userId);
      }
      localStorage.removeItem(STORAGE_KEY);
      toast.success('Onboarding skipped. You can complete it later.');
      navigate(getRoleHomePath(profile?.role || userRole));
    } catch (err) {
      toast.error('Failed to skip onboarding');
    }
  };

  const completeOnboarding = async (allData) => {
    if (submitting) return;
    setSubmitting(true);
    try {
      // 1. Update profiles with snake_case mapped fields + durable completion marker
      const profileUpdate = mapToProfileColumns(allData);
      profileUpdate.onboarding_completed_at = new Date().toISOString();
      const { error: profileErr } = await supabase
        .from('profiles')
        .update(profileUpdate)
        .eq('id', userId);
      if (profileErr) throw profileErr;

      // 2. If employer — create/update company row
      if (userRole === 'employer' && allData.companyName) {
        const { data: companyId, error: ensureError } = await supabase.rpc('ensure_employer_company');
        if (ensureError) {
          logger.warn('ensure_employer_company failed during onboarding:', ensureError);
        } else if (companyId) {
          const { error: companyUpdateErr } = await supabase
            .from('companies')
            .update({
              name: allData.companyName,
              industry: allData.industry || null,
              website: allData.companyWebsite || null,
              location: allData.companyLocation || allData.location || null,
              linkedin_url: allData.companyLinkedinUrl || null,
            })
            .eq('id', companyId);
          if (companyUpdateErr) {
            logger.warn('Company update failed during onboarding:', companyUpdateErr);
          }
        }
      }

      // 3. If student — upsert student_placement_profiles
      if (userRole === 'student' && (allData.cgpa || allData.backlogStatus || allData.certifications)) {
        const { error: sppErr } = await supabase
          .from('student_placement_profiles')
          .upsert({
            profile_id: userId,
            cgpa: allData.cgpa ? parseFloat(allData.cgpa) : null,
            backlog_status: allData.backlogStatus || 'none',
            certifications: allData.certifications || [],
          }, { onConflict: 'profile_id' });
        if (sppErr) {
          logger.warn('student_placement_profiles upsert failed:', sppErr);
        }
      }

      localStorage.removeItem(STORAGE_KEY);
      toast.success('Onboarding complete!');
      navigate(getRoleHomePath(profile?.role || userRole));
    } catch (err) {
      logger.error('Onboarding completion failed:', err);
      toast.error(`Failed to complete onboarding: ${err.message || 'Unknown error'}`);
    } finally {
      setSubmitting(false);
    }
  };

  const renderStep = () => {
    switch (currentStep) {
      case 1:
        return <OnboardingStep1Welcome onNext={handleNext} userRole={userRole} />;

      case 2:
        // Basics for alumni/student/mentor; Company Info for employer
        if (userRole === 'employer') {
          return <OnboardingStepEmployerCompany onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        return <OnboardingStep2Basics onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;

      case 3:
        if (userRole === 'alumni') {
          return <OnboardingStep3Work onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
        }
        if (userRole === 'student') {
          return <OnboardingStepStudentAcademics onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        if (userRole === 'employer') {
          // Employer step 3 = Your Role (employer-specific, NOT company info)
          return <OnboardingStepEmployerRole onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        if (userRole === 'mentor') {
          return <OnboardingStep4Mentorship onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
        }
        return <ProfileGenieStep onNext={handleNext} onBack={handleBack} formData={formData} />;

      case 4:
        if (userRole === 'alumni') {
          return <OnboardingStepAlumniAchievements onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        if (userRole === 'student' || userRole === 'employer' || userRole === 'mentor') {
          return <OnboardingStep5Social onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
        }
        return null;

      case 5:
        // Alumni final step = Social
        return <OnboardingStep5Social onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;

      default:
        return null;
    }
  };

  return (
    <div className="onboarding-v2-wrapper">
      <div className="onboarding-v2-card">
        {/* Progress Bar */}
        <div className="onboarding-v2-progress-header">
          <span className="onboarding-v2-progress-label">
            Step {currentStep} of {totalSteps}
          </span>
          <span className="onboarding-v2-progress-percent">
            {Math.round((currentStep / totalSteps) * 100)}%
          </span>
        </div>
        <div className="onboarding-v2-progress-track">
          {Array.from({ length: totalSteps }).map((_, i) => (
            <div
              key={i}
              className={`onboarding-v2-progress-bar ${i < currentStep ? 'completed' : ''} ${i === currentStep - 1 ? 'active' : ''}`}
            />
          ))}
        </div>

        {/* Step Content */}
        {renderStep()}

        {/* Submitting overlay */}
        {submitting && (
          <div style={{
            position: 'fixed', top: 0, left: 0, right: 0, bottom: 0,
            background: 'rgba(255,255,255,0.7)', display: 'flex',
            alignItems: 'center', justifyContent: 'center', zIndex: 9999,
          }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
              <span style={{
                width: '20px', height: '20px',
                border: '3px solid var(--fc-primary, #0D9488)',
                borderTopColor: 'transparent', borderRadius: '50%',
                animation: 'spin 1s linear infinite', display: 'inline-block',
              }} />
              <span style={{ fontSize: '14px', fontWeight: 600, color: 'var(--fc-text-body, #486581)' }}>
                Saving your profile...
              </span>
            </div>
          </div>
        )}

        {/* Navigation */}
        <div className="onboarding-v2-nav">
          <button
            onClick={handleBack}
            disabled={currentStep === 1 || submitting}
            className="onboarding-v2-btn-back"
            style={{ opacity: currentStep === 1 || submitting ? 0.5 : 1, cursor: currentStep === 1 || submitting ? 'not-allowed' : 'pointer' }}
          >
            {'\u2190 Back'}
          </button>
          <button
            onClick={handleSkip}
            disabled={submitting}
            className="onboarding-v2-btn-skip"
          >
            {submitting ? 'Saving...' : 'Complete Later'}
          </button>
        </div>
      </div>
    </div>
  );
}
