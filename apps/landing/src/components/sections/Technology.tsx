import { Shield, Zap, Database, Lock, Server, Globe } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

const features = [
  {
    icon: Shield,
    title: 'Row-Level Security',
    description: '100+ row-level security policies ensure data is protected at every level. Role-based access control for all users.',
    gradient: 'from-teal-500 to-teal-600',
  },
  {
    icon: Zap,
    title: 'Automated Backups',
    description: 'Daily automated backups with point-in-time recovery via Supabase infrastructure. Your data is safe and recoverable.',
    gradient: 'from-teal-400 to-teal-600',
  },
  {
    icon: Database,
    title: 'Privacy Framework',
    description: 'GDPR/DPDP compliance framework with data export, deletion, consent management, and privacy center. Full certification in progress.',
    gradient: 'from-emerald-500 to-teal-600',
  },
  {
    icon: Lock,
    title: 'Automatic Backups',
    description: 'Daily automated backups with point-in-time recovery. Your data is safe and always recoverable.',
    gradient: 'from-violet-500 to-purple-600',
  },
  {
    icon: Server,
    title: 'Real-Time Sync',
    description: 'Instant synchronization across regions and devices. Changes reflect immediately for all users.',
    gradient: 'from-amber-500 to-orange-600',
  },
  {
    icon: Globe,
    title: 'Scalable Infrastructure',
    description: 'Built on Supabase and Vercel Edge Network. Designed to scale with your institution as you grow.',
    gradient: 'from-rose-500 to-pink-600',
  },
]

const techStack = [
  { name: 'Frontend', value: 'React 18 + Next.js 14' },
  { name: 'Backend', value: 'Supabase (PostgreSQL)' },
  { name: 'Infrastructure', value: 'Vercel Edge Network' },
  { name: 'AI Integration', value: 'Groq API' },
  { name: 'Styling', value: 'TailwindCSS 3.4' },
  { name: 'Authentication', value: 'Supabase Auth' },
]

export default function Technology() {
  return (
    <section className="py-24 bg-gray-50 relative overflow-hidden">
      <div className="absolute inset-0 mesh-gradient opacity-30" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-slate-100 text-slate-700 text-sm font-semibold mb-4 border border-slate-200">
              Technology
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4">
              Modern Technology Built for Indian Universities
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              Forgecircle is built on modern, scalable technology that ensures security, performance, and reliability.
            </p>
          </div>
        </FadeIn>

        {/* Security Features */}
        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8 mb-16">
          {features.map((feature, index) => (
            <FadeIn key={index} delay={index * 100} animation="fadeUp">
              <div className="bg-white p-6 rounded-2xl shadow-sm border border-gray-100 hover-lift group">
                <div className={`w-12 h-12 bg-gradient-to-br ${feature.gradient} rounded-xl flex items-center justify-center mb-4 shadow-lg group-hover:scale-110 transition-transform`}>
                  <feature.icon className="w-6 h-6 text-white" />
                </div>
                <h3 className="text-lg font-bold text-gray-900 mb-2">{feature.title}</h3>
                <p className="text-gray-600 text-sm leading-relaxed">{feature.description}</p>
              </div>
            </FadeIn>
          ))}
        </div>

        {/* Tech Stack */}
        <FadeIn delay={200}>
          <div className="bg-white rounded-2xl shadow-lg p-8 mb-16 border border-gray-100">
            <h3 className="text-2xl font-bold text-gray-900 mb-8 text-center">Technology Stack</h3>
            <div className="grid grid-cols-2 md:grid-cols-3 gap-6">
              {techStack.map((tech, index) => (
                <div key={index} className="bg-gray-50 p-4 rounded-xl border border-gray-100 hover:bg-teal-50 hover:border-teal-100 transition-colors group">
                  <p className="text-sm text-gray-500 mb-1 group-hover:text-teal-600 transition-colors">{tech.name}</p>
                  <p className="font-semibold text-gray-900 group-hover:text-teal-700 transition-colors">{tech.value}</p>
                </div>
              ))}
            </div>
          </div>
        </FadeIn>

        {/* Trust Badges */}
        <FadeIn delay={300}>
          <div className="bg-theme-dark-to-slate rounded-2xl p-8 text-white relative overflow-hidden">
            <div className="absolute inset-0 mesh-gradient-dark opacity-40" />
            <div className="absolute -top-20 -right-20 w-64 h-64 rounded-full blur-3xl" style={{ backgroundColor: 'rgba(13, 148, 136, 0.1)' }} />
            <div className="absolute -bottom-20 -left-20 w-64 h-64 rounded-full blur-3xl" style={{ backgroundColor: 'rgba(20, 184, 166, 0.1)' }} />

            <h3 className="text-2xl font-bold mb-10 text-center relative z-10">Why Trust Forgecircle?</h3>
            <div className="grid grid-cols-2 md:grid-cols-5 gap-6 relative z-10">
              {[
                { emoji: '🔒', label: 'Row-Level Security' },
                { emoji: '⚡', label: 'Automated Backups' },
                { emoji: '📊', label: 'Privacy Framework' },
                { emoji: '🚀', label: 'Built to Scale' },
                { emoji: '🌍', label: 'India-Based Support' },
              ].map((badge, i) => (
                <div key={i} className="text-center group cursor-default">
                  <div className="text-4xl mb-3 group-hover:scale-110 transition-transform inline-block">{badge.emoji}</div>
                  <p className="font-semibold text-sm">{badge.label}</p>
                </div>
              ))}
            </div>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
