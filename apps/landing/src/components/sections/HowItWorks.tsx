import { UserCheck, Network, TrendingUp, Play } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

const steps = [
  {
    icon: UserCheck,
    title: 'Alumni Sign Up & Create Profile',
    description: 'One login for all features. Alumni create searchable profiles with optional photo, achievements, and professional details.',
    details: 'Simple onboarding process takes less than 5 minutes. Alumni can add their graduation year, current company, skills, and areas of expertise. Privacy controls let them choose what to share publicly.',
  },
  {
    icon: Network,
    title: 'Connect & Engage',
    description: 'Find mentors, mentees, jobs, events, and build your network. Real-time notifications keep you updated on opportunities.',
    details: 'Search for mentors in your industry, discover job opportunities from alumni employers, RSVP to chapter events, and connect with fellow alumni across India. The platform suggests relevant connections based on your profile.',
  },
  {
    icon: TrendingUp,
    title: 'Drive Impact',
    description: 'Jobs placed through network, mentorship relationships formed, events attended, and alumni giving increases.',
    details: 'Track your contributions: mentorship sessions completed, jobs posted, events attended, and donations made. See the collective impact of your alumni community on student success and institutional growth.',
  },
]

export default function HowItWorks() {
  return (
    <section className="py-24 bg-white relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient opacity-30" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
              How It Works
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              Simple. Effective. Three Steps to Transform Alumni Engagement
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              Getting started with Forgecircle is straightforward. From sign-up to impact in minutes, not months.
            </p>
          </div>
        </FadeIn>

        {/* Steps with connector */}
        <div className="grid md:grid-cols-3 gap-8 mb-20 relative">
          {/* Connector line - desktop only */}
          <div className="hidden md:block absolute top-24 left-[16%] right-[16%] h-0.5 bg-gradient-to-r from-teal-200 via-teal-200 to-emerald-200" />

          {steps.map((step, index) => (
            <FadeIn key={index} delay={index * 200} animation="fadeUp">
              <div className="relative">
                <div className="bg-gradient-to-br from-slate-50 to-white p-8 rounded-2xl border border-slate-200 h-full hover-lift group">
                  {/* Step number */}
                  <div className="absolute -top-5 left-1/2 -translate-x-1/2 w-10 h-10 bg-gradient-to-br from-teal-600 to-teal-500 text-white rounded-full flex items-center justify-center text-lg font-bold shadow-lg group-hover:scale-110 transition-transform z-10">
                    {index + 1}
                  </div>

                  <div className="w-16 h-16 bg-gradient-to-br from-teal-100 to-teal-50 rounded-xl flex items-center justify-center mb-6 shadow-sm group-hover:shadow-md transition-shadow mt-4">
                    <step.icon className="w-8 h-8 text-teal-600" />
                  </div>

                  <h3 className="text-xl font-bold text-gray-900 mb-3">{step.title}</h3>
                  <p className="text-gray-700 mb-4 leading-relaxed">{step.description}</p>
                  <p className="text-sm text-gray-500 leading-relaxed">{step.details}</p>
                </div>
              </div>
            </FadeIn>
          ))}
        </div>

        {/* Video Section */}
        <FadeIn delay={200}>
          <div className="bg-theme-dark-to-slate rounded-2xl p-8 lg:p-12 text-white relative overflow-hidden">
            <div className="absolute inset-0 mesh-gradient-dark opacity-40" />
            <div className="absolute top-0 right-0 w-64 h-64 rounded-full blur-3xl" style={{ backgroundColor: 'rgba(13, 148, 136, 0.1)' }} />

            <div className="relative grid lg:grid-cols-2 gap-8 items-center">
              <div>
                <span className="inline-block px-3 py-1 rounded-full bg-white/10 text-teal-200 text-sm font-medium mb-4 border border-white/10">
                  Watch Demo
                </span>
                <h3 className="text-2xl sm:text-3xl font-bold mb-4">See Forgecircle in Action</h3>
                <p className="text-slate-300 mb-8 leading-relaxed">
                  Watch a 2-minute demo of how Forgecircle transforms alumni engagement for Indian universities. See the platform features, admin dashboard, and user experience.
                </p>
                <button className="inline-flex items-center justify-center px-8 py-4 bg-white text-slate-900 font-semibold rounded-xl hover:bg-teal-50 transition-all shadow-lg hover:shadow-xl group">
                  <div className="w-8 h-8 rounded-full bg-teal-600 flex items-center justify-center mr-3 group-hover:scale-110 transition-transform">
                    <Play className="w-4 h-4 text-white ml-0.5" />
                  </div>
                  Watch Demo Video
                </button>
              </div>

              <div className="aspect-video bg-slate-900/50 rounded-xl flex items-center justify-center border border-slate-700/50 relative overflow-hidden group cursor-pointer">
                <div className="absolute inset-0 bg-gradient-to-br from-teal-600/20 to-teal-400/20 opacity-0 group-hover:opacity-100 transition-opacity" />
                <div className="text-center relative z-10">
                  <div className="w-16 h-16 rounded-full bg-white/10 backdrop-blur-sm flex items-center justify-center mx-auto mb-4 border border-white/20 group-hover:scale-110 transition-transform">
                    <Play className="w-7 h-7 text-white ml-1" />
                  </div>
                  <p className="text-slate-300 font-medium">2-Minute Platform Walkthrough</p>
                </div>
              </div>
            </div>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
