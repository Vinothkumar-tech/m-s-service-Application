CREATE DATABASE IF NOT EXISTS ms_software;
USE ms_software;

SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS
Customer_Feedback, Audit_Log, Notification_Log, Notification, AMC_Service, AMC,
Warranty_Claim, Warranty, Payment, Invoice_Details, Invoice, Purchase_Details,
Purchase, Supplier, Technician_Stock, Stock_Transaction, Stocks, Sparepart_Usage,
Spareparts, Service_History, Service_Performed, Service_Master, Technician_Visit,
Complaint_Assignment, Complaint_Status, Complaint_Category, Complaints, Model,
Brand, Appliance_Type, Appliance, Admin_BasicInfo, Technician_Incentive,
Technician_Leave, Technician_Skills, Technician_Salary, Technician_Attendance,
Technician_BasicInfo, Customer_Address, Customer_Profile, Customer_BasicInfo,
User_Login, Roles;

SET FOREIGN_KEY_CHECKS = 1;

-- 1. Roles
CREATE TABLE Roles (
    role_id INT AUTO_INCREMENT PRIMARY KEY,
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- 2. User login
CREATE TABLE User_Login (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role_id INT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (role_id) REFERENCES Roles(role_id)
) ENGINE=InnoDB;

-- 3. Customer basic information
CREATE TABLE Customer_BasicInfo (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    customer_name VARCHAR(120) NOT NULL,
    mobile_number VARCHAR(20) NOT NULL,
    email VARCHAR(120),
    date_of_birth DATE,
    gender VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES User_Login(user_id)
) ENGINE=InnoDB;

-- 4. Customer profile
CREATE TABLE Customer_Profile (
    profile_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL UNIQUE,
    alternate_mobile VARCHAR(20),
    occupation VARCHAR(100),
    profile_photo VARCHAR(255),
    notes TEXT,
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id)
) ENGINE=InnoDB;

-- 5. Customer address
CREATE TABLE Customer_Address (
    address_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    address_type VARCHAR(30) DEFAULT 'Home',
    address_line1 VARCHAR(200) NOT NULL,
    address_line2 VARCHAR(200),
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100),
    pincode VARCHAR(10),
    is_default BOOLEAN DEFAULT FALSE,
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id)
) ENGINE=InnoDB;

-- 6. Technician basic information
CREATE TABLE Technician_BasicInfo (
    technician_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    technician_name VARCHAR(120) NOT NULL,
    mobile_number VARCHAR(20) NOT NULL,
    email VARCHAR(120),
    joining_date DATE,
    qualification VARCHAR(150),
    status VARCHAR(30) DEFAULT 'Active',
    FOREIGN KEY (user_id) REFERENCES User_Login(user_id)
) ENGINE=InnoDB;

-- 7. Technician attendance
CREATE TABLE Technician_Attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id INT NOT NULL,
    attendance_date DATE NOT NULL,
    check_in TIME,
    check_out TIME,
    status VARCHAR(30) DEFAULT 'Present',
    remarks VARCHAR(255),
    UNIQUE (technician_id, attendance_date),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id)
) ENGINE=InnoDB;

-- 8. Technician salary
CREATE TABLE Technician_Salary (
    salary_id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id INT NOT NULL,
    salary_month DATE NOT NULL,
    basic_salary DECIMAL(12,2) NOT NULL,
    allowance DECIMAL(12,2) DEFAULT 0,
    deduction DECIMAL(12,2) DEFAULT 0,
    net_salary DECIMAL(12,2) GENERATED ALWAYS AS
        (basic_salary + allowance - deduction) STORED,
    paid_date DATE,
    payment_status VARCHAR(30) DEFAULT 'Pending',
    UNIQUE (technician_id, salary_month),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id)
) ENGINE=InnoDB;

-- 9. Technician skills
CREATE TABLE Technician_Skills (
    skill_id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id INT NOT NULL,
    skill_name VARCHAR(120) NOT NULL,
    skill_level VARCHAR(30) DEFAULT 'Intermediate',
    years_experience DECIMAL(4,1) DEFAULT 0,
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id)
) ENGINE=InnoDB;

-- 10. Admin basic information
CREATE TABLE Admin_BasicInfo (
    admin_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    admin_name VARCHAR(120) NOT NULL,
    mobile_number VARCHAR(20),
    email VARCHAR(120),
    FOREIGN KEY (user_id) REFERENCES User_Login(user_id)
) ENGINE=InnoDB;

-- 11. Appliance type
CREATE TABLE Appliance_Type (
    appliance_type_id INT AUTO_INCREMENT PRIMARY KEY,
    type_name VARCHAR(100) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- 12. Brand
CREATE TABLE Brand (
    brand_id INT AUTO_INCREMENT PRIMARY KEY,
    brand_name VARCHAR(100) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- 13. Model
CREATE TABLE Model (
    model_id INT AUTO_INCREMENT PRIMARY KEY,
    brand_id INT NOT NULL,
    model_name VARCHAR(100) NOT NULL,
    model_number VARCHAR(100),
    UNIQUE (brand_id, model_name),
    FOREIGN KEY (brand_id) REFERENCES Brand(brand_id)
) ENGINE=InnoDB;

-- 14. Appliance
CREATE TABLE Appliance (
    appliance_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    appliance_type_id INT NOT NULL,
    brand_id INT NOT NULL,
    model_id INT,
    serial_number VARCHAR(100) UNIQUE,
    purchase_date DATE,
    warranty_expiry DATE,
    appliance_status VARCHAR(30) DEFAULT 'Active',
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id),
    FOREIGN KEY (appliance_type_id) REFERENCES Appliance_Type(appliance_type_id),
    FOREIGN KEY (brand_id) REFERENCES Brand(brand_id),
    FOREIGN KEY (model_id) REFERENCES Model(model_id)
) ENGINE=InnoDB;

-- 15. Complaint category
CREATE TABLE Complaint_Category (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- 16. Complaint status
CREATE TABLE Complaint_Status (
    status_id INT AUTO_INCREMENT PRIMARY KEY,
    status_name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- 17. Complaints
CREATE TABLE Complaints (
    complaint_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    appliance_id INT NOT NULL,
    category_id INT NOT NULL,
    status_id INT NOT NULL,
    complaint_title VARCHAR(200) NOT NULL,
    complaint_description TEXT,
    complaint_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    priority VARCHAR(20) DEFAULT 'Normal',
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id),
    FOREIGN KEY (appliance_id) REFERENCES Appliance(appliance_id),
    FOREIGN KEY (category_id) REFERENCES Complaint_Category(category_id),
    FOREIGN KEY (status_id) REFERENCES Complaint_Status(status_id)
) ENGINE=InnoDB;

-- 18. Complaint assignment
CREATE TABLE Complaint_Assignment (
    assignment_id INT AUTO_INCREMENT PRIMARY KEY,
    complaint_id INT NOT NULL,
    technician_id INT NOT NULL,
    assigned_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    assignment_status VARCHAR(30) DEFAULT 'Assigned',
    remarks VARCHAR(255),
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id)
) ENGINE=InnoDB;

-- 19. Technician visit
CREATE TABLE Technician_Visit (
    visit_id INT AUTO_INCREMENT PRIMARY KEY,
    complaint_id INT NOT NULL,
    technician_id INT NOT NULL,
    visit_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    arrival_time TIME,
    departure_time TIME,
    visit_status VARCHAR(30) DEFAULT 'Completed',
    diagnosis TEXT,
    customer_notes TEXT,
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id)
) ENGINE=InnoDB;

-- 20. Service master
CREATE TABLE Service_Master (
    service_id INT AUTO_INCREMENT PRIMARY KEY,
    service_name VARCHAR(150) NOT NULL UNIQUE,
    description VARCHAR(255),
    base_charge DECIMAL(12,2) NOT NULL DEFAULT 0,
    estimated_minutes INT DEFAULT 60,
    is_active BOOLEAN DEFAULT TRUE
) ENGINE=InnoDB;

-- 21. Service performed
CREATE TABLE Service_Performed (
    service_performed_id INT AUTO_INCREMENT PRIMARY KEY,
    complaint_id INT NOT NULL,
    visit_id INT,
    service_id INT NOT NULL,
    quantity INT DEFAULT 1,
    unit_charge DECIMAL(12,2) NOT NULL,
    service_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    remarks VARCHAR(255),
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id),
    FOREIGN KEY (visit_id) REFERENCES Technician_Visit(visit_id),
    FOREIGN KEY (service_id) REFERENCES Service_Master(service_id)
) ENGINE=InnoDB;

-- 22. Service history
CREATE TABLE Service_History (
    history_id INT AUTO_INCREMENT PRIMARY KEY,
    appliance_id INT NOT NULL,
    complaint_id INT,
    service_date DATE NOT NULL,
    service_summary TEXT,
    total_amount DECIMAL(12,2) DEFAULT 0,
    FOREIGN KEY (appliance_id) REFERENCES Appliance(appliance_id),
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id)
) ENGINE=InnoDB;

-- 23. Sparepart category
CREATE TABLE Sparepart_Category (
    sparepart_category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE,
    description VARCHAR(255)
) ENGINE=InnoDB;

-- 24. Spareparts
CREATE TABLE Spareparts (
    sparepart_id INT AUTO_INCREMENT PRIMARY KEY,
    sparepart_category_id INT NOT NULL,
    part_name VARCHAR(150) NOT NULL,
    part_number VARCHAR(100) UNIQUE,
    unit_price DECIMAL(12,2) NOT NULL DEFAULT 0,
    reorder_level INT DEFAULT 5,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (sparepart_category_id) REFERENCES Sparepart_Category(sparepart_category_id)
) ENGINE=InnoDB;

-- 25. Sparepart usage
CREATE TABLE Sparepart_Usage (
    usage_id INT AUTO_INCREMENT PRIMARY KEY,
    complaint_id INT NOT NULL,
    technician_id INT NOT NULL,
    sparepart_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(12,2) NOT NULL,
    used_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id),
    FOREIGN KEY (sparepart_id) REFERENCES Spareparts(sparepart_id)
) ENGINE=InnoDB;

-- 26. Stocks
CREATE TABLE Stocks (
    stock_id INT AUTO_INCREMENT PRIMARY KEY,
    sparepart_id INT NOT NULL UNIQUE,
    quantity INT NOT NULL DEFAULT 0,
    minimum_quantity INT DEFAULT 5,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (sparepart_id) REFERENCES Spareparts(sparepart_id)
) ENGINE=InnoDB;

-- 27. Stock transaction
CREATE TABLE Stock_Transaction (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    stock_id INT NOT NULL,
    transaction_type VARCHAR(30) NOT NULL,
    quantity INT NOT NULL,
    reference_type VARCHAR(50),
    reference_id INT,
    transaction_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    remarks VARCHAR(255),
    FOREIGN KEY (stock_id) REFERENCES Stocks(stock_id)
) ENGINE=InnoDB;

-- 28. Technician stock
CREATE TABLE Technician_Stock (
    technician_stock_id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id INT NOT NULL,
    sparepart_id INT NOT NULL,
    quantity INT NOT NULL DEFAULT 0,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (technician_id, sparepart_id),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id),
    FOREIGN KEY (sparepart_id) REFERENCES Spareparts(sparepart_id)
) ENGINE=InnoDB;

-- 29. Supplier
CREATE TABLE Supplier (
    supplier_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_name VARCHAR(150) NOT NULL,
    contact_person VARCHAR(120),
    mobile_number VARCHAR(20),
    email VARCHAR(120),
    address VARCHAR(255)
) ENGINE=InnoDB;

-- 30. Purchase
CREATE TABLE Purchase (
    purchase_id INT AUTO_INCREMENT PRIMARY KEY,
    supplier_id INT NOT NULL,
    purchase_date DATE NOT NULL,
    invoice_number VARCHAR(100),
    total_amount DECIMAL(12,2) DEFAULT 0,
    purchase_status VARCHAR(30) DEFAULT 'Received',
    FOREIGN KEY (supplier_id) REFERENCES Supplier(supplier_id)
) ENGINE=InnoDB;

-- 31. Purchase details
CREATE TABLE Purchase_Details (
    purchase_detail_id INT AUTO_INCREMENT PRIMARY KEY,
    purchase_id INT NOT NULL,
    sparepart_id INT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(12,2) NOT NULL,
    FOREIGN KEY (purchase_id) REFERENCES Purchase(purchase_id),
    FOREIGN KEY (sparepart_id) REFERENCES Spareparts(sparepart_id)
) ENGINE=InnoDB;

-- 32. Invoice
CREATE TABLE Invoice (
    invoice_id INT AUTO_INCREMENT PRIMARY KEY,
    complaint_id INT NOT NULL UNIQUE,
    customer_id INT NOT NULL,
    invoice_number VARCHAR(50) NOT NULL UNIQUE,
    invoice_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    subtotal DECIMAL(12,2) DEFAULT 0,
    tax_amount DECIMAL(12,2) DEFAULT 0,
    discount_amount DECIMAL(12,2) DEFAULT 0,
    grand_total DECIMAL(12,2) DEFAULT 0,
    invoice_status VARCHAR(30) DEFAULT 'Unpaid',
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id),
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id)
) ENGINE=InnoDB;

-- 33. Invoice details
CREATE TABLE Invoice_Details (
    invoice_detail_id INT AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT NOT NULL,
    item_type VARCHAR(30) NOT NULL,
    service_id INT,
    sparepart_id INT,
    description VARCHAR(255) NOT NULL,
    quantity INT DEFAULT 1,
    unit_price DECIMAL(12,2) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    FOREIGN KEY (invoice_id) REFERENCES Invoice(invoice_id),
    FOREIGN KEY (service_id) REFERENCES Service_Master(service_id),
    FOREIGN KEY (sparepart_id) REFERENCES Spareparts(sparepart_id)
) ENGINE=InnoDB;

-- 34. Payment
CREATE TABLE Payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT NOT NULL,
    payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(12,2) NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    transaction_reference VARCHAR(100),
    payment_status VARCHAR(30) DEFAULT 'Success',
    FOREIGN KEY (invoice_id) REFERENCES Invoice(invoice_id)
) ENGINE=InnoDB;

-- 35. Customer feedback
CREATE TABLE Customer_Feedback (
    feedback_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    complaint_id INT NOT NULL,
    rating INT NOT NULL,
    comments TEXT,
    feedback_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    CHECK (rating BETWEEN 1 AND 5),
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id),
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id)
) ENGINE=InnoDB;

-- 36. Warranty
CREATE TABLE Warranty (
    warranty_id INT AUTO_INCREMENT PRIMARY KEY,
    appliance_id INT NOT NULL,
    warranty_start DATE NOT NULL,
    warranty_end DATE NOT NULL,
    warranty_provider VARCHAR(150),
    terms TEXT,
    FOREIGN KEY (appliance_id) REFERENCES Appliance(appliance_id)
) ENGINE=InnoDB;

-- 37. Warranty claim
CREATE TABLE Warranty_Claim (
    claim_id INT AUTO_INCREMENT PRIMARY KEY,
    warranty_id INT NOT NULL,
    complaint_id INT NOT NULL,
    claim_date DATE NOT NULL,
    claim_status VARCHAR(30) DEFAULT 'Submitted',
    approval_date DATE,
    remarks TEXT,
    FOREIGN KEY (warranty_id) REFERENCES Warranty(warranty_id),
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id)
) ENGINE=InnoDB;

-- 38. AMC
CREATE TABLE AMC (
    amc_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    appliance_id INT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    plan_name VARCHAR(100) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    status VARCHAR(30) DEFAULT 'Active',
    FOREIGN KEY (customer_id) REFERENCES Customer_BasicInfo(customer_id),
    FOREIGN KEY (appliance_id) REFERENCES Appliance(appliance_id)
) ENGINE=InnoDB;

-- 39. AMC service
CREATE TABLE AMC_Service (
    amc_service_id INT AUTO_INCREMENT PRIMARY KEY,
    amc_id INT NOT NULL,
    service_date DATE NOT NULL,
    technician_id INT,
    service_notes TEXT,
    status VARCHAR(30) DEFAULT 'Completed',
    FOREIGN KEY (amc_id) REFERENCES AMC(amc_id),
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id)
) ENGINE=InnoDB;

-- 40. Notification
CREATE TABLE Notification (
    notification_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    notification_type VARCHAR(50),
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES User_Login(user_id)
) ENGINE=InnoDB;

-- 41. Notification log
CREATE TABLE Notification_Log (
    notification_log_id INT AUTO_INCREMENT PRIMARY KEY,
    notification_id INT NOT NULL,
    sent_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    delivery_method VARCHAR(30) NOT NULL,
    delivery_status VARCHAR(30) DEFAULT 'Sent',
    FOREIGN KEY (notification_id) REFERENCES Notification(notification_id)
) ENGINE=InnoDB;

-- 42. Technician leave
CREATE TABLE Technician_Leave (
    leave_id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id INT NOT NULL,
    from_date DATE NOT NULL,
    to_date DATE NOT NULL,
    leave_type VARCHAR(50) NOT NULL,
    reason VARCHAR(255),
    status VARCHAR(30) DEFAULT 'Pending',
    approved_by INT,
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id),
    FOREIGN KEY (approved_by) REFERENCES User_Login(user_id)
) ENGINE=InnoDB;

-- 43. Technician incentive
CREATE TABLE Technician_Incentive (
    incentive_id INT AUTO_INCREMENT PRIMARY KEY,
    technician_id INT NOT NULL,
    complaint_id INT,
    incentive_date DATE NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    reason VARCHAR(255),
    payment_status VARCHAR(30) DEFAULT 'Pending',
    FOREIGN KEY (technician_id) REFERENCES Technician_BasicInfo(technician_id),
    FOREIGN KEY (complaint_id) REFERENCES Complaints(complaint_id)
) ENGINE=InnoDB;

-- 44. Audit log
CREATE TABLE Audit_Log (
    audit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    table_name VARCHAR(100) NOT NULL,
    record_id INT,
    action_type VARCHAR(30) NOT NULL,
    old_data JSON,
    new_data JSON,
    action_time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ip_address VARCHAR(45),
    FOREIGN KEY (user_id) REFERENCES User_Login(user_id)
) ENGINE=InnoDB;


-- ============================================================
-- SAMPLE DATA
-- ============================================================

-- Roles
INSERT INTO Roles (role_name, description) VALUES
('Admin', 'System administrator'),
('Customer', 'Service customer'),
('Technician', 'Field service technician');

-- Users
-- password_hash is only a demo value; hash passwords in the application.
INSERT INTO User_Login (username, password_hash, role_id) VALUES
('admin01', 'demo_hash_admin', 1),
('arun01', 'demo_hash_arun', 2),
('tech01', 'demo_hash_tech', 3);

-- Customer
INSERT INTO Customer_BasicInfo
(user_id, customer_name, mobile_number, email)
VALUES
(2, 'Arun Kumar', '9876543210', 'arun@gmail.com');

INSERT INTO Customer_Profile
(customer_id, alternate_mobile, occupation, notes)
VALUES
(1, '9123456780', 'Software Employee', 'Regular customer');

INSERT INTO Customer_Address
(customer_id, address_type, address_line1, city, state, pincode, is_default)
VALUES
(1, 'Home', '12 Anna Nagar', 'Madurai', 'Tamil Nadu', '625020', TRUE);

-- Technician
INSERT INTO Technician_BasicInfo
(user_id, technician_name, mobile_number, email, joining_date, qualification)
VALUES
(3, 'Suresh Kumar', '9000000001', 'suresh@example.com', '2026-01-10', 'Diploma in Electrical');

INSERT INTO Technician_Skills
(technician_id, skill_name, skill_level, years_experience)
VALUES
(1, 'Washing Machine Repair', 'Advanced', 5),
(1, 'Refrigerator Repair', 'Intermediate', 3);

-- Admin
INSERT INTO Admin_BasicInfo
(user_id, admin_name, mobile_number, email)
VALUES
(1, 'System Admin', '9000000000', 'admin@example.com');

-- Appliance master data
INSERT INTO Appliance_Type (type_name, description) VALUES
('Washing Machine', 'Home washing machine'),
('Refrigerator', 'Home refrigerator'),
('Air Conditioner', 'Split or window AC');

INSERT INTO Brand (brand_name) VALUES
('LG'), ('Samsung'), ('Whirlpool');

INSERT INTO Model (brand_id, model_name, model_number) VALUES
(1, 'LG 7KG Front Load', 'LG-FL7'),
(2, 'Samsung 253L', 'SAM-253'),
(3, 'Whirlpool 265L', 'WH-265');

-- Customer appliance
INSERT INTO Appliance
(customer_id, appliance_type_id, brand_id, model_id, serial_number, purchase_date, warranty_expiry)
VALUES
(1, 1, 1, 1, 'LGWM123456', '2025-05-10', '2027-05-10');

-- Complaint master
INSERT INTO Complaint_Category (category_name, description) VALUES
('Not Working', 'Appliance does not start'),
('Water Leakage', 'Water leakage problem'),
('Cooling Problem', 'Insufficient cooling');

INSERT INTO Complaint_Status (status_name, description) VALUES
('Open', 'New complaint'),
('Assigned', 'Technician assigned'),
('In Progress', 'Repair in progress'),
('Completed', 'Repair completed'),
('Cancelled', 'Complaint cancelled');

-- Complaint
INSERT INTO Complaints
(customer_id, appliance_id, category_id, status_id, complaint_title, complaint_description, priority)
VALUES
(1, 1, 1, 1, 'Washing machine not starting',
 'Machine does not power on.', 'High');

-- Assignment
INSERT INTO Complaint_Assignment
(complaint_id, technician_id, assignment_status, remarks)
VALUES
(1, 1, 'Assigned', 'Visit customer location');

-- Visit
INSERT INTO Technician_Visit
(complaint_id, technician_id, arrival_time, departure_time, diagnosis)
VALUES
(1, 1, '10:00:00', '11:15:00', 'Power supply board issue');

-- Services
INSERT INTO Service_Master
(service_name, description, base_charge, estimated_minutes)
VALUES
('Inspection', 'Initial appliance inspection', 300.00, 30),
('Washing Machine Repair', 'General washing machine repair', 800.00, 120),
('AC Service', 'General AC service', 600.00, 90);

INSERT INTO Service_Performed
(complaint_id, visit_id, service_id, quantity, unit_charge, remarks)
VALUES
(1, 1, 2, 1, 800.00, 'Control board repaired');

INSERT INTO Service_History
(appliance_id, complaint_id, service_date, service_summary, total_amount)
VALUES
(1, 1, '2026-09-07', 'Power board issue repaired', 800.00);

-- Spare parts
INSERT INTO Sparepart_Category (category_name, description) VALUES
('Electrical', 'Electrical spare parts'),
('Mechanical', 'Mechanical spare parts');

INSERT INTO Spareparts
(sparepart_category_id, part_name, part_number, unit_price, reorder_level)
VALUES
(1, 'Washing Machine Control Board', 'WM-CB-001', 2500.00, 2),
(2, 'Drain Pump', 'WM-DP-001', 900.00, 3);

INSERT INTO Stocks (sparepart_id, quantity, minimum_quantity) VALUES
(1, 10, 2),
(2, 8, 3);

INSERT INTO Technician_Stock (technician_id, sparepart_id, quantity) VALUES
(1, 1, 2);

INSERT INTO Sparepart_Usage
(complaint_id, technician_id, sparepart_id, quantity, unit_price)
VALUES
(1, 1, 1, 1, 2500.00);

-- Supplier and purchase
INSERT INTO Supplier
(supplier_name, contact_person, mobile_number, email, address)
VALUES
('ABC Electronics', 'Ravi', '9111111111', 'abc@example.com', 'Madurai');

INSERT INTO Purchase
(supplier_id, purchase_date, invoice_number, total_amount)
VALUES
(1, '2026-09-01', 'PUR-1001', 5000.00);

INSERT INTO Purchase_Details
(purchase_id, sparepart_id, quantity, unit_price)
VALUES
(1, 1, 2, 2500.00);

-- Invoice
INSERT INTO Invoice
(complaint_id, customer_id, invoice_number, subtotal, tax_amount, discount_amount, grand_total)
VALUES
(1, 1, 'INV-1001', 3300.00, 0.00, 0.00, 3300.00);

INSERT INTO Invoice_Details
(invoice_id, item_type, service_id, description, quantity, unit_price, amount)
VALUES
(1, 'SERVICE', 2, 'Washing Machine Repair', 1, 800.00, 800.00);

INSERT INTO Invoice_Details
(invoice_id, item_type, sparepart_id, description, quantity, unit_price, amount)
VALUES
(1, 'SPAREPART', 1, 'Washing Machine Control Board', 1, 2500.00, 2500.00);

-- Payment
INSERT INTO Payment
(invoice_id, amount, payment_method, transaction_reference)
VALUES
(1, 3300.00, 'UPI', 'UPI-DEMO-1001');

-- Feedback
INSERT INTO Customer_Feedback
(customer_id, complaint_id, rating, comments)
VALUES
(1, 1, 5, 'Good service and quick response');

-- Warranty
INSERT INTO Warranty
(appliance_id, warranty_start, warranty_end, warranty_provider, terms)
VALUES
(1, '2025-05-10', '2027-05-10', 'LG', 'Manufacturing defects covered');

INSERT INTO Warranty_Claim
(warranty_id, complaint_id, claim_date, claim_status, remarks)
VALUES
(1, 1, '2026-09-07', 'Submitted', 'Power board issue');

-- AMC
INSERT INTO AMC
(customer_id, appliance_id, start_date, end_date, plan_name, amount)
VALUES
(1, 1, '2026-09-01', '2027-08-31', 'Annual Washing Machine Care', 3000.00);

INSERT INTO AMC_Service
(amc_id, service_date, technician_id, service_notes)
VALUES
(1, '2026-09-07', 1, 'Routine inspection completed');

-- Notification
INSERT INTO Notification
(user_id, title, message, notification_type)
VALUES
(2, 'Complaint Assigned', 'Technician Suresh has been assigned to your complaint.', 'Complaint');

INSERT INTO Notification_Log
(notification_id, delivery_method, delivery_status)
VALUES
(1, 'APP', 'Sent');

-- Leave
INSERT INTO Technician_Leave
(technician_id, from_date, to_date, leave_type, reason, status, approved_by)
VALUES
(1, '2026-09-15', '2026-09-16', 'Casual Leave', 'Personal work', 'Approved', 1);

-- Incentive
INSERT INTO Technician_Incentive
(technician_id, complaint_id, incentive_date, amount, reason, payment_status)
VALUES
(1, 1, '2026-09-07', 200.00, 'Completed high-priority repair', 'Pending');


-- ============================================================
-- USEFUL TEST QUERIES
-- ============================================================

-- See all users and roles
SELECT u.user_id, u.username, r.role_name, u.is_active
FROM User_Login u
JOIN Roles r ON u.role_id = r.role_id;

-- Customer details
SELECT c.customer_id, c.customer_name, c.mobile_number, c.email,
       a.address_line1, a.city, a.state, a.pincode
FROM Customer_BasicInfo c
LEFT JOIN Customer_Address a ON c.customer_id = a.customer_id;

-- Complaint with customer and technician
SELECT co.complaint_id, c.customer_name, co.complaint_title,
       cs.status_name, t.technician_name, co.priority
FROM Complaints co
JOIN Customer_BasicInfo c ON co.customer_id = c.customer_id
JOIN Complaint_Status cs ON co.status_id = cs.status_id
LEFT JOIN Complaint_Assignment ca ON co.complaint_id = ca.complaint_id
LEFT JOIN Technician_BasicInfo t ON ca.technician_id = t.technician_id;

-- Invoice total
SELECT i.invoice_number, c.customer_name, i.grand_total,
       COALESCE(SUM(p.amount), 0) AS paid_amount
FROM Invoice i
JOIN Customer_BasicInfo c ON i.customer_id = c.customer_id
LEFT JOIN Payment p ON i.invoice_id = p.invoice_id
GROUP BY i.invoice_id, i.invoice_number, c.customer_name, i.grand_total;

-- Low stock
SELECT s.sparepart_id, sp.part_name, s.quantity, s.minimum_quantity
FROM Stocks s
JOIN Spareparts sp ON s.sparepart_id = sp.sparepart_id
WHERE s.quantity <= s.minimum_quantity;
