import React, { useState, useEffect, useRef, useCallback } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import {
  MapPinIcon,
  BriefcaseIcon,
  CheckBadgeIcon,
  ShareIcon,
  CalendarDaysIcon,
  BookmarkIcon,
} from '@heroicons/react/24/outline';
import { supabase } from '../../utils/supabase';
import ConnectionCTA from '../shared/ConnectionCTA';
import { TextPill } from '../shared/Chips';
import { useConnectionRel } from '../../hooks/useConnectionRel';
import { useAuth } from '../../contexts/AuthContext';
import MentorContactPanel from '../Mentorship/MentorContactPanel';
import Avatar from '../common/Avatar';
import { useAcademicsCatalog } from '../../hooks/useAcademicsCatalog';
import { useProfileAchievements } from '../../hooks/useProfileAchievements';
import { loadProfileSocialLinks } from '../../services/socialLinks';
import useProfileContact from '../../hooks/useProfileContact';
import { canViewContact } from '../../utils/contactPermissions';
import LockedContactInfo from './LockedContactInfo';
import ContactInfo from './ContactInfo';
import { formatBatchLabel } from '../../utils/batchYear';
import logger from '../../utils/logger';
import { useAvatar } from '../../hooks/useAvatar';
import ProfileTabNav from './ProfileTabNav';
import ExperienceTimeline from './ExperienceTimeline';
import EducationTimeline from './EducationTimeline';
import AchievementsGrid from './AchievementsGrid';
import { logDirectoryAction, logProfileView } from '../../services/directoryApi';
import useBookmark from '../../hooks/useBookmark';
import SocialLinksCard from './SocialLinksCard';
import LanguagesInterestsCard from './LanguagesInterestsCard';
import ShareProfileModal from './ShareProfileModal';

const AlumniProfile = () => {
  const { id, jobId } = useParams();
  const navigate = useNavigate();
  const [alumnus, setAlumnus] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [currentUser, setCurrentUser] = useState(null);
  const [isAvatarOpen, setIsAvatarOpen] = useState(false);
  const [isShareOpen, setIsShareOpen] = useState(false);
  const [isCoverOpen, setIsCoverOpen] = useState(false);
  // Refs for scroll-spy tab navigation
  const sectionRefs = useRef({});
  // Connection rel (live)
  const rel = useConnectionRel(currentUser?.id, id);
  const { getUserRole } = useAuth();
  const role = getUserRole?.();
  const { degrees, groups } = useAcademicsCatalog();
  const contact = useProfileContact(alumnus?.id);
  const { avatarUrl } = useAvatar(id, { useSignedUrl: true, autoFetch: !!id });
  // Load public achievements for this profile via RPC (works for any viewer)
  const { achievements: achievementsList = [], isLoading: achievementsLoading } = useProfileAchievements(id);

  // Helper to set section ref for scroll-spy — must be before any early returns
  const setSectionRef = useCallback((key) => (el) => {
    if (el) sectionRefs.current[key] = el;
  }, []);

  useEffect(() => {
    const getCurrentUser = async () => {
      const { data: { session } } = await supabase.auth.getSession();
      if (session) {
        setCurrentUser(session.user);
      }
    };
    getCurrentUser();

    const fetchAlumnusData = async () => {
      if (!id) return;

      setLoading(true);
      setError(null);

      try {
        let row = null;

        if (jobId) {
          // Employer/admin viewing an applicant from Manage Applications.
          // Use secure RPC that enforces job ownership + application existence.
          const { data, error: rpcError } = await supabase.rpc('get_applicant_profile_for_job', {
            p_job_id: jobId,
            p_applicant_id: id,
          });

          if (rpcError || !data) {
            setError("This profile isn’t available in the context of this job.");
            if (rpcError) {
              logger.error('Error fetching applicant via get_applicant_profile_for_job:', rpcError);
            }
            return;
          }
          row = data;
        } else {
          // Normal directory flow: use directory_profiles_public view
          // P2-SEC: Select only public-safe columns from directory view
          const { data, error: supabaseError } = await supabase
            .from('directory_profiles_public')
            .select('id, first_name, last_name, full_name, primary_role, department, batch, location, bio, avatar_url, linkedin_url, github_url, portfolio_url, current_company, current_designation, company_name, current_job_title, is_mentor')
            .eq('id', id)
            .maybeSingle();

          if (supabaseError || !data) {
            setError('This profile isn’t publicly visible.');
            if (supabaseError) {
              logger.error('Error fetching alumni from directory_profiles_public:', supabaseError);
            }
            return;
          }
          row = data;
        }
        const data = row;

        logger.log('Fetched alumni profile for id:', data?.id);

        // Audit logging (8.7): log profile view + directory action
        if (data?.id) {
          logProfileView(data.id, 'alumni_profile_page');
          logDirectoryAction('profile_view', data.id);
        }

        // Experience data comes from the directory view as work_experience (with
        // a possible legacy fallback to experience). Normalize it once so the
        // rest of the component can rely on alumnus.experience / experience_text.
        const rawExperience =
          typeof data.work_experience !== 'undefined' && data.work_experience !== null
            ? data.work_experience
            : data.experience;

        const city = data.location_city || '';
        const country = data.location_country || '';
        const location =
          data.location ||
          [city, country].filter(Boolean).join(', ') ||
          'Not specified';

        const nameFromParts = `${(data.first_name || '').trim()} ${(data.last_name || '').trim()}`.trim();
        const name = (data.full_name || '').trim() || nameFromParts || 'Unknown';

        // Education: prefer structured list from v_profile_degrees_education when available,
        // fall back to any education array projected by the directory view.
        let education = Array.isArray(data.education) ? data.education : [];
        try {
          const { data: degreesRow, error: degreesError } = await supabase
            .from('v_profile_degrees_education')
            .select('education')
            .eq('profile_id', id)
            .maybeSingle();

          if (!degreesError && Array.isArray(degreesRow?.education)) {
            // Normalize keys to match AlumniProfile expectations
            education = degreesRow.education.map((deg) => ({
              degree: deg.degree,
              institution: deg.institution,
              department: deg.department ?? deg.institution ?? null,
              year: deg.year,
              grade: deg.grade ?? null,
              is_primary: deg.is_primary ?? false,
            }));
          }
        } catch (degreesErr) {
          logger.error('Error loading directory education from v_profile_degrees_education:', degreesErr);
        }

        // Helper: parse legacy combined degree_department text into degree/department parts
        const parseDegreeDepartment = (labelRaw) => {
          if (!labelRaw) return { degree: null, department: null };
          const label = String(labelRaw);
          const byComma = label.split(',').map(s => s.trim());
          if (byComma.length >= 2) {
            return { degree: byComma[0] || null, department: byComma.slice(1).join(', ') || null };
          }
          const byDash = label.split(' - ').map(s => s.trim());
          if (byDash.length >= 2) {
            return { degree: byDash[0] || null, department: byDash.slice(1).join(' - ') || null };
          }
          const upper = label.toUpperCase();
          const KNOWN = ['BBA','BCA','BE','BSC','BTECH','MBA','MCA','ME','MSC','MTECH','PHD'];
          if (KNOWN.includes(upper)) return { degree: label, department: null };
          return { degree: null, department: label };
        };

        const transformed = {
          id: data.id,
          name,
          // Use COALESCE logic matching backend view
          graduationYear: data.graduation_year ?? data.expected_graduation_year ?? data.batch_year ?? null,
          // Degree/department: prefer structured fields, then legacy degree_department split
          degreeLabel: data.degree_program ?? data.degree ?? null,
          departmentLabel: data.department ?? data.degree_department ?? null,
          degree_department: data.degree_department || null,
          currentPosition: data.current_job_title ?? data.current_position ?? 'Not specified',
          company: data.company_name ?? 'Not specified',
          location,
          avatar: data.avatar_url || null,
          coverImage: data.cover_image || null,
          verified: data.is_verified || false,
          joinedDate: data.created_at
            ? new Date(data.created_at).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
            : '',
          about: data.about || '',
          // Prefer structured experience when available, but preserve the plain-text
          // experience string from Profile settings so it can still be shown.
          experience: Array.isArray(rawExperience) ? rawExperience : [],
          experience_text:
            !Array.isArray(rawExperience) && typeof rawExperience === 'string'
              ? rawExperience
              : '',
          education,
          skills: Array.isArray(data.skills) ? data.skills : [],
          achievements: Array.isArray(data.achievements)
            ? data.achievements
            : typeof data.achievements === 'string'
              ? [data.achievements]
              : [],
          interests: Array.isArray(data.interests) ? data.interests : [],
          languages: Array.isArray(data.languages) ? data.languages : [],
          socialLinks: {},
          updated_at: data.updated_at || null,
          degree_code: data.degree_code || null,
          department_id: data.department_id || null,
        };

        // If degree/department still missing, parse combined degree_department string
        if ((!transformed.degreeLabel || !transformed.departmentLabel) && data.degree_department) {
          const parsed = parseDegreeDepartment(data.degree_department);
          transformed.degreeLabel = transformed.degreeLabel || parsed.degree;
          transformed.departmentLabel = transformed.departmentLabel || parsed.department;
        }

        // If primary degree isn't populated on the profile, derive it from the education list
        const primaryDegree = Array.isArray(education)
          ? education.find((e) => e.is_primary) || education[0]
          : null;
        if (primaryDegree) {
          if (!transformed.degreeLabel && primaryDegree.degree) {
            transformed.degreeLabel = primaryDegree.degree;
          }
          if (!transformed.departmentLabel && primaryDegree.institution) {
            transformed.departmentLabel = primaryDegree.institution;
          }
          if (!transformed.graduationYear && primaryDegree.year) {
            transformed.graduationYear = primaryDegree.year;
          }
        }

        // If the directory view doesn't yet project any work_experience but the
        // core profile has a simple experience string, load it as a fallback so
        // users still see what they entered in Profile settings.
        try {
          if (
            Array.isArray(rawExperience) &&
            rawExperience.length === 0 &&
            !transformed.experience_text
          ) {
            const { data: profileRow, error: profileErr } = await supabase
              .from('profiles')
              .select('experience')
              .eq('id', id)
              .maybeSingle();

            if (!profileErr && profileRow && typeof profileRow.experience === 'string') {
              transformed.experience_text = profileRow.experience;
            }
          }
        } catch (expErr) {
          logger.error('Error loading fallback experience from profiles:', expErr);
        }

        const socialLinks = await loadProfileSocialLinks(id);
        const mergedSocialLinks = {
          ...socialLinks,
          ...(data.linkedin_url && !socialLinks?.linkedin ? { linkedin: data.linkedin_url } : {}),
        };

        setAlumnus({ ...transformed, socialLinks: mergedSocialLinks });
      } catch (err) {
        logger.error('An unexpected error occurred:', err);
        setError("This profile isn’t publicly visible.");
      } finally {
        setLoading(false);
      }
    };

    fetchAlumnusData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id]); // intentionally omitting jobId — job is independent fetch

  // Compute degree/department labels from catalog (or fallback to existing) whenever data changes
  useEffect(() => {
    if (!alumnus) return;
    // derive primary education fallback
    const primaryEdu = Array.isArray(alumnus.education) && alumnus.education.length > 0
      ? (alumnus.education.find(e => e.is_primary) || alumnus.education[0])
      : null;

    // parse combined degree_department if present
    const parseDegreeDepartment = (labelRaw) => {
      if (!labelRaw) return { degree: null, department: null };
      const label = String(labelRaw);
      const byComma = label.split(',').map(s => s.trim());
      if (byComma.length >= 2) {
        return { degree: byComma[0] || null, department: byComma.slice(1).join(', ') || null };
      }
      const byDash = label.split(' - ').map(s => s.trim());
      if (byDash.length >= 2) {
        return { degree: byDash[0] || null, department: byDash.slice(1).join(' - ') || null };
      }
      const upper = label.toUpperCase();
      const KNOWN = ['BBA','BCA','BE','BSC','BTECH','MBA','MCA','ME','MSC','MTECH','PHD'];
      if (KNOWN.includes(upper)) return { degree: label, department: null };
      return { degree: null, department: label };
    };

    const code = alumnus.degree_code;
    const depId = alumnus.department_id;
    const foundDegree = code ? degrees.find(d => d.degree_code === code) : null;
    const parsed = parseDegreeDepartment(alumnus.degree_department);

    const degreeLabel =
      foundDegree?.degree_label
      || alumnus.degreeLabel
      || parsed.degree
      || (primaryEdu?.degree || null)
      || (code ? String(code).toUpperCase() : null);

    let departmentLabel =
      alumnus.departmentLabel
      || parsed.department
      || primaryEdu?.institution
      || primaryEdu?.department
      || null;

    const group = code ? (groups.find(g => g.degree_code === code) || null) : null;
    if (group && depId) {
      const dep = (group.departments || []).find(d => d.id === depId);
      if (dep) departmentLabel = dep.name;
    }

    setAlumnus(prev => prev ? { ...prev, degreeLabel: degreeLabel || prev.degreeLabel, departmentLabel: departmentLabel || prev.departmentLabel } : prev);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [alumnus?.id, alumnus?.degree_code, alumnus?.department_id, alumnus?.education, alumnus?.degreeLabel, alumnus?.departmentLabel, alumnus?.degree_department, degrees, groups]); // intentionally omitting alumnus — derived from alumnus?.id

  const handleMessage = () => {
    if (!currentUser || !alumnus) return;
    navigate(`/messages?peer=${alumnus.id}`);
  };

  // Close avatar/cover lightbox on Escape key
  useEffect(() => {
    if (!isAvatarOpen && !isCoverOpen) return;

    const handleKeyDown = (event) => {
      if (event.key === 'Escape') {
        setIsAvatarOpen(false);
        setIsCoverOpen(false);
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    return () => {
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [isAvatarOpen, isCoverOpen]);

  if (loading) {
    return (
      <div data-testid="profile-loading" className="max-w-4xl mx-auto p-6 text-center">
        <div className="inline-block animate-spin rounded-full h-8 w-8 border-b-2 mb-4" style={{ borderColor: 'var(--fc-primary)' }} aria-hidden="true"></div>
        <p style={{ color: 'var(--fc-text-body)' }}>Loading alumni profile...</p>
      </div>
    );
  }

  if (error) {
    return (
      <div data-testid="profile-error" className="max-w-4xl mx-auto p-6 text-center">
        <div className="text-red-500 text-5xl mb-4" aria-hidden="true">⚠️</div>
        <h2 className="text-xl font-semibold mb-2" style={{ color: 'var(--fc-text-heading)' }}>Profile Not Found</h2>
        <p className="mb-6" style={{ color: 'var(--fc-text-body)' }}>{error}</p>
        <button
          type="button"
          onClick={() => navigate('/directory')}
          className="px-6 py-2.5 min-h-[44px] font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          style={{ background: 'var(--fc-primary)', color: '#FFFFFF', borderRadius: 'var(--fc-radius-button)' }}
        >
          Back to Directory
        </button>
      </div>
    );
  }

  if (!alumnus) {
    return (
      <div data-testid="profile-not-available" className="max-w-4xl mx-auto p-6 text-center">
        <div className="text-5xl mb-4" style={{ color: 'var(--fc-text-muted)' }} aria-hidden="true">🔍</div>
        <h2 className="text-xl font-semibold mb-2" style={{ color: 'var(--fc-text-heading)' }}>Profile Not Available</h2>
        <p className="mb-6" style={{ color: 'var(--fc-text-body)' }}>The requested alumni profile could not be found.</p>
        <button
          type="button"
          onClick={() => navigate('/directory')}
          className="px-6 py-2.5 min-h-[44px] font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
          style={{ background: 'var(--fc-primary)', color: '#FFFFFF', borderRadius: 'var(--fc-radius-button)' }}
        >
          Back to Directory
        </button>
      </div>
    );
  }
  const headlineRaw = [alumnus.currentPosition, alumnus.company].filter(Boolean).join(' at ');
  const hasHeadline = Boolean(headlineRaw && !/Not specified/i.test(headlineRaw));
  const metaChips = [
    alumnus.degreeLabel || (alumnus.degree_code ? String(alumnus.degree_code).toUpperCase() : null),
    alumnus.departmentLabel || null,
    alumnus.graduationYear ? formatBatchLabel(alumnus.graduationYear) : null,
    alumnus.location && alumnus.location !== 'Not specified' ? alumnus.location : null,
  ].filter(Boolean);
  // Build education list with primary-first ordering
  const educationList = (() => {
    const list = Array.isArray(alumnus.education) ? [...alumnus.education] : [];
    const hasPrimary = list.some(e => e.is_primary);
    if (!hasPrimary && (alumnus.degreeLabel || alumnus.degree_code)) {
      list.unshift({
        degree: alumnus.degreeLabel || (alumnus.degree_code ? String(alumnus.degree_code).toUpperCase() : 'Degree'),
        institution: alumnus.departmentLabel || null,
        year: alumnus.graduationYear || null,
        grade: null,
        is_primary: true,
      });
    }
    return list.sort((a, b) => (b.is_primary === true) - (a.is_primary === true));
  })();
  // Avatar precedence: prefer signed URL from useAvatar, fall back to view/avatar field
  const avatarSrc = avatarUrl || alumnus?.avatar || null;

  // Tab definitions for scroll-spy navigation
  const profileTabs = [
    { key: 'about', label: 'About' },
    { key: 'experience', label: 'Experience' },
    { key: 'education', label: 'Education' },
    { key: 'achievements', label: 'Achievements' },
    { key: 'skills', label: 'Skills' },
  ];

  // Merge RPC achievements with legacy fallback
  const displayAchievements = (Array.isArray(achievementsList) && achievementsList.length > 0)
    ? achievementsList
    : (Array.isArray(alumnus.achievements) && alumnus.achievements.length > 0
        ? alumnus.achievements
        : []);

  // Education fallback object
  const educationFallback = (alumnus.degreeLabel || alumnus.degree_code || alumnus.departmentLabel || alumnus.graduationYear)
    ? {
        degreeLabel: alumnus.degreeLabel,
        degreeCode: alumnus.degree_code,
        departmentLabel: alumnus.departmentLabel,
        graduationYear: alumnus.graduationYear,
      }
    : null;

  // Share URL
  const shareUrl = typeof window !== 'undefined'
    ? `${window.location.origin}/directory/${alumnus.id}`
    : `/directory/${alumnus.id}`;

  return (
  <React.Fragment>
    <div className="min-h-[calc(100vh-80px)]" style={{ background: 'var(--fc-bg)' }}>
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8 py-6 lg:py-10 space-y-6">
        {/* ─── Header Card with Cover Banner ─── */}
        <div
          className="relative overflow-hidden"
          style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
        >
          {/* Cover Banner */}
          <div
            className="relative h-[140px] sm:h-[200px] cursor-pointer group"
            onClick={() => alumnus.coverImage && setIsCoverOpen(true)}
            style={{
              background: alumnus.coverImage
                ? `url(${alumnus.coverImage}) center/cover`
                : 'linear-gradient(135deg, var(--fc-primary) 0%, var(--fc-accent-teal) 100%)',
            }}
            aria-label={alumnus.coverImage ? 'View cover image in full screen' : 'Profile cover banner'}
          >
            {alumnus.coverImage && (
              <div className="absolute inset-0 bg-black/0 group-hover:bg-black/10 transition-colors" />
            )}
          </div>

          {/* Avatar + Identity (overlapping banner) */}
          <div className="relative px-6 pb-6 sm:px-8 sm:pb-7 flex flex-col items-center text-center space-y-4">
            {/* Profile Picture — overlaps banner */}
            <div className="relative -mt-12 sm:-mt-16 mb-1">
              <button
                type="button"
                onClick={() => avatarSrc && setIsAvatarOpen(true)}
                className="rounded-full focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-4 focus-visible:ring-offset-white cursor-zoom-in"
                aria-label="View profile picture in full screen"
              >
                <Avatar
                  src={avatarSrc}
                  alt={`${alumnus.name}'s profile picture`}
                  size={112}
                  version={alumnus.updated_at}
                  loading="eager"
                />
              </button>
            </div>
            {/* Basic Info — Name + Verified Badge */}
            <div className="space-y-1">
              <div className="flex items-center justify-center gap-2">
                <h1 className="text-2xl sm:text-3xl font-bold tracking-tight" style={{ color: 'var(--fc-text-heading)' }}>
                  {alumnus.name}
                </h1>
                {alumnus.verified && (
                  <CheckBadgeIcon
                    className="w-6 h-6 flex-shrink-0"
                    style={{ color: 'var(--fc-primary)' }}
                    aria-label="Verified alumni"
                  />
                )}
              </div>
              {hasHeadline && (
                <p className="text-sm sm:text-base" style={{ color: 'var(--fc-text-body)' }}>
                  {headlineRaw}
                </p>
              )}
              {alumnus.joinedDate && (
                <p className="text-xs flex items-center justify-center gap-1 mt-1" style={{ color: 'var(--fc-text-muted)' }}>
                  <CalendarDaysIcon className="w-3.5 h-3.5" aria-hidden="true" />
                  Member since {alumnus.joinedDate}
                </p>
              )}
            </div>
            {/* Meta chips row (degree, department, batch, location) */}
            {metaChips.length > 0 && (
              <div className="flex flex-wrap justify-center gap-2">
                {metaChips.map((label, idx) => (
                  <TextPill key={idx}>
                    {label}
                  </TextPill>
                ))}
              </div>
            )}
            {/* Sticky Action Bar: Connect/Message + Bookmark + Share */}
            {currentUser && currentUser.id !== alumnus.id && (
              <div className="flex items-center gap-3 w-full max-w-md pt-1">
                <div className="flex-1">
                  <ConnectionCTA
                    meId={currentUser?.id}
                    peerId={alumnus.id}
                    rel={rel}
                    scope="profile"
                    onMessage={handleMessage}
                    profileName={alumnus.name}
                  />
                </div>
                <BookmarkToggleButton profileId={alumnus.id} currentUserId={currentUser?.id} displayName={alumnus.name} />
                <button
                  type="button"
                  onClick={() => setIsShareOpen(true)}
                  className="flex items-center gap-2 px-4 py-2.5 text-sm font-semibold min-h-[44px] transition-all active:scale-[0.98] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ocean-500 focus-visible:ring-offset-2"
                  style={{
                    background: 'var(--fc-surface)',
                    color: 'var(--fc-text-heading)',
                    border: '1px solid var(--fc-border)',
                    borderRadius: 'var(--fc-radius-button)',
                  }}
                  aria-label="Share profile"
                  data-testid="profile-share-button"
                >
                  <ShareIcon className="w-4 h-4" aria-hidden="true" />
                  <span className="hidden sm:inline">Share</span>
                </button>
              </div>
            )}
          </div>
        </div>

        {/* ─── Scroll-Spy Tab Navigation ─── */}
        <ProfileTabNav tabs={profileTabs} sectionRefs={sectionRefs} />

        {/* Main Content Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-6 items-start">
          {/* Left Column */}
          <div className="lg:col-span-2 space-y-6">
            {/* About */}
            <div
              ref={setSectionRef('about')}
              data-testid="profile-about"
              className="p-6 scroll-mt-20"
              style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
            >
              <h2 className="text-lg font-semibold mb-3" style={{ color: 'var(--fc-text-heading)' }}>About</h2>
              <p className="leading-relaxed" style={{ color: 'var(--fc-text-body)' }}>{alumnus.about || 'No biography provided.'}</p>
            </div>

            {/* Experience — Timeline */}
            <div
              ref={setSectionRef('experience')}
              data-testid="profile-experience"
              className="p-6 scroll-mt-20"
              style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
            >
              <h2 className="text-lg font-semibold mb-4" style={{ color: 'var(--fc-text-heading)' }}>Experience</h2>
              <ExperienceTimeline experience={alumnus.experience} experienceText={alumnus.experience_text} />
            </div>

            {/* Education — Timeline */}
            <div
              ref={setSectionRef('education')}
              data-testid="profile-education"
              className="p-6 scroll-mt-20"
              style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
            >
              <h2 className="text-lg font-semibold mb-4" style={{ color: 'var(--fc-text-heading)' }}>Education</h2>
              <EducationTimeline education={educationList} fallback={educationFallback} />
            </div>

            {/* Achievements — Category-Grouped Grid */}
            <div
              ref={setSectionRef('achievements')}
              data-testid="profile-achievements"
              className="p-6 scroll-mt-20"
              style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
            >
              <h2 className="text-lg font-semibold mb-4" style={{ color: 'var(--fc-text-heading)' }}>Key Achievements</h2>
              <AchievementsGrid achievements={displayAchievements} isLoading={achievementsLoading} />
            </div>
          </div>

          {/* Right Sidebar — Sticky */}
          <div className="space-y-6 lg:sticky lg:top-20">
            {/* Contact Info (email/phone only when backend RPC allows) */}
            <div
              data-testid="profile-contact-info"
              className="p-6"
              style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
            >
              <h3 className="text-lg font-semibold mb-4" style={{ color: 'var(--fc-text-heading)' }}>Contact Information</h3>
              <div className="space-y-3">
                <div className="flex items-center">
                  <BriefcaseIcon className="w-6 h-6 mr-4" style={{ color: 'var(--fc-primary)' }} aria-hidden="true" />
                  <div>
                    <div className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>Currently</div>
                    <div className="font-medium" style={{ color: 'var(--fc-text-heading)' }}>{alumnus.currentPosition} at {alumnus.company}</div>
                  </div>
                </div>

                <div className="flex items-center">
                  <MapPinIcon className="w-6 h-6 mr-4" style={{ color: 'var(--fc-primary)' }} aria-hidden="true" />
                  <div>
                    <div className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>Location</div>
                    <div className="font-medium" style={{ color: 'var(--fc-text-heading)' }}>{alumnus.location}</div>
                  </div>
                </div>
                {contact.loading ? (
                  <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>Loading contact details...</p>
                ) : !canViewContact(contact) ? (
                  <LockedContactInfo />
                ) : (
                  <ContactInfo email={contact.email} phone_number={contact.phone_number} />
                )}
              </div>
            </div>

            {/* Mentor contact unlock panel for students */}
            {role === 'student' && <MentorContactPanel mentorId={alumnus.id} />}

            {/* Skills */}
            <div
              ref={setSectionRef('skills')}
              data-testid="profile-skills"
              className="p-6 scroll-mt-20"
              style={{ background: 'var(--fc-surface)', border: '1px solid var(--fc-border)', borderRadius: 'var(--fc-radius-card)', boxShadow: 'var(--fc-shadow-card)' }}
            >
              <h3 className="text-lg font-semibold mb-4" style={{ color: 'var(--fc-text-heading)' }}>Skills</h3>
              <div className="flex flex-wrap gap-2">
                {Array.isArray(alumnus.skills) && alumnus.skills.length > 0 ? (
                  alumnus.skills.map((skill, index) => (
                    <span
                      key={index}
                      className="px-3 py-1 rounded-full text-sm font-medium"
                      style={{ background: 'var(--fc-primary-soft)', color: 'var(--fc-primary-text)' }}
                    >
                      {skill}
                    </span>
                  ))
                ) : (
                  <p className="text-sm" style={{ color: 'var(--fc-text-muted)' }}>No skills listed.</p>
                )}
              </div>
            </div>

            {/* Languages + Interests — NEW (data was already fetched but never rendered) */}
            <LanguagesInterestsCard languages={alumnus.languages} interests={alumnus.interests} />

            {/* Social Links — with platform-specific icons */}
            <SocialLinksCard socialLinks={alumnus.socialLinks} />
          </div>
        </div>
      </div>
    </div>
    {avatarSrc && isAvatarOpen && (
      <div
        className="fixed inset-0 z-[var(--fc-layer-modal-content)] bg-black/80 flex items-center justify-center p-4"
        role="dialog"
        aria-modal="true"
        aria-label="Enlarged profile picture"
        onClick={() => setIsAvatarOpen(false)}
      >
        <div
          className="relative w-[90vw] sm:w-[70vw] md:w-[55vw] max-w-3xl max-h-[80vh] bg-black/40 sm:bg-black/20 rounded-2xl flex items-center justify-center shadow-2xl border border-white/10"
          onClick={(e) => e.stopPropagation()}
        >
          <button
            type="button"
            onClick={() => setIsAvatarOpen(false)}
            className="absolute top-3 right-3 inline-flex h-8 w-8 items-center justify-center rounded-full bg-black/60 text-white text-sm font-semibold hover:bg-black/80 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-black/60"
            aria-label="Close enlarged profile picture"
          >
            ×
          </button>
          <img
            src={avatarSrc}
            alt={`${alumnus.name}`}
            className="max-h-[70vh] max-w-[80vw] sm:max-w-[60vw] md:max-w-[50vw] object-contain rounded-xl"
          />
        </div>
      </div>
    )}

    {/* ─── Cover Image Lightbox ─── */}
    {alumnus.coverImage && isCoverOpen && (
      <div
        className="fixed inset-0 z-[var(--fc-layer-modal-content)] bg-black/80 flex items-center justify-center p-4"
        role="dialog"
        aria-modal="true"
        aria-label="Enlarged cover image"
        onClick={() => setIsCoverOpen(false)}
      >
        <div
          className="relative w-[90vw] sm:w-[70vw] md:w-[55vw] max-w-4xl max-h-[80vh] bg-black/40 sm:bg-black/20 rounded-2xl flex items-center justify-center shadow-2xl border border-white/10"
          onClick={(e) => e.stopPropagation()}
        >
          <button
            type="button"
            onClick={() => setIsCoverOpen(false)}
            className="absolute top-3 right-3 inline-flex h-8 w-8 items-center justify-center rounded-full bg-black/60 text-white text-sm font-semibold hover:bg-black/80 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white focus-visible:ring-offset-2 focus-visible:ring-offset-black/60"
            aria-label="Close enlarged cover image"
          >
            ×
          </button>
          <img
            src={alumnus.coverImage}
            alt={`${alumnus.name} cover`}
            className="max-h-[70vh] max-w-[90vw] object-contain rounded-xl"
          />
        </div>
      </div>
    )}

    {/* ─── Share Profile Modal ─── */}
    <ShareProfileModal
      open={isShareOpen}
      onClose={() => setIsShareOpen(false)}
      url={shareUrl}
    />
  </React.Fragment>
);
};

// Bookmark toggle button for the profile page action bar
function BookmarkToggleButton({ profileId, currentUserId, displayName }) {
  const { bookmarked, toggling, toggle } = useBookmark(profileId, currentUserId);
  const handleBookmark = async () => {
    const result = await toggle();
    if (result?.success) {
      logDirectoryAction(result.action === 'added' ? 'bookmark_add' : 'bookmark_remove', profileId);
    }
  };
  return (
    <button
      type="button"
      onClick={handleBookmark}
      disabled={toggling}
      className="flex items-center gap-2 px-4 py-2.5 text-sm font-semibold min-h-[44px] transition-all active:scale-[0.98] disabled:opacity-50"
      style={{
        background: bookmarked ? 'var(--fc-primary-soft)' : 'var(--fc-surface)',
        color: bookmarked ? 'var(--fc-primary)' : 'var(--fc-text-heading)',
        border: '1px solid var(--fc-border)',
        borderRadius: 'var(--fc-radius-button)',
      }}
      aria-label={bookmarked ? `Remove bookmark for ${displayName}` : `Bookmark ${displayName}`}
      aria-pressed={bookmarked}
      data-testid="profile-bookmark-button"
      title={bookmarked ? 'Bookmarked' : 'Save profile'}
    >
      <BookmarkIcon className="w-4 h-4" fill={bookmarked ? 'currentColor' : 'none'} aria-hidden="true" />
      <span className="hidden sm:inline">{bookmarked ? 'Saved' : 'Save'}</span>
    </button>
  );
}

export default AlumniProfile;