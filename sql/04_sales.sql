-- GMV is merchandise line value, excluding freight; not recognised revenue or profit.
CREATE VIEW olist_analytics.executive_kpis AS
WITH customer_counts AS (
  SELECT customer_unique_id,COUNT(*) AS orders FROM olist_analytics.sales_orders GROUP BY 1
)
SELECT COUNT(*) AS delivered_orders, COUNT(DISTINCT customer_unique_id) AS customers,
       SUM(item_count) AS items, SUM(merchandise_gmv) AS gmv_brl,
       SUM(freight_value) AS freight_brl, SUM(payment_value) AS recorded_payments_brl,
       ROUND(AVG(merchandise_gmv),2) AS aov_brl,
       (SELECT COUNT(*) FROM customer_counts WHERE orders>1) AS repeat_customers,
       ROUND(100.0*(SELECT COUNT(*) FROM customer_counts WHERE orders>1)/NULLIF(COUNT(DISTINCT customer_unique_id),0),2) AS repeat_customer_pct,
       ROUND(AVG(review_score),2) AS mean_review_score,
       COUNT(review_score) AS reviewed_orders,
       ROUND(AVG(delivery_days),2) AS mean_delivery_days,
       COUNT(is_late) AS delivery_eligible_orders,
       ROUND(100.0*COUNT(*) FILTER(WHERE is_late)/NULLIF(COUNT(is_late),0),2) AS late_delivery_pct
FROM olist_analytics.sales_orders;

CREATE VIEW olist_analytics.monthly_sales AS
WITH months AS (
  SELECT GENERATE_SERIES(MIN(purchase_month),MAX(purchase_month),INTERVAL '1 month')::date AS month
  FROM olist_analytics.order_fact
), first_purchase AS (
  SELECT customer_unique_id, MIN(purchase_month) AS first_month FROM olist_analytics.sales_orders GROUP BY 1
), monthly AS (
  SELECT o.purchase_month AS month, COUNT(*) AS orders, COUNT(DISTINCT o.customer_unique_id) AS customers,
         COUNT(DISTINCT o.customer_unique_id) FILTER(WHERE f.first_month=o.purchase_month) AS new_customers,
         COUNT(DISTINCT o.customer_unique_id) FILTER(WHERE f.first_month<o.purchase_month) AS returning_customers,
         SUM(o.merchandise_gmv) AS gmv_brl, AVG(o.merchandise_gmv) AS aov_brl
  FROM olist_analytics.sales_orders o JOIN first_purchase f USING(customer_unique_id) GROUP BY 1
), filled AS (
  SELECT m.month, COALESCE(s.orders,0) AS orders, COALESCE(s.customers,0) AS customers,
         COALESCE(s.new_customers,0) AS new_customers, COALESCE(s.returning_customers,0) AS returning_customers,
         COALESCE(s.gmv_brl,0) AS gmv_brl, ROUND(s.aov_brl,2) AS aov_brl,
         m.month >= st.cohort_start AND m.month < st.as_of_date AS core_month
  FROM months m LEFT JOIN monthly s USING(month) CROSS JOIN olist_analytics.settings st
), lagged AS (SELECT *, LAG(gmv_brl) OVER(ORDER BY month) AS prior_gmv, LAG(core_month) OVER(ORDER BY month) AS prior_core FROM filled)
SELECT month,orders,customers,new_customers,returning_customers,gmv_brl,aov_brl,core_month,
       CASE WHEN core_month AND prior_core THEN ROUND(100*(gmv_brl-prior_gmv)/NULLIF(prior_gmv,0),2) END AS mom_gmv_pct
FROM lagged;
CREATE VIEW olist_analytics.order_status AS
SELECT order_status,COUNT(*) AS orders,ROUND(100.0*COUNT(*)/SUM(COUNT(*)) OVER(),2) AS order_pct
FROM olist_analytics.order_fact GROUP BY 1;
