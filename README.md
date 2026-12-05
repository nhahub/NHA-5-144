# Pulse Retail Command Center

**End-to-End Retail Sales & Fulfillment Analytics | DEPI Graduation Project**

An interactive business intelligence solution that transforms historical Superstore sales records into actionable insights through data preparation, a centralized SQL Server data warehouse, and a filter-aware Power BI report.

## Project at a glance

[View the project infographic (PDF)](07_Infographic/Pulse_Retail_Infographic.pdf)

| Metric | Full-period result |
| --- | ---: |
| Total recorded sales | 2,261,536.7827 |
| Sales lines | 9,800 |
| Distinct orders | 4,922 |
| Distinct customers | 793 |
| Average order value (AOV) | 459.48 |
| Average order-to-ship duration | 3.96 days |
| Repeat customers | 780 (98.36%) |
| Same Day shipping exceptions | 12 of 261 (4.60%) |

Sales values are expressed in the original dataset's monetary units; currency has not been independently verified.

## Business objectives

- Monitor sales performance, year-over-year growth and average order value.
- Identify category, product and regional opportunities.
- Understand customer segments, purchase frequency and new versus returning customers.
- Compare order-to-ship performance and investigate dispatch exceptions.
- Translate historical findings into evidence-based recommendations.

## Technology stack

| Technology | Role |
| --- | --- |
| Microsoft Excel | Original dataset |
| Power Query (M) | Data preparation, quality checks and source connections |
| Microsoft SQL Server 2025 / SSMS | Warehouse deployment, integrity constraints, analytical queries and validation |
| Power BI Desktop / DAX | Semantic model, dynamic KPIs and interactive visualization |
| GitHub | Project documentation and delivery |

## Architecture

```mermaid
flowchart LR
    A[Excel source] --> B[Data preparation and quality checks]
    B --> C[Cleaned snapshot]
    C --> D[SQL Server warehouse]
    D --> E[SQL analysis and validation]
    D --> F[Power BI semantic model and DAX]
    F --> G[Three interactive report pages]
    E --> H[Business insights and recommendations]
    G --> H
```

The final operational report reads the SQL warehouse. The supplied SQL setup script recreates the cleaned snapshot rather than reprocessing raw Excel. Historical Excel-based audit queries are retained as evidence and are not loaded business-table dependencies.

## Dataset and data quality

The US Superstore dataset covers order years **2015–2018**, with 18 substantive source fields. One fact row represents one recorded sales line, not one order or one unit sold.

| Data quality issue | Treatment |
| --- | --- |
| Mixed Excel and text dates | Provisional date normalization; retain original source for verification. |
| 11 missing postal codes | Preserve nulls and use a null marker in the composite geography key. |
| 32 conflicting Product IDs | Construct a composite Product Key from ID and cleaned product name. |
| 8 repeated order/product groups (16 lines) | Retain records because duplication is not conclusively established. |
| 1,145 potential high-sales outliers | Flag using an IQR upper threshold of 500.6405; retain records for review. |

The calendar spans January 2015 to December 2019 to accommodate shipping dates. Of the changed date records, 204 remained ambiguous under both interpretations. Shipping-duration consistency supports the normalization but does not prove original date intent.

## SQL Server data warehouse

Database: `Pulse_Retail_DW`, schema: `dbo`.

| Table | Rows | Primary key |
| --- | ---: | --- |
| Fact Sales | 9,800 | Row ID |
| Dim Product | 1,893 | Product Key |
| Dim Customer | 793 | Customer ID |
| Dim Geography | 628 | Geography Key |
| Dim Date | 1,826 | Date |
| Dim Segment | 3 | Segment ID |
| Dim Ship Mode | 4 | Ship Mode ID |

```mermaid
erDiagram
    DIM_PRODUCT ||--o{ FACT_SALES : ProductKey
    DIM_CUSTOMER ||--o{ FACT_SALES : CustomerID
    DIM_GEOGRAPHY ||--o{ FACT_SALES : GeographyKey
    DIM_DATE ||--o{ FACT_SALES : OrderDate
    DIM_DATE ||--o{ FACT_SALES : ShipDate
    DIM_SEGMENT ||--o{ FACT_SALES : SegmentID
    DIM_SHIP_MODE ||--o{ FACT_SALES : ShipModeID
```

The warehouse contains one fact table, six dimensions and seven foreign keys. Sales is stored as `DECIMAL(19,4)`; date fields use `DATE`. The setup script creates and populates the warehouse with transaction and integrity checks.

### SQL analysis

[`warehouse_analysis.sql`](02_SQL_Data_Warehouse/warehouse_analysis.sql) contains 23 query blocks covering schema inspection, data validation, business KPIs, annual growth, product and customer analysis, regional performance, shipping exceptions and fact extraction.

SQL techniques include joins, CTEs, grouping, window functions, `LAG`, distinct counts, conditional aggregation and `DATEDIFF`.

The native fact import calculates **Shipping Days** and **Same Day Exception Flag**. These are query-derived fields, not persisted columns in the physical fact table.

## Power BI report

The semantic model contains seven business tables and a dedicated, disconnected Measure Table. Six relationships are active and one is inactive; the default date context is Order Date, while Ship Date is inactive. Dimension filters propagate to the fact table.

The final report includes **19 DAX measures, 13 KPI cards, 17 analytical visuals and 15 slicers** across three main pages. Three supporting analysis pages are retained but hidden.

| Main report page | KPI cards | Visuals | Slicers |
| --- | ---: | ---: | ---: |
| Executive Dashboard | 5 | 7 | 7 |
| Customer Insights & Retention | 4 | 5 | 4 |
| Shipping & Fulfillment Performance | 4 | 5 | 4 |
| **Total** | **13** | **17** | **15** |

### 1. Executive Dashboard

Sales, YoY growth, distinct orders, average shipping days and top category, supported by sales trends, category contribution, product drill-down, geography, customer segments and shipping-mode analysis.

The final report opens with 2018 selected. Clear the year slicer to inspect full-period totals. YoY is blank when a comparable single-year context is unavailable. With multiple years selected, the executive monthly chart aggregates by month of year.

### 2. Customer Insights & Retention

Total customers, repeat customers, repeat customer rate and AOV; monthly new versus returning customers, AOV by segment, top customers, order-frequency buckets and customers by state.

First Order Date, Customer Order Count and Order Bucket are calculated customer columns. New customers are defined by their first recorded order date in the selected period. Returning customers are the other customers in the current context. Order buckets reflect the full recorded customer history at refresh, not a dynamic period-specific classification.

### 3. Shipping & Fulfillment Performance

Average shipping days, total orders, fastest shipping mode and maximum shipping days; monthly trends, shipping-mode comparisons, duration distribution, regional analysis and a ship-mode-by-segment matrix.

Shipping duration measures elapsed calendar days from order to ship, not actual delivery time. Average shipping days is calculated at distinct-order grain.

### DAX measures

| Area | Measures |
| --- | --- |
| Sales and volume | Total Sales, Total Orders, Total Customers, Total Products, Average Order Value |
| Growth and mix | Sales Previous Year, YoY Change, YoY Growth %, Sales Contribution %, Top Category |
| Customer behavior | Repeat Customers, Repeat Customer Rate, New Customers, Returning Customers |
| Fulfillment | Average Shipping Days, Max Shipping Days, Fastest Ship Mode, Same Day Shipping Exceptions, Same Day Shipping Exception Rate |

## Key business insights and recommendations

| Insight | Recommended action |
| --- | --- |
| 2018 sales reached 722.05K (+20.30% YoY), while AOV fell 6.21% to 434.71. | Investigate order mix and monitor AOV alongside growth. |
| Technology contributes 36.59% of sales; Office Supplies grew 31.77% in 2018. | Review category mix and campaign opportunities. |
| Tables AOV declined 14.82%, from 714.85 to 608.94, while orders rose from 85 to 100. | Test bundles and cross-selling; track AOV and sales. |
| Consumer contributes 50.76% of sales; Home Office AOV is 475.37. | Explore targeted segment opportunities and measure response. |
| 780 of 793 customers placed multiple orders across the recorded period. | Study purchase frequency and cohort behavior; do not treat repeat rate as annual retention. |
| South has the lowest sales (389.15K), but AOV is 480.43, above the overall average. | Assess market potential and acquisition cost before expanding. |
| Average order-to-ship duration is 3.96 days; Same Day exceptions are 12 of 261 (4.60%), including eight in West. | Review dispatch records and service cut-off rules before intervention. |

These are descriptive findings and proposed actions, not causal conclusions or measured improvements.

## Final deliverables

| Deliverable | File |
| --- | --- |
| Source dataset | [Superstore Sales Dataset.xlsx](01_Raw_Data/Superstore%20Sales%20Dataset.xlsx) |
| SQL warehouse setup | [SQL setup script](02_SQL_Data_Warehouse/warehouse_setup_final.sql) |
| SQL analytical queries | [SQL analysis script](02_SQL_Data_Warehouse/warehouse_analysis.sql) |
| Database backup | [SQL Server backup](02_SQL_Data_Warehouse/Pulse_Retail_DW_Final.bak) |
| Power BI | [Final PBIX](03_Power_BI/Pulse_Retail_Command_Center.pbix) |
| Business insights and recommendations | [One-page PDF report in the Power BI folder](03_Power_BI/) |
| Dashboard design | [Original background (PNG)](04_Design/Pulse_Retail_Original_Background.png) |
| Technical documentation | [PDF](05_Documentation/Pulse_Retail_Final_Documentation.pdf) |
| Presentation | [PowerPoint](06_Presentation/Pulse_Retail_Presentation.pptx) |
| Infographic | [PDF](07_Infographic/Pulse_Retail_Infographic.pdf) |

## Project structure

```text
Pulse Retail Command Center/
├── 01_Raw_Data/
│   └── Superstore Sales Dataset.xlsx
├── 02_SQL_Data_Warehouse/
│   ├── Pulse_Retail_DW_Final.bak
│   ├── warehouse_analysis.sql
│   └── warehouse_setup_final.sql
├── 03_Power_BI/
│   ├── Pulse_Retail_Command_Center.pbix
│   └── [Insights & Recommendations PDF]
├── 04_Design/
│   └── Pulse_Retail_Original_Background.png
├── 05_Documentation/
│   └── Pulse_Retail_Final_Documentation.pdf
├── 06_Presentation/
│   └── Pulse_Retail_Presentation.pptx
├── 07_Infographic/
│   └── Pulse_Retail_Infographic.pdf
└── README.md
```

The structure reflects the final local submission. The insights PDF is shown by its descriptive title rather than its filename. Data-bearing files may be withheld from public distribution; links require the corresponding files to be included in the repository.

## Reproduce the project locally

1. Install or access SQL Server 2025, SQL Server Management Studio and Power BI Desktop on Windows. Ensure appropriate database permissions.
2. **Restore OR recreate the database:** restore `Pulse_Retail_DW_Final.bak` as `Pulse_Retail_DW`, or open `warehouse_setup_final.sql` in SSMS, enable SQLCMD Mode and execute it against a new database as directed by the script. Do not run both methods against an existing populated database.
3. Open `warehouse_analysis.sql` in SSMS and execute the queries against `Pulse_Retail_DW`. Compare core KPIs with the reference values above.
4. Open `03_Power_BI/Pulse_Retail_Command_Center.pbix` in Power BI Desktop. The report uses Import mode and connects to `localhost / Pulse_Retail_DW` for refresh. Adjust the server name and credentials if needed.
5. Refresh the model and review the three main report pages. Historical Excel query paths may need updating if those audit queries are inspected separately.

## Validation and limitations

- Local SQL setup and backup restoration were tested in separate databases; baseline totals and key checks matched.
- Final Power BI refresh, representative executive KPI states, customer and shipping KPI cards and page navigation were checked locally.
- The final SQL script contains 23 query blocks; this does not mean all blocks were independently rerun during the final report review.
- Cross-device restoration, exhaustive filter combinations and full row-level equivalence of the final seven-table warehouse have not been established.
- Date normalization remains provisional; currency is unverified. The dataset does not contain profit, cost, quantity, discounts or actual delivery timestamps.
- Repeat customer rate is not cohort retention. Same Day exceptions are dispatch-date discrepancies, not proven contractual SLA breaches.

## Data sharing

This is an educational analytics project. Verify applicable licensing and privacy requirements before publishing customer-level source data, SQL backups, data-bearing setup scripts or PBIX files. Do not commit credentials or private local files.

## Project information

**Program:** Digital Egypt Pioneers Initiative (DEPI)  
**Track:** Junior Data Analyst  
**Group:** GHR5_DAT1_G1  
**Submission date:** 05 December 2026  
**Instructor:** Khaled Mohamed Abdelaziz

**Project team**

- Mohamed Waled Mohamed Elkordy
- Ramy Elsayed Mohamed Saied
- Mohammed Abdelmonem Mohammed Ezz
