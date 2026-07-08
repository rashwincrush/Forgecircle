import { useAuth } from '@/contexts/AuthContext';
import { LogOut, User, Mail, Shield } from 'lucide-react';

export default function DashboardPage() {
  const { user, profile, signOut } = useAuth();

  return (
    <div className="min-h-screen bg-gray-50">
      {/* Header */}
      <header className="border-b border-gray-200 bg-white">
        <div className="mx-auto flex max-w-7xl items-center justify-between px-4 py-4 sm:px-6 lg:px-8">
          <h1 className="font-display text-xl font-bold text-brand-900">ForgeCircle</h1>
          <button
            onClick={signOut}
            className="flex items-center gap-2 rounded-lg px-3 py-2 text-sm font-medium text-gray-600 transition hover:bg-gray-100 hover:text-gray-900"
          >
            <LogOut className="h-4 w-4" />
            Sign out
          </button>
        </div>
      </header>

      {/* Main content */}
      <main className="mx-auto max-w-7xl px-4 py-8 sm:px-6 lg:px-8">
        <div className="mb-8">
          <h2 className="text-2xl font-bold text-gray-900">
            Welcome, {profile?.first_name || user?.email?.split('@')[0] || 'Alumni'}
          </h2>
          <p className="mt-1 text-sm text-gray-600">
            This is the new ForgeCircle UI — built from scratch with Vite + Tailwind.
          </p>
        </div>

        {/* Profile card */}
        <div className="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
          <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
            <div className="flex items-center gap-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-full bg-brand-100">
                <User className="h-5 w-5 text-brand-600" />
              </div>
              <div>
                <p className="text-sm font-medium text-gray-900">Profile</p>
                <p className="text-xs text-gray-500">
                  {profile?.first_name} {profile?.last_name}
                </p>
              </div>
            </div>
          </div>

          <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
            <div className="flex items-center gap-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-full bg-brand-100">
                <Mail className="h-5 w-5 text-brand-600" />
              </div>
              <div>
                <p className="text-sm font-medium text-gray-900">Email</p>
                <p className="text-xs text-gray-500">{user?.email}</p>
              </div>
            </div>
          </div>

          <div className="rounded-xl border border-gray-200 bg-white p-6 shadow-sm">
            <div className="flex items-center gap-3">
              <div className="flex h-10 w-10 items-center justify-center rounded-full bg-brand-100">
                <Shield className="h-5 w-5 text-brand-600" />
              </div>
              <div>
                <p className="text-sm font-medium text-gray-900">Role</p>
                <p className="text-xs text-gray-500 capitalize">{profile?.role || 'alumni'}</p>
              </div>
            </div>
          </div>
        </div>

        {/* Placeholder sections */}
        <div className="mt-8 grid grid-cols-1 gap-6 lg:grid-cols-2">
          <div className="rounded-xl border border-dashed border-gray-300 bg-white p-12 text-center">
            <h3 className="text-lg font-semibold text-gray-700">Directory</h3>
            <p className="mt-2 text-sm text-gray-500">Coming soon — alumni directory with new filters</p>
          </div>
          <div className="rounded-xl border border-dashed border-gray-300 bg-white p-12 text-center">
            <h3 className="text-lg font-semibold text-gray-700">Events</h3>
            <p className="mt-2 text-sm text-gray-500">Coming soon — event calendar with RSVP</p>
          </div>
          <div className="rounded-xl border border-dashed border-gray-300 bg-white p-12 text-center">
            <h3 className="text-lg font-semibold text-gray-700">Jobs</h3>
            <p className="mt-2 text-sm text-gray-500">Coming soon — job board with AI fit scores</p>
          </div>
          <div className="rounded-xl border border-dashed border-gray-300 bg-white p-12 text-center">
            <h3 className="text-lg font-semibold text-gray-700">Mentorship</h3>
            <p className="mt-2 text-sm text-gray-500">Coming soon — 1:1 mentorship matching</p>
          </div>
        </div>
      </main>
    </div>
  );
}
