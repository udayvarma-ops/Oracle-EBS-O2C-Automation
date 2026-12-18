CREATE OR REPLACE PACKAGE xx_o2c_order_pkg AS

    PROCEDURE process_orders;

    PROCEDURE process_shipments;

    PROCEDURE generate_invoices;

END xx_o2c_order_pkg;
/