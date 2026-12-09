-- Run only in the dedicated project database. Rebuild is transactional in run_all.py.
DROP SCHEMA IF EXISTS olist_analytics CASCADE;
DROP SCHEMA IF EXISTS olist_raw CASCADE;
CREATE SCHEMA olist_raw;
CREATE SCHEMA olist_analytics;
CREATE TABLE olist_raw.customers (
    customer_id text PRIMARY KEY,
    customer_unique_id text NOT NULL,
    customer_zip_code_prefix text,
    customer_city text,
    customer_state text
);
CREATE TABLE olist_raw.orders (
    order_id text PRIMARY KEY,
    customer_id text NOT NULL REFERENCES olist_raw.customers(customer_id),
    order_status text NOT NULL,
    order_purchase_timestamp timestamp NOT NULL,
    order_approved_at timestamp,
    order_delivered_carrier_date timestamp,
    order_delivered_customer_date timestamp,
    order_estimated_delivery_date timestamp
);
CREATE TABLE olist_raw.products (
    product_id text PRIMARY KEY,
    product_category_name text,
    product_name_lenght numeric,
    product_description_lenght numeric,
    product_photos_qty numeric,
    product_weight_g numeric,
    product_length_cm numeric,
    product_height_cm numeric,
    product_width_cm numeric
);
CREATE TABLE olist_raw.sellers (
    seller_id text PRIMARY KEY,
    seller_zip_code_prefix text,
    seller_city text,
    seller_state text
);
CREATE TABLE olist_raw.items (
    order_id text NOT NULL REFERENCES olist_raw.orders(order_id),
    order_item_id integer NOT NULL,
    product_id text NOT NULL REFERENCES olist_raw.products(product_id),
    seller_id text NOT NULL REFERENCES olist_raw.sellers(seller_id),
    shipping_limit_date timestamp,
    price numeric(14,2) NOT NULL CHECK(price >= 0),
    freight_value numeric(14,2) NOT NULL CHECK(freight_value >= 0),
    PRIMARY KEY(order_id, order_item_id)
);
CREATE TABLE olist_raw.payments (
    order_id text NOT NULL REFERENCES olist_raw.orders(order_id),
    payment_sequential integer NOT NULL,
    payment_type text NOT NULL,
    payment_installments integer,
    payment_value numeric(14,2) NOT NULL CHECK(payment_value >= 0),
    PRIMARY KEY(order_id,payment_sequential)
);
CREATE TABLE olist_raw.reviews (
    review_id text NOT NULL,
    order_id text NOT NULL REFERENCES olist_raw.orders(order_id),
    review_score integer NOT NULL CHECK(review_score BETWEEN 1 AND 5),
    review_comment_title text,
    review_comment_message text,
    review_creation_date timestamp,
    review_answer_timestamp timestamp
);
CREATE TABLE olist_raw.geolocation (
    geolocation_zip_code_prefix text,
    geolocation_lat double precision,
    geolocation_lng double precision,
    geolocation_city text,
    geolocation_state text
);
CREATE TABLE olist_raw.category_translation (
    product_category_name text PRIMARY KEY,
    product_category_name_english text
);
