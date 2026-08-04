import React, { useEffect } from 'react';
import SupportPageHeader from '../components/common/SupportPageHeader';

const PrivacyPolicy = () => {
  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'auto' });
  }, []);

  const sections = [
    {
      title: '1. Introduction',
      content:
        'This Privacy Policy describes how the alumni platform collects, uses, stores, and protects your personal information. This policy is currently under review by the compliance/legal team and has not been finalized. The platform is not yet GDPR or DPDP compliant and should not be used for regulated personal data until legal approval is complete.',
    },
    {
      title: '2. Information We Collect',
      content:
        'We may collect account information (name, email, role), profile details (education, work history, location), activity data (event RSVPs, job applications, messages), and technical data (IP address, browser type) necessary to operate the platform.',
    },
    {
      title: '3. How We Use Your Information',
      content:
        'Your information is used to provide platform services (directory, jobs, events, mentorship, messaging), improve user experience, send relevant notifications, and comply with legal obligations.',
    },
    {
      title: '4. Data Sharing and Disclosure',
      content:
        'We do not sell your personal data. Data may be shared with other authenticated users according to your privacy settings and with service providers who help operate the platform under strict confidentiality agreements.',
    },
    {
      title: '5. Data Security',
      content:
        'We implement appropriate technical and organizational measures to protect your data, including encryption, access controls, and regular security reviews.',
    },
    {
      title: '6. Your Rights',
      content:
        'Depending on your jurisdiction, you may have rights to access, correct, delete, or export your personal data. Contact the platform administrator to exercise these rights.',
    },
    {
      title: '7. Cookies and Tracking',
      content:
        'We use cookies and similar technologies to maintain sessions, remember preferences, and analyze platform usage. You can manage cookie preferences through your browser settings.',
    },
    {
      title: '8. Changes to This Policy',
      content:
        'This Privacy Policy may be updated from time to time. We will notify users of material changes through the platform or by email.',
    },
    {
      title: '9. Contact Us',
      content:
        'If you have questions or concerns about this Privacy Policy or your data, please contact the platform administrator or use the Help / Contact page.',
    },
  ];

  return (
    <div className="min-h-screen bg-gradient-to-br from-gray-50 to-ocean-50">
      <div className="max-w-4xl mx-auto px-4 py-8">
        <SupportPageHeader hideBackWhenFromRegistration />

        <div className="bg-white shadow-xl rounded-2xl p-6 md:p-10">
          <h1 className="text-3xl font-bold mb-2 text-center">Privacy Policy</h1>
          <p className="text-center text-sm text-gray-500 mb-8">
            Last updated: Pending legal approval
          </p>

          <div className="mb-8 rounded-lg border border-slate-200 bg-slate-50 px-4 py-3">
            <p className="text-sm text-slate-800">
              <strong>Status:</strong> This privacy policy is a draft placeholder. The final legal text must be reviewed and approved by the compliance/legal team before production release.
            </p>
          </div>

          {sections.map((section, index) => (
            <section key={index} className="mb-8">
              <h2 className="text-2xl font-semibold mb-4">{section.title}</h2>
              <p className="text-gray-700 leading-relaxed">{section.content}</p>
            </section>
          ))}

          <section className="mb-8">
            <h2 className="text-2xl font-semibold mb-4">10. Governing Law</h2>
            <p className="text-gray-700 leading-relaxed">
              This Privacy Policy is governed by the applicable laws of the jurisdiction in which the platform operates. The final legal text, including specific data protection law references, will be added once the compliance/legal review is complete.
            </p>
          </section>
        </div>
      </div>
    </div>
  );
};

export default PrivacyPolicy;
