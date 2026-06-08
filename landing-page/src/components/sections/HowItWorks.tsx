import { UserCheck, Network, TrendingUp, Play } from 'lucide-react'

const steps = [
  {
    icon: UserCheck,
    title: 'Alumni Sign Up & Create Profile',
    description: 'One login for all features. Alumni create searchable profiles with optional photo, achievements, and professional details.',
    details: 'Simple onboarding process takes less than 5 minutes. Alumni can add their graduation year, current company, skills, and areas of expertise. Privacy controls let them choose what to share publicly.'
  },
  {
    icon: Network,
    title: 'Connect & Engage',
    description: 'Find mentors, mentees, jobs, events, and build your network. Real-time notifications keep you updated on opportunities.',
    details: 'Search for mentors in your industry, discover job opportunities from alumni employers, RSVP to chapter events, and connect with fellow alumni across India. The platform suggests relevant connections based on your profile.'
  },
  {
    icon: TrendingUp,
    title: 'Drive Impact',
    description: 'Jobs placed through network, mentorship relationships formed, events attended, and alumni giving increases.',
    details: 'Track your contributions: mentorship sessions completed, jobs posted, events attended, and donations made. See the collective impact of your alumni community on student success and institutional growth.'
  }
]

export default function HowItWorks() {
  return (
    <section className="py-20 bg-white">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
            Simple. Effective. Three Steps to Transform Alumni Engagement
          </h2>
          <p className="text-xl text-gray-600 max-w-3xl mx-auto">
            Getting started with Forgecircle is straightforward. From sign-up to impact in minutes, not months.
          </p>
        </div>

        {/* Steps */}
        <div className="grid md:grid-cols-3 gap-8 mb-16">
          {steps.map((step, index) => (
            <div key={index} className="relative">
              <div className="bg-gradient-to-br from-blue-50 to-blue-100 p-8 rounded-xl border border-blue-200 h-full">
                <div className="absolute -top-4 -left-4 w-12 h-12 bg-blue-900 text-white rounded-full flex items-center justify-center text-xl font-bold">
                  {index + 1}
                </div>
                <div className="w-16 h-16 bg-white rounded-lg flex items-center justify-center mb-6 shadow-md">
                  <step.icon className="w-8 h-8 text-blue-600" />
                </div>
                <h3 className="text-xl font-bold text-gray-900 mb-3">{step.title}</h3>
                <p className="text-gray-700 mb-4">{step.description}</p>
                <p className="text-sm text-gray-600 leading-relaxed">{step.details}</p>
              </div>
              {index < steps.length - 1 && (
                <div className="hidden md:block absolute top-1/2 -right-4 transform -translate-y-1/2 text-blue-300">
                  <svg className="w-8 h-8" fill="currentColor" viewBox="0 0 24 24">
                    <path d="M14 5l7 7m0 0l-7 7m7-7H3" />
                  </svg>
                </div>
              )}
            </div>
          ))}
        </div>

        {/* Video Section */}
        <div className="bg-gradient-to-br from-gray-900 to-gray-800 rounded-2xl p-8 lg:p-12 text-white">
          <div className="grid lg:grid-cols-2 gap-8 items-center">
            <div>
              <h3 className="text-2xl sm:text-3xl font-bold mb-4">See Forgecircle in Action</h3>
              <p className="text-gray-300 mb-6">
                Watch a 2-minute demo of how Forgecircle transforms alumni engagement for Indian universities. See the platform features, admin dashboard, and user experience.
              </p>
              <button className="inline-flex items-center justify-center px-8 py-4 bg-white text-gray-900 font-semibold rounded-lg hover:bg-gray-100 transition-all">
                <Play className="w-5 h-5 mr-2" />
                Watch Demo Video
              </button>
            </div>
            <div className="aspect-video bg-gray-700 rounded-xl flex items-center justify-center">
              <div className="text-center">
                <Play className="w-16 h-16 mx-auto mb-4 text-white" />
                <p className="text-gray-300">2-Minute Platform Walkthrough</p>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  )
}
