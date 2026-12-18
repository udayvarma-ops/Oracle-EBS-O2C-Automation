SELECT XMLSERIALIZE(
    DOCUMENT
    XMLELEMENT("O2C_INVOICE_REPORT",

        XMLAGG(
            XMLELEMENT("INVOICE",

                XMLFOREST(
                    a.invoice_number AS "INVOICE_NUMBER",
                    h.order_number AS "ORDER_NUMBER",
                    c.customer_name AS "CUSTOMER_NAME",
                    a.invoice_amount AS "INVOICE_AMOUNT",
                    TO_CHAR(a.invoice_date, 'YYYY-MM-DD')
                        AS "INVOICE_DATE",
                    a.payment_status AS "PAYMENT_STATUS",
                    h.order_status AS "ORDER_STATUS"
                )

            ) ORDER BY a.invoice_id
        )

    ) AS CLOB INDENT SIZE = 2
) AS xml_report

FROM xx_o2c_ar_invoices a
JOIN xx_o2c_so_headers h
ON a.order_header_id = h.order_header_id
JOIN xx_o2c_customers c
ON a.customer_id = c.customer_id;