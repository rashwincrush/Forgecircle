import { validateFileMagicBytes, validateImageFile } from '../fileValidation';

/**
 * Helper: build a jsdom File from an array of byte values.
 * @param {number[]} bytes
 * @param {string} name
 * @param {string} mimeType
 */
function makeFile(bytes, name, mimeType) {
  const arr = new Uint8Array(bytes);
  // jsdom supports the Blob/File constructor.
  return new File([arr], name, { type: mimeType });
}

describe('fileValidation.js', () => {
  describe('validateFileMagicBytes', () => {
    it('validates a real JPEG by magic bytes', async () => {
      const file = makeFile([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10], 'photo.jpg', 'image/jpeg');
      const res = await validateFileMagicBytes(file, ['image/jpeg']);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/jpeg');
      expect(res.error).toBeNull();
    });

    it('validates a real PNG by magic bytes', async () => {
      const file = makeFile(
        [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d],
        'img.png',
        'image/png'
      );
      const res = await validateFileMagicBytes(file, ['image/png']);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/png');
    });

    it('validates a real GIF by magic bytes (GIF89a)', async () => {
      const file = makeFile([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x01, 0x00], 'anim.gif', 'image/gif');
      const res = await validateFileMagicBytes(file, ['image/gif']);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/gif');
    });

    it('validates a real PDF by magic bytes', async () => {
      const file = makeFile(
        [0x25, 0x50, 0x44, 0x46, 0x2d, 0x31, 0x2e, 0x34],
        'doc.pdf',
        'application/pdf'
      );
      const res = await validateFileMagicBytes(file, ['application/pdf']);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('application/pdf');
    });

    it('validates a real WebP by magic bytes (RIFF....WEBP)', async () => {
      const file = makeFile(
        [0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x57, 0x45, 0x42, 0x50],
        'pic.webp',
        'image/webp'
      );
      const res = await validateFileMagicBytes(file, ['image/webp']);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/webp');
    });

    it('rejects a file whose content does not match any known signature (forged upload)', async () => {
      // An executable payload dressed up with a .jpg name and image MIME type.
      const file = makeFile([0x4d, 0x5a, 0x90, 0x00, 0x03, 0x00], 'malware.jpg', 'image/jpeg');
      const res = await validateFileMagicBytes(file, ['image/jpeg']);
      expect(res.valid).toBe(false);
      expect(res.actualType).toBeNull();
      expect(res.error).toEqual(expect.any(String));
    });

    it('rejects a valid file whose detected type is not in allowedTypes', async () => {
      const file = makeFile([0xff, 0xd8, 0xff, 0xe0], 'photo.jpg', 'image/jpeg');
      const res = await validateFileMagicBytes(file, ['image/png']);
      expect(res.valid).toBe(false);
      expect(res.actualType).toBe('image/jpeg');
      expect(res.error).toMatch(/image\/jpeg/);
    });

    it('accepts any detected type when allowedTypes is empty (no restriction)', async () => {
      const file = makeFile([0x25, 0x50, 0x44, 0x46], 'doc.pdf', 'application/pdf');
      const res = await validateFileMagicBytes(file, []);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('application/pdf');
    });

    it('accepts any detected type when allowedTypes is omitted', async () => {
      const file = makeFile([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a], 'img.png', 'image/png');
      const res = await validateFileMagicBytes(file);
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/png');
    });

    it('rejects a too-short file that matches no signature', async () => {
      const file = makeFile([0x00], 'tiny.bin', 'application/octet-stream');
      const res = await validateFileMagicBytes(file, []);
      expect(res.valid).toBe(false);
      expect(res.actualType).toBeNull();
    });

    it('rejects a WebP with correct RIFF prefix but wrong format suffix', async () => {
      // RIFF header present but bytes 8-11 are not "WEBP" -> should not be detected as webp
      const file = makeFile(
        [0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x57, 0x41, 0x56, 0x45],
        'audio.wav',
        'audio/wav'
      );
      const res = await validateFileMagicBytes(file, ['image/webp']);
      expect(res.valid).toBe(false);
      expect(res.actualType).toBeNull();
    });
  });

  describe('validateImageFile', () => {
    it('accepts a valid JPEG', async () => {
      const res = await validateImageFile(makeFile([0xff, 0xd8, 0xff], 'a.jpg', 'image/jpeg'));
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/jpeg');
    });

    it('accepts a valid PNG', async () => {
      const res = await validateImageFile(
        makeFile([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a], 'a.png', 'image/png')
      );
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/png');
    });

    it('accepts a valid WebP', async () => {
      const res = await validateImageFile(
        makeFile(
          [0x52, 0x49, 0x46, 0x46, 0x00, 0x00, 0x00, 0x00, 0x57, 0x45, 0x42, 0x50],
          'a.webp',
          'image/webp'
        )
      );
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/webp');
    });

    it('accepts a valid GIF', async () => {
      const res = await validateImageFile(
        makeFile([0x47, 0x49, 0x46, 0x38, 0x39, 0x61], 'a.gif', 'image/gif')
      );
      expect(res.valid).toBe(true);
      expect(res.actualType).toBe('image/gif');
    });

    it('rejects a PDF even though it has a valid signature (not an image)', async () => {
      const res = await validateImageFile(
        makeFile([0x25, 0x50, 0x44, 0x46], 'doc.pdf', 'application/pdf')
      );
      expect(res.valid).toBe(false);
      // PDF is detected but not in the image allow-list
      expect(res.actualType).toBe('application/pdf');
      expect(res.error).toMatch(/application\/pdf/);
    });

    it('rejects a forged executable renamed to .jpg', async () => {
      const res = await validateImageFile(
        makeFile([0x4d, 0x5a, 0x90, 0x00], 'evil.jpg', 'image/jpeg')
      );
      expect(res.valid).toBe(false);
      expect(res.actualType).toBeNull();
      expect(res.error).toEqual(expect.any(String));
    });
  });
});
