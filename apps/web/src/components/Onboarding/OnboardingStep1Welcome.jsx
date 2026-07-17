import React, { useState } from 'react';

const ROLE_ICONS = {
  alumni: '\uD83C\uDF93',
  student: '\uD83D\uDCDA',
  employer: '\uD83D\uDCBC',
  mentor: '\uD83D\uDC65',
  placement_officer: '\uD83C\uDFE2',
};

const ROLE_CONFIG = {
  alumni: { title: 'Alumni', description: 'Connect with fellow graduates, mentor students, and grow your network' },
  student: { title: 'Student', description: 'Find mentors, discover opportunities, and prepare for your career' },
  employer: { title: 'Employer', description: 'Post jobs, connect with talent, and build your employer brand' },
  mentor: { title: 'Mentor', description: 'Share your experience, guide others, and make an impact' },
  placement_officer: { title: 'Placement Officer', description: 'Manage placements, track outcomes, and support students' },
};

export default function OnboardingStep1Welcome({ onNext, userRole }) {
  // Local state tracks the user's selection on this screen.
  // Defaults to the role already on the profile (userRole).
  const [selectedRole, setSelectedRole] = useState(userRole || null);

  const handleRoleSelect = (role) => {
    setSelectedRole(role);
  };

  const handleContinue = () => {
    if (!selectedRole) return;
    // Pass both the selected role and the confirmation flag to the wizard.
    // The wizard uses roleConfirmed to know the user acknowledged their role,
    // and selectedRole to detect if the user wants to switch from their DB role.
    onNext({ selectedRole, roleConfirmed: true });
  };

  return (
    <div className="text-center">
      <h2 className="onboarding-v2-step-title">Welcome to ForgeCircle</h2>
      <p className="onboarding-v2-step-desc">Let's personalize your experience. Confirm your role to continue.</p>

      <div className="onboarding-v2-role-grid">
        {Object.entries(ROLE_CONFIG).map(([key, config]) => (
          <button
            key={key}
            onClick={() => handleRoleSelect(key)}
            className={`onboarding-v2-role-select ${selectedRole === key ? 'selected' : ''}`}
          >
            <div className="onboarding-v2-role-select-icon">{ROLE_ICONS[key]}</div>
            <div className="onboarding-v2-role-select-title">{config.title}</div>
            <div className="onboarding-v2-role-select-desc">{config.description}</div>
          </button>
        ))}
      </div>

      {selectedRole && (
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', gap: '8px', color: 'var(--fc-primary)', marginBottom: '16px' }}>
          <span style={{ fontSize: '18px' }}>{'\u2713'}</span>
          <span style={{ fontWeight: 600, fontSize: '14px' }}>Selected: {ROLE_CONFIG[selectedRole]?.title}</span>
        </div>
      )}

      <button
        onClick={handleContinue}
        disabled={!selectedRole}
        className="auth-v2-btn-primary"
      >
        Continue
      </button>
    </div>
  );
}
