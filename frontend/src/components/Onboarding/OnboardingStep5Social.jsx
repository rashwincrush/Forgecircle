import React, { useState } from 'react';
import { Button } from '../ui/button';
import { Input } from '../ui/input';
import { Label } from '../ui/label';

export default function OnboardingStep5_Social({ onNext, onBack, userRole, formData }) {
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
    <form onSubmit={handleSubmit} className="space-y-6">
      <div>
        <h2 className="text-2xl font-bold text-gray-900 mb-2">
          Social Links
        </h2>
        <p className="text-gray-600">
          Add your social profiles to help others connect with you.
        </p>
      </div>

      <div>
        <Label htmlFor="linkedinProfile">LinkedIn Profile</Label>
        <Input
          id="linkedinProfile"
          name="linkedinProfile"
          type="url"
          value={data.linkedinProfile}
          onChange={handleChange}
          className="mt-1"
          placeholder="https://linkedin.com/in/yourprofile"
        />
      </div>

      <div>
        <Label htmlFor="twitterProfile">Twitter/X Profile</Label>
        <Input
          id="twitterProfile"
          name="twitterProfile"
          type="url"
          value={data.twitterProfile}
          onChange={handleChange}
          className="mt-1"
          placeholder="https://twitter.com/yourhandle"
        />
      </div>

      <div>
        <Label htmlFor="websiteUrl">Website / Portfolio</Label>
        <Input
          id="websiteUrl"
          name="websiteUrl"
          type="url"
          value={data.websiteUrl}
          onChange={handleChange}
          className="mt-1"
          placeholder="https://yourwebsite.com"
        />
      </div>

      <div className="bg-gray-50 rounded-lg p-4">
        <p className="text-sm text-gray-600">
          <strong>Optional:</strong> You can add these later in your profile settings.
        </p>
      </div>

      <div className="flex gap-3">
        <Button type="button" variant="outline" onClick={onBack}>
          Back
        </Button>
        <Button type="submit" className="flex-1">
          Complete Onboarding
        </Button>
      </div>
    </form>
  );
}
