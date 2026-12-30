# Bike Sales Analysis with SQL

An analysis of a bike company's sales in SQL Server: what earns the most profit, which customers come back, and where the business is at risk.

The data covers 18,484 customers, 295 products and 27,659 orders, from December 2010 to January 2014.

## ▶️ [Open my live dashboard](https://thida-khaing-may.github.io/bike-sales-sql-analysis/)

No download needed. Choose a year, country or category and watch the numbers change.

[![Moving preview of the live dashboard](images/demo.gif)](https://thida-khaing-may.github.io/bike-sales-sql-analysis/)

The live page is a web copy of the Power BI report. To open the report itself, download [`Bike_Sales_Dashboard.pbix`](Bike_Sales_Dashboard.pbix) and use Power BI Desktop (free, Windows only).

![Power BI report: customers and risk](images/customers_and_risk.png)

## Business questions

1. Which products and categories earn the most profit?
2. Which customers come back?
3. How much does the business depend on bikes?
4. Which products never sold, and should they be dropped?
5. Can we trust the data?

## Key findings

| Topic | Finding |
|---|---|
| Profit | Gross profit is 11.7M on 29.4M in sales, a margin of 39.8%. Six Mountain-200 bikes are the top six products by profit. |
| Margin | Accessories have the highest margin (62.8%) but bring in only 2.4% of sales. |
| Customers | 37.1% of customers ordered more than once, and they bring in 77.0% of sales. |
| Risk | Bikes make up 96.5% of sales. Based on 2013, a 20% drop in bike sales would cut total gross profit by about 18%. |
| Unsold products | 165 of 295 products never sold. 127 of them are components, a category with no sales in this data. |
| Data quality | 19 sales rows have no order date, and 7 products, all pedals, have no category. |

## Recommendations

- **Protect the Mountain-200 range.** Keep it in stock first, because it earns the most profit.
- **Follow up with customers who joined in 2013.** Only 15.5% had ordered again by the end of the data. They also had less time to return than earlier customers.
- **Review the 31 unsold bikes, accessories and clothing items** before deciding on components, which may be sold elsewhere or used as parts.

## Limits

- Profit uses one fixed cost per product. It leaves out shipping, salaries, marketing and tax.
- 2010 and 2014 contain only a few weeks of sales, so they can't be compared with full years.
- The data shows who came back, but not why others didn't.

## Project files

```
bike-sales-sql-analysis/
├── datasets/                        customers, products and sales as CSV files
├── scripts/
│   ├── course/                      scripts 00 to 13, from the original project
│   └── extension/
│       └── 14_business_insights.sql the added analysis and dashboard views
├── images/                          dashboard preview and screenshot
├── Bike_Sales_Dashboard.pbix        Power BI report
├── index.html                       live dashboard page
├── LICENSE
└── README.md
```

## How to run it

You need SQL Server 2022 or newer and SQL Server Management Studio.

1. Download this repository.
2. In `scripts/course/00_init_database.sql`, change the three file paths to your own `datasets` folder.
3. Run that script. **It deletes and recreates the `DataWarehouseAnalytics` database.**
4. Run the other scripts in number order.

## Skills used

- **SQL:** joins, CTEs, window functions, `CASE` and views
- **Power Query:** date table, customer type and sales status
- **DAX:** sales, profit, margin and repeat rate
- **Power BI:** star schema and two pages with filters
- **HTML and JavaScript:** live web copy built with help from Claude.

## Credits

- **Dataset and `scripts/course`:** [SQL Data Analytics Project](https://github.com/DataWithBaraa/sql-data-analytics-project) by Data With Baraa
- **`scripts/extension`and `Power BI report and live page`:** my own analysis (Thida Khaing: profit, repeat customers, risk, unsold products and data quality).

## License

[MIT](LICENSE). Original project copyright (c) 2025 Baraa Khatib Salkini. Extension copyright (c) 2026 Thida Khaing.
