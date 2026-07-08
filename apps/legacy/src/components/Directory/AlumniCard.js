import React from 'react';
import PropTypes from 'prop-types';
import { Link } from 'react-router-dom';
import { MapPinIcon, BriefcaseIcon, StarIcon, AcademicCapIcon } from '@heroicons/react/24/solid';
import { getDegreeLabel } from '../../hooks/useDegreePrograms';
import Avatar from '../common/Avatar';

const AlumniCard = ({ alumnus }) => {
  const getInitials = (name) => {
    if (!name) return 'AM';
    const nameParts = name.split(' ').filter(Boolean);
    if (nameParts.length === 0) return 'AM';
    if (nameParts.length === 1) return nameParts[0][0].toUpperCase();
    return (nameParts[0][0] + nameParts[nameParts.length - 1][0]).toUpperCase();
  };

  const fullName = alumnus.full_name || alumnus.fullName || '';
  // eslint-disable-next-line no-unused-vars
  const initials = getInitials(fullName);
  const avatarUrl = alumnus.avatar_url || alumnus.avatar || '';

  // Direct fields from public_profiles_view
  const position = (alumnus.current_job_title || '').toString().trim();
  const company = (alumnus.company_name || '').toString().trim();
  const location = (alumnus.location || alumnus.locationLabel || '').toString().trim();
  const degreeCode = (alumnus.degree_program || alumnus.degree || '').toString().trim();
  const degreeLabel = getDegreeLabel(degreeCode);
  const gradYear = alumnus.graduation_year || alumnus.gradYear || '';
  const degreeDisplay = [degreeLabel, gradYear].filter(Boolean).join(' • ');
  let skills = [];
  if (Array.isArray(alumnus.skills)) {
    skills = alumnus.skills.filter(Boolean);
  } else if (typeof alumnus.skills === 'string' && alumnus.skills.trim()) {
    try {
      const parsed = JSON.parse(alumnus.skills);
      if (Array.isArray(parsed)) skills = parsed.filter(Boolean);
    } catch (_) {
      // If not valid JSON, ignore (view should already provide array)
    }
  }

  return (
    <div data-testid="alumni-card" className="rounded-xl shadow-sm hover:shadow-lg overflow-hidden transition-all duration-300 border flex flex-col h-full" style={{ background: 'var(--fc-surface)', borderColor: 'var(--fc-border)' }}>
      {/* Card Header with Avatar */}
      <div className="relative pb-6 pt-10 px-6 flex flex-col items-center">
        <div className="absolute top-0 inset-x-0 h-20 bg-gradient-to-r from-blue-500 to-indigo-600" aria-hidden="true"></div>

        <div className="relative z-10">
          <Avatar src={avatarUrl} alt={fullName || 'User'} size={96} loading="eager" />
        </div>

        <div className="mt-4 text-center w-full">
          <div className="flex justify-center items-center gap-2 mb-1">
            <h3 className="text-xl font-bold truncate" title={fullName} style={{ color: 'var(--fc-text-heading)' }}>
              {fullName}
            </h3>
            {alumnus.isMentor && (
              <span className="inline-flex items-center px-2 py-0.5 rounded-full text-xs font-medium bg-yellow-100 text-yellow-800 flex-shrink-0">
                <StarIcon className="-ml-0.5 mr-1 h-3.5 w-3.5" aria-hidden="true" />
                Mentor
              </span>
            )}
          </div>
          {position && (
            <p className="text-sm font-medium truncate" title={position} style={{ color: 'var(--fc-primary)' }}>{position}</p>
          )}
        </div>
      </div>

      {/* Card Body with Details */}
      <div className="px-6 py-4 flex-grow">
        <div className="space-y-3" style={{ color: 'var(--fc-text-body)' }}>
          {/* Company */}
          {company && (
            <div className="flex items-start">
              <BriefcaseIcon className="h-5 w-5 mr-2 flex-shrink-0 mt-0.5" aria-hidden="true" style={{ color: 'var(--fc-primary)' }} />
              <p className="text-sm font-medium truncate" title={company}>{company}</p>
            </div>
          )}

          {/* Education */}
          {degreeDisplay && (
            <div className="flex items-start">
              <AcademicCapIcon className="h-5 w-5 mr-2 flex-shrink-0 mt-0.5" aria-hidden="true" style={{ color: 'var(--fc-primary)' }} />
              <p className="text-sm">{degreeDisplay}</p>
            </div>
          )}

          {/* Location */}
          {location && (
            <div className="flex items-start">
              <MapPinIcon className="h-5 w-5 mr-2 flex-shrink-0 mt-0.5" aria-hidden="true" style={{ color: 'var(--fc-primary)' }} />
              <p className="text-sm break-words whitespace-normal">{location}</p>
            </div>
          )}


          {/* Skills */}
          {skills.length > 0 && !alumnus.isPrivate?.skills && (
            <div className="pt-1">
              <p className="text-xs font-medium mb-1.5" style={{ color: 'var(--fc-text-muted)' }}>Skills</p>
              <div className="flex flex-wrap gap-1.5">
                {skills.slice(0, 3).map((skill, index) => (
                  <span key={index} className="inline-block px-2 py-1 text-xs rounded-full" style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-body)' }}>
                    {skill}
                  </span>
                ))}
                {skills.length > 3 && (
                  <span className="inline-block px-2 py-1 text-xs rounded-full" style={{ background: 'var(--fc-gray-pill)', color: 'var(--fc-text-muted)' }}>+{skills.length - 3}</span>
                )}
              </div>
            </div>
          )}
        </div>
      </div>

      {/* Card Footer with Action Button */}
      <div className="px-6 pb-6 pt-2 mt-auto">
        <Link
          to={`/directory/${alumnus.id}`}
          className="w-full block text-center px-4 py-2.5 min-h-[44px] flex items-center justify-center bg-gradient-to-r from-blue-600 to-indigo-600 hover:from-blue-700 hover:to-indigo-700 text-white rounded-lg font-medium text-sm transition-all duration-200 shadow-sm hover:shadow focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
        >
          View Profile
        </Link>
      </div>
    </div>
  );
};

AlumniCard.propTypes = {
  alumnus: PropTypes.shape({
    id: PropTypes.string,
    full_name: PropTypes.string,
    fullName: PropTypes.string,
    avatar_url: PropTypes.string,
    avatar: PropTypes.string,
    current_job_title: PropTypes.string,
    company_name: PropTypes.string,
    location: PropTypes.string,
    locationLabel: PropTypes.string,
    degree_program: PropTypes.string,
    degree: PropTypes.string,
    graduation_year: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
    gradYear: PropTypes.oneOfType([PropTypes.string, PropTypes.number]),
    skills: PropTypes.oneOfType([PropTypes.array, PropTypes.string]),
    isMentor: PropTypes.bool,
    isPrivate: PropTypes.object,
  }).isRequired,
};

export default AlumniCard;
