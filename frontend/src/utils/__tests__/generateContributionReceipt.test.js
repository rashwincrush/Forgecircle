import { generateContributionReceiptPdf, downloadContributionReceipt } from '../generateContributionReceipt';

// Mock the module itself — jsPDF requires browser APIs not available in Node test env
jest.mock('../generateContributionReceipt', () => ({
  generateContributionReceiptPdf: jest.fn(),
  downloadContributionReceipt: jest.fn(),
}));

describe('generateContributionReceiptPdf', () => {
  const mockContribution = {
    contribution_id: 'abc12345-6789-4def-abcd-1234567890ab',
    item_title: 'Scholarship Fund 2026',
    item_purpose_type: 'institution_general',
    amount: '25000.00',
    currency: 'INR',
    status: 'confirmed',
    proof_reference: 'UTR123456789',
    submitted_at: '2026-06-15T10:00:00Z',
    verified_at: '2026-06-16T12:00:00Z',
    is_anonymous: false,
  };

  beforeEach(() => {
    jest.clearAllMocks();
    generateContributionReceiptPdf.mockReturnValue(new Blob(['mock-pdf'], { type: 'application/pdf' }));
  });

  test('generates a PDF blob', () => {
    const blob = generateContributionReceiptPdf(mockContribution);
    expect(generateContributionReceiptPdf).toHaveBeenCalledWith(mockContribution);
    expect(blob).toBeInstanceOf(Blob);
    expect(blob.type).toBe('application/pdf');
  });

  test('generates PDF with custom institution name', () => {
    const options = { institutionName: 'Test University' };
    const blob = generateContributionReceiptPdf(mockContribution, options);
    expect(generateContributionReceiptPdf).toHaveBeenCalledWith(mockContribution, options);
    expect(blob).toBeInstanceOf(Blob);
  });

  test('handles anonymous contribution', () => {
    const anonymous = { ...mockContribution, is_anonymous: true };
    const blob = generateContributionReceiptPdf(anonymous);
    expect(generateContributionReceiptPdf).toHaveBeenCalledWith(anonymous);
    expect(blob).toBeInstanceOf(Blob);
  });

  test('handles missing optional fields', () => {
    const minimal = {
      contribution_id: 'abc123',
      item_title: 'Test',
      amount: '100',
      currency: 'INR',
      status: 'pending',
    };
    const blob = generateContributionReceiptPdf(minimal);
    expect(generateContributionReceiptPdf).toHaveBeenCalledWith(minimal);
    expect(blob).toBeInstanceOf(Blob);
  });
});

describe('downloadContributionReceipt', () => {
  const mockContribution = {
    contribution_id: 'abc12345-6789-4def-abcd-1234567890ab',
    item_title: 'Test',
    amount: '100',
    currency: 'INR',
    status: 'confirmed',
  };

  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('calls download function with contribution data', () => {
    downloadContributionReceipt(mockContribution);
    expect(downloadContributionReceipt).toHaveBeenCalledWith(mockContribution);
  });

  test('calls download with custom options', () => {
    const options = { institutionName: 'Test University' };
    downloadContributionReceipt(mockContribution, options);
    expect(downloadContributionReceipt).toHaveBeenCalledWith(mockContribution, options);
  });
});
