import { jsPDF } from 'jspdf';

/**
 * Generate a professional PDF receipt for an Alumni Giving contribution.
 * @param {Object} contribution - The contribution record
 * @param {Object} options - Options
 * @param {string} options.institutionName - Name of the institution (default: 'Alumni Association')
 * @param {string} options.logoText - Logo text (default: 'AA')
 * @returns {Blob} PDF blob
 */
export function generateContributionReceiptPdf(contribution, options = {}) {
  const {
    institutionName = 'Alumni Association',
  } = options;

  const doc = new jsPDF({
    orientation: 'portrait',
    unit: 'mm',
    format: 'a4',
  });

  const pageWidth = doc.internal.pageSize.getWidth();
  const margin = 20;
  const contentWidth = pageWidth - margin * 2;

  let y = 20;

  // Header background
  doc.setFillColor(37, 99, 235); // blue-600
  doc.rect(0, 0, pageWidth, 45, 'F');

  // Logo / Institution name
  doc.setTextColor(255, 255, 255);
  doc.setFontSize(22);
  doc.setFont('helvetica', 'bold');
  doc.text(institutionName, margin, y + 5);

  doc.setFontSize(12);
  doc.setFont('helvetica', 'normal');
  doc.text('Contribution Receipt', margin, y + 15);

  // Receipt label on right
  doc.setFontSize(10);
  doc.text('OFFICIAL RECEIPT', pageWidth - margin, y + 5, { align: 'right' });
  doc.setFontSize(8);
  doc.text(`Ref: ${contribution.contribution_id?.slice(0, 8)?.toUpperCase() || 'N/A'}`, pageWidth - margin, y + 10, { align: 'right' });

  y = 55;

  // Receipt title
  doc.setTextColor(31, 41, 55); // gray-800
  doc.setFontSize(16);
  doc.setFont('helvetica', 'bold');
  doc.text('Thank You for Your Contribution', margin, y);

  y += 12;

  // Divider line
  doc.setDrawColor(209, 213, 219); // gray-300
  doc.line(margin, y, pageWidth - margin, y);
  y += 8;

  // Details table
  doc.setFontSize(11);
  doc.setFont('helvetica', 'bold');
  doc.text('Contribution Details', margin, y);
  y += 8;

  const labelX = margin;
  const valueX = margin + 55;
  const lineHeight = 7;

  const rows = [
    ['Campaign', contribution.item_title || '—'],
    ['Purpose', contribution.item_purpose_type || '—'],
    ['Amount', `${contribution.currency === 'INR' ? '₹' : contribution.currency || '₹'} ${contribution.amount}`],
    ['Status', (contribution.status || 'pending').toUpperCase()],
    ['Transaction Reference', contribution.proof_reference || '—'],
    ['Submitted On', contribution.submitted_at ? new Date(contribution.submitted_at).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' }) : '—'],
    ['Verified On', contribution.verified_at ? new Date(contribution.verified_at).toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' }) : 'Pending'],
  ];

  doc.setFontSize(10);
  rows.forEach(([label, value]) => {
    doc.setFont('helvetica', 'bold');
    doc.setTextColor(107, 114, 128); // gray-500
    doc.text(`${label}:`, labelX, y);

    doc.setFont('helvetica', 'normal');
    doc.setTextColor(31, 41, 55); // gray-800
    doc.text(String(value), valueX, y);
    y += lineHeight;
  });

  y += 6;

  // Divider
  doc.setDrawColor(209, 213, 219);
  doc.line(margin, y, pageWidth - margin, y);
  y += 8;

  // Contribution summary box
  doc.setFillColor(243, 244, 246); // gray-100
  doc.roundedRect(margin, y, contentWidth, 30, 3, 3, 'F');

  doc.setFontSize(11);
  doc.setFont('helvetica', 'bold');
  doc.setTextColor(37, 99, 235); // blue-600
  doc.text('Total Contribution', margin + 5, y + 10);

  doc.setFontSize(18);
  doc.setFont('helvetica', 'bold');
  doc.text(
    `${contribution.currency === 'INR' ? '₹' : contribution.currency || '₹'} ${contribution.amount}`,
    margin + 5,
    y + 22
  );

  y += 42;

  // Anonymous note
  if (contribution.is_anonymous) {
    doc.setFontSize(9);
    doc.setFont('helvetica', 'italic');
    doc.setTextColor(107, 114, 128);
    doc.text('This contribution was made anonymously.', margin, y);
    y += 8;
  }

  // Footer
  y = doc.internal.pageSize.getHeight() - 25;
  doc.setDrawColor(209, 213, 219);
  doc.line(margin, y, pageWidth - margin, y);
  y += 6;

  doc.setFontSize(8);
  doc.setFont('helvetica', 'normal');
  doc.setTextColor(156, 163, 175); // gray-400
  doc.text('This is a computer-generated receipt and does not require a signature.', margin, y);
  doc.text(`Generated on ${new Date().toLocaleDateString('en-IN', { day: 'numeric', month: 'long', year: 'numeric' })}`, margin, y + 4);

  return doc.output('blob');
}

/**
 * Trigger a download of the contribution receipt PDF.
 * @param {Object} contribution
 * @param {Object} options
 */
export function downloadContributionReceipt(contribution, options = {}) {
  const blob = generateContributionReceiptPdf(contribution, options);
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = `contribution-receipt-${contribution.contribution_id?.slice(0, 8) || 'unknown'}.pdf`;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}
