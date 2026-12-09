# E-commerce Business & Customer Analytics

A PostgreSQL portfolio case study using the Brazilian E-Commerce Public Dataset by Olist. The project investigates marketplace sales, customer purchasing behaviour, product and seller performance, delivery reliability and payment patterns.

**PostgreSQL · SQL · CTEs · Window functions · Relational data modelling · Python · Matplotlib**

## Key results

| KPI | Result |
| --- | ---: |
| Source records imported across 9 tables | 1,550,922 |
| Total recorded orders | 99,441 |
| Delivered orders with merchandise | 96,478 |
| Unique purchasing customers | 93,358 |
| Merchandise GMV | R$ 13,221,498.11 |
| Average order value (AOV) | R$ 137.04 |
| Repeat customer rate | 3.00% |
| Mean review score | 4.16 / 5 |
| Mean delivery time | 12.56 days |
| Late delivery rate | 6.77% |

GMV is merchandise value excluding freight; it is not recognised marketplace revenue or profit. Commercial KPIs include delivered orders with at least one item. Monetary values are in Brazilian reais (BRL).

![Monthly merchandise GMV](reports/monthly_gmv.png)

## Business questions

1. How do sales change over time, across categories and across regions?
2. How frequently do customers return, and which customer segments merit further investigation?
3. Which products and sellers contribute most to merchandise GMV?
4. How are late deliveries associated with customer satisfaction?
5. Which payment methods and instalment patterns are most common?

## Business findings

### Sales and product performance

The peak month in the core analysis window was November 2017, with R$ 987,765.37 in merchandise GMV and 7,289 delivered orders. GMV increased by 52.37% compared with October. The data do not establish the cause of this peak.

| Leading categories | Merchandise GMV | GMV share |
| --- | ---: | ---: |
| Health and beauty | R$ 1,233,131.72 | 9.33% |
| Watches and gifts | R$ 1,166,176.98 | 8.82% |
| Bed, bath and table | R$ 1,023,434.76 | 7.74% |
| Sports and leisure | R$ 954,852.55 | 7.22% |
| Computers and accessories | R$ 888,724.61 | 6.72% |

![Top product categories](reports/top_categories.png)

Among 2,970 sellers with eligible sales, the top 10 account for 13.27% of merchandise GMV and the top 100 account for 45.52%. Basket-pair analysis is also included; observed cross-category support is small, so bundling opportunities should be tested rather than assumed.

### Customer retention and RFM

Customer identity is defined using `customer_unique_id`, not the order-linked `customer_id`. Of 93,358 purchasing customers, 90,557 placed one eligible order and 2,801 placed at least two.

RFM segmentation uses purchase history before 1 September 2018, based on recency, frequency and monetary value. Tie-preserving percentile ranks and explicit repeat-purchase rules account for the highly skewed purchase frequency.

| Segment | Customers | Share |
| --- | ---: | ---: |
| Other | 57,144 | 61.21% |
| Recent one-time | 22,416 | 24.01% |
| Dormant high spend | 10,997 | 11.78% |
| Dormant repeat | 1,266 | 1.36% |
| Active repeat | 1,042 | 1.12% |
| Champions | 493 | 0.53% |

![RFM customer segments](reports/rfm_segments.png)

The dormant high-spend segment represents R$ 3.88 million in historical merchandise GMV. Recent one-time customers are another potential audience for second-purchase experiments. The large Other segment suggests that segmentation rules could be refined in future work.

The cohort analysis covers 20 first-purchase cohorts and 210 observable cohort-month combinations. Across cohorts with an observable first follow-up month, 420 of 86,950 customers made an eligible purchase in that month (0.48%, weighted by cohort size). Unobservable future months are excluded rather than recorded as zero.

![Monthly repeat-purchase activity](reports/cohort_retention.png)

The observed repeat purchase rate is not a churn rate, and the RFM labels are not predictive probabilities.

### Delivery and customer satisfaction

| Delivery status | Eligible orders | Reviewed orders | Mean score | Low-review share (scores 1–2) |
| --- | ---: | ---: | ---: | ---: |
| On time | 89,936 | 89,443 | 4.29 | 9.27% |
| Late | 6,534 | 6,381 | 2.27 | 62.42% |

![Delivery and review scores](reports/delivery_reviews.png)

Late deliveries are associated with a 2.02-point lower average review score. The relationship is observational and does not establish causality.

Alagoas (AL) has the highest late-delivery rate among states with at least 100 eligible orders: 21.41% (85 of 397 orders). The São Paulo-to-Rio de Janeiro route also warrants review due to its combination of volume and delay rate: 8,188 eligible orders and 14.07% late deliveries. Routes represent seller/customer state associations, not independently measured shipments.

### Payment and geographic patterns

| Payment method | Share of recorded payment value |
| --- | ---: |
| Credit card | 78.46% |
| Boleto | 17.96% |
| Voucher | 2.22% |
| Debit card | 1.35% |

São Paulo (SP) accounts for 38.33% of merchandise GMV, followed by Rio de Janeiro (13.31%) and Minas Gerais (11.74%). Geographic ZIP-prefix exports use approximate centroids and include only groups with at least 10 orders; state-level reports cover the full eligible sales population.

## Business recommendations

- **Customer retention:** test second-purchase incentives and targeted reactivation campaigns, measuring incremental repeat purchases rather than assuming campaign uplift.
- **Delivery reliability:** investigate high-volume, high-delay routes and regional delivery issues alongside low reviews.
- **Category and seller performance:** monitor GMV concentration and seller dependencies. Evaluate margins and costs separately before making profitability decisions.
- **Payment experience:** prioritise reliable credit-card payment flows and analyse instalment behaviour. Conversion and payment failure rates are not available in this dataset.

## Data and relational model

Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), anonymised historical records from 2016–2018.

| Source table | Records |
| --- | ---: |
| Customers | 99,441 |
| Orders | 99,441 |
| Order items | 112,650 |
| Payments | 103,886 |
| Reviews | 99,224 |
| Products | 32,951 |
| Sellers | 3,095 |
| Geolocation | 1,000,163 |
| Category translation | 71 |

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : places
    ORDERS ||--o{ ITEMS : contains
    ORDERS ||--o{ PAYMENTS : pays
    ORDERS ||--o{ REVIEWS : receives
    PRODUCTS ||--o{ ITEMS : describes
    SELLERS ||--o{ ITEMS : supplies
    CATEGORY_TRANSLATION o|--o{ PRODUCTS : translates
```

The pipeline creates two PostgreSQL schemas: `olist_raw` for typed source tables and `olist_analytics` for reusable analytical views and reporting objects. Order-level aggregates are constructed before combining item, payment and review data to avoid many-to-many join inflation. Geolocation is aggregated separately by ZIP prefix and state.

### Data quality and validation

- All 99,441 source orders reconcile to the order fact.
- No delivered orders are missing merchandise items.
- Eight delivered orders lack valid delivery times and are excluded from delivery metrics.
- Reviews contain repeated IDs and multiple entries per order; a deterministic latest-review rule selects one review per order.
- 610 products lack category information.
- 246 eligible orders have a recorded payment versus merchandise-plus-freight gap exceeding R$ 1; these discrepancies are reported, not silently corrected.

SQL invariants passed in the reported run. Exported monthly, category, seller and state GMV totals reconcile to R$ 13,221,498.11. Customer frequency, RFM segment counts, item totals and payment totals are also checked.

See [metric definitions](docs/METRICS.md) and [data quality report](reports/data_quality.csv) for details.

## SQL workflow

| Script | Purpose |
| --- | --- |
| [01_schema.sql](sql/01_schema.sql) | Typed tables, primary and foreign keys |
| [02_model.sql](sql/02_model.sql) | Analytical grains, indexes and geography |
| [03_quality.sql](sql/03_quality.sql) | Data quality and coverage checks |
| [04_sales.sql](sql/04_sales.sql) | Executive KPIs, monthly trends and order status |
| [05_customers.sql](sql/05_customers.sql) | Purchase frequency, RFM and cohort activity |
| [06_products_sellers.sql](sql/06_products_sellers.sql) | Category, product, seller and basket analysis |
| [07_operations.sql](sql/07_operations.sql) | Delivery, reviews and routes |
| [08_payments_geography.sql](sql/08_payments_geography.sql) | Payment methods, instalments and regions |
| [09_validation.sql](sql/09_validation.sql) | Reconciliation and analytical invariants |
| [10_examples.sql](sql/10_examples.sql) | Interactive exploration and execution plan |

SQL handles the core calculations using joins, CTEs, conditional aggregation, window functions, percentile ranks, date functions and reusable views. Python automates ingestion, execution, export and visualisation.

## Reproduce locally

1. Install PostgreSQL and pgAdmin (PostgreSQL 14 or later recommended).
2. Download the nine CSV files listed in [data/README.md](data/README.md) into `data/raw/`.
3. Create a Python 3.11 or 3.12 environment and install dependencies.
4. Run the synthetic-data Python tests and then the pipeline from the repository root:

```bash
python -m pip install -r requirements.txt
python -m unittest discover -s tests -v
python run_all.py
```

Enter the local PostgreSQL password when prompted. The runner creates a dedicated database named `olist_analytics` if needed and rebuilds the two project schemas on each run. Do not store unrelated objects in these schemas.

See [setup guide](docs/RUN_GUIDE.md). Raw source files and local environments are excluded from version control.

## Reports and deliverables

The pipeline exports 20 CSV reports, five charts and an English business summary.

| Area | Outputs |
| --- | --- |
| Executive findings | [Business summary](reports/business_summary.md), [KPIs](reports/executive_kpis.csv) |
| Sales | [Monthly sales](reports/monthly_sales.csv), [Order status](reports/order_status.csv) |
| Customers | [Frequency](reports/customer_frequency.csv), [RFM](reports/rfm_summary.csv), [Cohorts](reports/cohort_retention.csv) |
| Products and sellers | [Categories](reports/category_performance.csv), [Products](reports/top_products.csv), [Seller performance](reports/seller_performance.csv), [Concentration](reports/seller_concentration.csv), [Basket pairs](reports/category_pairs.csv) |
| Operations | [Delivery by state](reports/delivery_by_state.csv), [Delivery and reviews](reports/delivery_reviews.csv), [Review distribution](reports/review_distribution.csv), [Routes](reports/seller_routes.csv) |
| Payments and geography | [Methods](reports/payment_methods.csv), [Instalments](reports/credit_installments.csv), [State performance](reports/state_performance.csv), [ZIP-level aggregates](reports/geo_sales.csv) |
| Quality | [Quality checks](reports/data_quality.csv) |

## Limitations

- All-time commercial KPIs use the full observed dataset; monthly trend and cohort comparisons use January 2017–August 2018 to avoid sparse boundary months.
- Repeat purchasing and cohort activity describe observed history, not true customer churn or future lifetime value.
- GMV excludes freight; recorded payments may differ from merchandise plus freight. Costs, profit margins, conversion data and marketing spend are unavailable.
- Review and delivery relationships are observational. Marketing recommendations are hypotheses for further testing, not demonstrated business impact.
- Orders can contain multiple categories, sellers or payment methods; counts across these groups are not necessarily additive.

## Author

**Andriana Nahirna** — Data Analytics & Business Intelligence portfolio.

[GitHub profile](https://github.com/AndrianaNahirna) · [Retail Demand Forecasting](https://github.com/AndrianaNahirna/retail-demand-forecasting)
