import { Shield, Zap, Database, Lock, Server, Globe, Rocket, BarChart3 } from 'lucide-react'
import FadeIn from '@/components/FadeIn'

const features = [
  {
    icon: Shield,
    title: 'Row-Level Security',
    description: '100+ row-level security policies ensure data is protected at every level. Role-based access control for all users.',
  },
  {
    icon: Zap,
    title: 'Automated Backups',
    description: 'Daily automated backups with point-in-time recovery via Supabase infrastructure. Your data is safe and recoverable.',
  },
  {
    icon: Database,
    title: 'Privacy Framework',
    description: 'GDPR/DPDP compliance framework with data export, deletion, consent management, and privacy center. Full certification in progress.',
  },
  {
    icon: Lock,
    title: 'Automatic Backups',
    description: 'Daily automated backups with point-in-time recovery. Your data is safe and always recoverable.',
  },
  {
    icon: Server,
    title: 'Real-Time Sync',
    description: 'Instant synchronization across regions and devices. Changes reflect immediately for all users.',
  },
  {
    icon: Globe,
    title: 'Scalable Infrastructure',
    description: 'Built on Supabase and Vercel Edge Network. Designed to scale with your institution as you grow.',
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
      <div className="absolute top-0 left-1/2 -translate-x-1/2 w-[600px] h-[300px] bg-gray-100/40 rounded-full blur-3xl" />

      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <FadeIn>
          <div className="text-center mb-16">
            <span className="inline-block px-4 py-1.5 rounded-full bg-gray-100 text-gray-700 text-sm font-semibold mb-4 border border-gray-200">
              Technology
            </span>
            <h2 className="text-3xl sm:text-4xl lg:text-5xl font-bold text-gray-900 mb-4 font-serif">
              Modern Technology Built for Indian Universities
            </h2>
            <p className="text-xl text-gray-600 max-w-3xl mx-auto">
              ForgeCircle is built on modern, scalable technology that ensures security, performance, and reliability.
            </p>
          </div>
        </FadeIn>

        {/* Security Features */}
        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8 mb-16">
          {features.map((feature, index) => (
            <FadeIn key={index} delay={index * 100} animation="fadeUp">
              <div className="bg-white p-6 rounded-2xl shadow-sm border border-gray-100 hover:shadow-md hover:border-gray-300 transition-all group">
                <div className="w-12 h-12 bg-gray-100 rounded-xl flex items-center justify-center mb-4 group-hover:scale-110 transition-transform">
                  <feature.icon className="w-6 h-6 text-gray-900" />
                </div>
                <h3 className="text-lg font-bold text-gray-900 mb-2">{feature.title}</h3>
                <p className="text-gray-600 text-sm leading-relaxed">{feature.description}</p>
              </div>
            </FadeIn>
          ))}
        </div>

        {/* Tech Stack */}
        <FadeIn delay={200}>
          <div className="bg-white rounded-2xl shadow-sm p-8 mb-16 border border-gray-100">
            <h3 className="text-2xl font-bold text-gray-900 mb-8 text-center font-serif">Technology Stack</h3>
            <div className="grid grid-cols-2 md:grid-cols-3 gap-6">
              {techStack.map((tech, index) => (
                <div key={index} className="bg-gray-50 p-4 rounded-xl border border-gray-100 hover:bg-gray-100 hover:border-gray-300 transition-colors group">
                  <p className="text-sm text-gray-500 mb-1 group-hover:text-gray-900 transition-colors">{tech.name}</p>
                  <p className="font-semibold text-gray-900 group-hover:text-gray-900 transition-colors">{tech.value}</p>
                </div>
              ))}
            </div>
          </div>
        </FadeIn>

        {/* Trust Badges */}
        <FadeIn delay={300}>
          <div className="bg-gray-900 rounded-2xl p-8 text-white relative overflow-hidden">
            <div className="absolute -top-20 -right-20 w-64 h-64 bg-gray-900/10 rounded-full blur-3xl" />
            <div className="absolute -bottom-20 -left-20 w-64 h-64 bg-gray-900/10 rounded-full blur-3xl" />

            <h3 className="text-2xl font-bold mb-10 text-center relative z-10 font-serif">Why Trust ForgeCircle?</h3>
            <div className="grid grid-cols-2 md:grid-cols-5 gap-6 relative z-10">
              {[
                { icon: Lock, label: 'Row-Level Security' },
                { icon: Zap, label: 'Automated Backups' },
                { icon: BarChart3, label: 'Privacy Framework' },
                { icon: Rocket, label: 'Built to Scale' },
                { icon: Globe, label: 'India-Based Support' },
              ].map((badge, i) => {
                const Icon = badge.icon;
                return (
                <div key={i} className="text-center group cursor-default">
                  <div className="w-12 h-12 mx-auto mb-3 rounded-xl bg-white/10 flex items-center justify-center group-hover:scale-110 transition-transform">
                    <Icon className="w-6 h-6 text-white" />
                  </div>
                  <p className="font-semibold text-sm">{badge.label}</p>
                </div>
                );
              })}
            </div>
          </div>
        </FadeIn>
      </div>
    </section>
  )
}
