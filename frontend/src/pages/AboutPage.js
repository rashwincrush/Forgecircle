import React, { useEffect } from 'react';
import { useNavigate } from 'react-router-dom';
import Logo from '../components/common/Logo';
import { PRODUCT_NAME } from '../constants/branding';

const AboutPage = () => {
  useEffect(() => {
    requestAnimationFrame(() => {
      window.scrollTo({ top: 0, behavior: 'auto' });
    });
  }, []);
  const navigate = useNavigate();
  return (
    <div className="min-h-screen bg-gradient-to-br from-gray-50 to-ocean-50">
      <div className="max-w-5xl mx-auto px-4 py-8">
        <div className="flex items-center justify-between mb-6">
          <button
            onClick={() => navigate(-1)}
            aria-label="Go back"
            className="inline-flex items-center gap-2 px-3 py-2 rounded-lg text-ocean-700 hover:bg-ocean-50 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          >
            <svg className="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path strokeLinecap="round" strokeLinejoin="round" strokeWidth="2" d="M15 19l-7-7 7-7"/></svg>
            <span className="text-sm font-medium">Back</span>
          </button>
          <a href="/" target="_self" className="inline-flex items-center gap-2 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2" aria-label={`${PRODUCT_NAME} Home`}>
            <Logo className="h-8 w-auto" showLabel />
          </a>
        </div>

        <div className="bg-white shadow-xl rounded-2xl p-6 md:p-10">
          <h1 className="text-3xl md:text-4xl font-bold text-gray-900 mb-6">About {PRODUCT_NAME}</h1>
          <div className="prose prose-lg max-w-none text-gray-700">
            <p className="text-lg leading-relaxed mb-6">
              {PRODUCT_NAME} is a digital platform for alumni communities to stay connected, share opportunities,
              and support current students. Members can discover peers in the directory, attend events, explore jobs,
              and participate in mentorship programs—all in one place.
            </p>

            <h2 className="text-2xl font-bold text-gray-900 mt-8 mb-4">What you can do</h2>
            <ul className="list-disc list-inside space-y-2 text-gray-700 mb-6">
              <li>Find and connect with alumni across industries and locations.</li>
              <li>Register for reunions, webinars, and networking events.</li>
              <li>Browse and post job opportunities within the community.</li>
              <li>Request or offer mentorship to support career growth.</li>
              <li>Join interest groups and stay engaged with your network.</li>
            </ul>

            <h2 className="text-2xl font-bold text-gray-900 mt-8 mb-4">Community principles</h2>
            <ul className="list-disc list-inside space-y-2 text-gray-700 mb-6">
              <li>Respectful, professional interaction among all members.</li>
              <li>Accurate profiles and honest representation of experience.</li>
              <li>Privacy-aware sharing—control what you publish in the directory.</li>
              <li>Volunteer spirit: give back through mentoring, events, and referrals.</li>
            </ul>

            <h2 className="text-2xl font-bold text-gray-900 mt-8 mb-4">Get started</h2>
            <p>
              Create an account to access the full directory, job board, events calendar, and mentorship features.
              Approved members can update their profile anytime and choose how they appear to other alumni.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
};

export default AboutPage;
