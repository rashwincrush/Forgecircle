import { Link } from 'react-router-dom';

export default function LandingPage() {
  return (
    <div className="min-h-screen bg-gradient-to-br from-brand-600 via-brand-700 to-brand-900">
      <div className="mx-auto flex max-w-7xl flex-col items-center justify-center px-4 py-24 text-center">
        <h1 className="font-display text-5xl font-bold text-white sm:text-6xl">
          ForgeCircle
        </h1>
        <p className="mt-6 max-w-2xl text-lg text-brand-100 sm:text-xl">
          Connect with fellow alumni, explore events, and find career opportunities.
          The next-generation alumni network platform.
        </p>
        <div className="mt-10 flex gap-4">
          <Link
            to="/login"
            className="rounded-xl bg-white px-8 py-3 text-sm font-semibold text-brand-700 shadow-lg transition hover:bg-brand-50"
          >
            Sign in
          </Link>
          <a
            href="https://forgecircle.com"
            className="rounded-xl border border-white/30 px-8 py-3 text-sm font-semibold text-white transition hover:bg-white/10"
          >
            Learn more
          </a>
        </div>

        <div className="mt-20 grid grid-cols-1 gap-8 sm:grid-cols-3">
          <div className="rounded-2xl bg-white/10 p-6 backdrop-blur-sm">
            <h2 className="text-lg font-semibold text-white">Alumni Directory</h2>
            <p className="mt-2 text-sm text-brand-100">
              Find and connect with alumni across batches and departments.
            </p>
          </div>
          <div className="rounded-2xl bg-white/10 p-6 backdrop-blur-sm">
            <h2 className="text-lg font-semibold text-white">Events & RSVP</h2>
            <p className="mt-2 text-sm text-brand-100">
              Discover upcoming events and register with one click.
            </p>
          </div>
          <div className="rounded-2xl bg-white/10 p-6 backdrop-blur-sm">
            <h2 className="text-lg font-semibold text-white">Job Board</h2>
            <p className="mt-2 text-sm text-brand-100">
              Browse exclusive job postings with AI-powered fit scores.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
