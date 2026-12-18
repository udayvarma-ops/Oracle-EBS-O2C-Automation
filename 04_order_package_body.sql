
CREATE OR REPLACE PACKAGE BODY xx_o2c_order_pkg AS

    -- 1. Error Logging Procedure

    PROCEDURE log_error(
        p_stg_id IN NUMBER,
        p_order_number IN VARCHAR2,
        p_error_code IN VARCHAR2,
        p_error_message IN VARCHAR2
    ) IS
    BEGIN

        INSERT INTO xx_o2c_error_log
        (stg_id, order_number, error_code, error_message)
        VALUES
        (p_stg_id, p_order_number,
         p_error_code, p_error_message);

        UPDATE xx_o2c_so_stg
        SET process_status = 'ERROR',
            error_message = p_error_message
        WHERE stg_id = p_stg_id;

    END log_error;


    -- 2. Customer Validation

    FUNCTION validate_customer(
        p_customer_id IN NUMBER
    ) RETURN VARCHAR2 IS

        v_status VARCHAR2(10);

    BEGIN

        SELECT status
        INTO v_status
        FROM xx_o2c_customers
        WHERE customer_id = p_customer_id;

        IF v_status IS NULL OR v_status <> 'ACTIVE' THEN
            RETURN 'INACTIVE_CUSTOMER';
        END IF;

        RETURN NULL;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN 'INVALID_CUSTOMER';

    END validate_customer;


    -- 3. Item Validation

    FUNCTION validate_item(
        p_item_id IN NUMBER
    ) RETURN VARCHAR2 IS

        v_status VARCHAR2(10);

    BEGIN

        SELECT status
        INTO v_status
        FROM xx_o2c_items
        WHERE item_id = p_item_id;

        IF v_status IS NULL OR v_status <> 'ACTIVE' THEN
            RETURN 'INACTIVE_ITEM';
        END IF;

        RETURN NULL;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN 'INVALID_ITEM';

    END validate_item;


    -- 4. Duplicate Order Validation

    FUNCTION check_duplicate(
        p_order_number IN VARCHAR2
    ) RETURN VARCHAR2 IS

        v_count NUMBER;

    BEGIN

        SELECT COUNT(*)
        INTO v_count
        FROM xx_o2c_so_headers
        WHERE order_number = p_order_number;

        IF v_count > 0 THEN
            RETURN 'DUPLICATE_ORDER';
        END IF;

        RETURN NULL;

    END check_duplicate;


    -- 5. Inventory and Price Validation

    FUNCTION validate_inventory(
        p_item_id IN NUMBER,
        p_quantity IN NUMBER,
        p_unit_price IN NUMBER
    ) RETURN VARCHAR2 IS

        v_available_stock NUMBER;
        v_selling_price NUMBER;

    BEGIN

        IF p_quantity IS NULL OR p_quantity <= 0 THEN
            RETURN 'INVALID_QUANTITY';
        END IF;

        IF p_unit_price IS NULL OR p_unit_price <= 0 THEN
            RETURN 'INVALID_PRICE';
        END IF;

        SELECT stock_quantity - reserved_quantity,
               selling_price
        INTO v_available_stock,
             v_selling_price
        FROM xx_o2c_items
        WHERE item_id = p_item_id;

        IF p_unit_price <> v_selling_price THEN
            RETURN 'PRICE_MISMATCH';
        END IF;

        IF p_quantity > v_available_stock THEN
            RETURN 'INSUFFICIENT_STOCK';
        END IF;

        RETURN NULL;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN 'INVALID_ITEM';

    END validate_inventory;


    -- 6. Credit Limit Validation

    FUNCTION validate_credit(
        p_customer_id IN NUMBER,
        p_order_amount IN NUMBER
    ) RETURN VARCHAR2 IS

        v_credit_limit NUMBER;
        v_outstanding NUMBER;
        v_pending_orders NUMBER;

    BEGIN

        SELECT credit_limit,
               NVL(outstanding_balance, 0)
        INTO v_credit_limit,
             v_outstanding
        FROM xx_o2c_customers
        WHERE customer_id = p_customer_id;

        SELECT NVL(SUM(total_amount), 0)
        INTO v_pending_orders
        FROM xx_o2c_so_headers
        WHERE customer_id = p_customer_id
        AND order_status IN ('BOOKED', 'SHIPPED');

        IF v_outstanding + v_pending_orders
           + p_order_amount > v_credit_limit THEN

            RETURN 'CREDIT_LIMIT_EXCEEDED';

        END IF;

        RETURN NULL;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RETURN 'INVALID_CUSTOMER';

    END validate_credit;


    -- 7. Sales Order Processing

    PROCEDURE process_orders IS

        CURSOR c_orders IS
            SELECT *
            FROM xx_o2c_so_stg
            WHERE process_status = 'NEW'
            ORDER BY stg_id;

        v_error_code VARCHAR2(50);
        v_error_message VARCHAR2(1000);
        v_header_id NUMBER;
        v_order_amount NUMBER;
        v_success_count NUMBER := 0;
        v_error_count NUMBER := 0;

    BEGIN

        FOR rec IN c_orders LOOP

            SAVEPOINT order_start;

            BEGIN

                v_error_code := NULL;
                v_error_message := NULL;

                -- Mandatory field validation

                IF TRIM(rec.order_number) IS NULL
                   OR rec.customer_id IS NULL
                   OR rec.item_id IS NULL
                   OR rec.order_date IS NULL THEN

                    v_error_code := 'MISSING_FIELDS';

                END IF;


                -- Customer validation

                IF v_error_code IS NULL THEN
                    v_error_code :=
                        validate_customer(rec.customer_id);
                END IF;


                -- Duplicate validation

                IF v_error_code IS NULL THEN
                    v_error_code :=
                        check_duplicate(rec.order_number);
                END IF;


                -- Item validation

                IF v_error_code IS NULL THEN
                    v_error_code :=
                        validate_item(rec.item_id);
                END IF;


                -- Inventory validation

                IF v_error_code IS NULL THEN
                    v_error_code := validate_inventory(
                        rec.item_id,
                        rec.ordered_quantity,
                        rec.unit_price
                    );
                END IF;


                -- Credit validation

                IF v_error_code IS NULL THEN

                    v_order_amount :=
                        rec.ordered_quantity * rec.unit_price;

                    v_error_code := validate_credit(
                        rec.customer_id,
                        v_order_amount
                    );

                END IF;


                -- Create valid sales order

                IF v_error_code IS NULL THEN

                    INSERT INTO xx_o2c_so_headers
                    (order_number, customer_id, order_date,
                     total_amount, order_status)
                    VALUES
                    (rec.order_number, rec.customer_id,
                     rec.order_date, v_order_amount, 'BOOKED')
                    RETURNING order_header_id
                    INTO v_header_id;


                    INSERT INTO xx_o2c_so_lines
                    (order_header_id, line_number, item_id,
                     ordered_quantity, unit_price, line_amount)
                    VALUES
                    (v_header_id, 1, rec.item_id,
                     rec.ordered_quantity,
                     rec.unit_price, v_order_amount);


                    -- Reserve inventory

                    UPDATE xx_o2c_items
                    SET reserved_quantity =
                        reserved_quantity + rec.ordered_quantity
                    WHERE item_id = rec.item_id
                    AND stock_quantity - reserved_quantity
                        >= rec.ordered_quantity;

                    IF SQL%ROWCOUNT <> 1 THEN
                        RAISE_APPLICATION_ERROR(
                            -20001,
                            'Inventory reservation failed'
                        );
                    END IF;


                    UPDATE xx_o2c_so_stg
                    SET process_status = 'SUCCESS',
                        error_message = NULL
                    WHERE stg_id = rec.stg_id;

                    v_success_count := v_success_count + 1;


                ELSE

                    -- Business error messages

                    v_error_message :=
                        CASE v_error_code

                        WHEN 'MISSING_FIELDS'
                        THEN 'Mandatory fields are missing'

                        WHEN 'INVALID_CUSTOMER'
                        THEN 'Customer does not exist'

                        WHEN 'INACTIVE_CUSTOMER'
                        THEN 'Customer is inactive'

                        WHEN 'DUPLICATE_ORDER'
                        THEN 'Sales order already exists'

                        WHEN 'INVALID_ITEM'
                        THEN 'Item does not exist'

                        WHEN 'INACTIVE_ITEM'
                        THEN 'Item is inactive'

                        WHEN 'INVALID_QUANTITY'
                        THEN 'Order quantity is invalid'

                        WHEN 'INVALID_PRICE'
                        THEN 'Unit price is invalid'

                        WHEN 'PRICE_MISMATCH'
                        THEN 'Unit price does not match item price'

                        WHEN 'INSUFFICIENT_STOCK'
                        THEN 'Available stock is insufficient'

                        WHEN 'CREDIT_LIMIT_EXCEEDED'
                        THEN 'Customer credit limit exceeded'

                        ELSE 'Unknown validation error'

                        END;


                    log_error(
                        rec.stg_id,
                        rec.order_number,
                        v_error_code,
                        v_error_message
                    );

                    v_error_count := v_error_count + 1;

                END IF;


            EXCEPTION

                WHEN OTHERS THEN

                    v_error_message := SUBSTR(SQLERRM, 1, 1000);

                    ROLLBACK TO order_start;

                    log_error(
                        rec.stg_id,
                        rec.order_number,
                        'SYSTEM_ERROR',
                        v_error_message
                    );

                    v_error_count := v_error_count + 1;

            END;

        END LOOP;

        COMMIT;

        DBMS_OUTPUT.PUT_LINE('Order processing completed');

        DBMS_OUTPUT.PUT_LINE(
            'Total orders: ' ||
            (v_success_count + v_error_count)
        );

        DBMS_OUTPUT.PUT_LINE(
            'Successful: ' || v_success_count
        );

        DBMS_OUTPUT.PUT_LINE(
            'Rejected: ' || v_error_count
        );

    END process_orders;


    -- 8. Shipment Processing

    PROCEDURE process_shipments IS

        CURSOR c_shipments IS
            SELECT order_header_id, order_number
            FROM xx_o2c_so_headers
            WHERE order_status = 'BOOKED'
            ORDER BY order_header_id;

        v_success_count NUMBER := 0;
        v_error_count NUMBER := 0;
        v_error_message VARCHAR2(1000);
        v_stg_id NUMBER;
        v_line_count NUMBER;

    BEGIN

        FOR rec IN c_shipments LOOP

            SAVEPOINT shipment_start;

            BEGIN

                v_line_count := 0;

                FOR ln IN (
                    SELECT order_line_id,
                           item_id,
                           ordered_quantity
                    FROM xx_o2c_so_lines
                    WHERE order_header_id = rec.order_header_id
                ) LOOP

                    -- Reduce physical and reserved stock

                    UPDATE xx_o2c_items
                    SET stock_quantity =
                            stock_quantity - ln.ordered_quantity,
                        reserved_quantity =
                            reserved_quantity - ln.ordered_quantity
                    WHERE item_id = ln.item_id
                    AND stock_quantity >= ln.ordered_quantity
                    AND reserved_quantity >= ln.ordered_quantity;

                    IF SQL%ROWCOUNT <> 1 THEN
                        RAISE_APPLICATION_ERROR(
                            -20002,
                            'Insufficient reserved inventory'
                        );
                    END IF;


                    -- Create shipment record

                    INSERT INTO xx_o2c_shipments
                    (shipment_number, order_line_id,
                     shipped_quantity, shipment_status)
                    VALUES
                    ('SHP' || ln.order_line_id,
                     ln.order_line_id,
                     ln.ordered_quantity, 'SHIPPED');

                    v_line_count := v_line_count + 1;

                END LOOP;


                IF v_line_count = 0 THEN
                    RAISE_APPLICATION_ERROR(
                        -20003,
                        'Sales order has no lines'
                    );
                END IF;


                UPDATE xx_o2c_so_headers
                SET order_status = 'SHIPPED'
                WHERE order_header_id = rec.order_header_id;

                v_success_count := v_success_count + 1;


            EXCEPTION

                WHEN OTHERS THEN

                    v_error_message := SUBSTR(SQLERRM, 1, 1000);

                    ROLLBACK TO shipment_start;

                    SELECT MIN(stg_id)
                    INTO v_stg_id
                    FROM xx_o2c_so_stg
                    WHERE order_number = rec.order_number
                    AND process_status = 'SUCCESS';

                    IF v_stg_id IS NOT NULL THEN

                        INSERT INTO xx_o2c_error_log
                        (stg_id, order_number,
                         error_code, error_message)
                        VALUES
                        (v_stg_id, rec.order_number,
                         'SHIPMENT_ERROR', v_error_message);

                    END IF;

                    DBMS_OUTPUT.PUT_LINE(
                        rec.order_number || ': ' || v_error_message
                    );

                    v_error_count := v_error_count + 1;

            END;

        END LOOP;

        COMMIT;

        DBMS_OUTPUT.PUT_LINE('Shipment processing completed');

        DBMS_OUTPUT.PUT_LINE(
            'Orders shipped: ' || v_success_count
        );

        DBMS_OUTPUT.PUT_LINE(
            'Failed shipments: ' || v_error_count
        );

    END process_shipments;


    -- 9. AR Invoice Generation

    PROCEDURE generate_invoices IS

        CURSOR c_invoices IS
            SELECT order_header_id,
                   order_number,
                   customer_id,
                   total_amount
            FROM xx_o2c_so_headers
            WHERE order_status = 'SHIPPED'
            ORDER BY order_header_id;

        v_success_count NUMBER := 0;
        v_error_count NUMBER := 0;
        v_error_message VARCHAR2(1000);
        v_stg_id NUMBER;

    BEGIN

        FOR rec IN c_invoices LOOP

            SAVEPOINT invoice_start;

            BEGIN

                -- Generate customer invoice

                INSERT INTO xx_o2c_ar_invoices
                (invoice_number, order_header_id,
                 customer_id, invoice_amount, payment_status)
                VALUES
                ('AR' || rec.order_header_id,
                 rec.order_header_id,
                 rec.customer_id,
                 rec.total_amount, 'UNPAID');


                -- Update customer outstanding balance

                UPDATE xx_o2c_customers
                SET outstanding_balance =
                    NVL(outstanding_balance, 0)
                    + rec.total_amount
                WHERE customer_id = rec.customer_id;


                -- Update order status

                UPDATE xx_o2c_so_headers
                SET order_status = 'INVOICED'
                WHERE order_header_id = rec.order_header_id;

                v_success_count := v_success_count + 1;


            EXCEPTION

                WHEN OTHERS THEN

                    v_error_message := SUBSTR(SQLERRM, 1, 1000);

                    ROLLBACK TO invoice_start;

                    SELECT MIN(stg_id)
                    INTO v_stg_id
                    FROM xx_o2c_so_stg
                    WHERE order_number = rec.order_number
                    AND process_status = 'SUCCESS';

                    IF v_stg_id IS NOT NULL THEN

                        INSERT INTO xx_o2c_error_log
                        (stg_id, order_number,
                         error_code, error_message)
                        VALUES
                        (v_stg_id, rec.order_number,
                         'INVOICE_ERROR', v_error_message);

                    END IF;

                    DBMS_OUTPUT.PUT_LINE(
                        rec.order_number || ': ' || v_error_message
                    );

                    v_error_count := v_error_count + 1;

            END;

        END LOOP;

        COMMIT;

        DBMS_OUTPUT.PUT_LINE('AR invoice generation completed');

        DBMS_OUTPUT.PUT_LINE(
            'Invoices generated: ' || v_success_count
        );

        DBMS_OUTPUT.PUT_LINE(
            'Failed invoices: ' || v_error_count
        );

    END generate_invoices;

END xx_o2c_order_pkg;
/
