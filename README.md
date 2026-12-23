# End-to-End Retail Data Warehouse | Microsoft Fabric

![Microsoft Fabric](https://img.shields.io/badge/Microsoft-Fabric-117865)
![SQL](https://img.shields.io/badge/Language-T--SQL-blue)
![Power BI](https://img.shields.io/badge/Power-BI-F2C811)
![Python](https://img.shields.io/badge/Python-Data_Generation-3776AB)

## Project Overview

An end-to-end retail data engineering and analytics project
designed using Microsoft Fabric.

The project demonstrates the implementation of a layered
data warehouse, dimensional modelling, Slowly Changing
Dimensions, incremental ETL, automated data quality checks,
pipeline orchestration and Direct Lake reporting.

## Business Problem

Retail organisations require reliable, centralised data
to monitor sales performance, customer behaviour and
historical changes to business entities.

This project addresses these requirements through a
scalable and auditable data warehouse architecture.

## Project Objectives

- Implement a six-schema Fabric Warehouse.
- Design a dimensional star schema.
- Implement SCD Types 1, 2 and 6.
- Develop an incremental and idempotent ETL process.
- Implement 20 automated data quality checks.
- Quarantine invalid transactional records.
- Orchestrate scheduled data pipelines.
- Develop a Direct Lake Power BI semantic model.

## Technology Stack

| Technology | Purpose |
|---|---|
| Microsoft Fabric | Unified analytics platform |
| Fabric Warehouse | Data storage and transformation |
| Fabric Lakehouse | Source file landing |
| Fabric Data Factory | Pipeline orchestration |
| T-SQL | ETL and data quality |
| Python | Synthetic data generation |
| Power BI | Semantic modelling and reporting |
| GitHub | Version control and documentation |

## Solution Architecture

```mermaid
flowchart TD
    A[Source CSV Files] --> B[Fabric Lakehouse]
    B --> C[Fabric Data Pipeline]
    C --> D[src - Raw Data]
    D --> E[stg - Staging]
    E --> F[dim - Dimensions]
    E --> G[fact - Sales]
    F --> G
    E --> H[audit - Data Quality]
    G --> H
    G --> I[rpt - SQL Reporting]
    F --> J[Direct Lake Semantic Model]
    G --> J
    J --> K[Power BI Dashboard]
```

## Fabric Workspace

<!-- Add screenshot after implementation -->
<!-- ![Fabric Workspace](screenshots/01_workspace.png) -->

## Source Data

The project uses synthetic retail datasets generated
with Python and organised into three incremental batches.

| Dataset | Initial Records |
|---|---:|
| Customers | 1,000 |
| Products | 100 |
| Stores | 10 |
| Sales | 20,000 |

Batch 1 contains the initial full load.
Batch 2 introduces incremental transactions and
dimension changes.
Batch 3 introduces additional transactions and
intentional data quality errors.

<!-- ![Source Files](screenshots/02_source_files.png) -->

## Warehouse Architecture

| Schema | Responsibility |
|---|---|
| src | Raw source data |
| stg | Staging and validation |
| dim | Dimension tables |
| fact | Transactional fact tables |
| audit | Data quality and execution logs |
| rpt | Reporting views and ETL procedure |

<!-- ![Warehouse Schemas](screenshots/03_warehouse_schemas.png) -->

## Dimensional Modelling

The warehouse uses a star schema with one sales fact
table and four dimensions.

```mermaid
erDiagram
    CUSTOMER ||--o{ SALES : CustomerKey
    PRODUCT ||--o{ SALES : ProductKey
    STORE ||--o{ SALES : StoreKey
    DATE ||--o{ SALES : DateKey
```

Fact grain: one row per sales transaction.

## Slowly Changing Dimensions

### SCD Type 1 - Product

Product attribute corrections overwrite existing values
without creating historical versions.

<!-- ![SCD Type 1](screenshots/05_scd_type_1.png) -->

### SCD Type 2 - Store

Store region changes create new dimension versions
while retaining historical records and effective dates.

<!-- ![SCD Type 2](screenshots/06_scd_type_2.png) -->

### SCD Type 6 - Customer

Customer segment changes preserve historical segments
while maintaining the latest segment across versions.

<!-- ![SCD Type 6](screenshots/07_scd_type_6.png) -->

## Incremental and Idempotent ETL

The ETL process uses batch identifiers, execution logs,
transactional processing and duplicate prevention.

Successfully committed batches are skipped when rerun,
preventing duplicate business records.

<!-- ![Initial Load](screenshots/04_initial_load.png) -->
<!-- ![Idempotency](screenshots/10_idempotency.png) -->

## Data Quality Framework

The warehouse implements 20 automated checks covering:

- Completeness
- Uniqueness
- Data validity
- Referential integrity
- SCD integrity
- Financial reconciliation

Invalid sales records are quarantined.
Critical integrity failures prevent the warehouse
transaction from being committed.

<!-- ![Data Quality](screenshots/08_data_quality.png) -->
<!-- ![Rejected Records](screenshots/09_rejected_records.png) -->

## Pipeline Orchestration

Fabric Data Factory orchestrates source ingestion,
warehouse transformations and execution monitoring.

The pipeline is designed to run daily at 06:00 UK time.

<!-- ![Pipeline](screenshots/12_pipeline.png) -->
<!-- ![Execution History](screenshots/13_pipeline_runs.png) -->
<!-- ![Schedule](screenshots/14_pipeline_schedule.png) -->

## Power BI Direct Lake

The semantic model connects to physical warehouse
dimension and fact tables using Direct Lake.

The report provides insights into:

- Total revenue
- Sales transactions
- Average transaction value
- Product performance
- Regional sales
- Historical and current customer segments

<!-- ![Semantic Model](screenshots/15_semantic_model.png) -->
<!-- ![Dashboard](screenshots/16_powerbi_dashboard.png) -->

## Expected Results

These are the expected results for the supplied
synthetic dataset. Replace with verified results
after completing the Fabric implementation.

| Metric | Expected Result |
|---|---:|
| Source sales records | 22,000 |
| Valid fact records | 21,997 |
| Rejected sales | 3 |
| Data quality checks | 20 |
| Batch 3 passed checks | 17 |
| Batch 3 failed checks | 3 |
| Duplicate fact records | 0 |
| Additional records after rerun | 0 |

<!-- ![Reconciliation](screenshots/11_reconciliation.png) -->

## Repository Structure

```text
fabric-retail-data-warehouse/
├── README.md
├── generate_data.py
├── data/
│   ├── batch_01/
│   ├── batch_02/
│   └── batch_03/
├── sql/
│   ├── 01_setup.sql
│   ├── 02_load.sql
│   ├── 03_reporting.sql
│   └── 04_next_batch.sql
├── tests/
│   └── verify.sql
├── docs/
│   └── implementation-guide.pdf
└── screenshots/
```

## Reproducing the Project

1. Create a Fabric-enabled workspace.
2. Create the Warehouse and Lakehouse.
3. Upload the supplied CSV datasets.
4. Execute SQL scripts 01 to 03 in order.
5. Configure the Data Pipeline.
6. Load batches B01, B02 and B03 in order.
7. Execute tests/verify.sql.
8. Test SCD behaviour and idempotency.
9. Configure the pipeline schedule.
10. Create the Direct Lake semantic model and report.

See the [implementation guide](docs/implementation-guide.pdf)
for detailed instructions.

## Project Status and Limitations

- Synthetic data supplied.
- Fabric execution and report validation pending.
- Batches are processed chronologically.
- Sales transactions are assumed to be immutable.
- The scheduled pipeline processes a finite batch manifest.
- No real customer information is used.

## Skills Demonstrated

Data Engineering | Analytics Engineering |
Microsoft Fabric | T-SQL | Dimensional Modelling |
ETL | Data Quality | Pipeline Orchestration |
Power BI | Direct Lake

## Future Enhancements

- Metadata-driven ingestion.
- Late-arriving dimension handling.
- Automated deployment and CI/CD.
- Real-time data ingestion.
- Expanded data observability.

