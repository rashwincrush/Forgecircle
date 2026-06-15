/**
 * @fileoverview Snapshot tests for OfferLetterView component
 * Ensures UI structure remains stable across renders.
 */

import React from 'react';
import renderer from 'react-test-renderer';
import OfferLetterView from '../OfferLetterView';

jest.mock('../../../utils/supabase', () => ({
  supabase: {
    rpc: jest.fn(() => Promise.resolve({
      data: { success: true, signedUrl: 'https://example.com/signed.pdf' },
      error: null,
    })),
  },
}));

const mockOffer = {
  id: 'offer-1',
  file_path: 'offers/test.pdf',
  file_name: 'Test Offer.pdf',
  notes: 'Congratulations!',
  status: 'sent',
  created_at: '2026-06-15T00:00:00Z',
};

describe('OfferLetterView snapshots', () => {
  test('renders closed modal correctly', () => {
    const tree = renderer
      .create(<OfferLetterView offer={mockOffer} isOpen={false} onClose={jest.fn()} />)
      .toJSON();
    expect(tree).toMatchSnapshot();
  });

  test('renders open modal correctly', () => {
    const tree = renderer
      .create(<OfferLetterView offer={mockOffer} isOpen={true} onClose={jest.fn()} onViewed={jest.fn()} />)
      .toJSON();
    expect(tree).toMatchSnapshot();
  });
});
