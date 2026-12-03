--1. Wie haben sich die Bestellungen, der Umsatz und der durchschnittliche Rechnungsbetrag in den Jahren 2024–2025 entwickelt? Gibt es saisonale Schwankungen?
WITH dedup AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    IF(d.distance_km = 0, NULL, d.distance_km) AS distance_km,
    IF(d.delivery_time_min < 0 OR d.delivery_time_min > 300, NULL, d.delivery_time_min) AS delivery_time_min,
    IF(d.status = 'delivered',
       d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah),
       0) AS platform_revenue,
    IF(d.delivery_time_min IS NULL OR d.delivery_time_min < 0 OR d.delivery_time_min > 300,
       NULL,
       d.delivery_time_min > d.promised_time_min) AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),
monthly AS (
  SELECT
    DATE_TRUNC(order_date, MONTH) AS month,
    COUNT(*) AS total_orders,
    COUNTIF(status = 'delivered') AS delivered_orders,
    ROUND(SUM(IF(status = 'delivered', total_uah, 0)), 2) AS gmv_uah,
    ROUND(SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                      COUNTIF(status = 'delivered')), 2) AS avg_check_uah,
    ROUND(SUM(platform_revenue), 2) AS service_revenue_uah
  FROM orders_clean
  GROUP BY month
)
SELECT
  month,
  total_orders,
  delivered_orders,
  gmv_uah,
  avg_check_uah,
  service_revenue_uah,
  ROUND(SAFE_DIVIDE(gmv_uah - LAG(gmv_uah, 1) OVER (ORDER BY month),
                    LAG(gmv_uah, 1) OVER (ORDER BY month)) * 100, 2) AS gmv_mom_pct,
  ROUND(SAFE_DIVIDE(gmv_uah - LAG(gmv_uah, 12) OVER (ORDER BY month),
                    LAG(gmv_uah, 12) OVER (ORDER BY month)) * 100, 2) AS gmv_yoy_pct,
  ROUND(SAFE_DIVIDE(total_orders - LAG(total_orders, 12) OVER (ORDER BY month),
                    LAG(total_orders, 12) OVER (ORDER BY month)) * 100, 2) AS orders_yoy_pct
FROM monthly
ORDER BY month;
-- Im Jahr 2025 stiegen die Bestellungen im Vergleich zu 2024 um 60,23 % (21.111 → 33.827), der GMV um 60,82 % (≈12,12 → ≈19,49 Mio. UAH) und die Einnahmen des Dienstes um 60,95 %, während der durchschnittliche Bestellwert nahezu unverändert blieb (600,46 → 599,66 UAH); die saisonalen Schwankungen waren in diesen zwei Jahren nicht vom Wachstum zu trennen (der stärkste monatliche Rückgang war im April 2025 mit −11,21 %).



--2. Welche Städte, Küchen und Restaurants bringen dem Service die meisten Einnahmen?
WITH dedup AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    IF(d.distance_km = 0, NULL, d.distance_km) AS distance_km,
    IF(d.delivery_time_min < 0 OR d.delivery_time_min > 300, NULL, d.delivery_time_min) AS delivery_time_min,
    IF(d.status = 'delivered',
       d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah),
       0) AS platform_revenue,
    IF(d.delivery_time_min IS NULL OR d.delivery_time_min < 0 OR d.delivery_time_min > 300,
       NULL,
       d.delivery_time_min > d.promised_time_min) AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),
base AS (
  SELECT
    r.city,
    r.cuisine,
    r.restaurant_id,
    r.restaurant_name,
    o.total_uah,
    o.platform_revenue
  FROM orders_clean AS o
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
  WHERE o.status = 'delivered'
),
combined AS (
  SELECT 'city' AS dimension, city AS name,
         COUNT(*) AS delivered_orders,
         SUM(total_uah) AS gmv_uah,
         SUM(platform_revenue) AS service_revenue_uah
  FROM base
  GROUP BY city
  UNION ALL
  SELECT 'cuisine', cuisine, COUNT(*), SUM(total_uah), SUM(platform_revenue)
  FROM base
  GROUP BY cuisine
  HAVING COUNT(*) > 1000
  UNION ALL
  SELECT 'restaurant', CONCAT(restaurant_name, ' (', city, ')'),
         COUNT(*), SUM(total_uah), SUM(platform_revenue)
  FROM base
  GROUP BY restaurant_id, restaurant_name, city
),
ranked AS (
  SELECT
    *,
    RANK() OVER (PARTITION BY dimension ORDER BY service_revenue_uah DESC) AS rank_by_service_revenue
  FROM combined
)
SELECT
  dimension,
  rank_by_service_revenue,
  name,
  delivered_orders,
  ROUND(gmv_uah, 2) AS gmv_uah,
  ROUND(service_revenue_uah, 2) AS service_revenue_uah,
  ROUND(SAFE_DIVIDE(gmv_uah, delivered_orders), 2) AS avg_check_uah
FROM ranked
WHERE dimension IN ('city', 'cuisine') OR rank_by_service_revenue <= 10
ORDER BY dimension, rank_by_service_revenue;
-- Den größten Umsatzanteil erzielen Kiew (≈2,74 Mio. UAH Serviceumsatz bei einem GMV von ≈12,75 Mio.) und Pizza unter den Küchen (≈1,504 Mio. UAH, fast gleichauf mit Sushi, das den höchsten GMV von ≈7,68 Mio. erzielt), während Restaurants nicht dominieren: 80 % des GMV werden von 103 der 186 Restaurants erwirtschaftet.


--3.Was beeinflusst die Lieferzeit und den Anteil der Verspätungen: Entfernung, Wetter, Uhrzeit, Transportmittel des Kuriers?
WITH dedup AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    IF(d.distance_km = 0, NULL, d.distance_km) AS distance_km,
    IF(d.delivery_time_min < 0 OR d.delivery_time_min > 300, NULL, d.delivery_time_min) AS delivery_time_min,
    IF(d.status = 'delivered',
       d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah),
       0) AS platform_revenue,
    IF(d.delivery_time_min IS NULL OR d.delivery_time_min < 0 OR d.delivery_time_min > 300,
       NULL,
       d.delivery_time_min > d.promised_time_min) AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),
base AS (
  SELECT
    r.city,
    r.cuisine,
    r.restaurant_id,
    r.restaurant_name,
    o.total_uah,
    o.platform_revenue
  FROM orders_clean AS o
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
  WHERE o.status = 'delivered'
),
combined AS (
  SELECT 'city' AS dimension, city AS name,
         COUNT(*) AS delivered_orders,
         SUM(total_uah) AS gmv_uah,
         SUM(platform_revenue) AS service_revenue_uah
  FROM base
  GROUP BY city
  UNION ALL
  SELECT 'cuisine', cuisine, COUNT(*), SUM(total_uah), SUM(platform_revenue)
  FROM base
  GROUP BY cuisine
  HAVING COUNT(*) > 1000
  UNION ALL
  SELECT 'restaurant', CONCAT(restaurant_name, ' (', city, ')'),
         COUNT(*), SUM(total_uah), SUM(platform_revenue)
  FROM base
  GROUP BY restaurant_id, restaurant_name, city
),
ranked AS (
  SELECT
    *,
    RANK() OVER (PARTITION BY dimension ORDER BY service_revenue_uah DESC) AS rank_by_service_revenue
  FROM combined
)
SELECT
  dimension,
  rank_by_service_revenue,
  name,
  delivered_orders,
  ROUND(gmv_uah, 2) AS gmv_uah,
  ROUND(service_revenue_uah, 2) AS service_revenue_uah,
  ROUND(SAFE_DIVIDE(gmv_uah, delivered_orders), 2) AS avg_check_uah
FROM ranked
WHERE dimension IN ('city', 'cuisine') OR rank_by_service_revenue <= 10
ORDER BY dimension, rank_by_service_revenue;
-- Die Dauer wird am stärksten von der Entfernung beeinflusst (53,81 Minuten bei 6+ km gegenüber 30,96 Minuten bei 0–2 km), der Anteil der Verspätungen hingegen von der Uhrzeit (≈38–39 % in den Stoßzeiten von 12–13 und 18–20 Uhr gegenüber ≈18–21 % zu anderen Zeiten), und bei 71,74 % der Bestellungen kommen die Radfahrer bei Schnee zu spät.


--4. Inwiefern hängen Verspätungen und das Wetter mit den Bewertungen der Kunden und Stornierungen zusammen?
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY order_id
      ORDER BY order_datetime
    ) AS rn
  FROM `my-final-project-515710.final.orders`
),

orders_clean AS (
  SELECT *
  FROM dedup
  WHERE rn = 1
),

base AS (
  SELECT
    o.order_id,
    o.status,
    o.customer_rating,
    o.delivery_time_min,
    o.promised_time_min,
    o.cancel_reason,
    COALESCE(w.condition, 'no_weather') AS weather_condition
  FROM orders_clean AS o
  LEFT JOIN `my-final-project-515710.final.restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
  LEFT JOIN `my-final-project-515710.final.weather_daily` AS w
    ON r.city = w.city
    AND DATE(o.order_datetime) = w.date
),

rating_groups AS (
  SELECT
    CASE
      WHEN delivery_time_min <= promised_time_min
        THEN 'On time'
      WHEN delivery_time_min - promised_time_min <= 10
        THEN 'Late by 1–10 min'
      WHEN delivery_time_min - promised_time_min <= 20
        THEN 'Late by 11–20 min'
      ELSE 'Late by more than 20 min'
    END AS category,
    COUNTIF(customer_rating IS NOT NULL) AS rated_orders,
    AVG(customer_rating) AS avg_rating
  FROM base
  WHERE status = 'delivered'
    AND delivery_time_min IS NOT NULL
    AND promised_time_min IS NOT NULL
  GROUP BY category
),

weather_cancellations AS (
  SELECT
    weather_condition AS category,
    COUNT(*) AS total_orders,
    COUNTIF(status = 'cancelled') AS cancelled_orders,
    SAFE_DIVIDE(
      COUNTIF(status = 'cancelled'),
      COUNT(*)
    ) * 100 AS cancellation_rate_pct
  FROM base
  GROUP BY weather_condition
),

cancellation_reasons AS (
  SELECT
    cancel_reason AS category,
    COUNT(*) AS cancelled_orders
  FROM base
  WHERE status = 'cancelled'
    AND cancel_reason IS NOT NULL
  GROUP BY cancel_reason
)

SELECT
  'Rating by delivery timeliness' AS section,
  category,
  rated_orders AS orders_count,
  ROUND(avg_rating, 2) AS avg_rating,
  CAST(NULL AS FLOAT64) AS cancellation_rate_pct
FROM rating_groups

UNION ALL

SELECT
  'Cancellations by weather' AS section,
  category,
  total_orders AS orders_count,
  CAST(NULL AS FLOAT64) AS avg_rating,
  ROUND(cancellation_rate_pct, 2) AS cancellation_rate_pct
FROM weather_cancellations

UNION ALL

SELECT
  'Cancellation reasons' AS section,
  category,
  cancelled_orders AS orders_count,
  CAST(NULL AS FLOAT64) AS avg_rating,
  CAST(NULL AS FLOAT64) AS cancellation_rate_pct
FROM cancellation_reasons

ORDER BY section, orders_count DESC;
-- Die durchschnittliche Kundenbewertung sinkt von 4,51 bei pünktlicher Lieferung auf 2,62 bei einer Verspätung von mehr als 20 Minuten.
-- Der höchste Anteil an Stornierungen ist bei Schneefall zu verzeichnen – 6,49 %.
-- Der am häufigsten angegebene Grund für eine Stornierung ist „customer_changed_mind“ (918 Bestellungen), gefolgt von „long_wait“ (653 Bestellungen).


--5. Welche Akquisitionskanäle bringen die wertvollsten Kunden, und wie viel kostet ein Kunde?
WITH dedup AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    IF(d.distance_km = 0, NULL, d.distance_km) AS distance_km,
    IF(d.delivery_time_min < 0 OR d.delivery_time_min > 300, NULL, d.delivery_time_min) AS delivery_time_min,
    IF(d.status = 'delivered',
       d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah),
       0) AS platform_revenue,
    IF(d.delivery_time_min IS NULL OR d.delivery_time_min < 0 OR d.delivery_time_min > 300,
       NULL,
       d.delivery_time_min > d.promised_time_min) AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),
customers_dedup AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date) AS rn
  FROM `my-final-project-515710.final.customers`
  WHERE customer_id IS NOT NULL
),
customers_clean AS (
  SELECT
    * EXCEPT (rn, acquisition_channel),
    LOWER(TRIM(acquisition_channel)) AS acquisition_channel
  FROM customers_dedup
  WHERE rn = 1
),
channel_metrics AS (
  SELECT
    c.acquisition_channel,
    COUNT(DISTINCT c.customer_id) AS customers_count,
    ROUND(SAFE_DIVIDE(
      COUNT(DISTINCT IF(o.status = 'delivered', o.order_id, NULL)),
      COUNT(DISTINCT c.customer_id)), 2) AS orders_per_customer,
    ROUND(SAFE_DIVIDE(
      SUM(IF(o.status = 'delivered', o.total_uah, 0)),
      COUNT(DISTINCT c.customer_id)), 2) AS gmv_per_customer_uah,
    ROUND(SAFE_DIVIDE(
      SUM(IF(o.status = 'delivered', o.platform_revenue, 0)),
      COUNT(DISTINCT c.customer_id)), 2) AS service_revenue_per_customer_uah
  FROM customers_clean AS c
  LEFT JOIN orders_clean AS o
    ON c.customer_id = o.customer_id
  GROUP BY c.acquisition_channel
),
new_customers AS (
  SELECT
    acquisition_channel,
    COUNT(DISTINCT customer_id) AS new_customers_2024_2025
  FROM customers_clean
  WHERE signup_date BETWEEN DATE '2024-01-01' AND DATE '2025-12-31'
  GROUP BY acquisition_channel
),
marketing_costs AS (
  SELECT
    LOWER(TRIM(channel)) AS acquisition_channel,
    SUM(spend_uah) AS marketing_spend_uah
  FROM `my-final-project-515710.final.marketing_spend`
  WHERE month BETWEEN DATE '2024-01-01' AND DATE '2025-12-31'
  GROUP BY acquisition_channel
),
cac_metrics AS (
  SELECT
    n.acquisition_channel,
    n.new_customers_2024_2025,
    m.marketing_spend_uah,
    ROUND(SAFE_DIVIDE(m.marketing_spend_uah, n.new_customers_2024_2025), 2) AS cac_uah
  FROM new_customers AS n
  LEFT JOIN marketing_costs AS m
    ON n.acquisition_channel = m.acquisition_channel
)
SELECT
  cm.acquisition_channel,
  cm.customers_count,
  cm.orders_per_customer,
  cm.gmv_per_customer_uah,
  cm.service_revenue_per_customer_uah,
  cac.new_customers_2024_2025,
  ROUND(cac.marketing_spend_uah, 2) AS marketing_spend_uah,
  cac.cac_uah,
  ROUND(cm.service_revenue_per_customer_uah - cac.cac_uah, 2) AS revenue_minus_cac_uah,
  ROUND(SAFE_DIVIDE(cm.service_revenue_per_customer_uah, cac.cac_uah), 2) AS revenue_to_cac_ratio
FROM channel_metrics AS cm
LEFT JOIN cac_metrics AS cac
  ON cm.acquisition_channel = cac.acquisition_channel
ORDER BY revenue_to_cac_ratio DESC NULLS LAST;
--  Die wertvollsten Kunden stammen aus dem Referral-Programm (Umsatz von 1.590,34 UAH pro Kunde bei einem CAC von 100 UAH), während TikTok der einzige Kanal ist, der sich nicht rentiert (348,49 UAH Umsatz gegenüber einem CAC von 413,77 UAH); für Google Ads und Instagram beträgt der CAC 402,95 bzw. 365,80 UAH.


--6. Funktionieren Gutscheincodes: Führen sie zu einem höheren Einkaufswert und zu Wiederholungskäufen?
WITH orders_deduplicated AS (
  SELECT *
  FROM `my-final-project-515710.final.orders`
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY order_id
    ORDER BY order_datetime
  ) = 1
)

SELECT
  COALESCE(o.promo_code, 'no_promo') AS promo_code,
  COUNT(*) AS delivered_orders,
  COUNT(DISTINCT o.customer_id) AS unique_customers,
  ROUND(AVG(o.subtotal_uah), 2) AS avg_subtotal_uah,
  ROUND(SUM(ABS(o.discount_uah)), 2) AS total_discount_uah,
  ROUND(
    SUM(
      o.subtotal_uah * r.commission_rate
      + o.delivery_fee_uah
      - ABS(o.discount_uah)
    ),
    2
  ) AS service_revenue_uah
FROM orders_deduplicated AS o
JOIN `my-final-project-515710.final.restaurants` AS r
  ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'delivered'
GROUP BY promo_code
ORDER BY service_revenue_uah DESC;
-- Unter den Promo-Codes bringt FREEDEL dem Dienst den höchsten Umsatz (388.719 UAH), während WELCOME20 die meisten ausgelieferten Bestellungen verzeichnet (3.476), jedoch nur einen Umsatz von 143.456 UAH erzielt.

--7.Sollte ein neuer Checkout für alle Nutzer eingeführt werden (A/B-Test)?
WITH overall AS (
  SELECT
    test_group,
    'All devices' AS device_os,
    COUNT(*) AS sessions,
    ROUND(SAFE_DIVIDE(SUM(converted), COUNT(*)) * 100, 2)
      AS conversion_rate_pct,
    ROUND(AVG(order_value_uah), 2) AS avg_order_value,
    APPROX_QUANTILES(checkout_time_sec, 100)[OFFSET(50)]
      AS median_checkout_sec
  FROM `my-final-project-515710.final.ab_test_sessions`
  GROUP BY test_group
),

by_device AS (
  SELECT
    test_group,
    device_os,
    COUNT(*) AS sessions,
    ROUND(SAFE_DIVIDE(SUM(converted), COUNT(*)) * 100, 2)
      AS conversion_rate_pct,
    ROUND(AVG(order_value_uah), 2) AS avg_order_value,
    APPROX_QUANTILES(checkout_time_sec, 100)[OFFSET(50)]
      AS median_checkout_sec
  FROM `my-final-project-515710.final.ab_test_sessions`
  GROUP BY test_group, device_os
)

SELECT * FROM overall
UNION ALL
SELECT * FROM by_device
ORDER BY device_os, test_group;
-- Die Maßnahme steigerte die Konversionsrate von 11,20 % auf 12,42 % (+1,22 Prozentpunkte) und verkürzte die mediane Checkout-Dauer um 13 Sekunden – von 83 auf 70 Sekunden.
