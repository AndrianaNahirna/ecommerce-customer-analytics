# E-commerce business findings

Generated from PostgreSQL query results. Currency: BRL.

## Executive KPIs

| Metric | Value |
| --- | ---: |
| Delivered orders | 96,478 |
| Unique customers | 93,358 |
| Items | 110,197 |
| Merchandise GMV (BRL) | 13,221,498.11 |
| Average order value (BRL) | 137.04 |
| Recorded payments (BRL) | 15,422,461.77 |
| Repeat customers | 2,801 |
| Repeat customer rate (%) | 3.00 |
| Average review score | 4.16 |
| Reviewed orders | 95,832 |
| Mean delivery days | 12.56 |
| Late delivery rate (%) | 6.77 |
| Delivery-eligible orders | 96,470 |

## Business findings

- The highest merchandise GMV within the core window occurred in 2017-11: BRL 987,765.37. This is descriptive, not a forecast.
- Leading category: **health_beauty**, accounting for 9.33% of delivered merchandise GMV.
- The top ten sellers account for 13.27% of merchandise GMV; assess concentration before making seller decisions.
- 3.00% of observed purchasing customers placed multiple eligible orders. This is not a churn rate.
- Late: mean review score 2.27, based on 6,381 reviewed orders.
- On time: mean review score 4.29, based on 89,443 reviewed orders.
- Among states with at least 100 eligible orders, AL has the highest late-delivery rate (21.41%). Investigate routes, volume and carrier availability.
- Largest recorded payment method by value: credit_card (78.46% of eligible payment value).

## Data quality

| Check | Value |
| --- | ---: |
| category_translation_raw | 71 |
| customers_raw | 99,441 |
| delivered_without_items | 0 |
| delivered_without_valid_delivery_time | 8 |
| geolocation_raw | 1,000,163 |
| items_raw | 112,650 |
| orders_fact | 99,441 |
| orders_raw | 99,441 |
| orders_with_multiple_reviews | 547 |
| orders_without_items | 775 |
| orders_without_payment | 1 |
| orders_without_review | 768 |
| payments_raw | 103,886 |
| products_raw | 32,951 |
| products_without_category | 610 |
| repeated_review_ids | 814 |
| reviews_raw | 99,224 |
| sales_orders_payment_gap_over_1_brl | 246 |
| sales_without_zip_centroid | 264 |
| sellers_raw | 3,095 |
| unique_customer_ids | 96,096 |

## Customer retention and operations

- Inspect cohort retention rather than interpreting one-time customers as churned. Later cohort cells are omitted when not observable.
- Review RFM segment sizes and purchase history before targeting customer campaigns.
- Investigate late delivery and low ratings together; the relationship does not establish causality.
- GMV excludes freight and is not company revenue, net sales or profit. Costs, margins and marketing spend are unavailable.
- Core monthly trends and cohort analysis use January 2017–August 2018; all-time KPIs include the full observed dataset. RFM uses purchases before 1 September 2018.

## Output files

See CSV reports and charts in this directory. See docs/METRICS.md for definitions.
