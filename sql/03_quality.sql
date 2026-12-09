CREATE VIEW olist_analytics.data_quality AS
SELECT 'orders_raw' AS check_name, COUNT(*) AS value FROM olist_raw.orders
UNION ALL SELECT 'orders_fact',COUNT(*) FROM olist_analytics.order_fact
UNION ALL SELECT 'customers_raw',COUNT(*) FROM olist_raw.customers
UNION ALL SELECT 'unique_customer_ids',COUNT(DISTINCT customer_unique_id) FROM olist_raw.customers
UNION ALL SELECT 'items_raw',COUNT(*) FROM olist_raw.items
UNION ALL SELECT 'payments_raw',COUNT(*) FROM olist_raw.payments
UNION ALL SELECT 'reviews_raw',COUNT(*) FROM olist_raw.reviews
UNION ALL SELECT 'products_raw',COUNT(*) FROM olist_raw.products
UNION ALL SELECT 'sellers_raw',COUNT(*) FROM olist_raw.sellers
UNION ALL SELECT 'geolocation_raw',COUNT(*) FROM olist_raw.geolocation
UNION ALL SELECT 'category_translation_raw',COUNT(*) FROM olist_raw.category_translation
UNION ALL SELECT 'repeated_review_ids',COUNT(*)-COUNT(DISTINCT review_id) FROM olist_raw.reviews
UNION ALL SELECT 'orders_with_multiple_reviews',COUNT(*) FROM (SELECT order_id FROM olist_raw.reviews GROUP BY 1 HAVING COUNT(*)>1) r
UNION ALL SELECT 'orders_without_items',COUNT(*) FROM olist_analytics.order_fact WHERE item_count=0
UNION ALL SELECT 'orders_without_payment',COUNT(*) FROM olist_analytics.order_fact WHERE payment_rows=0
UNION ALL SELECT 'orders_without_review',COUNT(*) FROM olist_analytics.order_fact WHERE review_score IS NULL
UNION ALL SELECT 'delivered_without_valid_delivery_time',COUNT(*) FROM olist_analytics.order_fact WHERE order_status='delivered' AND delivery_days IS NULL
UNION ALL SELECT 'delivered_without_items',COUNT(*) FROM olist_analytics.order_fact WHERE order_status='delivered' AND item_count=0
UNION ALL SELECT 'products_without_category',COUNT(*) FROM olist_raw.products WHERE product_category_name IS NULL
UNION ALL SELECT 'sales_without_zip_centroid',COUNT(*) FROM olist_analytics.sales_orders o LEFT JOIN olist_analytics.zip_centroids z ON o.zip_prefix=z.zip_prefix AND o.customer_state=z.state WHERE z.zip_prefix IS NULL
UNION ALL SELECT 'sales_orders_payment_gap_over_1_brl',COUNT(*) FROM olist_analytics.sales_orders WHERE payment_value IS NOT NULL AND ABS(payment_value-merchandise_gmv-freight_value)>1;
