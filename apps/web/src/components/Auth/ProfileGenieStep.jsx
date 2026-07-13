import React, { useState, useEffect } from 'react';
import { supabase } from '../../utils/supabase';
import { useFeatureFlag } from '../../hooks/useFeatureFlag';

export default function ProfileGenieStep({ userData, onComplete, onSkip }) {
  const isProfileGenieEnabled = useFeatureFlag('profile_genie_enabled');
  const [state, setState] = useState('idle'); // idle | loading | done | error
  const [result, setResult] = useState(null);
  const [headline, setHeadline] = useState('');
  const [bio, setBio] = useState('');
  const [skills, setSkills] = useState([]);
  const [newSkill, setNewSkill] = useState('');

  // Auto-generate on mount (only if feature flag is enabled)
  useEffect(() => {
    if (isProfileGenieEnabled && userData?.name && userData?.department) {
      generate();
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []); // intentionally run only on mount — omitting generate, userData?.department, userData?.name

  const generate = async () => {
    if (!userData?.name || !userData?.department) {
      setState('error');
      return;
    }
    setState('loading');
    try {
      const { data, error } = await supabase.functions.invoke('generate-profile', {
        body: {
          name: userData.name,
          batchYear: userData.batchYear,
          department: userData.department,
        },
      });
      if (error) throw error;
      if (data?.fallback) throw new Error(data.message);
      setResult(data);
      setHeadline(data.headline || '');
      setBio(data.bio || '');
      setSkills(data.suggestedSkills || []);
      setState('done');
    } catch {
      setState('error');
    }
  };

  const removeSkill = (skillToRemove) => {
    setSkills(skills.filter((s) => s !== skillToRemove));
  };

  const addSkill = (e) => {
    e.preventDefault();
    if (newSkill.trim() && !skills.includes(newSkill.trim())) {
      setSkills([...skills, newSkill.trim()]);
      setNewSkill('');
    }
  };

  const handleSave = () => {
    onComplete?.({
      headline: headline.trim(),
      bio: bio.trim(),
      skills,
    });
  };

  if (state === 'loading') {
    return (
      <div className="rounded-xl bg-gradient-to-br from-indigo-50 to-purple-50 border border-indigo-200 p-6 text-center animate-pulse">
        <div className="text-2xl mb-2">✨</div>
        <p className="text-sm text-indigo-700 font-medium">Building your profile…</p>
        <p className="text-xs text-indigo-500 mt-1">Crafting headline, bio, and skills</p>
      </div>
    );
  }

  if (state === 'error') {
    return (
      <div className="rounded-xl bg-amber-50 border border-amber-200 p-5 space-y-3">
        <p className="text-sm text-amber-800">Could not generate profile. You can fill in manually below.</p>
        {/* Manual fill form */}
        <div className="space-y-3">
          <div>
            <label className="block text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1">Headline</label>
            <input
              type="text"
              value={headline}
              onChange={(e) => setHeadline(e.target.value)}
              placeholder="e.g., Software Engineer | Class of 2024"
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1">Bio</label>
            <textarea
              value={bio}
              onChange={(e) => setBio(e.target.value)}
              placeholder="Tell us about yourself..."
              rows={3}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>
          <div className="flex gap-2">
            <button
              onClick={handleSave}
              disabled={!headline.trim() && !bio.trim()}
              className="flex-1 px-4 py-2 bg-indigo-600 text-white rounded-lg text-sm font-medium hover:bg-indigo-700 disabled:opacity-50 transition-colors"
            >
              Save manually
            </button>
            <button
              onClick={onSkip}
              className="px-4 py-2 border border-gray-300 text-gray-600 rounded-lg text-sm hover:bg-gray-50"
            >
              Skip
            </button>
          </div>
        </div>
      </div>
    );
  }

  if (state !== 'done' || !result) return null;

  return (
    <div className="rounded-xl bg-white border border-indigo-200 border-t-4 border-t-purple-500 p-5 space-y-4 shadow-sm">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <span className="text-xl">✨</span>
          <h3 className="text-sm font-semibold text-gray-900">Your AI-crafted profile</h3>
        </div>
        <span className="text-[10px] text-gray-400 bg-gray-100 px-2 py-0.5 rounded-full">
          AI-generated — review before saving
        </span>
      </div>

      {/* Editable Headline */}
      <div>
        <label className="block text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1">
          Headline
        </label>
        <input
          type="text"
          value={headline}
          onChange={(e) => setHeadline(e.target.value)}
          className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm font-medium text-gray-900 focus:ring-2 focus:ring-indigo-500 focus:border-transparent"
        />
      </div>

      {/* Editable Bio */}
      <div>
        <label className="block text-xs font-semibold text-gray-500 uppercase tracking-wide mb-1">
          Bio
        </label>
        <textarea
          value={bio}
          onChange={(e) => setBio(e.target.value)}
          rows={4}
          className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm text-gray-700 leading-relaxed focus:ring-2 focus:ring-indigo-500 focus:border-transparent resize-none"
        />
      </div>

      {/* Editable Skills */}
      <div>
        <label className="block text-xs font-semibold text-gray-500 uppercase tracking-wide mb-2">
          Skills
        </label>
        <div className="flex flex-wrap gap-2 mb-2">
          {skills.map((skill) => (
            <span
              key={skill}
              className="inline-flex items-center gap-1 px-2 py-1 bg-purple-100 text-purple-800 text-xs rounded-full"
            >
              {skill}
              <button
                onClick={() => removeSkill(skill)}
                className="text-purple-600 hover:text-purple-900 font-medium"
                type="button"
              >
                ×
              </button>
            </span>
          ))}
        </div>
        <form onSubmit={addSkill} className="flex gap-2">
          <input
            type="text"
            value={newSkill}
            onChange={(e) => setNewSkill(e.target.value)}
            placeholder="Add skill..."
            className="flex-1 rounded-lg border border-slate-300 px-3 py-1.5 text-sm"
          />
          <button
            type="submit"
            disabled={!newSkill.trim()}
            className="px-3 py-1.5 bg-gray-100 text-gray-700 rounded-lg text-sm font-medium hover:bg-gray-200 disabled:opacity-50"
          >
            Add
          </button>
        </form>
      </div>

      {/* Actions */}
      <div className="flex gap-2 pt-2 border-t border-gray-100">
        <button
          onClick={handleSave}
          className="flex-1 px-4 py-2 bg-indigo-600 text-white rounded-lg text-sm font-medium hover:bg-indigo-700 transition-colors"
        >
          Save this profile
        </button>
        <button
          onClick={onSkip}
          className="px-4 py-2 border border-gray-300 text-gray-600 rounded-lg text-sm hover:bg-gray-50"
        >
          Skip for now
        </button>
      </div>
    </div>
  );
}
