
-- Oracle EBS Order-to-Cash Automation
-- Execution and Test Cases
-- Intended for a freshly initialized project schema

SET SERVEROUTPUT ON;


-- 1. Execute Sales Order Processing
-- Expected: 2 successful, 9 rejected

BEGIN
    xx_o2c_order_pkg.process_orders;
END;
/


-- 2. Verify Staging Records

SELECT stg_id,
       order_number,
       process_status,
       error_message
FROM xx_o2c_so_stg
ORDER BY stg_id;


-- 3. Verify Sales Order Headers and Lines

SELECT h.order_number,
       c.customer_name,
       i.item_name,
       l.ordered_quantity,
       l.unit_price,
       h.total_amount,
       h.order_status
FROM xx_o2c_so_headers h
JOIN xx_o2c_customers c
ON h.customer_id = c.customer_id
JOIN xx_o2c_so_lines l
ON h.order_header_id = l.order_header_id
JOIN xx_o2c_items i
ON l.item_id = i.item_id
ORDER BY h.order_number;


-- 4. Verify Inventory Reservations

SELECT item_name,
       stock_quantity,
       reserved_quantity,
       stock_quantity - reserved_quantity
       AS available_quantity
FROM xx_o2c_items
ORDER BY item_id;


-- 5. Verify Error Logging

SELECT stg_id,
       order_number,
       error_code,
       error_message
FROM xx_o2c_error_log
ORDER BY error_id;


-- 6. Execute Shipment Processing
-- Expected: 2 successful shipments

BEGIN
    xx_o2c_order_pkg.process_shipments;
END;
/


-- 7. Verify Shipment Details

SELECT s.shipment_number,
       h.order_number,
       i.item_name,
       s.shipped_quantity,
       s.shipment_status,
       h.order_status
FROM xx_o2c_shipments s
JOIN xx_o2c_so_lines l
ON s.order_line_id = l.order_line_id
JOIN xx_o2c_so_headers h
ON l.order_header_id = h.order_header_id
JOIN xx_o2c_items i
ON l.item_id = i.item_id
ORDER BY s.shipment_id;


-- 8. Verify Inventory After Shipment

SELECT item_name,
       stock_quantity,
       reserved_quantity
FROM xx_o2c_items
ORDER BY item_id;


-- 9. Generate AR Invoices
-- Expected: 2 invoices generated

BEGIN
    xx_o2c_order_pkg.generate_invoices;
END;
/


-- 10. Verify AR Invoice Details

SELECT a.invoice_number,
       h.order_number,
       c.customer_name,
       a.invoice_amount,
       a.payment_status,
       h.order_status
FROM xx_o2c_ar_invoices a
JOIN xx_o2c_so_headers h
ON a.order_header_id = h.order_header_id
JOIN xx_o2c_customers c
ON a.customer_id = c.customer_id
ORDER BY a.invoice_id;


-- 11. Verify Customer Outstanding Balances

SELECT customer_name,
       credit_limit,
       outstanding_balance,
       credit_limit - outstanding_balance
       AS available_credit
FROM xx_o2c_customers
ORDER BY customer_id;


-- 12. Correct Rejected Sales Order
-- Resolve price mismatch for SO1009

UPDATE xx_o2c_so_stg
SET unit_price = 10000,
    process_status = 'NEW',
    error_message = NULL
WHERE stg_id = 9
AND process_status = 'ERROR';

COMMIT;


-- 13. Reprocess Corrected Sales Order
-- Expected: 1 successful, 0 rejected

BEGIN
    xx_o2c_order_pkg.process_orders;
END;
/


-- 14. Complete Corrected Order Lifecycle
-- Expected: 1 shipment and 1 invoice

BEGIN
    xx_o2c_order_pkg.process_shipments;
    xx_o2c_order_pkg.generate_invoices;
END;
/


-- 15. Duplicate Reprocessing Prevention Test
-- Expected: All processing counts are zero

BEGIN
    xx_o2c_order_pkg.process_orders;
    xx_o2c_order_pkg.process_shipments;
    xx_o2c_order_pkg.generate_invoices;
END;
/


-- 16. Final Transaction Summary

SELECT
    (SELECT COUNT(*)
     FROM xx_o2c_so_stg) AS total_orders,

    (SELECT COUNT(*)
     FROM xx_o2c_so_stg
     WHERE process_status = 'SUCCESS') AS successful_orders,

    (SELECT COUNT(*)
     FROM xx_o2c_so_stg
     WHERE process_status = 'ERROR') AS rejected_orders,

    (SELECT COUNT(*)
     FROM xx_o2c_shipments) AS total_shipments,

    (SELECT COUNT(*)
     FROM xx_o2c_ar_invoices) AS total_invoices,

    (SELECT NVL(SUM(invoice_amount), 0)
     FROM xx_o2c_ar_invoices) AS total_invoice_value,

    (SELECT COUNT(*)
     FROM xx_o2c_error_log) AS historical_errors

FROM dual;


-- Expected Final Results:
-- Total Orders          : 11
-- Successful Orders     : 3
-- Rejected Orders       : 8
-- Total Shipments       : 3
-- Total AR Invoices     : 3
-- Total Invoice Value   : 150000
-- Historical Error Logs : 9

-- End of Execution and Test Cases
