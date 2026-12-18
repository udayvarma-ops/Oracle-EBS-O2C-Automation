
# Oracle EBS Order-to-Cash (O2C) Automation

## Project Overview

An Oracle E-Business Suite inspired Order-to-Cash (O2C)
automation project developed using Oracle SQL and PL/SQL.

The project simulates the business lifecycle from sales
order validation and inventory reservation to shipment
processing and Accounts Receivable invoice generation.

It demonstrates business validations, transaction
management, exception handling, error recovery,
duplicate prevention and XML report generation.

## Technologies Used

- Oracle Database
- Oracle SQL
- PL/SQL
- Oracle FreeSQL
- SQL/XML
- GitHub

## Oracle EBS Functional Areas

The project simulates concepts associated with:

- Trading Community Architecture (TCA)
- Order Management (OM)
- Inventory Management (INV)
- Shipping Execution (WSH)
- Accounts Receivable (AR)
- BI Publisher XML data generation

## Business Process Flow

Sales Order Staging
        |
Customer and Item Validation
        |
Inventory and Credit Validation
        |
Sales Order Creation
        |
Inventory Reservation
        |
Shipment Processing
        |
Physical Inventory Deduction
        |
AR Invoice Generation
        |
Customer Outstanding Balance Update
        |
SQL and XML Reporting

## Key Features

- Customer and item master validation
- Active and inactive status validation
- Duplicate sales order prevention
- Inventory availability validation
- Selling price validation
- Customer credit limit validation
- Pending order credit exposure calculation
- Automatic sales order creation
- Inventory reservation and release
- Shipment record generation
- AR invoice generation
- Customer outstanding balance updates
- Exception handling and transaction rollback
- Historical error logging
- Error correction and selective reprocessing
- Idempotent processing under tested conditions
- SQL business summary reporting
- XML invoice report generation

## Database Architecture

| Table | Description |
|---|---|
| xx_o2c_customers | Customer master data |
| xx_o2c_items | Item master and inventory data |
| xx_o2c_so_headers | Sales order headers |
| xx_o2c_so_lines | Sales order line details |
| xx_o2c_so_stg | Incoming sales order staging |
| xx_o2c_shipments | Shipment records |
| xx_o2c_ar_invoices | Accounts Receivable invoices |
| xx_o2c_error_log | Historical processing errors |

## PL/SQL Package

Package Name: xx_o2c_order_pkg

### Public Procedures

1. process_orders

   Validates incoming sales orders, creates order
   headers and lines, and reserves inventory.

2. process_shipments

   Processes booked sales orders, creates shipment
   records, deducts physical inventory and releases
   reserved inventory.

3. generate_invoices

   Generates AR invoices for shipped orders and
   updates customer outstanding balances.

## Technical Concepts Implemented

- PL/SQL packages and procedures
- Private validation functions
- Explicit and implicit cursors
- Cursor FOR loops
- Nested loops
- Exception handling
- SAVEPOINT and ROLLBACK
- RAISE_APPLICATION_ERROR
- SQL%ROWCOUNT
- RETURNING INTO
- Primary and foreign key constraints
- Unique and check constraints
- Identity columns
- SQL joins and aggregate functions
- XML generation using SQL/XML functions

## Validation Scenarios

| Scenario | Initial Result |
|---|---|
| Valid sales order 1 | SUCCESS |
| Valid sales order 2 | SUCCESS |
| Invalid customer | ERROR |
| Inactive customer | ERROR |
| Invalid item | ERROR |
| Inactive item | ERROR |
| Insufficient inventory | ERROR |
| Credit limit exceeded | ERROR |
| Price mismatch | ERROR |
| Duplicate order | ERROR |
| Invalid quantity | ERROR |

## Error Recovery

Sales order SO1009 was initially rejected due to
a selling price mismatch.

The incorrect unit price of INR 8,000 was corrected
to INR 10,000, and the staging status was reset to NEW.

The corrected order was successfully reprocessed,
shipped and invoiced without duplicating previously
processed transactions.

Historical error records were retained for auditing.

## Project Results

| Metric | Initial | Final |
|---|---:|---:|
| Total staging records | 11 | 11 |
| Successful orders | 2 | 3 |
| Rejected orders | 9 | 8 |
| Shipments generated | 2 | 3 |
| AR invoices generated | 2 | 3 |
| Total invoice value (INR) | 130000 | 150000 |
| Historical error logs | 9 | 9 |

Repeated execution of the three public procedures
returned zero additional processed transactions
under the demonstrated test conditions.

The high rejection rate is intentional because
the sample data covers multiple negative scenarios.

## Reporting

### SQL Sales Summary Report

Provides consolidated information about successful
orders, rejected orders, shipments, invoices,
total invoice value and historical errors.

### XML Invoice Report

Generates structured invoice data using:

- XMLELEMENT
- XMLFOREST
- XMLAGG
- XMLSERIALIZE
- CLOB

## Project Files

| File | Description |
|---|---|
| 01_create_tables.sql | Database schema creation |
| 02_insert_sample_data.sql | Sample business data |
| 03_order_package_spec.sql | Package specification |
| 04_order_package_body.sql | Business automation logic |
| 05_sales_summary_report.sql | SQL summary report |
| 06_xml_invoice_report.sql | XML invoice report |
| 07_test_cases.sql | Execution and verification scripts |
| README.md | Project documentation |

## Execution Instructions

Use a fresh Oracle database schema or a schema
without existing xx_o2c_ project objects.

Execute the scripts in the following order:

1. 01_create_tables.sql
2. 02_insert_sample_data.sql
3. 03_order_package_spec.sql
4. 04_order_package_body.sql
5. 07_test_cases.sql
6. 05_sales_summary_report.sql
7. 06_xml_invoice_report.sql

In Oracle FreeSQL, execute individual verification
queries separately to view their results clearly.

The individual operations were demonstrated in
Oracle FreeSQL. The consolidated scripts have not
been independently tested in a fresh schema.

## Execution Screenshots

### Sales Order Processing

![Order Processing](order_processing_results.png)

### Sales Order Details

![Sales Orders](sales_order_details.png)

### Inventory Reservation

![Inventory Reservation](inventory_reservation.png)

### Error Logging

![Error Log](error_log_results.png)

### Shipment Processing

![Shipment Processing](shipment_processing_results.png)

### Shipment Details

![Shipment Details](shipment_details.png)

### AR Invoice Generation

![AR Invoices](ar_invoice_details.png)

### Final Sales Summary

![Sales Summary](sales_summary_report.png)

### XML Invoice Report

![XML Report](xml_invoice_report.png)

## Project Scope and Limitations

This is an educational Oracle EBS-inspired simulation
developed using custom Oracle database tables.

It does not use actual Oracle EBS base tables,
standard interfaces, public APIs, concurrent programs
or a deployed BI Publisher report.

The implementation demonstrates single-session
processing with one item per incoming sales order
and full shipment quantities.

Production-grade concurrency, partial shipments,
order cancellation, customer payment collection
and receipt reconciliation are outside the scope
of this project.

## Author

Uday Varma

Oracle EBS Technical Enthusiast

B.E. Computer Science and Engineering
