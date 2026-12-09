-- Execute selected statements in pgAdmin after run_all.py.
SELECT * FROM olist_analytics.executive_kpis;
SELECT * FROM olist_analytics.monthly_sales ORDER BY month;
SELECT * FROM olist_analytics.category_performance ORDER BY gmv_rank LIMIT 10;
SELECT * FROM olist_analytics.cohort_retention ORDER BY cohort_month,month_number;
SELECT * FROM olist_analytics.rfm_summary ORDER BY customers DESC;
SELECT * FROM olist_analytics.delivery_reviews;
SELECT * FROM olist_analytics.delivery_by_state WHERE late_eligible_orders>=100 ORDER BY late_pct DESC;
-- Compare execution plans; do not claim a speedup without measurement.
EXPLAIN (ANALYZE, BUFFERS)
SELECT customer_unique_id,COUNT(*) FROM olist_analytics.order_fact
WHERE purchase_date >= DATE '2018-01-01' AND order_status='delivered'
GROUP BY customer_unique_id;
