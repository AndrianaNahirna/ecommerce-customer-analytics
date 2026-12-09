-- Delivery eligibility excludes missing or impossible delivery timestamps.
CREATE VIEW olist_analytics.delivery_by_state AS
SELECT customer_state,COUNT(*) AS delivered_orders,COUNT(delivery_days) AS valid_delivery_orders,
       COUNT(is_late) AS late_eligible_orders,COUNT(*) FILTER(WHERE is_late) AS late_orders,
       ROUND(100.0*COUNT(*) FILTER(WHERE is_late)/NULLIF(COUNT(is_late),0),2) AS late_pct,
       ROUND(AVG(delivery_days),2) AS mean_delivery_days,
       ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP(ORDER BY delivery_days)::numeric,2) AS median_delivery_days,
       ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP(ORDER BY delivery_days)::numeric,2) AS p90_delivery_days
FROM olist_analytics.sales_orders GROUP BY 1;
CREATE VIEW olist_analytics.delivery_reviews AS
SELECT CASE WHEN is_late THEN 'Late' ELSE 'On time' END AS delivery_group,
       COUNT(*) AS eligible_orders,COUNT(review_score) AS reviewed_orders,
       ROUND(AVG(review_score),2) AS mean_review_score,
       ROUND(100.0*COUNT(*) FILTER(WHERE review_score<=2)/NULLIF(COUNT(review_score),0),2) AS low_review_pct
FROM olist_analytics.sales_orders WHERE is_late IS NOT NULL GROUP BY 1;
CREATE VIEW olist_analytics.review_distribution AS
SELECT review_score,COUNT(*) AS reviewed_orders FROM olist_analytics.sales_orders WHERE review_score IS NOT NULL GROUP BY 1;
CREATE VIEW olist_analytics.seller_routes AS
WITH routes AS (SELECT DISTINCT i.order_id,s.seller_state,o.customer_state,o.is_late,o.delivery_days
FROM olist_analytics.sales_items i JOIN olist_raw.sellers s USING(seller_id)
JOIN olist_analytics.sales_orders o USING(order_id))
SELECT seller_state,customer_state,COUNT(*) AS orders,COUNT(is_late) AS eligible_orders,
       ROUND(100.0*COUNT(*) FILTER(WHERE is_late)/NULLIF(COUNT(is_late),0),2) AS late_pct,
       ROUND(AVG(delivery_days),2) AS mean_delivery_days
FROM routes GROUP BY 1,2 HAVING COUNT(is_late)>=30;
-- Route results describe order-level delivery, not individual seller shipment times.
