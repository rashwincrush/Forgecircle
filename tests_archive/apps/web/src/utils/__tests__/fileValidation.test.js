/**
 * @jest-environment jsdom
 */
import { validateFileMagicBytes, validateImageFile } from '../fileValidation';

function createMockFile(bytes, name = 'test.jpg', type = 'image/jpeg') {
  const blob = new Blob([new Uint8Array(bytes)], { type });
  return new File([blob], name, { type });
}

describe('fileValidation', () => {
  describe('validateFileMagicBytes', () => {
    test('accepts valid JPEG', async () => {
      const file = createMockFile([0xFF, 0xD8, 0xFF, 0xE0], 'photo.jpg');
      const result = await validateFileMagicBytes(file, ['image/jpeg']);
      expect(result.valid).toBe(true);
      expect(result.actualType).toBe('image/jpeg');
      expect(result.error).toBeNull();
    });

    test('accepts valid PNG', async () => {
      const pngSig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      const file = createMockFile(pngSig, 'photo.png', 'image/png');
      const result = await validateFileMagicBytes(file, ['image/png']);
      expect(result.valid).toBe(true);
      expect(result.actualType).toBe('image/png');
    });

    test('rejects forged MIME type', async () => {
      // File with executable content but claiming to be JPEG
      const file = createMockFile([0x4D, 0x5A, 0x90, 0x00], 'fake.jpg');
      const result = await validateFileMagicBytes(file, ['image/jpeg']);
      expect(result.valid).toBe(false);
      expect(result.error).toContain('File type could not be verified');
    });

    test('rejects type not in allowed list', async () => {
      const file = createMockFile([0x25, 0x50, 0x44, 0x46], 'doc.pdf', 'application/pdf');
      const result = await validateFileMagicBytes(file, ['image/jpeg', 'image/png']);
      expect(result.valid).toBe(false);
      expect(result.error).toContain('not allowed');
    });

    test('allows when allowedTypes is empty', async () => {
      const file = createMockFile([0xFF, 0xD8, 0xFF], 'photo.jpg');
      const result = await validateFileMagicBytes(file, []);
      expect(result.valid).toBe(true);
    });
  });

  describe('validateImageFile', () => {
    test('accepts JPEG', async () => {
      const file = createMockFile([0xFF, 0xD8, 0xFF], 'photo.jpg');
      const result = await validateImageFile(file);
      expect(result.valid).toBe(true);
      expect(result.actualType).toBe('image/jpeg');
    });

    test('accepts PNG', async () => {
      const pngSig = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
      const file = createMockFile(pngSig, 'photo.png', 'image/png');
      const result = await validateImageFile(file);
      expect(result.valid).toBe(true);
      expect(result.actualType).toBe('image/png');
    });

    test('rejects forged image', async () => {
      const file = createMockFile([0x7B, 0x22, 0x6D, 0x61], 'fake.jpg');
      const result = await validateImageFile(file);
      expect(result.valid).toBe(false);
    });
  });
});
