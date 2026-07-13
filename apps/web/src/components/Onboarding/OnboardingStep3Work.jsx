import React, { useState } from 'react';

export default function OnboardingStep3Work({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    companyName: formData.companyName || '',
    jobTitle: formData.jobTitle || '',
    location: formData.location || '',
    industry: formData.industry || '',
    companySize: formData.companySize || '',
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
      <h2 className="onboarding-v2-step-title">
        {userRole === 'alumni' ? 'Work Information' : 'Company Information'}
      </h2>
      <p className="onboarding-v2-step-desc">
        {userRole === 'alumni' ? 'Tell us about your current work and career.' : 'Tell us about your company.'}
      </p>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="companyName">Company Name *</label>
        <input
          id="companyName"
          name="companyName"
          value={data.companyName}
          onChange={handleChange}
          required
          className="auth-v2-input"
          placeholder="e.g., Google, Microsoft, Startup Inc."
        />
      </div>

      {userRole === 'alumni' && (
        <div className="auth-v2-field">
          <label className="auth-v2-label" htmlFor="jobTitle">Job Title *</label>
          <input
            id="jobTitle"
            name="jobTitle"
            value={data.jobTitle}
            onChange={handleChange}
            required
            className="auth-v2-input"
            placeholder="e.g., Senior Software Engineer"
          />
        </div>
      )}

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="location">Location *</label>
        <input
          id="location"
          name="location"
          value={data.location}
          onChange={handleChange}
          required
          className="auth-v2-input"
          placeholder="e.g., San Francisco, CA"
        />
      </div>

      {userRole === 'employer' && (
        <>
          <div className="auth-v2-field">
            <label className="auth-v2-label" htmlFor="industry">Industry *</label>
            <input
              id="industry"
              name="industry"
              value={data.industry}
              onChange={handleChange}
              required
              className="auth-v2-input"
              placeholder="e.g., Technology, Healthcare, Finance"
            />
          </div>
          <div className="auth-v2-field">
            <label className="auth-v2-label" htmlFor="companySize">Company Size *</label>
            <select
              id="companySize"
              name="companySize"
              value={data.companySize}
              onChange={handleChange}
              required
              className="onboarding-v2-select"
            >
              <option value="">Select company size</option>
              <option value="1-10">1-10 employees</option>
              <option value="11-50">11-50 employees</option>
              <option value="51-200">51-200 employees</option>
              <option value="201-500">201-500 employees</option>
              <option value="501-1000">501-1000 employees</option>
              <option value="1000+">1000+ employees</option>
            </select>
          </div>
        </>
      )}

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
