/**
 * @fileoverview Server-grade file validation utilities
 * Validates file content via magic bytes (file signatures) in addition to MIME type.
 * Prevents forged file uploads (e.g., executable renamed as .jpg).
 *
 * Supported signatures:
 * - JPEG: FF D8 FF
 * - PNG:  89 50 4E 47 0D 0A 1A 0A
 * - WebP: 52 49 46 46 ... 57 45 42 50
 * - GIF:  47 49 46 38 (37|39) 61
 * - PDF:  25 50 44 46
 */

const MAGIC_BYTES = {
  jpeg: [0xFF, 0xD8, 0xFF],
  png: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
  webp: { prefix: [0x52, 0x49, 0x46, 0x46], offset: 8, suffix: [0x57, 0x45, 0x42, 0x50] },
  gif: [0x47, 0x49, 0x46, 0x38], // GIF87a or GIF89a
  pdf: [0x25, 0x50, 0x44, 0x46],
};

/**
 * Read the first N bytes of a file as a Uint8Array.
 * Uses FileReader for broader environment support (jsdom, older browsers).
 */
function readFirstBytes(file, length) {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(new Uint8Array(reader.result));
    reader.onerror = () => reject(reader.error);
    reader.readAsArrayBuffer(file.slice(0, length));
  });
}

/**
 * Check if a Uint8Array starts with the given signature bytes.
 */
function startsWith(bytes, signature) {
  if (bytes.length < signature.length) return false;
  for (let i = 0; i < signature.length; i++) {
    if (bytes[i] !== signature[i]) return false;
  }
  return true;
}

/**
 * Validate file content by checking magic bytes.
 * @param {File} file - The file to validate
 * @param {string[]} allowedTypes - Allowed MIME types (e.g., ['image/jpeg', 'image/png'])
 * @returns {Promise<{valid: boolean, actualType: string|null, error: string|null}>}
 */
export async function validateFileMagicBytes(file, allowedTypes = []) {
  try {
    const bytes = await readFirstBytes(file, 12);

    let detected = null;

    if (startsWith(bytes, MAGIC_BYTES.jpeg)) detected = 'image/jpeg';
    else if (startsWith(bytes, MAGIC_BYTES.png)) detected = 'image/png';
    else if (startsWith(bytes, MAGIC_BYTES.gif)) detected = 'image/gif';
    else if (startsWith(bytes, MAGIC_BYTES.pdf)) detected = 'application/pdf';
    else if (
      startsWith(bytes, MAGIC_BYTES.webp.prefix) &&
      bytes.length >= 12 &&
      bytes[8] === MAGIC_BYTES.webp.suffix[0] &&
      bytes[9] === MAGIC_BYTES.webp.suffix[1] &&
      bytes[10] === MAGIC_BYTES.webp.suffix[2] &&
      bytes[11] === MAGIC_BYTES.webp.suffix[3]
    ) {
      detected = 'image/webp';
    }

    if (!detected) {
      return { valid: false, actualType: null, error: 'File type could not be verified. Please upload a valid image.' };
    }

    if (allowedTypes.length > 0 && !allowedTypes.includes(detected)) {
      return { valid: false, actualType: detected, error: `File type ${detected} is not allowed.` };
    }

    return { valid: true, actualType: detected, error: null };
  } catch (e) {
    return { valid: false, actualType: null, error: 'Could not read file for validation.' };
  }
}

/**
 * Convenience wrapper for image uploads.
 * @param {File} file
 * @returns {Promise<{valid: boolean, actualType: string|null, error: string|null}>}
 */
export function validateImageFile(file) {
  return validateFileMagicBytes(file, ['image/jpeg', 'image/png', 'image/webp', 'image/gif']);
}
