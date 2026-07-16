import { Briefcase, Users, Calendar, Search, MessageSquare, BarChart3 } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

const features = [
  {
    icon: Briefcase,
    title: 'Jobs Portal',
    description: 'Education-matched job portal connecting students and alumni with opportunities from alumni employers. AI Career Fit analysis available on Enterprise plans.',
    details: 'Our education-matching algorithm pairs students with jobs that fit their degree level and department — no setup required, works out of the box. Alumni can post jobs directly, students get personalized recommendations, and employers access a pool of pre-vetted talent from your institution. AI-powered Career Fit analysis (matched skills, growth areas, suggested actions) is available on Enterprise plans with API configuration.',
    gradient: 'from-teal-500 to-teal-600',
    bgGlow: 'group-hover:shadow-teal-500/20',
  },
  {
    icon: Users,
    title: 'Mentorship Network',
    description: 'Connect mentors with mentees through a structured program with optional Google Calendar integration (requires configuration).',
    details: 'Mentors can set availability, mentees can book sessions, and the system tracks progress. Features include goal setting, session notes, and impact metrics. Perfect for career guidance, industry insights, and professional development.',
    gradient: 'from-teal-400 to-teal-600',
    bgGlow: 'group-hover:shadow-teal-400/20',
  },
  {
    icon: Calendar,
    title: 'Events & Chapters',
    description: 'Regional chapter coordination with event management. Real-time RSVP, automated reminders (email delivery requires provider configuration), and seamless event organization.',
    details: 'Chapter leaders can create and manage events, alumni can RSVP with one click, and organizers get real-time attendance tracking. Supports webinars, reunions, networking sessions, and chapter meetups.',
    gradient: 'from-emerald-500 to-teal-600',
    bgGlow: 'group-hover:shadow-emerald-500/20',
  },
  {
    icon: Search,
    title: 'Alumni Directory',
    description: 'Searchable profiles with professional networking features including skills, industry, location, and achievement badges. Privacy controls for each profile.',
    details: 'Advanced search filters allow users to find alumni by graduation year, company, industry, location, and expertise. Privacy controls let alumni choose what information to share. Perfect for networking and research collaborations.',
    gradient: 'from-violet-500 to-purple-600',
    bgGlow: 'group-hover:shadow-violet-500/20',
  },
  {
    icon: MessageSquare,
    title: 'Real-Time Messaging',
    description: 'Connect instantly with thread-based conversations, file sharing, and group messaging. Keep your alumni community engaged and connected.',
    details: 'Direct messaging between alumni, group chats for chapters and cohorts, and announcement channels for institutional updates. All conversations are searchable and include read receipts.',
    gradient: 'from-amber-500 to-orange-600',
    bgGlow: 'group-hover:shadow-amber-500/20',
  },
  {
    icon: BarChart3,
    title: 'Admin Dashboard',
    description: 'Full visibility into engagement metrics with data-driven insights. No more manual spreadsheets—track everything in one place.',
    details: 'Comprehensive analytics on engagement rates, event attendance, mentorship sessions, job placements, and donation trends. Export reports, set custom KPIs, and get actionable insights to improve your alumni strategy.',
    gradient: 'from-rose-500 to-pink-600',
    bgGlow: 'group-hover:shadow-rose-500/20',
  },
]

export default function Solution() {
  return (
    <section className="py-24 bg-gray-50 relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient opacity-30" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-teal-50 text-teal-700 text-sm font-semibold mb-4 border border-teal-100">
              The Solution
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              One Platform. All Alumni. One Community.
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              Forgecircle brings together all your alumni engagement tools into a single, powerful platform designed for Indian universities.
            </p>
          </div>
        </FadeIn>

        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
          {features.map((feature, index) => (
            <FadeIn key={index} delay={index * 100} animation="fadeUp">
              <div
                className={`group bg-white p-8 rounded-2xl shadow-sm hover:shadow-xl transition-all duration-500 border border-gray-100 hover:-translate-y-1 ${feature.bgGlow} hover:shadow-2xl relative overflow-hidden`}
              >
                {/* Gradient top accent */}
                <div className={`absolute top-0 left-0 right-0 h-1 bg-gradient-to-r ${feature.gradient} opacity-0 group-hover:opacity-100 transition-opacity duration-500`} />

                <div className={`w-14 h-14 bg-gradient-to-br ${feature.gradient} rounded-xl flex items-center justify-center mb-6 shadow-lg group-hover:scale-110 transition-transform duration-500`}>
                  <feature.icon className="w-7 h-7 text-white" />
                </div>

                <h3 className="text-xl font-bold text-gray-900 mb-3 group-hover:text-teal-700 transition-colors">
                  {feature.title}
                </h3>
                <p className="text-gray-600 mb-4 leading-relaxed">{feature.description}</p>
                <p className="text-sm text-gray-500 leading-relaxed">{feature.details}</p>
              </div>
            </FadeIn>
          ))}
        </div>
      </div>
    </section>
  )
}
