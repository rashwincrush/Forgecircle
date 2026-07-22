// Shared blocklist of dangerous file extensions that should never be uploaded
export const BLOCKED_EXTENSIONS = new Set([
  // Executables
  'exe', 'bat', 'cmd', 'sh', 'bash', 'ps1', 'scr', 'com', 'csh', 'zsh',
  'dll', 'so', 'dylib', 'app', 'lnk', 'pif', 'scf', 'url',
  // Scripts
  'js', 'mjs', 'cjs', 'vbs', 'vba', 'wsf', 'wsh', 'hta', 'py', 'rb', 'pl', 'lua',
  'php', 'phtml', 'php5', 'php7', 'phps', 'asp', 'aspx', 'jsp', 'jspx', 'cgi',
  'pyc', 'pyo', 'swf', 'xap',
  // Java
  'jar', 'war', 'class',
  // System/Config
  'msi', 'reg', 'inf', 'deb', 'rpm', 'dmg', 'pkg', 'appimage', 'elf',
  // Server config / secrets
  'env', 'htaccess', 'htpasswd',
  // SVG (can carry embedded JavaScript — XSS vector)
  'svg',
  // Linux desktop entry (can execute commands)
  'desktop',
  // Office Macros
  'docm', 'xlsm', 'pptm',
  // Archives (can contain executables)
  'iso', 'img', 'vhd', 'zip', 'rar', '7z', 'tar', 'gz', 'bz2',
  // Database
  'sql', 'db', 'sqlite',
]);

export function isBlockedExtension(filename) {
  if (!filename || typeof filename !== 'string') return true;
  const ext = filename.split('.').filter(Boolean).pop()?.toLowerCase() || '';
  return BLOCKED_EXTENSIONS.has(ext);
}

// Robust file extension extraction
export function getFileExtension(filename) {
  if (!filename || typeof filename !== 'string') return 'bin';
  const parts = filename.split('.').filter(Boolean);
  if (parts.length < 2) return 'bin';
  return parts.pop().toLowerCase();
}

// Allowed MIME types for image uploads
export const ALLOWED_IMAGE_MIMES = new Set([
  'image/jpeg', 'image/png', 'image/webp', 'image/gif',
]);

// Allowed MIME types for document uploads
export const ALLOWED_DOC_MIMES = new Set([
  'application/pdf',
  'application/msword',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
]);

// Max file sizes
export const MAX_IMAGE_SIZE = 10 * 1024 * 1024; // 10MB
export const MAX_DOC_SIZE = 10 * 1024 * 1024; // 10MB
export const MAX_ATTACHMENT_SIZE = 10 * 1024 * 1024; // 10MB

/**
 * Validate a file before upload. Returns { valid, error }.
 * @param {File} file - The file to validate
 * @param {Object} opts - { allowedMimes, maxSize, allowDocs }
 */
export function validateFileUpload(file, opts = {}) {
  if (!file) return { valid: false, error: 'No file provided' };

  const allowedMimes = opts.allowedMimes || ALLOWED_IMAGE_MIMES;
  const maxSize = opts.maxSize || MAX_IMAGE_SIZE;

  // Check file size
  if (file.size > maxSize) {
    return { valid: false, error: `File too large (max ${Math.round(maxSize / 1024 / 1024)}MB)` };
  }

  // Check blocked extensions (defense-in-depth even if MIME is allowed)
  if (isBlockedExtension(file.name)) {
    return { valid: false, error: 'File type not allowed' };
  }

  // Check for double extension attack (e.g., file.php.jpg)
  const parts = file.name.split('.').filter(Boolean);
  if (parts.length > 2) {
    // Check if any non-last extension is a blocked type
    for (let i = 1; i < parts.length - 1; i++) {
      if (BLOCKED_EXTENSIONS.has(parts[i].toLowerCase())) {
        return { valid: false, error: 'File type not allowed' };
      }
    }
  }

  // Check MIME type
  if (file.type && !allowedMimes.has(file.type)) {
    return { valid: false, error: 'Invalid file type' };
  }

  return { valid: true };
}
