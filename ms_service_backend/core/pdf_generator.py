import io
from decimal import Decimal
from xml.sax.saxutils import escape as xml_escape
# pyrefly: ignore[missing-import, untyped-import]
from django.utils import timezone
# pyrefly: ignore[missing-import, untyped-import]
from reportlab.lib.pagesizes import letter
# pyrefly: ignore[missing-import, untyped-import]
from reportlab.lib import colors
# pyrefly: ignore[missing-import, untyped-import]
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, HRFlowable
)
# pyrefly: ignore[missing-import, untyped-import]
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
# pyrefly: ignore[missing-import, untyped-import]
from reportlab.lib.units import inch

def generate_invoice_pdf_buffer(invoice):
    """
    Generates a high-quality professional PDF Tax Invoice for the given Invoice model instance.
    Returns a BytesIO buffer containing the PDF bytes.
    """
    buffer = io.BytesIO()
    doc = SimpleDocTemplate(
        buffer,
        pagesize=letter,
        rightMargin=36,
        leftMargin=36,
        topMargin=36,
        bottomMargin=36
    )

    styles = getSampleStyleSheet()

    # Custom styles
    brand_blue = colors.HexColor('#0F52BA')
    dark_gray = colors.HexColor('#1E293B')
    light_bg = colors.HexColor('#F8FAFC')
    border_color = colors.HexColor('#CBD5E1')
    accent_green = colors.HexColor('#16A34A')
    accent_amber = colors.HexColor('#D97706')

    title_style = ParagraphStyle(
        'DocTitle',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=20,
        leading=24,
        textColor=brand_blue
    )
    subtitle_style = ParagraphStyle(
        'DocSubtitle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=12,
        textColor=colors.HexColor('#64748B')
    )
    section_title = ParagraphStyle(
        'SectionTitle',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=11,
        leading=14,
        textColor=brand_blue
    )
    body_style = ParagraphStyle(
        'Body',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=13,
        textColor=dark_gray
    )
    bold_style = ParagraphStyle(
        'BoldBody',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=9,
        leading=13,
        textColor=dark_gray
    )

    elements = []

    # 1. Header Table (Company Branding Left, Invoice Meta Right)
    inv_no = xml_escape(str(getattr(invoice, 'invoice_number', f"INV-{invoice.pk}")))
    inv_date = invoice.invoice_date.strftime('%d-%b-%Y') if invoice.invoice_date else timezone.now().strftime('%d-%b-%Y')
    cust = invoice.customer
    cust_id = xml_escape(f"CUST-{cust.customer_id}" if (cust and hasattr(cust, 'customer_id')) else f"CUST-{invoice.pk}")
    cust_name = xml_escape(str(cust.customer_name if (cust and cust.customer_name) else "Valued Customer"))
    cust_mobile = xml_escape(str(cust.mobile_number if (cust and cust.mobile_number) else ""))
    cust_address = "On File"
    if cust and cust.addresses.exists():
        addr = cust.addresses.filter(is_default=True).first() or cust.addresses.first()
        if addr:
            cust_address = xml_escape(f"{addr.address_line1 or ''}, {addr.city or ''}".strip(', ') or "On File")

    complaint = getattr(invoice, 'complaint', None)
    service_type = xml_escape(str(complaint.complaint_title if (complaint and complaint.complaint_title) else "Appliance Service & Repair"))
    assign = complaint.assignments.last() if complaint else None
    tech = assign.technician if assign else None
    tech_name = xml_escape(str(tech.technician_name if (tech and tech.technician_name) else "Authorized Service Technician"))
    tech_id = xml_escape(f"TECH-{tech.technician_id}" if (tech and hasattr(tech, 'technician_id')) else "TECH-01")

    last_payment = invoice.payments.last() if hasattr(invoice, 'payments') else None
    payment_mode = xml_escape(str(last_payment.payment_method if (last_payment and last_payment.payment_method) else "UPI / Cash / Card"))

    status_str = xml_escape(str(getattr(invoice, 'invoice_status', 'PAID') or 'PAID').upper())
    status_color = accent_green if 'PAID' in status_str else accent_amber

    company_cell = [
        Paragraph("<b>M.S. SERVICE CENTRE</b>", title_style),
        Paragraph("Authorized Appliance Care &amp; Technical Solutions", subtitle_style),
        Paragraph("No. 45, Anna Salai, Mount Road, Chennai - 600002", subtitle_style),
        Paragraph("GSTIN: 33AAAAA0000A1Z5 | Helpline: +91 98450 12345 | support@msservice.in", subtitle_style),
    ]

    meta_cell = [
        Paragraph("<b>TAX INVOICE</b>", ParagraphStyle('TaxInv', parent=title_style, fontSize=16, alignment=2)),
        Paragraph(f"<b>Invoice No:</b> {inv_no}", ParagraphStyle('InvMeta', parent=body_style, alignment=2)),
        Paragraph(f"<b>Date:</b> {inv_date}", ParagraphStyle('InvMeta2', parent=body_style, alignment=2)),
        Paragraph(f"<b>Status:</b> <font color='{status_color.hexval()}'><b>{status_str}</b></font>", ParagraphStyle('InvMeta3', parent=body_style, alignment=2)),
    ]

    header_table = Table([[company_cell, meta_cell]], colWidths=[4.0 * inch, 3.5 * inch])
    header_table.setStyle(TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('LEFTPADDING', (0, 0), (-1, -1), 0),
        ('RIGHTPADDING', (0, 0), (-1, -1), 0),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 4),
    ]))
    elements.append(header_table)
    # pyrefly: ignore[bad-argument-type]
    elements.append(HRFlowable(width="100%", thickness=1.5, color=brand_blue, spaceBefore=6, spaceAfter=10))

    # 2. Bill To & Service Details Box
    bill_to_info = [
        Paragraph("<b>BILLED TO (CUSTOMER):</b>", section_title),
        Paragraph(f"<b>Customer ID:</b> <font color='#0F52BA'><b>{cust_id}</b></font>", body_style),
        Paragraph(f"<b>Name:</b> {cust_name}", bold_style),
        Paragraph(f"<b>Mobile:</b> {cust_mobile}", body_style),
        Paragraph(f"<b>Address:</b> {cust_address}", body_style),
    ]

    service_info = [
        Paragraph("<b>SERVICE &amp; TECHNICIAN:</b>", section_title),
        Paragraph(f"<b>Service Order:</b> {service_type}", bold_style),
        Paragraph(f"<b>Technician:</b> {tech_name} ({tech_id})", body_style),
        Paragraph("<b>Warranty:</b> 90 Days Service &amp; Spares Guarantee", body_style),
        Paragraph(f"<b>Payment Mode:</b> {payment_mode}", body_style),
    ]

    info_table = Table([[bill_to_info, service_info]], colWidths=[3.75 * inch, 3.75 * inch])
    info_table.setStyle(TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('BACKGROUND', (0, 0), (-1, -1), light_bg),
        ('BOX', (0, 0), (-1, -1), 1, border_color),
        ('INNERGRID', (0, 0), (-1, -1), 0.5, border_color),
        ('TOPPADDING', (0, 0), (-1, -1), 8),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
        ('LEFTPADDING', (0, 0), (-1, -1), 10),
        ('RIGHTPADDING', (0, 0), (-1, -1), 10),
    ]))
    elements.append(info_table)
    # pyrefly: ignore[bad-argument-type]
    elements.append(Spacer(1, 14))

    # 3. Line Items Table
    right_header_style = ParagraphStyle('RightH', parent=bold_style, alignment=2)
    table_data = [
        [
            Paragraph("<b>#</b>", bold_style),
            Paragraph("<b>Item Description / Spares</b>", bold_style),
            Paragraph("<b>Type</b>", bold_style),
            Paragraph("<b>Qty</b>", right_header_style),
            Paragraph("<b>Unit Price (Rs.)</b>", right_header_style),
            Paragraph("<b>Total (Rs.)</b>", right_header_style),
        ]
    ]

    idx = 1
    items = invoice.items.all() if hasattr(invoice, 'items') else []
    if items:
        for itm in items:
            raw_desc = itm.description or ("Service Charge" if itm.item_type == 'SERVICE' else "Spare Part")
            desc = xml_escape(str(raw_desc))
            qty = itm.quantity or 1
            u_price = itm.unit_price or Decimal('0.00')
            tot = itm.amount or (qty * u_price)
            # pyrefly: ignore[bad-argument-type]
            table_data.append([
                str(idx),
                Paragraph(desc, body_style),
                xml_escape(str(itm.item_type or 'ITEM')),
                str(qty),
                f"{u_price:,.2f}",
                f"{tot:,.2f}",
            ])
            idx += 1
    else:
        # Fallback single labour line
        sub = invoice.subtotal or Decimal('499.00')
        # pyrefly: ignore[bad-argument-type]
        table_data.append([
            "1",
            Paragraph(service_type, body_style),
            "SERVICE",
            "1",
            f"{sub:,.2f}",
            f"{sub:,.2f}",
        ])

    items_table = Table(
        table_data,
        colWidths=[0.4 * inch, 3.3 * inch, 0.9 * inch, 0.6 * inch, 1.1 * inch, 1.2 * inch]
    )
    items_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#E2E8F0')),
        ('TEXTCOLOR', (0, 0), (-1, 0), dark_gray),
        ('ALIGN', (3, 0), (-1, -1), 'RIGHT'),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 6),
        ('TOPPADDING', (0, 0), (-1, -1), 6),
        ('GRID', (0, 0), (-1, -1), 0.5, border_color),
    ]))
    elements.append(items_table)
    # pyrefly: ignore[bad-argument-type]
    elements.append(Spacer(1, 10))

    # 4. Financial Calculation Summary
    subtotal = invoice.subtotal or Decimal('0.00')
    discount = invoice.discount_amount or Decimal('0.00')
    tax = invoice.tax_amount or Decimal('0.00')
    grand_total = invoice.grand_total or Decimal('0.00')

    summary_data = [
        ["Subtotal (Labour + Spares):", f"Rs. {subtotal:,.2f}"],
        ["Special Discount Applied:", f"- Rs. {discount:,.2f}"],
        ["GST (18% Goods & Services Tax):", f"Rs. {tax:,.2f}"],
        ["GRAND TOTAL PAYABLE:", f"Rs. {grand_total:,.2f}"],
    ]

    summary_table = Table(
        summary_data,
        colWidths=[2.2 * inch, 1.5 * inch]
    )
    summary_table.setStyle(TableStyle([
        ('ALIGN', (0, 0), (0, -1), 'RIGHT'),
        ('ALIGN', (1, 0), (1, -1), 'RIGHT'),
        ('FONTNAME', (0, 0), (-1, -1), 'Helvetica'),
        ('FONTSIZE', (0, 0), (-1, -1), 9),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 4),
        ('TOPPADDING', (0, 0), (-1, -1), 4),
        ('LINEBELOW', (0, 2), (1, 2), 0.5, border_color),
        ('FONTNAME', (0, 3), (1, 3), 'Helvetica-Bold'),
        ('FONTSIZE', (0, 3), (1, 3), 11),
        ('TEXTCOLOR', (0, 3), (1, 3), brand_blue),
        ('BACKGROUND', (0, 3), (1, 3), light_bg),
    ]))

    # Place terms on left, summary on right
    terms_cell = [
        Paragraph("<b>Terms &amp; Conditions:</b>", section_title),
        Paragraph("1. All spare parts carry standard 90 days replacement warranty.", subtitle_style),
        Paragraph("2. Official receipt generated electronically; no physical signature required.", subtitle_style),
        Paragraph("3. For escalation or complaints, dial helpline <b>+91 98450 12345</b>.", subtitle_style),
    ]

    split_table = Table([[terms_cell, summary_table]], colWidths=[3.8 * inch, 3.7 * inch])
    split_table.setStyle(TableStyle([
        ('VALIGN', (0, 0), (-1, -1), 'TOP'),
        ('LEFTPADDING', (0, 0), (-1, -1), 0),
        ('RIGHTPADDING', (0, 0), (-1, -1), 0),
    ]))
    elements.append(split_table)

    # 5. Footer Stamp
    # pyrefly: ignore[bad-argument-type]
    elements.append(Spacer(1, 16))
    # pyrefly: ignore[bad-argument-type]
    elements.append(HRFlowable(width="100%", thickness=0.8, color=border_color, spaceBefore=4, spaceAfter=8))
    # pyrefly: ignore[bad-argument-type]
    elements.append(Paragraph(
        f"Generated automatically by M.S. Service Management System • Date: {timezone.now().strftime('%d-%b-%Y %I:%M %p')}",
        ParagraphStyle('Footer', parent=subtitle_style, alignment=1)
    ))

    # pyrefly: ignore[bad-argument-type]
    doc.build(elements)
    buffer.seek(0)
    return buffer
