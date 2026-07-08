import React, { useState } from 'react';

export default function OnboardingStepEmployerCompany({ onNext, onBack, formData }) {
  const [data, setData] = useState({
    companyName: formData.companyName || '',
    industry: formData.industry || '',
    companyWebsite: formData.companyWebsite || '',
    companyLocation: formData.companyLocation || '',
    companyLinkedinUrl: formData.companyLinkedinUrl || '',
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
      <h2 className="onboarding-v2-step-title">Company Information</h2>
      <p className="onboarding-v2-step-desc">
        Tell us about your company. This creates your company profile that candidates will see.
      </p>

      <div className="auth-v2-field">
        <label className="auth-v2-label">Company Name *</label>
        <input
          name="companyName"
          value={data.companyName}
          onChange={handleChange}
          required
          className="auth-v2-input"
          placeholder="e.g., Acme Technologies"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label">Industry *</label>
        <input
          name="industry"
          value={data.industry}
          onChange={handleChange}
          required
          className="auth-v2-input"
          placeholder="e.g., Technology, Healthcare, Finance"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label">Company Website</label>
        <input
          name="companyWebsite"
          type="url"
          value={data.companyWebsite}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="https://yourcompany.com"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label">Company Location</label>
        <input
          name="companyLocation"
          value={data.companyLocation}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="e.g., Bangalore, India"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label">Company LinkedIn URL</label>
        <input
          name="companyLinkedinUrl"
          type="url"
          value={data.companyLinkedinUrl}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="https://linkedin.com/company/yourcompany"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label">Company Size *</label>
        <select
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
