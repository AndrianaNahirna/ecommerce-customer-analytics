-- Review IDs are not unique. Preserve source rows; choose one latest score per order.
CREATE INDEX ON olist_raw.orders (customer_id);
CREATE INDEX ON olist_raw.orders (order_purchase_timestamp);
CREATE INDEX ON olist_raw.items (product_id);
CREATE INDEX ON olist_raw.items (seller_id);
CREATE INDEX ON olist_raw.reviews (order_id);
CREATE INDEX ON olist_raw.customers (customer_unique_id);

CREATE VIEW olist_analytics.category_lookup AS
SELECT p.product_id, COALESCE(t.product_category_name_english,
    p.product_category_name, 'Unknown') AS category
FROM olist_raw.products p
LEFT JOIN olist_raw.category_translation t USING (product_category_name);

-- Aggregate each one-to-many relation BEFORE joining to orders.
CREATE MATERIALIZED VIEW olist_analytics.order_fact AS
WITH item_totals AS (
    SELECT order_id, COUNT(*) AS item_count, SUM(price) AS merchandise_gmv,
           SUM(freight_value) AS freight_value
    FROM olist_raw.items GROUP BY order_id
), payment_totals AS (
    SELECT order_id, SUM(payment_value) AS payment_value, COUNT(*) AS payment_rows
    FROM olist_raw.payments GROUP BY order_id
), latest_review AS (
    SELECT DISTINCT ON (order_id) order_id, review_score
    FROM olist_raw.reviews
    ORDER BY order_id, review_answer_timestamp DESC NULLS LAST,
             review_creation_date DESC NULLS LAST, review_id, review_score DESC
)
SELECT o.order_id, c.customer_unique_id, c.customer_state, c.customer_city,
       LPAD(c.customer_zip_code_prefix,5,'0') AS zip_prefix,
       o.order_status, o.order_purchase_timestamp AS purchased_at,
       o.order_purchase_timestamp::date AS purchase_date,
       DATE_TRUNC('month',o.order_purchase_timestamp)::date AS purchase_month,
       o.order_delivered_customer_date AS delivered_at,
       o.order_estimated_delivery_date::date AS estimated_date,
       COALESCE(i.item_count,0) AS item_count,
       i.merchandise_gmv, i.freight_value, p.payment_value,
       COALESCE(p.payment_rows,0) AS payment_rows, r.review_score,
       CASE WHEN o.order_status='delivered' AND o.order_delivered_customer_date >= o.order_purchase_timestamp
            THEN EXTRACT(EPOCH FROM (o.order_delivered_customer_date-o.order_purchase_timestamp))/86400 END AS delivery_days,
       CASE WHEN o.order_status='delivered' AND o.order_delivered_customer_date >= o.order_purchase_timestamp
                 AND o.order_estimated_delivery_date IS NOT NULL
            THEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date END AS is_late
FROM olist_raw.orders o JOIN olist_raw.customers c USING (customer_id)
LEFT JOIN item_totals i USING (order_id)
LEFT JOIN payment_totals p USING (order_id)
LEFT JOIN latest_review r USING (order_id);
CREATE UNIQUE INDEX ON olist_analytics.order_fact(order_id);
CREATE INDEX ON olist_analytics.order_fact(customer_unique_id, purchase_date);

-- Commercial metrics use delivered orders with item records; payment totals are separate.
CREATE VIEW olist_analytics.sales_orders AS
SELECT * FROM olist_analytics.order_fact WHERE order_status='delivered' AND item_count>0;
CREATE MATERIALIZED VIEW olist_analytics.sales_items AS
SELECT i.order_id, i.order_item_id, i.product_id, i.seller_id, c.category,
       o.customer_unique_id, o.customer_state, o.purchase_date, o.purchase_month,
       i.price, i.freight_value
FROM olist_raw.items i JOIN olist_analytics.sales_orders o USING (order_id)
JOIN olist_analytics.category_lookup c USING (product_id);
CREATE UNIQUE INDEX ON olist_analytics.sales_items(order_id,order_item_id);
CREATE INDEX ON olist_analytics.sales_items(category);

-- ZIP prefix is not unique in the raw source. Deduplicate coordinates before any join.
CREATE MATERIALIZED VIEW olist_analytics.zip_centroids AS
SELECT LPAD(geolocation_zip_code_prefix,5,'0') AS zip_prefix,
       geolocation_state AS state, AVG(geolocation_lat) AS latitude,
       AVG(geolocation_lng) AS longitude, COUNT(*) AS coordinate_records
FROM (SELECT DISTINCT * FROM olist_raw.geolocation) g
WHERE geolocation_zip_code_prefix IS NOT NULL AND geolocation_state IS NOT NULL
  AND geolocation_lat BETWEEN -90 AND 90 AND geolocation_lng BETWEEN -180 AND 180
GROUP BY 1,2;
CREATE UNIQUE INDEX ON olist_analytics.zip_centroids(zip_prefix,state);

-- Stable main observation window for cohort/RFM analyses; all-time KPIs retain other months.
CREATE VIEW olist_analytics.settings AS
SELECT DATE '2017-01-01' AS cohort_start, DATE '2018-09-01' AS as_of_date;
ANALYZE olist_raw.orders;
ANALYZE olist_analytics.order_fact;
ANALYZE olist_analytics.sales_items;
