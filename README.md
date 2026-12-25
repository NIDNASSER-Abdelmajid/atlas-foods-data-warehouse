# Atlas Foods Data Warehouse

I built this project to learn how SQL Server, SSIS and SSAS work together. I used fictional data from Atlas Foods, a food distributor, to answer a few questions. How much did the company sell each month? Which products made the most profit? How did sales change between 2024 and 2025?

## How it works

![Atlas Foods Architecture](docs/diagrams/architecture.png)

I started with three sources. The customers are in [SQL Server](sql/02_customers.sql), the products are in [Excel](data/products.xlsx) and the sales are in a [CSV file](data/sales.csv).

I used SSIS to load each source into a staging table. The package cleans the data, checks the sales lines and looks up the customer, product and date keys. It also calculates the revenue, cost and profit for each line.

The sales file contained **15,000 lines**. SSIS loaded **14,940** into the warehouse and sent **60** to the [rejected files](data/rejected/). I kept these files so I could check what was left out.

## What I learned

One thing I had to pay attention to was how to count orders. A customer can buy several products in the same order, so the same order ID can appear on several rows. Counting rows gave me 14,940 sales lines. Counting distinct order IDs gave me **4,995 orders**.

That difference matters when calculating the average order value. These are two of the 11 measures I created in SSAS.

```dax
Total Orders := DISTINCTCOUNT(FactSales[OrderID])

Average Order Value := DIVIDE([Total Revenue], [Total Orders])
```

## Checking the results

I ran the [SQL checks](sql/06_validate_ssas_measures.sql) and compared the results with [DAX queries](ssas/queries/01_validate_model.dax) against the deployed model.

| Measure | Result for 2024 and 2025 combined |
|---|---:|
| Revenue | 7,743,837.32 |
| Cost | 6,001,420.14 |
| Gross profit | 1,742,417.18 |
| Gross margin | 22.50% |
| Average order value | 1,550.32 |

I also checked each year separately. Revenue went from 3,823,572.90 in 2024 to 3,920,264.42 in 2025, an increase of **2.53%**. The growth measure stays blank for 2024 because the data starts that year.

## A look at the project

### SQL Server

Each row in `dw.FactSales` represents one sales line. The three dimensions describe the customer, the product and the date.

![Star Schema](docs/screenshots/01_star_schema.png)

### SSIS

![SSIS Control Flow](docs/screenshots/04_ssis_control_flow.png)

[Source ingestion](docs/screenshots/02_ssis_ingestion.png) · [Sales extraction](docs/screenshots/03_ssis_sales_extraction.png) · [FactSales lookups and rejected rows](docs/screenshots/05_ssis_factsales_data_flow.png)

### SSAS Tabular

![SSAS Tabular Model](docs/screenshots/06_ssas_tabular_model.png)

[View the DAX measures](docs/screenshots/07_ssas_dax_measures.png)

## Running it locally

I used SQL Server 2022 Developer, SSMS and Visual Studio with the Integration Services and Analysis Services extensions. You will also need an SSAS instance in Tabular mode and an Excel provider that works with your SSIS runtime.

1. In SSMS, run the [SQL scripts](sql/) in this order. Start with `01_setup.sql`, then `02_customers.sql`, `02b_customer_profiling.sql`, `03_staging.sql`, `04_warehouse.sql` and `04b_populate_dim_date.sql`.

2. Open [AtlasFoodsETL](ssis/AtlasFoodsETL/AtlasFoodsETL.slnx). Update the SQL Server connection and the paths for the Excel, CSV and rejection files. Run `Load_DataWarehouse.dtsx`. The package clears the staging tables before loading them again.

3. Run [05_validation.sql](sql/05_validation.sql) to check the warehouse.

4. Open [AtlasFoodsAnalytics](ssas/AtlasFoodsAnalytics/AtlasFoodsAnalytics.slnx). Point the data source to `AtlasFoods_DW` and set your Tabular instance as the deployment server. The processing account needs read access to the four warehouse tables.

5. In my setup, I deployed the model with **Do Not Process**, then ran **Process Full** in SSMS on `AtlasFoodsAnalytics`. Repeat the SQL and DAX checks above to compare your results.
