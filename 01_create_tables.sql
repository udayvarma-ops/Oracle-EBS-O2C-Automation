
-- Oracle EBS Order-to-Cash Automation
-- Database Table Creation Script

-- 1. Customer Master Table

CREATE TABLE xx_o2c_customers (
    customer_id NUMBER PRIMARY KEY,
    customer_number VARCHAR2(30) UNIQUE NOT NULL,
    customer_name VARCHAR2(100) NOT NULL,
    email VARCHAR2(100),
    phone VARCHAR2(15),
    credit_limit NUMBER(14,2) NOT NULL
        CHECK (credit_limit >= 0),
    outstanding_balance NUMBER(14,2) DEFAULT 0
        CHECK (outstanding_balance >= 0),
    status VARCHAR2(10) DEFAULT 'ACTIVE'
        CHECK (status IN ('ACTIVE','INACTIVE')),
    creation_date DATE DEFAULT SYSDATE
);


-- 2. Item Master Table

CREATE TABLE xx_o2c_items (
    item_id NUMBER PRIMARY KEY,
    item_code VARCHAR2(30) UNIQUE NOT NULL,
    item_name VARCHAR2(100) NOT NULL,
    selling_price NUMBER(12,2) NOT NULL
        CHECK (selling_price > 0),
    stock_quantity NUMBER DEFAULT 0 NOT NULL
        CHECK (stock_quantity >= 0),
    reserved_quantity NUMBER DEFAULT 0 NOT NULL
        CHECK (reserved_quantity >= 0),
    status VARCHAR2(10) DEFAULT 'ACTIVE'
        CHECK (status IN ('ACTIVE','INACTIVE')),
    creation_date DATE DEFAULT SYSDATE,
    CONSTRAINT chk_o2c_stock
        CHECK (reserved_quantity <= stock_quantity)
);


-- 3. Sales Order Headers Table

CREATE TABLE xx_o2c_so_headers (
    order_header_id NUMBER GENERATED ALWAYS
        AS IDENTITY PRIMARY KEY,
    order_number VARCHAR2(30) UNIQUE NOT NULL,
    customer_id NUMBER NOT NULL,
    order_date DATE DEFAULT SYSDATE NOT NULL,
    total_amount NUMBER(16,2) DEFAULT 0 NOT NULL
        CHECK (total_amount >= 0),
    order_status VARCHAR2(20) DEFAULT 'BOOKED' NOT NULL
        CHECK (order_status IN
        ('BOOKED','SHIPPED','INVOICED','CANCELLED')),
    creation_date DATE DEFAULT SYSDATE,
    CONSTRAINT fk_o2c_so_customer
        FOREIGN KEY (customer_id)
        REFERENCES xx_o2c_customers(customer_id)
);


-- 4. Sales Order Lines Table

CREATE TABLE xx_o2c_so_lines (
    order_line_id NUMBER GENERATED ALWAYS
        AS IDENTITY PRIMARY KEY,
    order_header_id NUMBER NOT NULL,
    line_number NUMBER NOT NULL,
    item_id NUMBER NOT NULL,
    ordered_quantity NUMBER NOT NULL
        CHECK (ordered_quantity > 0),
    unit_price NUMBER(12,2) NOT NULL
        CHECK (unit_price > 0),
    line_amount NUMBER(16,2) NOT NULL
        CHECK (line_amount > 0),
    creation_date DATE DEFAULT SYSDATE,
    CONSTRAINT fk_o2c_line_header
        FOREIGN KEY (order_header_id)
        REFERENCES xx_o2c_so_headers(order_header_id),
    CONSTRAINT fk_o2c_line_item
        FOREIGN KEY (item_id)
        REFERENCES xx_o2c_items(item_id),
    CONSTRAINT uk_o2c_order_line
        UNIQUE (order_header_id, line_number)
);


-- 5. Sales Order Staging Table

CREATE TABLE xx_o2c_so_stg (
    stg_id NUMBER PRIMARY KEY,
    order_number VARCHAR2(30),
    customer_id NUMBER,
    item_id NUMBER,
    ordered_quantity NUMBER,
    unit_price NUMBER(12,2),
    order_date DATE DEFAULT SYSDATE,
    process_status VARCHAR2(20) DEFAULT 'NEW' NOT NULL
        CHECK (process_status IN
        ('NEW','SUCCESS','ERROR')),
    error_message VARCHAR2(1000),
    creation_date DATE DEFAULT SYSDATE
);


-- 6. Shipments Table

CREATE TABLE xx_o2c_shipments (
    shipment_id NUMBER GENERATED ALWAYS
        AS IDENTITY PRIMARY KEY,
    shipment_number VARCHAR2(30) UNIQUE NOT NULL,
    order_line_id NUMBER UNIQUE NOT NULL,
    shipped_quantity NUMBER NOT NULL
        CHECK (shipped_quantity > 0),
    shipment_date DATE DEFAULT SYSDATE NOT NULL,
    shipment_status VARCHAR2(20) DEFAULT 'SHIPPED' NOT NULL
        CHECK (shipment_status IN
        ('SHIPPED','DELIVERED')),
    creation_date DATE DEFAULT SYSDATE,
    CONSTRAINT fk_o2c_ship_line
        FOREIGN KEY (order_line_id)
        REFERENCES xx_o2c_so_lines(order_line_id)
);


-- 7. Accounts Receivable Invoices Table

CREATE TABLE xx_o2c_ar_invoices (
    invoice_id NUMBER GENERATED ALWAYS
        AS IDENTITY PRIMARY KEY,
    invoice_number VARCHAR2(30) UNIQUE NOT NULL,
    order_header_id NUMBER UNIQUE NOT NULL,
    customer_id NUMBER NOT NULL,
    invoice_amount NUMBER(16,2) NOT NULL
        CHECK (invoice_amount > 0),
    invoice_date DATE DEFAULT SYSDATE NOT NULL,
    payment_status VARCHAR2(20) DEFAULT 'UNPAID' NOT NULL
        CHECK (payment_status IN
        ('UNPAID','PARTIAL','PAID')),
    creation_date DATE DEFAULT SYSDATE,
    CONSTRAINT fk_o2c_inv_header
        FOREIGN KEY (order_header_id)
        REFERENCES xx_o2c_so_headers(order_header_id),
    CONSTRAINT fk_o2c_inv_customer
        FOREIGN KEY (customer_id)
        REFERENCES xx_o2c_customers(customer_id)
);


-- 8. Error Log Table

CREATE TABLE xx_o2c_error_log (
    error_id NUMBER GENERATED ALWAYS
        AS IDENTITY PRIMARY KEY,
    stg_id NUMBER NOT NULL,
    order_number VARCHAR2(30),
    error_code VARCHAR2(50) NOT NULL,
    error_message VARCHAR2(1000) NOT NULL,
    error_date DATE DEFAULT SYSDATE,
    CONSTRAINT fk_o2c_error_stg
        FOREIGN KEY (stg_id)
        REFERENCES xx_o2c_so_stg(stg_id)
);
