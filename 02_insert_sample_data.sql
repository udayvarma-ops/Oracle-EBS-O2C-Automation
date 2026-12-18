
-- Oracle EBS Order-to-Cash Automation
-- Sample Business Data


-- 1. Customer Master Data

INSERT INTO xx_o2c_customers
(customer_id, customer_number, customer_name,
 email, phone, credit_limit, outstanding_balance, status)
VALUES (101, 'CUST001', 'ABC Technologies',
        'abc@example.com', '9000000011',
        500000, 50000, 'ACTIVE');

INSERT INTO xx_o2c_customers
(customer_id, customer_number, customer_name,
 email, phone, credit_limit, outstanding_balance, status)
VALUES (102, 'CUST002', 'XYZ Solutions',
        'xyz@example.com', '9000000012',
        200000, 150000, 'ACTIVE');

INSERT INTO xx_o2c_customers
(customer_id, customer_number, customer_name,
 email, phone, credit_limit, outstanding_balance, status)
VALUES (103, 'CUST003', 'Global Systems',
        'global@example.com', '9000000013',
        300000, 0, 'INACTIVE');


-- 2. Item Master Data

INSERT INTO xx_o2c_items
(item_id, item_code, item_name, selling_price,
 stock_quantity, reserved_quantity, status)
VALUES (201, 'ITEM001', 'Laptop',
        50000, 100, 0, 'ACTIVE');

INSERT INTO xx_o2c_items
(item_id, item_code, item_name, selling_price,
 stock_quantity, reserved_quantity, status)
VALUES (202, 'ITEM002', 'Monitor',
        10000, 50, 0, 'ACTIVE');

INSERT INTO xx_o2c_items
(item_id, item_code, item_name, selling_price,
 stock_quantity, reserved_quantity, status)
VALUES (203, 'ITEM003', 'Keyboard',
        1500, 200, 0, 'ACTIVE');

INSERT INTO xx_o2c_items
(item_id, item_code, item_name, selling_price,
 stock_quantity, reserved_quantity, status)
VALUES (204, 'ITEM004', 'Printer',
        15000, 20, 0, 'INACTIVE');


-- 3. Sales Order Staging Data

-- Test Case 1: Valid order

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (1, 'SO1001', 101, 201, 2, 50000);


-- Test Case 2: Valid order

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (2, 'SO1002', 102, 202, 3, 10000);


-- Test Case 3: Invalid customer

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (3, 'SO1003', 999, 201, 1, 50000);


-- Test Case 4: Inactive customer

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (4, 'SO1004', 103, 202, 2, 10000);


-- Test Case 5: Invalid item

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (5, 'SO1005', 101, 999, 1, 5000);


-- Test Case 6: Inactive item

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (6, 'SO1006', 101, 204, 2, 15000);


-- Test Case 7: Insufficient stock

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (7, 'SO1007', 101, 203, 250, 1500);


-- Test Case 8: Credit limit exceeded

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (8, 'SO1008', 102, 201, 1, 50000);


-- Test Case 9: Price mismatch

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (9, 'SO1009', 101, 202, 2, 8000);


-- Test Case 10: Duplicate order

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (10, 'SO1001', 101, 201, 2, 50000);


-- Test Case 11: Invalid quantity

INSERT INTO xx_o2c_so_stg
(stg_id, order_number, customer_id, item_id,
 ordered_quantity, unit_price)
VALUES (11, 'SO1011', 101, 203, -5, 1500);

COMMIT;
