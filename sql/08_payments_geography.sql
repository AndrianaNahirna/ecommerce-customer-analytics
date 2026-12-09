-- One order may use several payment methods. Counts across methods are not additive.
CREATE VIEW olist_analytics.payment_methods AS
SELECT p.payment_type,COUNT(*) AS payment_records,COUNT(DISTINCT p.order_id) AS orders,
       SUM(p.payment_value) AS payment_brl,
       ROUND(100*SUM(p.payment_value)/NULLIF(SUM(SUM(p.payment_value)) OVER(),0),2) AS payment_share_pct
FROM olist_raw.payments p JOIN olist_analytics.sales_orders o USING(order_id) GROUP BY 1;
CREATE VIEW olist_analytics.credit_installments AS
SELECT p.payment_installments,COUNT(*) AS payment_records,COUNT(DISTINCT p.order_id) AS orders,
       SUM(p.payment_value) AS payment_brl,ROUND(AVG(p.payment_value),2) AS avg_payment_brl
FROM olist_raw.payments p JOIN olist_analytics.sales_orders o USING(order_id)
WHERE p.payment_type='credit_card' GROUP BY 1;
CREATE VIEW olist_analytics.state_performance AS
SELECT customer_state,COUNT(*) AS orders,COUNT(DISTINCT customer_unique_id) AS customers,
       SUM(merchandise_gmv) AS gmv_brl,ROUND(AVG(merchandise_gmv),2) AS aov_brl,
       ROUND(100*SUM(merchandise_gmv)/NULLIF(SUM(SUM(merchandise_gmv)) OVER(),0),2) AS gmv_share_pct
FROM olist_analytics.sales_orders GROUP BY 1;
CREATE VIEW olist_analytics.geo_sales AS
SELECT o.customer_state,o.zip_prefix,z.latitude,z.longitude,COUNT(*) AS orders,SUM(o.merchandise_gmv) AS gmv_brl
FROM olist_analytics.sales_orders o JOIN olist_analytics.zip_centroids z ON o.zip_prefix=z.zip_prefix AND o.customer_state=z.state
GROUP BY 1,2,3,4 HAVING COUNT(*)>=10;
