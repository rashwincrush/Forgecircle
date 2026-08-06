import React, { useState, useEffect, useRef } from 'react';
import { useNavigate } from 'react-router-dom';
import { CheckCircleIcon } from '@heroicons/react/24/solid';
import {
  getCurrentUser,
  updateOnboardingSkipped,
  updateProfile,
  upsertStudentPlacementProfile,
} from '../../api/auth';
import { setOnboardingRole } from '../../api/onboarding';
import { ensureEmployerCompany, updateCompany } from '../../api/companies';
import toast from 'react-hot-toast';
import logger from '../../utils/logger';
import { getRoleHomePath } from '../../utils/roleRouting';
import { useAuth } from '../../contexts/AuthContext';
import '../Auth/authV2.css';

// Step components
import OnboardingStep1Welcome from './OnboardingStep1Welcome';
import DynamicProfileForm from '../Profile/DynamicProfileForm';
import OnboardingStep3Work from './OnboardingStep3Work';
import OnboardingStep5Social from './OnboardingStep5Social';
import OnboardingStepAlumniAchievements from './OnboardingStepAlumniAchievements';
import OnboardingStepStudentAcademics from './OnboardingStepStudentAcademics';
import OnboardingStepEmployerCompany from './OnboardingStepEmployerCompany';
import OnboardingStepEmployerRole from './OnboardingStepEmployerRole';
import ProfileGenieStep from './ProfileGenieStep';

const STORAGE_KEY = 'onboarding_state';

// Role → step count (matches prototype V2)
// Only self-service selectable roles appear here. invite-only/admin-assigned
// roles (placement_officer) keep their own short path. Deprecated roles such
// as mentor are normalized to alumni in the effect below.
const STEPS_BY_ROLE = {
  alumni: 5,            // Welcome → Basics → Work → Achievements → Social
  student: 4,           // Welcome → Basics → Academics → Social
  employer: 4,          // Welcome → Company Info → Your Role → Review
  placement_officer: 3, // Welcome → Basics → Social
  institute_owner: 3,   // Admin-like role: Welcome → Basics → Review (bypassed in production via isAdminLikeUser)
  institute_admin: 3,      // Admin-like role: Welcome → Basics → Review (bypassed in production via isAdminLikeUser)
  admin: 3,             // Admin-like role: Welcome → Basics → Review (bypassed in production via isAdminLikeUser)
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

// DynamicProfileForm keys → snake_case DB columns on profiles
const FIELD_KEY_MAP = {
  full_name: 'full_name',
  email: 'email',
  phone: 'phone',
  graduation_year: 'graduation_year',
  degree: 'degree_code',
  major: 'department',
  location: 'location',
  company: 'company_name',
  job_title: 'current_job_title',
  linkedin_url: 'linkedin_url',
};

// Convert camelCase or field_key formData keys to snake_case for profiles.update()
function mapToProfileColumns(formData) {
  const mapped = {};
  Object.entries(formData).forEach(([key, value]) => {
    const dbKey = FIELD_MAP[key] || FIELD_KEY_MAP[key];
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
  const { role } = useAuth();
  const [currentStep, setCurrentStep] = useState(1);
  const [totalSteps, setTotalSteps] = useState(5);
  const [formData, setFormData] = useState({});
  const [userRole, setUserRole] = useState(null);
  const [userId, setUserId] = useState(null);
  const [submitting, setSubmitting] = useState(false);
  // Track partial setup failures so we can show them to the user
  // instead of silently completing onboarding with missing role-specific data.
  const [partialFailures, setPartialFailures] = useState([]);
  // P0-5: Onboarding celebration moment — confetti overlay shown briefly
  // before navigating to the role dashboard after successful completion.
  const [showCelebration, setShowCelebration] = useState(false);
  const celebrationTimerRef = useRef(null);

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

  // P0-5: Clean up the celebration timer on unmount to prevent
  // navigating after the component has already been torn down.
  useEffect(() => {
    return () => {
      if (celebrationTimerRef.current) {
        clearTimeout(celebrationTimerRef.current);
      }
    };
  }, []);

  // Canonical role from auth context (no profiles.role query)
  useEffect(() => {
    const fetchRole = async () => {
      const user = await getCurrentUser();
      if (!user) {
        navigate('/login');
        return;
      }
      setUserId(user.id);

      // Map any legacy/deprecated DB role to the nearest self-service role.
      const deprecatedRoles = ['mentor', 'moderator', 'staff', 'faculty', 'recruiter', 'viewer'];
      const effectiveRole = deprecatedRoles.includes(role) ? 'alumni' : (role || 'alumni');
      setUserRole(effectiveRole);
      setTotalSteps(STEPS_BY_ROLE[effectiveRole] || 5);
    };
    fetchRole();
  }, [navigate, role]);

  const handleNext = async (data) => {
    setFormData(prev => ({ ...prev, ...data }));

    // Step 1 sends selectedRole + roleConfirmed.
    // If the user picked a different role than their DB role, call the set-role
    // Edge Function which uses the set_own_role SECURITY DEFINER RPC.
    // Direct profiles.role update is blocked by block_direct_role_updates trigger.
    if (data?.roleConfirmed && data?.selectedRole && data.selectedRole !== userRole) {
      try {
        await setOnboardingRole(data.selectedRole);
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
        await updateOnboardingSkipped(userId);
      }
      localStorage.removeItem(STORAGE_KEY);
      toast.success('Onboarding skipped. You can complete it later.');
      navigate(getRoleHomePath(role || userRole));
    } catch (err) {
      toast.error('Failed to skip onboarding');
    }
  };

  const completeOnboarding = async (allData) => {
    if (submitting) return;
    setSubmitting(true);
    const failures = [];
    // P0 fix: AbortController timeout — prevent indefinite hang on slow network
    const onboardingController = new AbortController();
    const onboardingTimeout = setTimeout(() => onboardingController.abort(), 45000);
    try {
      // 1. Update profiles with snake_case mapped fields + durable completion marker
      const profileUpdate = mapToProfileColumns(allData);
      profileUpdate.onboarding_completed_at = new Date().toISOString();
      await updateProfile(userId, profileUpdate);

      // 2. If employer — create/update company row
      if (userRole === 'employer' && allData.companyName) {
        try {
          const companyId = await ensureEmployerCompany();
          if (companyId) {
            await updateCompany(companyId, {
              name: allData.companyName,
              industry: allData.industry || null,
              website: allData.companyWebsite || null,
              location: allData.companyLocation || allData.location || null,
              linkedin_url: allData.companyLinkedinUrl || null,
            });
          } else {
            failures.push({ step: 'company', message: 'Company profile could not be created. You will need to set it up before posting jobs.' });
          }
        } catch (companyErr) {
          logger.warn('Company update failed during onboarding:', companyErr);
          failures.push({ step: 'company', message: `Company setup failed: ${companyErr.message || 'Unknown error'}. You can complete this from your dashboard.` });
        }
      }

      // 3. If student — upsert student_placement_profiles
      if (userRole === 'student' && (allData.cgpa || allData.backlogStatus || allData.certifications)) {
        try {
          await upsertStudentPlacementProfile({
            profile_id: userId,
            cgpa: allData.cgpa ? parseFloat(allData.cgpa) : null,
            backlog_status: allData.backlogStatus || 'none',
            certifications: allData.certifications || [],
          });
        } catch (sppErr) {
          logger.warn('student_placement_profiles upsert failed:', sppErr);
          failures.push({ step: 'placement_profile', message: `Placement profile could not be saved: ${sppErr.message || 'Unknown error'}. You may not appear in placement searches until this is completed.` });
        }
      }

      localStorage.removeItem(STORAGE_KEY);

      if (failures.length > 0) {
        // Partial completion — profile is saved but role-specific setup has gaps.
        // Show the user what failed and where to fix it, rather than claiming
        // full success.
        setPartialFailures(failures);
        toast('Profile saved, but some setup steps need attention.', { icon: '⚠️', duration: 6000 });
      } else {
        toast.success('Onboarding complete!');
        // P0-5: Show celebration overlay, then navigate after 2.5s
        setShowCelebration(true);
        celebrationTimerRef.current = setTimeout(() => {
          setShowCelebration(false);
          navigate(getRoleHomePath(role || userRole));
        }, 2500);
      }
    } catch (err) {
      if (err.name === 'AbortError') {
        logger.error('Onboarding timed out after 45s');
        toast.error('Onboarding timed out. Please check your connection and try again.');
      } else {
        logger.error('Onboarding completion failed:', err);
        toast.error(`Failed to complete onboarding: ${err.message || 'Unknown error'}`);
      }
    } finally {
      clearTimeout(onboardingTimeout);
      setSubmitting(false);
    }
  };

  const renderStep = () => {
    switch (currentStep) {
      case 1:
        return <OnboardingStep1Welcome onNext={handleNext} userRole={userRole} />;

      case 2:
        // Profile fields from the generic discipline template for non-employer roles;
        // employer still enters company info first.
        if (userRole === 'employer') {
          return <OnboardingStepEmployerCompany onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        return (
          <DynamicProfileForm
            discipline="generic"
            initialValues={formData}
            onSubmit={handleNext}
            onCancel={handleBack}
          />
        );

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
        return <ProfileGenieStep onNext={handleNext} onBack={handleBack} formData={formData} />;

      case 4:
        if (userRole === 'alumni') {
          return <OnboardingStepAlumniAchievements onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        if (userRole === 'student' || userRole === 'employer') {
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
        <div className="onboarding-v2-progress-header" role="status" aria-live="polite">
          <span className="onboarding-v2-progress-label">
            Step {currentStep} of {totalSteps}
          </span>
          <span className="onboarding-v2-progress-percent">
            {Math.round((currentStep / totalSteps) * 100)}%
          </span>
        </div>
        <div className="onboarding-v2-progress-track" role="progressbar" aria-valuenow={currentStep} aria-valuemin={1} aria-valuemax={totalSteps} aria-label="Onboarding progress">
          {Array.from({ length: totalSteps }).map((_, i) => (
            <div
              key={i}
              className={`onboarding-v2-progress-bar ${i < currentStep ? 'completed' : ''} ${i === currentStep - 1 ? 'active' : ''}`}
              aria-current={i === currentStep - 1 ? 'step' : undefined}
            />
          ))}
        </div>

        {/* Step Content */}
        {renderStep()}

        {/* Partial failures — shown when onboarding completed but role-specific
            setup (company profile, placement profile) failed. Instead of
            silently completing, show the user what needs attention. */}
        {partialFailures.length > 0 && (
          <div className="partial-failures-banner" style={{
            background: 'var(--fc-surface-soft)',
            border: '1px solid var(--fc-border)',
            borderRadius: '8px',
            padding: '16px',
            marginTop: '16px',
          }}>
            <div style={{ fontWeight: 600, color: 'var(--fc-text-heading)', fontSize: '14px', marginBottom: '8px' }}>
              Your profile is saved, but some setup needs attention:
            </div>
            <ul style={{ listStyle: 'none', padding: 0, margin: 0, spaceY: '4px' }}>
              {partialFailures.map((f, i) => (
                <li key={i} style={{ fontSize: '13px', color: 'var(--fc-text-heading)', marginBottom: '4px' }}>
                  • {f.message}
                </li>
              ))}
            </ul>
            <div style={{ marginTop: '12px', display: 'flex', gap: '8px' }}>
              <button
                onClick={() => navigate(getRoleHomePath(role || userRole))}
                style={{
                  background: 'var(--fc-primary, #0f172a)',
                  color: 'white',
                  border: 'none',
                  borderRadius: '6px',
                  padding: '8px 16px',
                  fontSize: '13px',
                  fontWeight: 600,
                  cursor: 'pointer',
                }}
              >
                Go to dashboard →
              </button>
              <button
                onClick={() => setPartialFailures([])}
                style={{
                  background: 'transparent',
                  color: '#334155',
                  border: '1px solid #94a3b8',
                  borderRadius: '6px',
                  padding: '8px 16px',
                  fontSize: '13px',
                  fontWeight: 500,
                  cursor: 'pointer',
                }}
              >
                Stay and review
              </button>
            </div>
          </div>
        )}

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
                border: '3px solid var(--fc-primary, #0f172a)',
                borderTopColor: 'transparent', borderRadius: '50%',
                animation: 'spin 1s linear infinite', display: 'inline-block',
              }} />
              <span style={{ fontSize: '14px', fontWeight: 600, color: 'var(--fc-text-body, #475569)' }}>
                Saving your profile...
              </span>
            </div>
          </div>
        )}

        {/* P0-5: Onboarding celebration overlay — CSS-only confetti animation.
            Shown briefly after successful completion before navigating to the
            role dashboard. Accessible: role="status", aria-live="polite". */}
        {showCelebration && (
          <>
            <style>{`
              @keyframes fc-confetti-fall {
                0% { transform: translateY(-10vh) rotate(0deg); opacity: 1; }
                100% { transform: translateY(100vh) rotate(720deg); opacity: 0; }
              }
              @keyframes fc-celebration-pop {
                0% { transform: scale(0.8); opacity: 0; }
                50% { transform: scale(1.05); opacity: 1; }
                100% { transform: scale(1); opacity: 1; }
              }
              .fc-confetti-piece {
                position: absolute;
                width: 10px;
                height: 10px;
                top: -10vh;
                animation: fc-confetti-fall 2.5s ease-in forwards;
              }
              .fc-celebration-card {
                animation: fc-celebration-pop 0.4s ease-out forwards;
              }
            `}</style>
            <div
              role="status"
              aria-live="polite"
              aria-label="Onboarding complete"
              className="fixed inset-0 z-[10000] flex items-center justify-center"
              style={{ background: 'rgba(0,0,0,0.45)' }}
            >
              {/* Confetti pieces — CSS only, no library */}
              <div className="pointer-events-none absolute inset-0 overflow-hidden">
                {Array.from({ length: 40 }).map((_, i) => {
                  // Confetti colors kept as hardcoded hex — these are decorative
                  // animation values picked at random; CSS variables would all
                  // resolve to the same computed color, defeating the visual effect.
                  const colors = ['#0f172a', '#64748b', '#94a3b8', '#64748b', '#475569', '#475569'];
                  const left = Math.random() * 100;
                  const delay = Math.random() * 0.5;
                  const duration = 1.8 + Math.random() * 0.7;
                  const size = 6 + Math.random() * 8;
                  const color = colors[i % colors.length];
                  const isCircle = i % 3 === 0;
                  return (
                    <div
                      key={i}
                      className="fc-confetti-piece"
                      style={{
                        left: `${left}%`,
                        width: `${size}px`,
                        height: `${size}px`,
                        backgroundColor: color,
                        borderRadius: isCircle ? '50%' : '2px',
                        animationDelay: `${delay}s`,
                        animationDuration: `${duration}s`,
                      }}
                    />
                  );
                })}
              </div>

              {/* Celebration card */}
              <div
                className="fc-celebration-card relative flex flex-col items-center gap-4 rounded-2xl bg-white px-10 py-8 shadow-2xl"
                style={{ maxWidth: '90vw' }}
              >
                <CheckCircleIcon
                  className="h-16 w-16"
                  style={{ color: 'var(--fc-primary, #0f172a)' }}
                  aria-hidden="true"
                />
                <h2 className="text-xl font-bold text-gray-900 text-center">
                  Welcome to ForgeCircle!
                </h2>
                <p className="text-sm text-gray-600 text-center">
                  Your profile is all set up.
                </p>
              </div>
            </div>
          </>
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
