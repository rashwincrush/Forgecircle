import { supabase } from '../utils/supabase';
import logger from '../utils/logger';

/**
 * Discipline-to-brand-color presets.
 * Used for onboarding color theming when a discipline template is selected.
 * Institutions can still override these colors.
 */
export const DISCIPLINE_THEME = {
  generic: {
    primaryColor: '#2563EB',
    sidebarBackground: '#111827',
    accent: '#3B82F6',
    icon: '🎓',
    label: 'Generic Alumni Network',
  },
  engineering: {
    primaryColor: '#1D4ED8',
    sidebarBackground: '#111b2e',
    accent: '#60A5FA',
    icon: '⚙️',
    label: 'Engineering College',
  },
  medical: {
    primaryColor: '#0F766E',
    sidebarBackground: '#134e4a',
    accent: '#14B8A6',
    icon: '🩺',
    label: 'Medical College / Hospital',
  },
  law: {
    primaryColor: '#4338CA',
    sidebarBackground: '#312e81',
    accent: '#818CF8',
    icon: '⚖️',
    label: 'Law School / Bar Association',
  },
  management: {
    primaryColor: '#B45309',
    sidebarBackground: '#78350f',
    accent: '#F59E0B',
    icon: '💼',
    label: 'Business / Management School',
  },
  marine: {
    primaryColor: '#0C4A6E',
    sidebarBackground: '#0c2d47',
    accent: '#38BDF8',
    icon: '⚓',
    label: 'Maritime Academy',
  },
};

/**
 * Human-readable module descriptions per discipline for onboarding cards.
 */
const MODULE_DESCRIPTIONS = {
  directory: 'Alumni directory with advanced filters',
  jobs: 'Job board and career opportunities',
  events: 'Events, reunions, and RSVPs',
  mentorship: 'Mentor-mentee matching',
  groups: 'Interest-based alumni groups',
  news: 'News feed and announcements',
  placement: 'Campus placement tracking',
  outcomes: 'Career outcome analytics',
};

function normalizeForMatching(str) {
  if (!str) return '';
  return String(str).toLowerCase().replace(/[^a-z0-9]/g, '');
}

/**
 * Fetch all published template packs.
 */
export async function getPublishedTemplatePacks() {
  try {
    const { data: packs, error } = await supabase
      .from('template_packs')
      .select('*')
      .eq('status', 'published')
      .eq('is_active', true)
      .order('discipline', { ascending: true });

    if (error) throw error;
    return packs || [];
  } catch (err) {
    logger.error('Failed to fetch published template packs', err);
    return [];
  }
}

/**
 * Fetch a single published pack by discipline.
 */
export async function getTemplatePackByDiscipline(discipline) {
  try {
    const { data: pack, error } = await supabase
      .from('template_packs')
      .select('*')
      .eq('discipline', discipline)
      .eq('status', 'published')
      .eq('is_active', true)
      .maybeSingle();

    if (error) throw error;
    return pack;
  } catch (err) {
    logger.error('Failed to fetch template pack by discipline', { discipline, err });
    return null;
  }
}

/**
 * Fetch the items (profile_field_template or module_template IDs) linked to a pack.
 */
export async function getTemplatePackItems(packId) {
  try {
    const { data, error } = await supabase
      .from('template_pack_items')
      .select('*')
      .eq('pack_id', packId);

    if (error) throw error;
    return data || [];
  } catch (err) {
    logger.error('Failed to fetch template pack items', { packId, err });
    return [];
  }
}

/**
 * Fetch published profile field templates for a discipline, ordered by display_order.
 */
export async function getProfileFieldTemplates(discipline = null) {
  try {
    let query = supabase
      .from('profile_field_templates')
      .select('*')
      .eq('is_active', true)
      .order('display_order', { ascending: true });

    if (discipline) {
      query = query.eq('discipline', discipline);
    }

    const { data, error } = await query;

    if (error) throw error;
    return data || [];
  } catch (err) {
    logger.error('Failed to fetch profile field templates', { discipline, err });
    return [];
  }
}

/**
 * Fetch published module templates for a discipline.
 */
export async function getModuleTemplates(discipline) {
  try {
    const { data, error } = await supabase
      .from('module_templates')
      .select('*')
      .eq('discipline', discipline)
      .eq('status', 'published')
      .eq('is_active', true)
      .order('module', { ascending: true });

    if (error) throw error;
    return data || [];
  } catch (err) {
    logger.error('Failed to fetch module templates', { discipline, err });
    return [];
  }
}

/**
 * Fetch all active disciplines ordered by display_order.
 */
export async function getDisciplines() {
  try {
    const { data, error } = await supabase
      .from('disciplines')
      .select('discipline_key, display_name, icon, primary_color, sidebar_background, accent_color, sort_order')
      .eq('is_active', true)
      .order('sort_order', { ascending: true });

    if (error) throw error;
    return data || [];
  } catch (err) {
    logger.error('Failed to fetch disciplines', err);
    return [];
  }
}

/**
 * Fetch a single discipline theme by discipline code.
 * Falls back to the hard-coded DISCIPLINE_THEME map if the DB is not seeded.
 */
export async function getDisciplineTheme(discipline) {
  try {
    const { data, error } = await supabase
      .from('disciplines')
      .select('discipline_key, display_name, icon, primary_color, sidebar_background, accent_color')
      .eq('discipline_key', discipline)
      .eq('is_active', true)
      .maybeSingle();

    if (error) throw error;
    if (data) {
      return {
        primaryColor: data.primary_color,
        sidebarBackground: data.sidebar_background,
        accent: data.accent_color,
        icon: data.icon,
        label: data.display_name,
      };
    }
  } catch (err) {
    logger.error('Failed to fetch discipline theme', { discipline, err });
  }

  return DISCIPLINE_THEME[discipline] || DISCIPLINE_THEME.generic;
}

/**
 * Load a full discipline pack: pack + profile fields + module templates.
 */
export async function loadDisciplinePack(discipline) {
  const pack = await getTemplatePackByDiscipline(discipline);
  const [fields, modules] = await Promise.all([
    getProfileFieldTemplates(discipline),
    getModuleTemplates(discipline),
  ]);
  return { pack, fields, modules };
}

/**
 * Build a CSV column mapping suggestion from profile field templates and CSV headers.
 * Returns { [csvColumn]: targetKey } for use by the import-processor.
 */
export function buildColumnMappingSuggestion(fieldTemplates, csvHeaders) {
  const mapping = {};

  csvHeaders.forEach((header) => {
    const normalizedHeader = normalizeForMatching(header);
    if (!normalizedHeader) return;

    const match = fieldTemplates.find((field) => {
      const candidates = [
        field.field_key,
        field.label,
        field.placeholder,
      ].filter(Boolean);
      const normalized = candidates.map(normalizeForMatching);

      return normalized.some(
        (p) => p && (normalizedHeader.includes(p) || p.includes(normalizedHeader))
      );
    });

    if (match) {
      mapping[header] = match.field_key;
    }
  });

  return mapping;
}

/**
 * Suggested header aliases for common CSV naming variations.
 */
export const HEADER_ALIASES = {
  full_name: ['Name', 'Full Name', 'Student Name', 'Alumni Name', 'Display Name'],
  email: ['Email', 'Email Address', 'Personal Email', 'Contact Email', 'E-mail'],
  graduation_year: ['Graduation Year', 'Passing Year', 'Year of Passing', 'Batch Year', 'Pass Out Year', 'Grad Year'],
  degree: ['Degree', 'Qualification', 'Course', 'Program', 'Degree Program'],
  major: ['Specialization', 'Branch', 'Department', 'Stream', 'Major', 'Discipline', 'Major Specialization'],
  phone: ['Phone', 'Mobile', 'Contact Number', 'Phone Number', 'Mobile Number'],
  location: ['Location', 'City', 'Current Location', 'Address'],
  linkedin_url: ['LinkedIn', 'LinkedIn URL', 'LinkedIn Profile'],
  github_url: ['GitHub', 'Github', 'GitHub URL', 'GitHub Profile'],
};

/**
 * Enhanced column mapping that includes known aliases for the generic fields plus
 * discipline-specific templates.
 */
export function buildColumnMappingWithAliases(fieldTemplates, csvHeaders, tableColumns = []) {
  const mapping = {};
  const templateKeyToAliases = {};

  // Add discipline-specific aliases from templates
  fieldTemplates.forEach((field) => {
    const base = [field.field_key, field.label, field.placeholder].filter(Boolean);
    const extra = HEADER_ALIASES[field.field_key] || [];
    templateKeyToAliases[field.field_key] = base.concat(extra);
  });

  // Build a list of fallback DB column names for exact-header matches
  const normalizedDbColumns = tableColumns.map((col) => ({
    original: col.column_name,
    normalized: normalizeForMatching(col.column_name),
  })).filter((c) => c.normalized);

  csvHeaders.forEach((header) => {
    const normalizedHeader = normalizeForMatching(header);
    if (!normalizedHeader) return;

    let matched = false;
    for (const [fieldKey, aliases] of Object.entries(templateKeyToAliases)) {
      const normalizedAliases = aliases.map(normalizeForMatching).filter(Boolean);
      const hit = normalizedAliases.some(
        (a) => normalizedHeader.includes(a) || a.includes(normalizedHeader)
      );
      if (hit) {
        mapping[header] = fieldKey;
        matched = true;
        break;
      }
    }

    if (!matched) {
      // Fall back to an exact (case-insensitive) DB column name match
      const dbMatch = normalizedDbColumns.find(
        (col) => col.normalized === normalizedHeader
      );
      if (dbMatch) {
        mapping[header] = dbMatch.original;
      }
    }
  });

  return mapping;
}

/**
 * Generate a SchemaStore-compatible JSON Schema for a discipline's profile templates.
 */
export function generateJsonSchema(discipline, fields) {
  const properties = {};
  const required = [];

  fields.forEach((field) => {
    let type = 'string';
    if (field.field_type === 'number') type = 'number';
    if (field.field_type === 'boolean') type = 'boolean';
    if (field.field_type === 'multiselect') type = 'array';
    if (field.field_type === 'jsonb') type = 'object';

    const prop = { type, description: field.help_text || field.label };
    if (field.is_required) required.push(field.field_key);

    properties[field.field_key] = prop;
  });

  return {
    $schema: 'http://json-schema.org/draft-07/schema',
    $id: `https://forgecircle.app/schemas/${discipline}-alumni-profile.json`,
    title: `${discipline.charAt(0).toUpperCase() + discipline.slice(1)} Alumni Profile`,
    type: 'object',
    properties,
    required,
    additionalProperties: false,
  };
}

/**
 * Format module templates for onboarding cards.
 */
export function getModuleDescriptions(modules) {
  return modules.map((m) => ({
    key: m.module,
    label: m.module.replace(/_/g, ' ').replace(/\b\w/g, (l) => l.toUpperCase()),
    description: MODULE_DESCRIPTIONS[m.module] || `${m.module} module`,
  }));
}

const templateService = {
  DISCIPLINE_THEME,
  HEADER_ALIASES,
  getPublishedTemplatePacks,
  getTemplatePackByDiscipline,
  getTemplatePackItems,
  getProfileFieldTemplates,
  getModuleTemplates,
  loadDisciplinePack,
  buildColumnMappingSuggestion,
  buildColumnMappingWithAliases,
  generateJsonSchema,
  getModuleDescriptions,
};

export default templateService;
