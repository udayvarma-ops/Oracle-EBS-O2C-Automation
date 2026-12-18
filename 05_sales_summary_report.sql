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