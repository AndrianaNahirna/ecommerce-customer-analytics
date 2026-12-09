-- A failed invariant aborts the transaction before export.
DO $$
BEGIN
 IF (SELECT COUNT(*) FROM olist_raw.orders) <> (SELECT COUNT(*) FROM olist_analytics.order_fact) THEN
  RAISE EXCEPTION 'Order fact grain mismatch'; END IF;
 IF (SELECT COUNT(*) FROM olist_analytics.sales_orders)=0 THEN RAISE EXCEPTION 'No eligible sales'; END IF;
 IF (SELECT SUM(merchandise_gmv) FROM olist_analytics.sales_orders) IS DISTINCT FROM
    (SELECT SUM(price) FROM olist_analytics.sales_items) THEN RAISE EXCEPTION 'GMV mismatch'; END IF;
 IF (SELECT SUM(item_count) FROM olist_analytics.sales_orders) <> (SELECT COUNT(*) FROM olist_analytics.sales_items) THEN
  RAISE EXCEPTION 'Item count mismatch'; END IF;
 IF (SELECT SUM(gmv_brl) FROM olist_analytics.monthly_sales) IS DISTINCT FROM
    (SELECT SUM(gmv_brl) FROM olist_analytics.category_performance) THEN RAISE EXCEPTION 'Monthly/category GMV mismatch'; END IF;
 IF (SELECT SUM(gmv_brl) FROM olist_analytics.state_performance) IS DISTINCT FROM
    (SELECT SUM(gmv_brl) FROM olist_analytics.seller_performance) THEN RAISE EXCEPTION 'State/seller GMV mismatch'; END IF;
 IF EXISTS (SELECT 1 FROM olist_analytics.cohort_retention WHERE active_customers>cohort_size OR (month_number=0 AND active_customers<>cohort_size) OR month_number<0) THEN
  RAISE EXCEPTION 'Cohort invariant failed'; END IF;
 IF EXISTS (SELECT 1 FROM olist_analytics.rfm_customers WHERE recency_days<1 OR frequency<1 OR r_score NOT BETWEEN 1 AND 5 OR f_score NOT BETWEEN 1 AND 5 OR m_score NOT BETWEEN 1 AND 5) THEN
  RAISE EXCEPTION 'Invalid RFM values'; END IF;
 IF (SELECT COUNT(*) FROM olist_analytics.rfm_customers) <> COALESCE((SELECT SUM(customers) FROM olist_analytics.rfm_summary),0) THEN
  RAISE EXCEPTION 'RFM segments do not reconcile'; END IF;
END $$;
