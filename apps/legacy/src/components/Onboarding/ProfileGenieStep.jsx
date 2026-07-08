import React from 'react';
import ProfileGenieStep from '../Auth/ProfileGenieStep';
import { Button } from '../ui/button';

export default function ProfileGenieStepWrapper({ onNext, onBack, formData }) {
  const userData = {
    name: `${formData.firstName || ''} ${formData.lastName || ''}`.trim(),
    batchYear: formData.graduationYear || formData.expectedGraduationYear,
    department: formData.department,
  };

  const handleComplete = (profileData) => {
    onNext(profileData);
  };

  const handleSkip = () => {
    onNext({}); // Skip with empty data
  };

  return (
    <div className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold text-gray-900 mb-2">
          Let AI Help You Write Your Profile
        </h2>
        <p className="text-gray-600">
          Based on your background, we can generate a headline, bio, and suggested skills.
        </p>
      </div>

      <ProfileGenieStep
        userData={userData}
        onComplete={handleComplete}
        onSkip={handleSkip}
      />

      <div className="flex gap-3">
        <Button variant="outline" onClick={onBack}>
          Back
        </Button>
      </div>
    </div>
  );
}
