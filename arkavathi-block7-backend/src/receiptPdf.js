const PDFDocument = require('pdfkit');

function generateReceiptPdfStream(res, { payment, settings }) {
  const assocName = settings.associationName || 'Arkavathi Layout Residents Association';
  const address = settings.fullAddress || 'Arkavathi Layout (BDA), Jakkur & Yelahanka Zone, Bengaluru 560064';
  const email = settings.email || 'arkavathi.block7@gmail.com';
  const receiptNo = payment.receiptNo || `CG-RCP-${payment.year}-${payment.siteNo}`;

  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader(
    'Content-Disposition',
    `inline; filename="Arkavathi-Block7-Receipt-${payment.siteNo}-${payment.year}.pdf"`,
  );

  const doc = new PDFDocument({ size: 'A4', margin: 48 });
  doc.pipe(res);

  // Header Banner
  doc.rect(0, 0, doc.page.width, 118).fill('#143E26');
  doc
    .fillColor('#FFFFFF')
    .font('Helvetica-Bold')
    .fontSize(20)
    .text(assocName, 48, 30, { align: 'left' });
  doc
    .fillColor('#D5E8DB')
    .font('Helvetica')
    .fontSize(10)
    .text(address, 48, 58, { width: 460 })
    .text(`Email: ${email}`, 48, 76);

  // Receipt Title Band
  doc
    .fillColor('#143E26')
    .font('Helvetica-Bold')
    .fontSize(16)
    .text('OFFICIAL MAINTENANCE PAYMENT RECEIPT', 48, 146);

  doc
    .fillColor('#5D6D64')
    .font('Helvetica')
    .fontSize(10)
    .text(`Receipt No.: ${receiptNo}`, 48, 170)
    .text(
      `Issued On: ${payment.reviewedAt ? new Date(payment.reviewedAt).toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' }) : new Date().toLocaleDateString('en-GB', { day: '2-digit', month: 'short', year: 'numeric' })}`,
      350,
      170,
      { align: 'right', width: 195 },
    );

  // Divider
  doc.moveTo(48, 194).lineTo(547, 194).lineWidth(1).strokeColor('#DDE6E0').stroke();

  // Details Card
  doc.roundedRect(48, 212, 499, 210, 10).fillAndStroke('#F7FAF8', '#DDE6E0');

  const rows = [
    ['Site / Plot Number', payment.siteNo],
    ['Resident / Owner Name', payment.residentName || 'Plot Owner'],
    ['Maintenance Period', `Annual Maintenance — Year ${payment.year}`],
    ['Payment Mode', payment.paymentMode || 'UPI / Bank Transfer'],
    ['Transaction Ref / UTR', payment.utr || 'Recorded by Association'],
    ['Verification Status', `${payment.status} (Verified by Committee)`],
  ];

  let y = 232;
  for (const [label, val] of rows) {
    doc.fillColor('#5D6D64').font('Helvetica').fontSize(10.5).text(label, 68, y);
    doc.fillColor('#15201A').font('Helvetica-Bold').fontSize(11).text(String(val), 240, y, { width: 290 });
    y += 30;
  }

  // Amount Highlight Box
  doc.roundedRect(48, 444, 499, 72, 10).fill('#E6F4EA');
  doc
    .fillColor('#143E26')
    .font('Helvetica-Bold')
    .fontSize(11)
    .text('TOTAL AMOUNT RECEIVED', 68, 462);
  doc
    .fillColor('#1B6B3F')
    .font('Helvetica-Bold')
    .fontSize(26)
    .text(`Rs. ${Number(payment.amount || 1000).toLocaleString('en-IN')}/-`, 68, 480);
  doc
    .fillColor('#1B6B3F')
    .font('Helvetica-Bold')
    .fontSize(12)
    .text('PAID IN FULL', 390, 474, { align: 'right', width: 135 });

  if (payment.adminNote) {
    doc
      .fillColor('#5D6D64')
      .font('Helvetica')
      .fontSize(10)
      .text(`Committee Remark: ${payment.adminNote}`, 48, 536);
  }

  // Signatory Footer
  doc.moveTo(48, 665).lineTo(547, 665).lineWidth(1).strokeColor('#DDE6E0').stroke();
  doc
    .fillColor('#15201A')
    .font('Helvetica-Bold')
    .fontSize(10.5)
    .text(`For ${assocName}`, 48, 680);
  doc
    .fillColor('#5D6D64')
    .font('Helvetica')
    .fontSize(9.5)
    .text('Authorized Digital Receipt — Treasurer / Office Bearer', 48, 697)
    .text('This is a computer-generated receipt and requires no physical signature.', 48, 718);

  doc.end();
}

module.exports = { generateReceiptPdfStream };
