import React from 'react';
import { Button } from '../ui/button';
import { CheckCircleIcon, AcademicCapIcon, BriefcaseIcon, UserGroupIcon, BuildingOfficeIcon } from '@heroicons/react/24/outline';

export default function OnboardingStep1_Welcome({ onNext, userRole }) {
  const handleRoleSelection = (role) => {
    onNext({ selectedRole: role });
  };

  const roleConfig = {
    alumni: {
      icon: AcademicCapIcon,
      title: 'Alumni',
      description: 'Connect with fellow graduates, mentor students, and grow your network',
    },
    student: {
      icon: AcademicCapIcon,
      title: 'Student',
      description: 'Find mentors, discover opportunities, and prepare for your career',
    },
    employer: {
      icon: BriefcaseIcon,
      title: 'Employer',
      description: 'Post jobs, connect with talent, and build your employer brand',
    },
    mentor: {
      icon: UserGroupIcon,
      title: 'Mentor',
      description: 'Share your experience, guide others, and make an impact',
    },
    placement_officer: {
      icon: BuildingOfficeIcon,
      title: 'Placement Officer',
      description: 'Manage placements, track outcomes, and support students',
    },
  };

  return (
    <div className="text-center">
      <h1 className="text-3xl font-bold text-gray-900 mb-2">
        Welcome to Alumni Network
      </h1>
      <p className="text-gray-600 mb-8">
        Let's personalize your experience. Tell us about your role.
      </p>

      <div className="grid grid-cols-1 md:grid-cols-2 gap-4 mb-8">
        {Object.entries(roleConfig).map(([key, config]) => {
          const Icon = config.icon;
          return (
            <button
              key={key}
              onClick={() => handleRoleSelection(key)}
              className={`p-6 rounded-xl border-2 transition-all ${
                userRole === key
                  ? 'border-ocean-600 bg-ocean-50'
                  : 'border-gray-200 hover:border-ocean-300 hover:bg-ocean-50/50'
              }`}
            >
              <Icon className="h-8 w-8 mx-auto mb-3 text-ocean-600" />
              <h3 className="font-semibold text-gray-900 mb-1">{config.title}</h3>
              <p className="text-sm text-gray-600">{config.description}</p>
            </button>
          );
        })}
      </div>

      {userRole && (
        <div className="flex items-center justify-center gap-2 text-ocean-600 mb-4">
          <CheckCircleIcon className="h-5 w-5" />
          <span className="font-medium">Selected: {roleConfig[userRole]?.title}</span>
        </div>
      )}

      <Button
        onClick={() => onNext({ roleConfirmed: true })}
        disabled={!userRole}
        className="w-full"
        size="lg"
      >
        Continue
      </Button>
    </div>
  );
}
