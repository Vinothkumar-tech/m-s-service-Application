# MS Service Backend (Python Django REST Framework)

MS Service Admin Flutter செயலிக்காக [ms_software_complete_schema.sql](file:///d:/flutter/ms_software_complete_schema.sql) கோப்பில் உள்ள **44 Database Tables** மற்றும் கட்டமைப்பிற்கு 100% பொருந்தக்கூடிய வகையில் உருவாக்கப்பட்ட Python Django REST Framework backend ஆகும்.

> **முக்கிய குறிப்பு**: `ms_service_admin` Flutter frontend-ல் உள்ள models, controllers, screens எதையும் மாற்ற வேண்டிய அவசியமில்லை. இந்த backend API பதில்கள் (response payloads) Flutter Admin மாடல்களின் அதே field பெயர்கள் (`customerName`, `serviceType`, `technicianId`, `pendingBills`, போன்ற camelCase மற்றும் snake_case) கொண்டு உருவாக்கப்பட்டுள்ளன.

---

## 🚀 விரைவுத் தொடக்கம் (Quick Start)

### 1. அடைவுக்குச் செல்லவும் (Navigate to Directory)
```powershell
cd d:\flutter\ms_service_backend
```

### 2. தேவையான நூலகங்கள் (Dependencies)
Python மற்றும் Django ஏற்கனவே நிறுவப்பட்டுள்ளன:
- Python 3.14+
- Django 6.1.1
- djangorestframework 3.18.1
- djangorestframework-simplejwt 5.5.1
- django-cors-headers 4.9.0
- mysqlclient 2.3.0

### 3. தரவுத்தள அமைவு (Database Configuration - `.env`)
கோப்பு: `d:\flutter\ms_service_backend\.env`

#### Option A: உடனடி சோதனைக்கு (SQLite - Default)
எந்தவொரு கூடுதல் MySQL அமைப்பும் இன்றி உடனடியாகச் சோதிக்க ஏற்கனவே `.env` கோப்பில்:
```env
DB_ENGINE=sqlite
DEBUG=True
```
அமைக்கப்பட்டுள்ளது.

#### Option B: MySQL Server 8.0 (`ms_software`)
உங்கள் உள்ளூர் MySQL சேவையகத்துடன் இணைக்க `.env` கோப்பை மாற்றவும்:
```env
DB_ENGINE=mysql
DB_NAME=ms_software
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_HOST=127.0.0.1
DB_PORT=3306
```

### 4. மைக்ரேஷன் மற்றும் மாதிரித் தரவு ஏற்றுதல் (Migrate & Seed Data)
```powershell
python manage.py migrate
python manage.py seed_db
```
*(குறிப்பு: `seed_db` கட்டளை அனைத்து 44 அட்டவணைகளுக்கான மாஸ்டர் தரவுகள் மற்றும் மாதிரித் தரவுகளை [ms_software_complete_schema.sql](file:///d:/flutter/ms_software_complete_schema.sql) இலிருந்து தானாகவே நிரப்புகிறது).*

### 5. சர்வரைத் தொடங்கவும் (Start Development Server)
```powershell
python manage.py runserver 8000
```
சர்வர் முகவரி: `http://127.0.0.1:8000`

---

## 📋 44 Database Tables Mapping

| அட்டவணைப் பிரிவு | அட்டவணைகளின் பெயர்கள் (`db_table`) |
|---|---|
| **பயனர் & உள்நுழைவு** | `Roles`, `User_Login`, `Admin_BasicInfo` |
| **வாடிக்கையாளர்கள்** | `Customer_BasicInfo`, `Customer_Profile`, `Customer_Address` |
| **தொழில்நுட்ப வல்லுநர்கள்** | `Technician_BasicInfo`, `Technician_Skills`, `Technician_Attendance`, `Technician_Salary`, `Technician_Leave`, `Technician_Incentive` |
| **சாதனங்கள் (Appliances)** | `Appliance_Type`, `Brand`, `Model`, `Appliance`, `Warranty`, `Warranty_Claim`, `AMC`, `AMC_Service` |
| **புகார்கள் (Complaints)** | `Complaint_Category`, `Complaint_Status`, `Complaints`, `Complaint_Assignment`, `Technician_Visit` |
| **சேவைகள் (Services)** | `Service_Master`, `Service_Performed`, `Service_History` |
| **உதிரிபாகங்கள் & இருப்பு** | `Sparepart_Category`, `Spareparts`, `Sparepart_Usage`, `Stocks`, `Stock_Transaction`, `Technician_Stock` |
| **கொள்முதல் & சப்ளையர்** | `Supplier`, `Purchase`, `Purchase_Details` |
| **பில்லிங் & கட்டணம்** | `Invoice`, `Invoice_Details`, `Payment` |
| **கருத்து & பதிவுகள்** | `Customer_Feedback`, `Notification`, `Notification_Log`, `Audit_Log` |

---

## 🌐 API Endpoints (முக்கிய API இறுதிப்புள்ளிகள்)

அனைத்து endpoints-ம் CORS அனுமதிக்கப்பட்டு (`CORS_ALLOW_ALL_ORIGINS = True`), Flutter Web/App-லிருந்து நேரடியாக அணுகக்கூடியவை:

### 1. அங்கீகாரம் (Authentication)
- `POST /api/auth/login/`
  - Body: `{"mobileOrEmail": "admin@msservice.in", "password": "admin"}` அல்லது `{"username": "admin01", "password": "demo_hash_admin"}`
  - Response: `{ "token": "...", "user": { "id": "1", "name": "System Admin", ... } }`
- `GET /api/auth/profile/`

### 2. டாஷ்போர்டு (Admin Dashboard)
- `GET /api/dashboard/stats/`
  - Response: `{ "totalCustomers": 4, "totalTechnicians": 4, "totalServices": 4, "pendingComplaints": 2, "monthlyRevenue": 3149.0, ... }`

### 3. வாடிக்கையாளர்கள் (Customers)
- `GET /api/customers/` (Flutter `CustomerModel`-க்கு ஏற்றது)
- `POST /api/customers/` (புதிய வாடிக்கையாளர் பதிவு)
- `GET /api/customers/<id>/`
- `PUT/PATCH /api/customers/<id>/`
- `DELETE /api/customers/<id>/`

### 4. தொழில்நுட்ப வல்லுநர்கள் (Technicians)
- `GET /api/technicians/` (Flutter `TechnicianModel`-க்கு ஏற்றது)
- `POST /api/technicians/` (புதிய தொழில்நுட்ப வல்லுநர் பதிவு)
- `GET /api/technicians/<id>/`

### 5. புகார்கள் (Complaints)
- `GET /api/complaints/` (Flutter `ComplaintModel`-க்கு ஏற்றது)
- `POST /api/complaints/<id>/assign/` (Body: `{"technicianId": "TECH-1"}`)
- `POST /api/complaints/<id>/respond/` (Body: `{"response": "..."}`)
- `POST /api/complaints/<id>/resolve/` (Body: `{"resolution": "..."}`)
- `POST /api/complaints/<id>/close/`

### 6. சேவைகள் & முன்பதிவுகள் (Services / Bookings)
- `GET /api/services/` (Flutter `ServiceModel`-க்கு ஏற்றது)
- `GET /api/bookings/` (Flutter `BookingModel`-க்கு ஏற்றது)
- `POST /api/services/`

### 7. பில்லிங் & விலைப்பட்டியல் (Billing & Invoices)
- `GET /api/bills/` (Flutter `BillModel`-க்கு ஏற்றது)
- `POST /api/bills/<id>/payment/` (Body: `{"paymentMethod": "UPI", "amount": 800}`)

### 8. வருகைப் பதிவு (Attendance)
- `GET /api/attendance/` (Flutter `AttendanceModel`-க்கு ஏற்றது)
- `GET /api/attendance/summary/` (மாதாந்திர வருகை சுருக்கம்)

### 9. சம்பளம் (Salary)
- `GET /api/salary/` (Flutter `SalaryModel`-க்கு ஏற்றது)
- `POST /api/salary/<id>/pay/` (சம்பளம் வழங்கியதை உறுதி செய்ய)

### 10. அறிவிப்புகள் (Notifications)
- `GET /api/notifications/` (Flutter `NotificationModel`-க்கு ஏற்றது)
- `PATCH /api/notifications/<id>/read/`

### 11. இருப்பு & உதிரிபாகங்கள் (Stocks & Spare parts)
- `GET /api/stocks/`
- `GET /api/spareparts/`

---

## 📱 Flutter Admin (`ms_service_admin`) உடன் இணைப்பது எப்படி?

Flutter பயன்பாட்டில் எந்த model மாற்றமும் தேவையில்லை. REST API சேவை வழங்குநரை இணைக்க:
API Base URL: `http://10.0.2.2:8000/api` (Android Emulator) அல்லது `http://localhost:8000/api` (Windows/Web/macOS).
Django Backend-ல் உள்ள அனைத்து API endpoints-ம் Flutter Admin models கொண்டுள்ள அதே format-ல் responses வழங்குகின்றன.
