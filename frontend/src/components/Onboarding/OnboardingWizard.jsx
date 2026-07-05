import React, { useState, useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import { supabase } from '../../utils/supabase';
import { Progress } from '../ui/progress';
import { Button } from '../ui/button';
import toast from 'react-hot-toast';

// Step components
import OnboardingStep1Welcome from './OnboardingStep1Welcome';
import OnboardingStep2Basics from './OnboardingStep2Basics';
import OnboardingStep3Work from './OnboardingStep3Work';
import OnboardingStep4Mentorship from './OnboardingStep4Mentorship';
import OnboardingStep5Social from './OnboardingStep5Social';
import ProfileGenieStep from './ProfileGenieStep';

const STORAGE_KEY = 'onboarding_state';

export default function OnboardingWizard() {
  const navigate = useNavigate();
  const [currentStep, setCurrentStep] = useState(1);
  const [totalSteps, setTotalSteps] = useState(5);
  const [formData, setFormData] = useState({});
  const [userRole, setUserRole] = useState(null);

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
      // Ignore localStorage errors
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

      const { data: profile } = await supabase
        .from('profiles')
        .select('role')
        .eq('id', user.id)
        .single();

      setUserRole(profile?.role);

      // Set total steps based on role
      const stepsByRole = {
        alumni: 5,
        student: 4,
        employer: 4,
        mentor: 4,
        placement_officer: 3,
      };
      setTotalSteps(stepsByRole[profile?.role] || 5);
    };
    fetchRole();
  }, [navigate]);

  const handleNext = async (data) => {
    setFormData(prev => ({ ...prev, ...data }));
    if (currentStep < totalSteps) {
      setCurrentStep(prev => prev + 1);
    } else {
      await completeOnboarding();
    }
  };

  const handleBack = () => {
    if (currentStep > 1) {
      setCurrentStep(prev => prev - 1);
    }
  };

  const handleSkip = async () => {
    try {
      const { data: { user } } = await supabase.auth.getUser();
      await supabase
        .from('profiles')
        .update({ 
          onboarding_skipped: true,
          onboarding_completed_at: new Date().toISOString()
        })
        .eq('id', user.id);
      
      localStorage.removeItem(STORAGE_KEY);
      toast.success('Onboarding skipped. You can complete it later.');
      navigate('/dashboard');
    } catch (err) {
      toast.error('Failed to skip onboarding');
    }
  };

  const completeOnboarding = async () => {
    try {
      const { data: { user } } = await supabase.auth.getUser();
      
      // Update profile with onboarding data
      await supabase
        .from('profiles')
        .update({
          ...formData,
          is_profile_complete: true,
          onboarding_completed_at: new Date().toISOString(),
        })
        .eq('id', user.id);

      localStorage.removeItem(STORAGE_KEY);
      toast.success('Onboarding complete!');
      navigate('/dashboard');
    } catch (err) {
      toast.error('Failed to complete onboarding');
    }
  };

  const renderStep = () => {
    switch (currentStep) {
      case 1:
        return <OnboardingStep1Welcome onNext={handleNext} userRole={userRole} />;
      case 2:
        return <OnboardingStep2Basics onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
      case 3:
        if (userRole === 'alumni' || userRole === 'employer') {
          return <OnboardingStep3Work onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
        }
        if (userRole === 'student' || userRole === 'mentor') {
          return <OnboardingStep4Mentorship onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
        }
        return <ProfileGenieStep onNext={handleNext} onBack={handleBack} formData={formData} />;
      case 4:
        if (userRole === 'alumni') {
          return <ProfileGenieStep onNext={handleNext} onBack={handleBack} formData={formData} />;
        }
        if (userRole === 'student' || userRole === 'employer' || userRole === 'mentor') {
          return <OnboardingStep5Social onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
        }
        return null;
      case 5:
        return <OnboardingStep5Social onNext={handleNext} onBack={handleBack} userRole={userRole} formData={formData} />;
      default:
        return null;
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-ocean-50 to-ocean-100 flex items-center justify-center p-4">
      <div className="max-w-2xl w-full bg-white rounded-2xl shadow-xl p-8">
        {/* Progress Bar */}
        <div className="mb-8">
          <div className="flex justify-between items-center mb-2">
            <span className="text-sm font-medium text-gray-600">
              Step {currentStep} of {totalSteps}
            </span>
            <span className="text-sm font-medium text-ocean-600">
              {Math.round((currentStep / totalSteps) * 100)}%
            </span>
          </div>
          <Progress value={(currentStep / totalSteps) * 100} className="h-2" />
        </div>

        {/* Step Content */}
        {renderStep()}

        {/* Navigation */}
        <div className="mt-8 flex justify-between">
          <Button
            variant="outline"
            onClick={handleBack}
            disabled={currentStep === 1}
          >
            Back
          </Button>
          <Button
            variant="ghost"
            onClick={handleSkip}
            className="text-gray-600"
          >
            Complete Later
          </Button>
        </div>
      </div>
    </div>
  );
}
