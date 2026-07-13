import React, { useState } from 'react';

export default function OnboardingStep4Mentorship({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    mentorshipTopics: formData.mentorshipTopics || [],
    availability: formData.availability || '',
    interests: formData.interests || [],
  });

  const topicOptions = [
    'Career Guidance', 'Technical Skills', 'Industry Insights', 'Leadership',
    'Entrepreneurship', 'Work-Life Balance', 'Networking', 'Job Search',
  ];

  const interestOptions = [
    'Job Alerts', 'Mentorship', 'Networking Events', 'Alumni News', 'Industry Updates',
  ];

  const handleTopicToggle = (topic) => {
    setData({
      ...data,
      mentorshipTopics: data.mentorshipTopics.includes(topic)
        ? data.mentorshipTopics.filter(t => t !== topic)
        : [...data.mentorshipTopics, topic],
    });
  };

  const handleInterestToggle = (interest) => {
    setData({
      ...data,
      interests: data.interests.includes(interest)
        ? data.interests.filter(i => i !== interest)
        : [...data.interests, interest],
    });
  };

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
        {userRole === 'mentor' ? 'Mentorship Setup' : 'Your Interests'}
      </h2>
      <p className="onboarding-v2-step-desc">
        {userRole === 'mentor'
          ? 'Tell us about your mentorship expertise and availability.'
          : 'Select areas you are interested in.'}
      </p>

      {userRole === 'mentor' && (
        <>
          <div className="auth-v2-field">
            <label className="auth-v2-label" htmlFor="mentorshipTopics">Mentorship Topics *</label>
            <div className="auth-v2-hint" style={{ marginBottom: '12px' }}>Select topics you can mentor on:</div>
            <div className="onboarding-v2-checkbox-grid">
              {topicOptions.map((topic, index) => (
                <label key={topic} className="onboarding-v2-checkbox-item">
                  <input
                    type="checkbox"
                    id={index === 0 ? 'mentorshipTopics' : undefined}
                    checked={data.mentorshipTopics.includes(topic)}
                    onChange={() => handleTopicToggle(topic)}
                  />
                  <span>{topic}</span>
                </label>
              ))}
            </div>
          </div>

          <div className="auth-v2-field">
            <label className="auth-v2-label" htmlFor="availability">Availability *</label>
            <select
              name="availability"
              id="availability"
              value={data.availability}
              onChange={handleChange}
              required
              className="onboarding-v2-select"
            >
              <option value="">Select availability</option>
              <option value="weekly">Weekly (1-2 hours/week)</option>
              <option value="biweekly">Bi-weekly (1-2 hours/2 weeks)</option>
              <option value="monthly">Monthly (1-2 hours/month)</option>
              <option value="flexible">Flexible (as needed)</option>
            </select>
          </div>
        </>
      )}

      {userRole === 'student' && (
        <div className="auth-v2-field">
          <label className="auth-v2-label" htmlFor="interests">Your Interests *</label>
          <div className="auth-v2-hint" style={{ marginBottom: '12px' }}>Select what you are interested in:</div>
          <div className="onboarding-v2-checkbox-grid">
            {interestOptions.map((interest, index) => (
              <label key={interest} className="onboarding-v2-checkbox-item">
                <input
                  type="checkbox"
                  id={index === 0 ? 'interests' : undefined}
                  checked={data.interests.includes(interest)}
                  onChange={() => handleInterestToggle(interest)}
                />
                <span>{interest}</span>
              </label>
            ))}
          </div>
        </div>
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
