-- Use persistent customer_unique_id, not customer_id (order-level surrogate).
CREATE VIEW olist_analytics.customer_frequency AS
WITH counts AS (SELECT customer_unique_id,COUNT(*) AS order_count FROM olist_analytics.sales_orders GROUP BY 1)
SELECT order_count, COUNT(*) AS customers FROM counts GROUP BY 1;

-- RFM as of 1 September 2018, including earlier delivered purchases.
-- Percent-rank keeps ties in the same score, important when frequency is usually one.
CREATE VIEW olist_analytics.rfm_customers AS
WITH rfm AS (
  SELECT o.customer_unique_id, s.as_of_date-MAX(o.purchase_date) AS recency_days,
         COUNT(*) AS frequency, SUM(o.merchandise_gmv) AS monetary_brl
  FROM olist_analytics.sales_orders o CROSS JOIN olist_analytics.settings s
  WHERE o.purchase_date<s.as_of_date GROUP BY 1,s.as_of_date
), scores AS (
  SELECT *, 1+FLOOR(4*PERCENT_RANK() OVER(ORDER BY recency_days DESC))::int AS r_score,
            1+FLOOR(4*PERCENT_RANK() OVER(ORDER BY frequency))::int AS f_score,
            1+FLOOR(4*PERCENT_RANK() OVER(ORDER BY monetary_brl))::int AS m_score
  FROM rfm
)
SELECT *, CASE WHEN r_score>=4 AND frequency>=2 AND m_score>=4 THEN 'Champions'
               WHEN r_score>=3 AND frequency>=2 THEN 'Active repeat'
               WHEN r_score>=4 AND frequency=1 THEN 'Recent one-time'
               WHEN r_score<=2 AND frequency>=2 THEN 'Dormant repeat'
               WHEN r_score<=2 AND m_score>=4 THEN 'Dormant high spend'
               ELSE 'Other' END AS segment
FROM scores;
CREATE VIEW olist_analytics.rfm_summary AS
SELECT segment,COUNT(*) AS customers, ROUND(AVG(recency_days),1) AS avg_recency_days,
       ROUND(AVG(frequency),2) AS avg_orders, SUM(monetary_brl) AS gmv_brl,
       ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER(),2) AS customer_pct
FROM olist_analytics.rfm_customers GROUP BY 1;

-- First observed delivered purchase defines cohort; count unique active customers per month.
-- Generate observable months including zero activity; omit right-censored cells.
CREATE VIEW olist_analytics.cohort_retention AS
WITH firsts AS (
 SELECT customer_unique_id,MIN(purchase_month) AS cohort_month FROM olist_analytics.sales_orders GROUP BY 1
), cohorts AS (
 SELECT f.cohort_month,COUNT(*) AS cohort_size FROM firsts f CROSS JOIN olist_analytics.settings s
 WHERE f.cohort_month>=s.cohort_start AND f.cohort_month<s.as_of_date GROUP BY 1
), activity AS (
 SELECT f.cohort_month,o.purchase_month,COUNT(DISTINCT o.customer_unique_id) AS active_customers
 FROM olist_analytics.sales_orders o JOIN firsts f USING(customer_unique_id)
 GROUP BY 1,2
), grid AS (
 SELECT c.cohort_month,c.cohort_size,g.activity_month::date AS activity_month
 FROM cohorts c CROSS JOIN olist_analytics.settings s
 CROSS JOIN LATERAL GENERATE_SERIES(c.cohort_month,s.as_of_date-INTERVAL '1 month',INTERVAL '1 month') g(activity_month)
)
SELECT g.cohort_month,g.cohort_size,g.activity_month,
       ((EXTRACT(YEAR FROM g.activity_month)-EXTRACT(YEAR FROM g.cohort_month))*12+
        EXTRACT(MONTH FROM g.activity_month)-EXTRACT(MONTH FROM g.cohort_month))::int AS month_number,
       COALESCE(a.active_customers,0) AS active_customers,
       ROUND(100.0*COALESCE(a.active_customers,0)/g.cohort_size,2) AS retention_pct
FROM grid g LEFT JOIN activity a ON g.cohort_month=a.cohort_month AND g.activity_month=a.purchase_month;
