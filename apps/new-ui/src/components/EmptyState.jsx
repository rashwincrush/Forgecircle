import { Users, Calendar, Briefcase, GraduationCap, Search } from 'lucide-react';

const ICONS = {
  directory: Users,
  events: Calendar,
  jobs: Briefcase,
  mentorship: GraduationCap,
  search: Search,
};

export default function EmptyState({ type = 'search', title, message, action }) {
  const Icon = ICONS[type] || Search;
  return (
    <div className="flex flex-col items-center justify-center rounded-xl border border-dashed border-gray-300 bg-gray-50/50 p-12 text-center">
      <div className="mb-4 flex h-14 w-14 items-center justify-center rounded-full bg-gray-100">
        <Icon className="h-7 w-7 text-gray-400" />
      </div>
      <h3 className="text-base font-semibold text-gray-900">
        {title || 'Nothing here yet'}
      </h3>
      <p className="mt-1 max-w-sm text-sm text-gray-500">
        {message || 'Try adjusting your search or filters to find what you\u2019re looking for.'}
      </p>
      {action && <div className="mt-4">{action}</div>}
    </div>
  );
}
