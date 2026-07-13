import React, { useState } from 'react';

export default function OnboardingStep5Social({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    linkedinProfile: formData.linkedinProfile || '',
    twitterProfile: formData.twitterProfile || '',
    websiteUrl: formData.websiteUrl || '',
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
      <h2 className="onboarding-v2-step-title">Social Links</h2>
      <p className="onboarding-v2-step-desc">Add your social profiles to help others connect with you.</p>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="linkedinProfile">LinkedIn Profile</label>
        <input
          id="linkedinProfile"
          name="linkedinProfile"
          type="url"
          value={data.linkedinProfile}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="https://linkedin.com/in/yourprofile"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="twitterProfile">Twitter/X Profile</label>
        <input
          id="twitterProfile"
          name="twitterProfile"
          type="url"
          value={data.twitterProfile}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="https://twitter.com/yourhandle"
        />
      </div>

      <div className="auth-v2-field">
        <label className="auth-v2-label" htmlFor="websiteUrl">Website / Portfolio</label>
        <input
          id="websiteUrl"
          name="websiteUrl"
          type="url"
          value={data.websiteUrl}
          onChange={handleChange}
          className="auth-v2-input"
          placeholder="https://yourwebsite.com"
        />
      </div>

      <div className="onboarding-v2-info-box">
        <strong>Optional:</strong> You can add these later in your profile settings.
      </div>

      <div style={{ display: 'flex', gap: '12px', marginTop: '24px' }}>
        <button type="button" onClick={onBack} className="auth-v2-btn-secondary" style={{ flex: 1, marginBottom: 0 }}>
          Back
        </button>
        <button type="submit" className="auth-v2-btn-primary" style={{ flex: 1, marginBottom: 0 }}>
          Complete Onboarding
        </button>
      </div>
    </form>
  );
}
