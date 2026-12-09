CREATE VIEW olist_analytics.category_performance AS
SELECT category,COUNT(*) AS items,COUNT(DISTINCT order_id) AS orders,
       COUNT(DISTINCT product_id) AS products,SUM(price) AS gmv_brl,
       SUM(freight_value) AS freight_brl,ROUND(AVG(price),2) AS mean_item_price_brl,
       ROUND(100*SUM(price)/NULLIF(SUM(SUM(price)) OVER(),0),2) AS gmv_share_pct,
       DENSE_RANK() OVER(ORDER BY SUM(price) DESC) AS gmv_rank
FROM olist_analytics.sales_items GROUP BY 1;
CREATE VIEW olist_analytics.top_products AS
WITH ranked AS (
 SELECT product_id,category,COUNT(*) AS items,COUNT(DISTINCT order_id) AS orders,SUM(price) AS gmv_brl,
        ROW_NUMBER() OVER(ORDER BY SUM(price) DESC,product_id) AS rank
 FROM olist_analytics.sales_items GROUP BY 1,2
) SELECT * FROM ranked WHERE rank<=30;
CREATE VIEW olist_analytics.seller_performance AS
SELECT i.seller_id,s.seller_state,COUNT(*) AS items,COUNT(DISTINCT i.order_id) AS orders,
       SUM(i.price) AS gmv_brl, SUM(i.freight_value) AS freight_brl,
       ROUND(100*SUM(i.price)/NULLIF(SUM(SUM(i.price)) OVER(),0),3) AS gmv_share_pct,
       ROW_NUMBER() OVER(ORDER BY SUM(i.price) DESC,i.seller_id) AS rank
FROM olist_analytics.sales_items i JOIN olist_raw.sellers s USING(seller_id) GROUP BY 1,2;
CREATE VIEW olist_analytics.seller_concentration AS
SELECT COUNT(*) AS active_sellers, SUM(gmv_brl) AS gmv_brl,
       ROUND(100*SUM(gmv_brl) FILTER(WHERE rank<=10)/NULLIF(SUM(gmv_brl),0),2) AS top_10_gmv_pct,
       ROUND(100*SUM(gmv_brl) FILTER(WHERE rank<=100)/NULLIF(SUM(gmv_brl),0),2) AS top_100_gmv_pct
FROM olist_analytics.seller_performance;
-- Cross-category baskets: count each unordered pair at most once per order.
CREATE VIEW olist_analytics.category_pairs AS
WITH basket AS (SELECT DISTINCT order_id,category FROM olist_analytics.sales_items),
pairs AS (SELECT a.category AS category_a,b.category AS category_b,COUNT(*) AS orders
 FROM basket a JOIN basket b ON a.order_id=b.order_id AND a.category<b.category GROUP BY 1,2)
SELECT *,ROUND(100.0*orders/NULLIF((SELECT COUNT(*) FROM olist_analytics.sales_orders),0),3) AS order_support_pct
FROM pairs ORDER BY orders DESC,category_a,category_b LIMIT 30;
