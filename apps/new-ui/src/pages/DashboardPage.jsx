import { useAuth } from '@/contexts/AuthContext';
import { Link } from 'react-router-dom';
import { User, Mail, Shield, Users, Calendar, Briefcase, GraduationCap, ArrowRight } from 'lucide-react';

export default function DashboardPage() {
  const { user, profile } = useAuth();

  const stats = [
    { label: 'Profile', value: `${profile?.first_name || ''} ${profile?.last_name || ''}`, icon: User },
    { label: 'Email', value: user?.email, icon: Mail },
    { label: 'Role', value: (profile?.role || 'alumni'), icon: Shield, capitalize: true },
  ];

  const features = [
    { to: '/directory', label: 'Directory', desc: 'Search alumni by name, year, or company', icon: Users },
    { to: '/events', label: 'Events', desc: 'Discover and register for upcoming events', icon: Calendar },
    { to: '/jobs', label: 'Jobs', desc: 'Browse exclusive job postings', icon: Briefcase },
    { to: '/mentorship', label: 'Mentorship', desc: 'Find a mentor or become one', icon: GraduationCap },
  ];

  return (
    <div>
      <div className="mb-8">
        <h2 className="text-2xl font-bold text-gray-900">
          Welcome, {profile?.first_name || user?.email?.split('@')[0] || 'Alumni'}
        </h2>
        <p className="mt-1 text-sm text-gray-600">
          Your alumni network at a glance
        </p>
      </div>

      {/* Stats */}
      <div className="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
        {stats.map((stat) => {
          const Icon = stat.icon;
          return (
            <div key={stat.label} className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
              <div className="flex items-center gap-3">
                <div className="flex h-10 w-10 items-center justify-center rounded-full bg-brand-100">
                  <Icon className="h-5 w-5 text-brand-600" />
                </div>
                <div>
                  <p className="text-sm font-medium text-gray-900">{stat.label}</p>
                  <p className={`text-xs text-gray-500 ${stat.capitalize ? 'capitalize' : ''}`}>
                    {stat.value}
                  </p>
                </div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Feature cards */}
      <h3 className="mt-10 mb-4 text-lg font-semibold text-gray-900">Quick Access</h3>
      <div className="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-4">
        {features.map(({ to, label, desc, icon: Icon }) => (
          <Link
            key={to}
            to={to}
            className="group rounded-xl border border-gray-200 bg-white p-6 shadow-sm transition hover:border-brand-300 hover:shadow-md"
          >
            <div className="mb-4 flex h-12 w-12 items-center justify-center rounded-xl bg-brand-50">
              <Icon className="h-6 w-6 text-brand-600" />
            </div>
            <h4 className="font-semibold text-gray-900">{label}</h4>
            <p className="mt-1 text-sm text-gray-500">{desc}</p>
            <div className="mt-4 flex items-center gap-1 text-sm font-medium text-brand-600 transition group-hover:gap-2">
              Explore
              <ArrowRight className="h-4 w-4" />
            </div>
          </Link>
        ))}
      </div>
    </div>
  );
}
