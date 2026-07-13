import React, { useState } from 'react';

// Employer-specific Step 3: "Your Role"
// Collects the employer's personal info (their job title, department, bio)
// — NOT company info (that was Step 2: OnboardingStepEmployerCompany)
export default function OnboardingStepEmployerRole({ onNext, onBack, formData }) {
  const [data, setData] = useState({
    jobTitle: formData.jobTitle || '',
    department: formData.department || '',
    phone: formData.phone || '',
    about: formData.about || '',
    linkedinProfile: formData.linkedinProfile || '',
  });

  const handleChange = (e) => {
    setData({ ...data, [e.target.name]: e.target.value });
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    onNext(data);
  };

  return (
    <form onSubmit={handleSubmit}>
      <h2 className="onboarding-v2-step-title">Your Role</h2>
      <p className="onboarding-v2-step-desc">
        Tell us about your role at the company. This helps candidates connect with the right person.
      </p>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="jobTitle">Your Job Title *</label>
        <input
          name="jobTitle"
          id="jobTitle"
          value={data.jobTitle}
          onChange={handleChange}
          required
          className="auth-v2-input"
          placeholder="e.g., Talent Acquisition Manager, HR Director"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="department">Department</label>
        <input
          name="department"
          id="department"
          value={data.department}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="e.g., Human Resources, Engineering, Operations"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="phone">Phone</label>
        <input
          name="phone"
          id="phone"
          type="tel"
          value={data.phone}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="e.g., +91 98765 43210"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="linkedinProfile">LinkedIn Profile</label>
        <input
          name="linkedinProfile"
          id="linkedinProfile"
          type="url"
          value={data.linkedinProfile}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="https://linkedin.com/in/yourprofile"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="about">About You</label>
        <textarea
          name="about"
          id="about"
          value={data.about}
          onChange={handleChange}
          rows={3}
          className="auth-v2-input"
          placeholder="Brief bio — what do you do, what roles do you hire for?"
        />
      </div>

      <div style={{ display: 'flex', gap: '12px', marginTop: '24px' }}>
        <button type="button" onClick={onBack} className="auth-v2-btn-secondary" style={{ flex: 1, marginBottom: 0 }}>
          Back
        </button>
        <button type="submit" className="auth-v2-btn-primary" style={{ flex: 1, marginBottom: 0 }}>
          Next
        </button>
      </div>
    </form>
  );
}
