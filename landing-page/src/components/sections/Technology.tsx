import { Shield, Zap, Database, Lock, Server, Globe } from 'lucide-react'

const features = [
  {
    icon: Shield,
    title: 'Enterprise Security',
    description: '100+ row-level security policies ensure data is protected at every level. Role-based access control for all users.'
  },
  {
    icon: Zap,
    title: '99.9% Uptime',
    description: 'Guaranteed availability with automatic failover and disaster recovery. Your alumni community is always accessible.'
  },
  {
    icon: Database,
    title: 'GDPR Compliant',
    description: 'Full compliance with GDPR and India data protection regulations. Data privacy is built into our architecture.'
  },
  {
    icon: Lock,
    title: 'Automatic Backups',
    description: 'Daily automated backups with point-in-time recovery. Your data is safe and always recoverable.'
  },
  {
    icon: Server,
    title: 'Real-Time Sync',
    description: 'Instant synchronization across regions and devices. Changes reflect immediately for all users.'
  },
  {
    icon: Globe,
    title: 'Scalable Infrastructure',
    description: 'Built to scale from 1,000 to 1,000,000+ alumni. Performance remains consistent as you grow.'
  }
]

const techStack = [
  { name: 'Frontend', value: 'React 18 + Next.js 14' },
  { name: 'Backend', value: 'Supabase (PostgreSQL)' },
  { name: 'Infrastructure', value: 'Vercel Edge Network' },
  { name: 'AI Integration', value: 'Groq API' },
  { name: 'Styling', value: 'TailwindCSS 3.4' },
  { name: 'Authentication', value: 'Supabase Auth' }
]

export default function Technology() {
  return (
    <section className="py-20 bg-gray-50">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-16">
          <h2 className="text-3xl sm:text-4xl font-bold text-gray-900 mb-4">
            Enterprise-Grade Technology Built for Indian Universities
          </h2>
          <p className="text-xl text-gray-600 max-w-3xl mx-auto">
            Forgecircle is built on modern, scalable technology that ensures security, performance, and reliability.
          </p>
        </div>

        {/* Security Features */}
        <div className="grid md:grid-cols-2 lg:grid-cols-3 gap-8 mb-16">
          {features.map((feature, index) => (
            <div key={index} className="bg-white p-6 rounded-xl shadow-md border border-gray-100">
              <div className="w-12 h-12 bg-blue-100 rounded-lg flex items-center justify-center mb-4">
                <feature.icon className="w-6 h-6 text-blue-600" />
              </div>
              <h3 className="text-lg font-bold text-gray-900 mb-2">{feature.title}</h3>
              <p className="text-gray-600 text-sm">{feature.description}</p>
            </div>
          ))}
        </div>

        {/* Tech Stack */}
        <div className="bg-white rounded-xl shadow-lg p-8 mb-16">
          <h3 className="text-2xl font-bold text-gray-900 mb-6 text-center">Technology Stack</h3>
          <div className="grid grid-cols-2 md:grid-cols-3 gap-6">
            {techStack.map((tech, index) => (
              <div key={index} className="bg-gray-50 p-4 rounded-lg">
                <p className="text-sm text-gray-500 mb-1">{tech.name}</p>
                <p className="font-semibold text-gray-900">{tech.value}</p>
              </div>
            ))}
          </div>
        </div>

        {/* Trust Badges */}
        <div className="bg-gradient-to-r from-blue-900 to-blue-800 rounded-xl p-8 text-white">
          <h3 className="text-2xl font-bold mb-8 text-center">Why Trust Forgecircle?</h3>
          <div className="grid grid-cols-2 md:grid-cols-5 gap-6">
            <div className="text-center">
              <div className="text-4xl mb-2">🔒</div>
              <p className="font-semibold">Enterprise Security</p>
            </div>
            <div className="text-center">
              <div className="text-4xl mb-2">⚡</div>
              <p className="font-semibold">99.9% Uptime</p>
            </div>
            <div className="text-center">
              <div className="text-4xl mb-2">📊</div>
              <p className="font-semibold">GDPR Compliant</p>
            </div>
            <div className="text-center">
              <div className="text-4xl mb-2">🚀</div>
              <p className="font-semibold">Fast & Scalable</p>
            </div>
            <div className="text-center">
              <div className="text-4xl mb-2">🌍</div>
              <p className="font-semibold">India-Based Support</p>
            </div>
          </div>
        </div>
      </div>
    </section>
  )
}
