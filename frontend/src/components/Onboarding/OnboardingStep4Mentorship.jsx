import React, { useState } from 'react';
import { Button } from '../ui/button';
import { Label } from '../ui/label';
import { Checkbox } from '../ui/checkbox';

export default function OnboardingStep4_Mentorship({ onNext, onBack, userRole, formData }) {
  const [data, setData] = useState({
    mentorshipTopics: formData.mentorshipTopics || [],
    availability: formData.availability || '',
    interests: formData.interests || [],
  });

  const topicOptions = [
    'Career Guidance',
    'Technical Skills',
    'Industry Insights',
    'Leadership',
    'Entrepreneurship',
    'Work-Life Balance',
    'Networking',
    'Job Search',
  ];

  const interestOptions = [
    'Job Alerts',
    'Mentorship',
    'Networking Events',
    'Alumni News',
    'Industry Updates',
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
    <form onSubmit={handleSubmit} className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold text-gray-900 mb-2">
          {userRole === 'mentor' ? 'Mentorship Setup' : 'Your Interests'}
        </h2>
        <p className="text-gray-600">
          {userRole === 'mentor'
            ? 'Tell us about your mentorship expertise and availability.'
            : 'Select areas you are interested in.'}
        </p>
      </div>

      {userRole === 'mentor' && (
        <>
          <div>
            <Label>Mentorship Topics *</Label>
            <p className="text-sm text-gray-500 mb-2">Select topics you can mentor on:</p>
            <div className="grid grid-cols-2 gap-2">
              {topicOptions.map((topic) => (
                <label key={topic} className="flex items-center space-x-2 p-2 border rounded-lg hover:bg-gray-50 cursor-pointer">
                  <Checkbox
                    checked={data.mentorshipTopics.includes(topic)}
                    onCheckedChange={() => handleTopicToggle(topic)}
                  />
                  <span className="text-sm">{topic}</span>
                </label>
              ))}
            </div>
          </div>

          <div>
            <Label htmlFor="availability">Availability *</Label>
            <select
              id="availability"
              name="availability"
              value={data.availability}
              onChange={handleChange}
              required
              className="mt-1 w-full border border-gray-300 rounded-lg px-3 py-2"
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
        <div>
          <Label>Your Interests *</Label>
          <p className="text-sm text-gray-500 mb-2">Select what you are interested in:</p>
          <div className="grid grid-cols-2 gap-2">
            {interestOptions.map((interest) => (
              <label key={interest} className="flex items-center space-x-2 p-2 border rounded-lg hover:bg-gray-50 cursor-pointer">
                <Checkbox
                  checked={data.interests.includes(interest)}
                  onCheckedChange={() => handleInterestToggle(interest)}
                />
                <span className="text-sm">{interest}</span>
              </label>
            ))}
          </div>
        </div>
      )}

      <div className="flex gap-3">
        <Button type="button" variant="outline" onClick={onBack}>
          Back
        </Button>
        <Button type="submit" className="flex-1">
          Next
        </Button>
      </div>
    </form>
  );
}
