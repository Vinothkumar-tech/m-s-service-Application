from decimal import Decimal
from datetime import date, datetime, timedelta
# pyrefly: ignore [missing-import]
from django.core.management.base import BaseCommand
# pyrefly: ignore [missing-import]
from django.utils import timezone
from core.models import (
    Role, UserLogin, AdminBasicInfo,
    CustomerBasicInfo, CustomerProfile, CustomerAddress,
    TechnicianBasicInfo, TechnicianAttendance, TechnicianSalary, TechnicianSkills, TechnicianLeave, TechnicianIncentive,
    ApplianceType, Brand, Model, Appliance,
    ComplaintCategory, ComplaintStatus, Complaint, ComplaintAssignment, TechnicianVisit,
    ServiceMaster, ServicePerformed, ServiceHistory,
    SparepartCategory, Spareparts, SparepartUsage, Stocks, StockTransaction, TechnicianStock,
    Supplier, Purchase, PurchaseDetails,
    Invoice, InvoiceDetails, Payment,
    CustomerFeedback, Warranty, WarrantyClaim, AMC, AMCService,
    Notification, NotificationLog, AuditLog
)

class Command(BaseCommand):
    help = 'Seeds database with master data and sample records matching ms_software_complete_schema.sql'

    def handle(self, *args, **options):
        self.stdout.write("Starting database seed...")

        # 1. Roles
        roles_data = [
            ('Admin', 'System administrator'),
            ('Customer', 'Service customer'),
            ('Technician', 'Field service technician'),
        ]
        roles = {}
        for r_name, r_desc in roles_data:
            role, _ = Role.objects.get_or_create(role_name=r_name, defaults={'description': r_desc})
            roles[r_name] = role

        # 2. Users & Admin
        admin_user, _ = UserLogin.objects.get_or_create(
            username='admin01',
            defaults={'password_hash': 'demo_hash_admin', 'role': roles['Admin']}
        )
        admin_info, _ = AdminBasicInfo.objects.get_or_create(
            user=admin_user,
            defaults={
                'admin_name': 'System Admin',
                'mobile_number': '9000000000',
                'email': 'admin@msservice.in'
            }
        )

        # 3. Technicians
        tech_configs = [
            {
                'username': 'tech01',
                'name': 'Suresh Kumar',
                'mobile': '9845012399',
                'email': 'suresh.tech@msservice.in',
                'qualification': 'Diploma in HVAC & Refrigeration',
                'joining': date(2021, 3, 15),
                'skills': [('AC Service', 'Advanced', Decimal('7.0')), ('Refrigerator Repair', 'Advanced', Decimal('5.0'))]
            },
            {
                'username': 'tech02',
                'name': 'Ramesh Verma',
                'mobile': '9742110022',
                'email': 'ramesh.v@msservice.in',
                'qualification': 'ITI Electrical & Electronics',
                'joining': date(2022, 6, 1),
                'skills': [('RO Service', 'Advanced', Decimal('5.0')), ('Washing Machine Service', 'Intermediate', Decimal('4.0'))]
            },
            {
                'username': 'tech03',
                'name': 'Manjunath Gowda',
                'mobile': '9980334411',
                'email': 'manju.g@msservice.in',
                'qualification': 'Diploma in Mechanical Engg',
                'joining': date(2023, 1, 10),
                'skills': [('AC Service', 'Intermediate', Decimal('4.0'))]
            },
            {
                'username': 'tech04',
                'name': 'Karthik Selvan',
                'mobile': '9880776655',
                'email': 'karthik.s@msservice.in',
                'qualification': 'Diploma in Electrical',
                'joining': date(2023, 8, 20),
                'skills': [('Washing Machine Repair', 'Intermediate', Decimal('3.0'))]
            }
        ]

        technicians = []
        for tcfg in tech_configs:
            u, _ = UserLogin.objects.get_or_create(
                username=tcfg['username'],
                defaults={'password_hash': 'demo_hash_tech', 'role': roles['Technician']}
            )
            t, _ = TechnicianBasicInfo.objects.get_or_create(
                user=u,
                defaults={
                    'technician_name': tcfg['name'],
                    'mobile_number': tcfg['mobile'],
                    'email': tcfg['email'],
                    'qualification': tcfg['qualification'],
                    'joining_date': tcfg['joining'],
                    'status': 'Active'
                }
            )
            technicians.append(t)
            for s_name, s_lvl, s_exp in tcfg['skills']:
                TechnicianSkills.objects.get_or_create(
                    technician=t, skill_name=s_name,
                    defaults={'skill_level': s_lvl, 'years_experience': s_exp}
                )

            # Attendance
            today = date.today()
            for day_offset in range(7):
                att_date = today - timedelta(days=day_offset)
                TechnicianAttendance.objects.get_or_create(
                    technician=t,
                    attendance_date=att_date,
                    defaults={
                        'check_in': '09:00:00',
                        'check_out': '18:00:00',
                        'status': 'Present' if day_offset != 2 else 'Week Off',
                        'remarks': 'Regular shift'
                    }
                )

            # Salary
            first_of_month = date(today.year, today.month, 1)
            TechnicianSalary.objects.get_or_create(
                technician=t,
                salary_month=first_of_month,
                defaults={
                    'basic_salary': Decimal('26000.00'),
                    'allowance': Decimal('3500.00'),
                    'deduction': Decimal('1000.00'),
                    'payment_status': 'Paid',
                    'paid_date': today - timedelta(days=2)
                }
            )

        # 4. Master Appliance Data
        app_types = [
            ('Washing Machine', 'Home washing machine'),
            ('Refrigerator', 'Home refrigerator'),
            ('Air Conditioner', 'Split or window AC'),
            ('RO Water Purifier', 'Residential water purifier')
        ]
        types_map = {}
        for tname, tdesc in app_types:
            at, _ = ApplianceType.objects.get_or_create(type_name=tname, defaults={'description': tdesc})
            types_map[tname] = at

        brands = ['LG', 'Samsung', 'Whirlpool', 'Voltas', 'Kent']
        brands_map = {}
        for bname in brands:
            b, _ = Brand.objects.get_or_create(brand_name=bname)
            brands_map[bname] = b

        models_data = [
            (brands_map['LG'], 'LG 7KG Front Load', 'LG-FL7'),
            (brands_map['Samsung'], 'Samsung 253L Refrigerator', 'SAM-253'),
            (brands_map['Whirlpool'], 'Whirlpool 265L Frost Free', 'WH-265'),
            (brands_map['Voltas'], 'Voltas 1.5 Ton Split AC', 'VOL-15T'),
            (brands_map['Kent'], 'Kent Grand Plus RO', 'KENT-GP'),
        ]
        models_map = {}
        for b, mname, mnum in models_data:
            m, _ = Model.objects.get_or_create(brand=b, model_name=mname, defaults={'model_number': mnum})
            models_map[mname] = m

        # 5. Complaint Categories and Statuses
        cats = [
            ('Cooling Problem', 'Insufficient cooling in AC or fridge'),
            ('Not Working', 'Appliance does not power on'),
            ('Water Leakage', 'Water leaking issue'),
            ('Filter Replacement', 'Filter choked or expired'),
            ('Drum Not Spinning', 'Washing machine drum stopped')
        ]
        cats_map = {}
        for cname, cdesc in cats:
            c, _ = ComplaintCategory.objects.get_or_create(category_name=cname, defaults={'description': cdesc})
            cats_map[cname] = c

        statuses = [
            ('Open', 'New complaint submitted'),
            ('Assigned', 'Technician assigned'),
            ('In Review', 'Admin reviewing complaint'),
            ('In Progress', 'Repair underway'),
            ('Spare Required', 'Awaiting spare part'),
            ('Completed', 'Repair finished'),
            ('Resolved', 'Complaint resolved'),
            ('Closed', 'Complaint closed'),
            ('Cancelled', 'Complaint cancelled')
        ]
        status_map = {}
        for sname, sdesc in statuses:
            s, _ = ComplaintStatus.objects.get_or_create(status_name=sname, defaults={'description': sdesc})
            status_map[sname] = s

        # 6. Service Master
        services_data = [
            ('Inspection', 'Initial appliance diagnostic inspection', Decimal('300.00'), 30),
            ('Washing Machine Repair', 'General washing machine repair & service', Decimal('800.00'), 120),
            ('AC Service', 'Comprehensive split AC service & filter wash', Decimal('599.00'), 90),
            ('RO Service', 'RO water purifier full service & sanitization', Decimal('399.00'), 60),
            ('Refrigerator Repair', 'Compressor & gas leakage inspection', Decimal('700.00'), 90),
        ]
        service_masters = {}
        for sname, sdesc, scharge, smins in services_data:
            sm, _ = ServiceMaster.objects.get_or_create(
                service_name=sname,
                defaults={'description': sdesc, 'base_charge': scharge, 'estimated_minutes': smins, 'is_active': True}
            )
            service_masters[sname] = sm

        # 7. Spare parts & Stock
        sp_cat_elec, _ = SparepartCategory.objects.get_or_create(category_name='Electrical', defaults={'description': 'Electrical parts'})
        sp_cat_mech, _ = SparepartCategory.objects.get_or_create(category_name='Mechanical', defaults={'description': 'Mechanical parts'})

        parts_data = [
            (sp_cat_elec, 'Washing Machine Control Board', 'WM-CB-001', Decimal('2500.00'), 2),
            (sp_cat_mech, 'Drain Pump Assembly', 'WM-DP-001', Decimal('900.00'), 3),
            (sp_cat_elec, 'R32 Refrigerant Gas (500g)', 'GAS-R32-500', Decimal('850.00'), 5),
            (sp_cat_mech, 'Copper Pipe Flare Nut', 'AC-CP-NUT', Decimal('120.00'), 10),
            (sp_cat_mech, 'RO Membrane 75 GPD', 'RO-MEM-75', Decimal('1650.00'), 4),
            (sp_cat_mech, 'Sediment Filter Cartridge', 'RO-FLT-SED', Decimal('450.00'), 5),
        ]
        spareparts = {}
        for cat, pname, pnum, pprice, reorder in parts_data:
            sp, _ = Spareparts.objects.get_or_create(
                part_number=pnum,
                defaults={'sparepart_category': cat, 'part_name': pname, 'unit_price': pprice, 'reorder_level': reorder}
            )
            spareparts[pnum] = sp
            stock, _ = Stocks.objects.get_or_create(sparepart=sp, defaults={'quantity': 20, 'minimum_quantity': reorder})

        # 7.1 Suppliers & Purchases
        sup_apex, _ = Supplier.objects.get_or_create(
            supplier_name='Apex Electronics & Spares',
            defaults={
                'contact_person': 'Ravi Shankar',
                'mobile_number': '9842112233',
                'email': 'apex.spares@gmail.com',
                'address': '45, Goods Shed Street, Madurai'
            }
        )
        sup_cool, _ = Supplier.objects.get_or_create(
            supplier_name='CoolTech HVAC Components',
            defaults={
                'contact_person': 'Balamurugan',
                'mobile_number': '9842556677',
                'email': 'cooltech.hvac@gmail.com',
                'address': '12, Ambattur Industrial Estate, Chennai'
            }
        )
        sup_aqua, _ = Supplier.objects.get_or_create(
            supplier_name='AquaPure Water Solutions',
            defaults={
                'contact_person': 'Anand Swaminathan',
                'mobile_number': '9842889900',
                'email': 'sales@aquapure.in',
                'address': '78, Peenya 2nd Phase, Bengaluru'
            }
        )

        po1, _ = Purchase.objects.get_or_create(
            invoice_number='INV-APEX-101',
            defaults={
                'supplier': sup_apex,
                'purchase_date': date.today() - timedelta(days=10),
                'total_amount': Decimal('21500.00'),
                'purchase_status': 'Received'
            }
        )
        PurchaseDetails.objects.get_or_create(
            purchase=po1,
            sparepart=spareparts['WM-CB-001'],
            defaults={'quantity': 5, 'unit_price': Decimal('2500.00')}
        )
        PurchaseDetails.objects.get_or_create(
            purchase=po1,
            sparepart=spareparts['WM-DP-001'],
            defaults={'quantity': 10, 'unit_price': Decimal('900.00')}
        )

        po2, _ = Purchase.objects.get_or_create(
            invoice_number='INV-COOL-204',
            defaults={
                'supplier': sup_cool,
                'purchase_date': date.today() - timedelta(days=5),
                'total_amount': Decimal('11500.00'),
                'purchase_status': 'Received'
            }
        )
        PurchaseDetails.objects.get_or_create(
            purchase=po2,
            sparepart=spareparts['GAS-R32-500'],
            defaults={'quantity': 10, 'unit_price': Decimal('850.00')}
        )
        PurchaseDetails.objects.get_or_create(
            purchase=po2,
            sparepart=spareparts['AC-CP-NUT'],
            defaults={'quantity': 25, 'unit_price': Decimal('120.00')}
        )

        # 8. Customers & Appliances & Complaints
        customers_data = [
            {
                'name': 'Rajesh Sharma',
                'mobile': '9845123456',
                'email': 'rajesh.sharma@example.com',
                'address': 'Flat 402, Green Glen Layout, Bellandur',
                'city': 'Bengaluru',
                'app_type': types_map['Air Conditioner'],
                'brand': brands_map['Voltas'],
                'model': models_map['Voltas 1.5 Ton Split AC'],
                'complaint_title': 'AC not cooling and making vibration noise',
                'category': cats_map['Cooling Problem'],
                'status': status_map['In Progress'],
                'tech': technicians[0],
                'service_performed': service_masters['AC Service'],
                'spare_used': spareparts['GAS-R32-500'],
                'invoice_num': 'INV-1001',
                'invoice_status': 'Paid'
            },
            {
                'name': 'Priya Sundaram',
                'mobile': '9731456789',
                'email': 'priya.sundaram@example.com',
                'address': '#45, 2nd Cross, Indiranagar',
                'city': 'Bengaluru',
                'app_type': types_map['RO Water Purifier'],
                'brand': brands_map['Kent'],
                'model': models_map['Kent Grand Plus RO'],
                'complaint_title': 'High TDS value and filter blocked',
                'category': cats_map['Filter Replacement'],
                'status': status_map['Spare Required'],
                'tech': technicians[1],
                'service_performed': service_masters['RO Service'],
                'spare_used': spareparts['RO-MEM-75'],
                'invoice_num': 'INV-1002',
                'invoice_status': 'Unpaid'
            },
            {
                'name': 'Anand Kulkarni',
                'mobile': '9900112233',
                'email': 'anand.kulkarni@example.com',
                'address': 'Plot 12, HSR Layout Sector 3',
                'city': 'Bengaluru',
                'app_type': types_map['Washing Machine'],
                'brand': brands_map['LG'],
                'model': models_map['LG 7KG Front Load'],
                'complaint_title': 'Drum not spinning and stops mid-cycle',
                'category': cats_map['Drum Not Spinning'],
                'status': status_map['Assigned'],
                'tech': technicians[3],
                'service_performed': service_masters['Washing Machine Repair'],
                'spare_used': spareparts['WM-CB-001'],
                'invoice_num': 'INV-1003',
                'invoice_status': 'Unpaid'
            },
            {
                'name': 'Arun Kumar',
                'mobile': '9876543210',
                'email': 'arun@gmail.com',
                'address': '12 Anna Nagar',
                'city': 'Madurai',
                'app_type': types_map['Washing Machine'],
                'brand': brands_map['LG'],
                'model': models_map['LG 7KG Front Load'],
                'complaint_title': 'Washing machine not starting',
                'category': cats_map['Not Working'],
                'status': status_map['Completed'],
                'tech': technicians[0],
                'service_performed': service_masters['Washing Machine Repair'],
                'spare_used': spareparts['WM-DP-001'],
                'invoice_num': 'INV-1004',
                'invoice_status': 'Paid'
            }
        ]

        for idx, cdata in enumerate(customers_data, start=1):
            u, _ = UserLogin.objects.get_or_create(
                username=f"cust_{idx:02d}",
                defaults={'password_hash': 'demo_hash_cust', 'role': roles['Customer']}
            )
            c, _ = CustomerBasicInfo.objects.get_or_create(
                user=u,
                defaults={
                    'customer_name': cdata['name'],
                    'mobile_number': cdata['mobile'],
                    'email': cdata['email']
                }
            )
            CustomerAddress.objects.get_or_create(
                customer=c,
                address_line1=cdata['address'],
                city=cdata['city'],
                defaults={'is_default': True}
            )

            # Customer Appliance
            app, _ = Appliance.objects.get_or_create(
                customer=c,
                appliance_type=cdata['app_type'],
                brand=cdata['brand'],
                model=cdata['model'],
                defaults={'serial_number': f"SN-{cdata['brand'].brand_name[:2]}-{idx:04d}"}
            )

            # Complaint
            cmp, _ = Complaint.objects.get_or_create(
                customer=c,
                appliance=app,
                complaint_title=cdata['complaint_title'],
                defaults={
                    'category': cdata['category'],
                    'status': cdata['status'],
                    'complaint_description': f"Customer reported: {cdata['complaint_title']}",
                    'priority': 'High' if idx % 2 == 1 else 'Normal'
                }
            )

            # Assignment
            ComplaintAssignment.objects.get_or_create(
                complaint=cmp,
                technician=cdata['tech'],
                defaults={'assignment_status': 'Assigned', 'remarks': 'Customer requested fast response'}
            )

            # Visit
            visit, _ = TechnicianVisit.objects.get_or_create(
                complaint=cmp,
                technician=cdata['tech'],
                defaults={
                    'arrival_time': '10:00:00',
                    'departure_time': '11:30:00',
                    'visit_status': 'Completed' if cdata['status'].status_name in ['Completed', 'Resolved'] else 'In Progress',
                    'diagnosis': 'Issue diagnosed and initial repairs performed.',
                    'customer_notes': 'Customer available during morning hours'
                }
            )

            # Service Performed
            ServicePerformed.objects.get_or_create(
                complaint=cmp,
                visit=visit,
                service=cdata['service_performed'],
                defaults={'quantity': 1, 'unit_charge': cdata['service_performed'].base_charge}
            )

            # Spare part usage
            SparepartUsage.objects.get_or_create(
                complaint=cmp,
                technician=cdata['tech'],
                sparepart=cdata['spare_used'],
                defaults={'quantity': 1, 'unit_price': cdata['spare_used'].unit_price}
            )

            # Invoice
            grand_total = cdata['service_performed'].base_charge + cdata['spare_used'].unit_price
            inv, _ = Invoice.objects.get_or_create(
                invoice_number=cdata['invoice_num'],
                defaults={
                    'complaint': cmp,
                    'customer': c,
                    'subtotal': grand_total,
                    'tax_amount': Decimal('0.00'),
                    'discount_amount': Decimal('0.00'),
                    'grand_total': grand_total,
                    'invoice_status': cdata['invoice_status']
                }
            )

            InvoiceDetails.objects.get_or_create(
                invoice=inv,
                item_type='SERVICE',
                description=cdata['service_performed'].service_name,
                defaults={'quantity': 1, 'unit_price': cdata['service_performed'].base_charge, 'amount': cdata['service_performed'].base_charge}
            )

            InvoiceDetails.objects.get_or_create(
                invoice=inv,
                item_type='SPAREPART',
                description=cdata['spare_used'].part_name,
                defaults={'quantity': 1, 'unit_price': cdata['spare_used'].unit_price, 'amount': cdata['spare_used'].unit_price}
            )

            if cdata['invoice_status'] == 'Paid':
                Payment.objects.get_or_create(
                    invoice=inv,
                    defaults={'amount': grand_total, 'payment_method': 'UPI', 'transaction_reference': f"UPI-DEMO-{idx:04d}", 'payment_status': 'Success'}
                )

            # Feedback
            CustomerFeedback.objects.get_or_create(
                customer=c,
                complaint=cmp,
                defaults={'rating': 5 if idx % 2 == 1 else 4, 'comments': 'Quick and professional service'}
            )

        # 9. Notifications
        Notification.objects.get_or_create(
            user=admin_user,
            title='New High Priority Complaint',
            defaults={
                'message': 'Rajesh Sharma raised a high priority AC cooling complaint.',
                'notification_type': 'Complaint',
                'is_read': False
            }
        )
        Notification.objects.get_or_create(
            user=admin_user,
            title='Technician Assigned',
            defaults={
                'message': 'Technician Suresh Kumar assigned to Complaint #1.',
                'notification_type': 'Service',
                'is_read': True
            }
        )

        self.stdout.write(self.style.SUCCESS("Database successfully seeded with all tables and mock data!"))
