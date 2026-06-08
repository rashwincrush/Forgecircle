import { Briefcase, Users, Calendar, Search, MessageSquare, BarChart3 } from 'lucide-react'

const features = [
  {
    icon: Briefcase,
    title: 'Jobs Portal',
    description: 'AI-powered job matching platform connecting students and alumni with 1,200+ opportunities from alumni employers. Target users: Students seeking placements, Alumni offering jobs, Employers hiring talent.',
    details: 'Our intelligent matching algorithm analyzes skills, experience, and preferences to create perfect connections. Alumni can post jobs directly, students get personalized recommendations, and employers access a pool of pre-vetted talent from your institution.'
  },
  {
    icon: Users,
    title: 'Mentorship Network',
    description: 'Connect mentors with mentees through a structured program with Google Calendar integration. Currently 450+ mentors across India guiding the next generation.',
    details: 'Mentors can set availability, mentees can book sessions, and the system tracks progress. Features include goal setting, session notes, and impact metrics. Perfect for career guidance, industry insights, and professional development.'
  },
  {
    icon: Calendar,
    title: 'Events & Chapters',
    description: 'Regional chapter coordination with 45+ events annually. Real-time RSVP management, automated reminders, and seamless event organization across cities.',
    details: 'Chapter leaders can create and manage events, alumni can RSVP with one click, and organizers get real-time attendance tracking. Supports webinars, reunions, networking sessions, and chapter meetups.'
  },
  {
    icon: Search,
    title: 'Alumni Directory',
    description: 'Searchable profiles with 35,000+ verified alumni. Professional networking features including skills, industry, location, and achievement badges.',
    details: 'Advanced search filters allow users to find alumni by graduation year, company, industry, location, and expertise. Privacy controls let alumni choose what information to share. Perfect for networking and research collaborations.'
  },
  {
    icon: MessageSquare,
    title: 'Real-Time Messaging',
    description: 'Connect across India instantly with thread-based conversations, file sharing, and group messaging. Keep your alumni community engaged and connected.',
    details: 'Direct messaging between alumni, group chats for chapters and cohorts, and announcement channels for institutional updates. All conversations are searchable and include read receipts.'
  },
  {
    icon: BarChart3,
    title: 'Admin Dashboard',
    description: 'Full visibility into engagement metrics with data-driven insights. No more manual spreadsheets—track everything in one place.',
    details: 'Comprehensive analytics on engagement rates, event attendance, mentorship sessions, job placements, and donation trends. Export reports, set custom KPIs, and get actionable insights to improve your alumni strategy.'
  }
]

export default function Solution() {
  return (
    <section className="py-20 bg-gray-50">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
            One Platform. All Alumni. One Community.
          </h2>
          <p className="text-xl text-gray-600 max-w-3xl mx-auto">
            Forgecircle brings together all your alumni engagement tools into a single, powerful platform designed for Indian universities.
          </p>
        </div>

        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
          {features.map((feature, index) => (
            <div
              key={index}
              className="bg-white p-8 rounded-xl shadow-lg hover:shadow-xl transition-all border border-gray-100"
            >
              <div className="w-14 h-14 bg-blue-100 rounded-lg flex items-center justify-center mb-6">
                <feature.icon className="w-7 h-7 text-blue-600" />
              </div>
              <h3 className="text-xl font-bold text-gray-900 mb-3">{feature.title}</h3>
              <p className="text-gray-600 mb-4">{feature.description}</p>
              <p className="text-sm text-gray-500 leading-relaxed">{feature.details}</p>
            </div>
          ))}
        </div>
      </div>
    </section>
  )
}
