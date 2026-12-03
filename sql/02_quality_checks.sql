--2.3.1 Anzahl der NULL-Werte in jeder Spalte der Tabellen „orders“ und „customers“
SELECT
  COUNT(*) AS total_rows,
  COUNT(*) - COUNT(order_id)           AS order_id_nulls,
  COUNT(*) - COUNT(customer_id)        AS customer_id_nulls,
  COUNT(*) - COUNT(restaurant_id)      AS restaurant_id_nulls,
  COUNT(*) - COUNT(courier_id)         AS courier_id_nulls,
  COUNT(*) - COUNT(order_datetime)     AS order_datetime_nulls,
  COUNT(*) - COUNT(platform)           AS platform_nulls,
  COUNT(*) - COUNT(payment_method)     AS payment_method_nulls,
  COUNT(*) - COUNT(items_count)        AS items_count_nulls,
  COUNT(*) - COUNT(subtotal_uah)       AS subtotal_uah_nulls,
  COUNT(*) - COUNT(discount_uah)       AS discount_uah_nulls,
  COUNT(*) - COUNT(delivery_fee_uah)   AS delivery_fee_uah_nulls,
  COUNT(*) - COUNT(total_uah)          AS total_uah_nulls,
  COUNT(*) - COUNT(tip_uah)            AS tip_uah_nulls,
  COUNT(*) - COUNT(promo_code)         AS promo_code_nulls,
  COUNT(*) - COUNT(distance_km)        AS distance_km_nulls,
  COUNT(*) - COUNT(status)             AS status_nulls,
  COUNT(*) - COUNT(cancel_reason)      AS cancel_reason_nulls,
  COUNT(*) - COUNT(prep_time_min)      AS prep_time_min_nulls,
  COUNT(*) - COUNT(promised_time_min)  AS promised_time_min_nulls,
  COUNT(*) - COUNT(delivery_time_min)  AS delivery_time_min_nulls,
  COUNT(*) - COUNT(customer_rating)    AS customer_rating_nulls
FROM `my-final-project-515710.final.orders`;
--Die Tabellen „orders“ (55.078 Zeilen) und „customers“ wurden mithilfe von COUNT(*) – COUNT(column) auf Lücken überprüft.
--Die meisten Auslassungen sind keine Fehler: promo_code(44091 rows) - „Leer“ bedeutet eine Bestellung ohne Aktionscode; cancel_reason (52829 rows) - nicht alle geben den Grund für die Stornierung an; prep_time_min (2249 rows) und delivery_time_min (2249 rows) - die Ursache ist unbekannt; customer_rating (31447 rows) - nicht alle Kunden geben eine Bewertung ab; courier_id_nulls (344 rows) - die Ursache ist unbekannt; Diese Auslassungen können nicht als Fehler angesehen werden, daher entfernen wir sie nicht.

--2.3.2 Prüfung auf doppelte Primärschlüssel

SELECT order_id, COUNT(*) AS cnt
FROM `my-final-project-515710.final.orders`
WHERE order_id IS NOT NULL
GROUP BY order_id
HAVING COUNT(*) > 1
ORDER BY cnt DESC;

SELECT customer_id, COUNT(*) AS cnt
FROM `my-final-project-515710.final.customers`
WHERE customer_id IS NOT NULL
GROUP BY customer_id
HAVING COUNT(*) > 1
ORDER BY cnt DESC;
--Bei der Überprüfung der Schlüssel wurden Duplikate in beiden Tabellen festgestellt: In der Tabelle „orders“ kommen 140 Werte für „order_id“ jeweils zweimal vor, in der Tabelle „customers“ 25 Werte für „customer_id“, ebenfalls jeweils zweimal. Um zu entscheiden, ob die Duplikate gelöscht werden sollen, muss geprüft werden, ob es sich um vollständig identische Zeilen handelt (dann behalten wir eine) oder um Datensätze mit unterschiedlichen Daten (dann muss geklärt werden, welcher davon aktuell ist).

--2.3.3 Überprüfung der Wertebereiche: MIN und MAX
-- MIN und MAX für Datumsangaben
SELECT 'orders.order_datetime' AS column_name,
       CAST(MIN(order_datetime) AS STRING) AS min_value,
       CAST(MAX(order_datetime) AS STRING) AS max_value
FROM `my-final-project-515710.final.orders`
UNION ALL
SELECT 'customers.signup_date',
       CAST(MIN(signup_date) AS STRING),
       CAST(MAX(signup_date) AS STRING)
FROM `my-final-project-515710.final.customers`
UNION ALL
SELECT 'restaurants.partner_since',
       CAST(MIN(partner_since) AS STRING),
       CAST(MAX(partner_since) AS STRING)
FROM `my-final-project-515710.final.restaurants`
UNION ALL
SELECT 'couriers.hire_date',
       CAST(MIN(hire_date) AS STRING),
       CAST(MAX(hire_date) AS STRING)
FROM `my-final-project-515710.final.couriers`;
--Datumsbereiche: Die Bestellungen erstrecken sich über den Zeitraum vom 01.01.2024 bis zum 31.12.2025, die Kundenregistrierungen beginnen am 02.06.2023, es gibt keine Termine in der Zukunft. Zusätzlich sollte überprüft werden, ob Bestellungen vorliegen, die vor Beginn der Zusammenarbeit mit dem Restaurant getätigt wurden.

--Wertebereiche: MIN und MAX für die Summen
SELECT
  MIN(subtotal_uah)      AS min_subtotal_uah,
  MAX(subtotal_uah)      AS max_subtotal_uah,
  MIN(discount_uah)      AS min_discount_uah,
  MAX(discount_uah)      AS max_discount_uah,
  MIN(delivery_fee_uah)  AS min_delivery_fee_uah,
  MAX(delivery_fee_uah)  AS max_delivery_fee_uah,
  MIN(total_uah)         AS min_total_uah,
  MAX(total_uah)         AS max_total_uah,
  MIN(tip_uah)           AS min_tip_uah,
  MAX(tip_uah)           AS max_tip_uah
FROM `my-final-project-515710.final.orders`;
--Die Betragsbereiche sind korrekt, mit Ausnahme von „discount_uah“: Der Mindestwert beträgt -150,0, was bei einem Rabatt per Gutscheincode nicht möglich ist. Die übrigen Spalten enthalten keine Nullen im Bestellwert und keine negativen Werte.

--Wertebereiche: MIN und MAX für distance_km
SELECT
  MIN(distance_km) AS min_distance_km,
  MAX(distance_km) AS max_distance_km
FROM `my-final-project-515710.final.orders`;
--Ein Maximalwert von 392,24 km erscheint für eine innerstädtische Essenslieferung als Anomalie. Es könnte sich um einen Datenfehler oder einen Ausreißer handeln.
--Auch der Minimalwert von 0,00 muss überprüft werden: Eine Entfernung von null vom Restaurant zum Kunden ist unwahrscheinlich.

--Wertebereiche: MIN und MAX für delivery_time
SELECT
  MIN(delivery_time_min) AS min_delivery_time_min,
  MAX(delivery_time_min) AS max_delivery_time_min
FROM `my-final-project-515710.final.orders`;
-- -30 Min. ist kein gültiger Wert, die Lieferzeit darf nicht negativ sein. Dies ist ein Datenfehler. 890 Min. (ca. 14,8 Stunden) erscheint als Ausreißer bei der Essenslieferung.

--Wertebereiche: MIN und MAX für age
SELECT
  MIN(age) AS min_age,
  MAX(age) AS max_age
FROM `my-final-project-515710.final.customers`;
-- 0 ist ein unmögliches Alter für einen Kunden, der sich selbst in der App registriert hat. 150 ist ebenfalls ein unrealistisches Alter.
--Die abweichenden Werte in Aufgabe 3 erfordern eine zusätzliche Überprüfung. 


--2.3.4 Alle eindeutigen Werte für 
-- „payment_method“
SELECT
  payment_method,
  COUNT(*) AS cnt
FROM `my-final-project-515710.final.orders`
GROUP BY payment_method
ORDER BY cnt DESC;
-- „payment_method“ enthält 16 eindeutige Werte, doch tatsächlich gibt es, gemessen an der Anzahl, nur vier Zahlungsmethoden: „card“, „google_pay“, „apple_pay“ und „cash“. Der Rest sind Duplikate aufgrund unterschiedlicher Groß- und Kleinschreibung.

--customers.city
SELECT
  city,
  COUNT(*) AS cnt
FROM `my-final-project-515710.final.customers`
GROUP BY city
ORDER BY cnt DESC;
-- 18 Schreibweisen. Diese beziehen sich auf 5 Städte: Kyiv, Lviv, Odesa, Kharkiv, Dnipro. Transliterationsvarianten (Kiev, Lvov, Odessa, Kharkov, Dnepr), Abweichungen in der Groß-/Kleinschreibung und überflüssige Leerzeichen.


--2.3.5 Aufträge, für die sich kein passendes Wetter gefunden hat 
SELECT
  o.order_id,
  o.order_datetime,
  r.city,
  DATE(o.order_datetime) AS order_date,
  w.date AS weather_date
FROM `my-final-project-515710.final.orders` AS o
LEFT JOIN `my-final-project-515710.final.restaurants` AS r
  ON o.restaurant_id = r.restaurant_id
LEFT JOIN `my-final-project-515710.final.weather_daily` AS w
  ON r.city = w.city
  AND DATE(o.order_datetime) = w.date
WHERE w.date IS NULL
ORDER BY o.order_datetime;
-- Es wurden 163 Bestellungen ohne entsprechende Wetterdaten festgestellt. Die fehlenden Einträge umfassen 12 Kombinationen aus Stadt und Datum. Grund: Es fehlt ein entsprechender Eintrag in „weather_daily“ für die Stadt und das Datum der Bestellung. Vor der Analyse der Wettereinflüsse muss die Unvollständigkeit der Wetterdaten berücksichtigt werden.


--2.3.6 Überprüfung der Berechnung von „total_uah“
-- Bestellungen, bei denen „total_uah“ nicht der Formel entspricht
SELECT
  order_id,
  subtotal_uah,
  discount_uah,
  delivery_fee_uah,
  total_uah,
  ROUND(subtotal_uah - discount_uah + delivery_fee_uah, 2) AS calculated_total_uah,
  ROUND(total_uah - (subtotal_uah - discount_uah + delivery_fee_uah), 2) AS difference_uah
FROM `my-final-project-515710.final.orders`
WHERE ABS(total_uah - (subtotal_uah - discount_uah + delivery_fee_uah)) > 0.01
ORDER BY ABS(total_uah - (subtotal_uah - discount_uah + delivery_fee_uah)) DESC;

-- Anzahl der Bestellungen mit Unstimmigkeiten
SELECT COUNT(*) AS mismatched_rows
FROM `my-final-project-515710.final.orders`
WHERE ABS(total_uah - (subtotal_uah - discount_uah + delivery_fee_uah)) > 0.01;
--Es wurde überprüft, ob „total_uah“ der Formel „subtotal_uah – discount_uah + delivery_fee_uah“ entspricht. Es wurden 6 Bestellungen mit Abweichungen festgestellt (order_id: 0014312, 0041481, 0007761, 0038341, 0004127, 0033050). Bei allen sechs Bestellungen hat „discount_uah“ einen negativen Wert, während „total_uah“ der Formel mit dem Absolutwert des Rabatts entspricht, d. h., die Abweichung entsteht durch das Vorzeichen bei „discount_uah“. Bei allen übrigen Bestellungen mit ausgefüllten Feldern wird die Formel erfüllt.


-- 2.4 Erstellung einer reinen Stichprobe
-- orders_clean
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY order_id 
    ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
  ),
orders_clean AS (
  SELECT
    d.* EXCEPT(
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
  --Zahlungsart
  LOWER(TRIM(d.payment_method)) AS payment_method,
  --Korrektur des Rabattzeichens
  ABS(d.discount_uah) AS discount_uah,
  --Den falschen Abstand setzen wir auf NULL
  CASE
    WHEN d.distance_km = 0 THEN NULL
    ELSE d.distance_km
  END AS distance_km,
--Falsche Zeit  wird in NULL geändert
CASE
  WHEN d.delivery_time_min < 0
    OR d.delivery_time_min > 300
  THEN NULL
  ELSE d.delivery_time_min
END AS delivery_time_min,
--Plattformumsatz
CASE
  WHEN d.status = 'deliverd'
  THEN d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah)
  ELSE 0
END AS platform_revenue,
--Anzeichen einer Verspätung
CASE
  WHEN d.delivery_time_min IS NULL 
    OR d.delivery_time_min < 0
    OR d.delivery_time_min > 300
  THEN NULL 
  ELSE d.delivery_time_min > d.promised_time_min
  END AS is_late
FROM dedup AS d
JOIN `my-final-project-515710.final.restaurants` AS r
  ON d.restaurant_id = r.restaurant_id
WHERE d.rn = 1
)
-- Überprüfung der Zeilenanzahl nach der Bereinigung 
SELECT
  (SELECT COUNT(*)
  FROM `my-final-project-515710.final.orders`)
  AS rows_before, 
  (SELECT COUNT(*)
  FROM orders_clean)
  AS rows_after;
-- orders_clean: 55.078 → 54.938 Zeilen (140 Duplikate nach order_id wurden entfernt). Falsche Werte für distance_km und delivery_time_min wurden durch NULL ersetzt und nicht gelöscht.

-- customers_clean 
WITH customers_dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date) AS rn
  FROM `my-final-project-515710.final.customers`
  WHERE customer_id IS NOT NULL
),
customers_clean AS (
  SELECT
    * EXCEPT (rn, city),
    CASE
      WHEN LOWER(TRIM(city)) IN ('kyiv', 'kiev')       THEN 'Kyiv'
      WHEN LOWER(TRIM(city)) IN ('lviv', 'lvov')       THEN 'Lviv'
      WHEN LOWER(TRIM(city)) IN ('odesa', 'odessa')    THEN 'Odesa'
      WHEN LOWER(TRIM(city)) IN ('kharkiv', 'kharkov') THEN 'Kharkiv'
      WHEN LOWER(TRIM(city)) IN ('dnipro', 'dnepr')    THEN 'Dnipro'
      ELSE TRIM(city)
    END AS city
  FROM customers_dedup
  WHERE rn = 1
)
SELECT 
  (SELECT COUNT(*)
  FROM `my-final-project-515710.final.customers`)
  AS rows_before,

  (SELECT COUNT(*)
  FROM customers_clean)
  AS rows_after;
-- customers_clean: 7.025 → 7.000 Zeilen (25 Duplikate nach customer_id entfernt), die Städtenamen wurden auf 5 Werte reduziert.

--Überprüfung der eindeutigen Städte in „customers_clean“
WITH customers_dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date) AS rn
  FROM `my-final-project-515710.final.customers`
  WHERE customer_id IS NOT NULL
),
customers_clean AS (
  SELECT
    * EXCEPT (rn, city),
    CASE
      WHEN LOWER(TRIM(city)) IN ('kyiv', 'kiev')       THEN 'Kyiv'
      WHEN LOWER(TRIM(city)) IN ('lviv', 'lvov')       THEN 'Lviv'
      WHEN LOWER(TRIM(city)) IN ('odesa', 'odessa')    THEN 'Odesa'
      WHEN LOWER(TRIM(city)) IN ('kharkiv', 'kharkov') THEN 'Kharkiv'
      WHEN LOWER(TRIM(city)) IN ('dnipro', 'dnepr')    THEN 'Dnipro'
      ELSE TRIM(city)
    END AS city
  FROM customers_dedup
  WHERE rn = 1
)
SELECT 
  city,
  COUNT(*) AS customers_count
FROM customers_clean
GROUP BY city
ORDER BY customers_count DESC;

--2.5. KPIs nach Jahren.
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
  WHERE order_id IS NOT NULL
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    CASE WHEN d.distance_km = 0 THEN NULL ELSE d.distance_km END AS distance_km,
    CASE
      WHEN d.delivery_time_min < 0 OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,
    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue
  FROM dedup AS d
  LEFT JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),
yearly AS (
  SELECT
    EXTRACT(YEAR FROM order_date)                              AS year,
    COUNT(*)                                                   AS total_orders,
    COUNTIF(status = 'delivered')                              AS delivered_orders,
    ROUND(SAFE_DIVIDE(COUNTIF(status = 'cancelled'), COUNT(*)), 4) AS cancel_rate,
    SUM(IF(status = 'delivered', total_uah, 0))                AS gmv_uah,
    SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                COUNTIF(status = 'delivered'))                 AS avg_check_uah,
    SUM(platform_revenue)                                      AS service_revenue_uah,
    COUNT(DISTINCT customer_id)                                AS active_customers
  FROM orders_clean
  WHERE EXTRACT(YEAR FROM order_date) IN (2024, 2025)
  GROUP BY year
)
SELECT
  *,
  ROUND(SAFE_DIVIDE(total_orders, LAG(total_orders) OVER (ORDER BY year)) * 100 - 100, 2)         AS orders_growth_pct,
  ROUND(SAFE_DIVIDE(gmv_uah, LAG(gmv_uah) OVER (ORDER BY year)) * 100 - 100, 2)                   AS gmv_growth_pct,
  ROUND(SAFE_DIVIDE(service_revenue_uah, LAG(service_revenue_uah) OVER (ORDER BY year)) * 100 - 100, 2) AS revenue_growth_pct,
  ROUND(SAFE_DIVIDE(active_customers, LAG(active_customers) OVER (ORDER BY year)) * 100 - 100, 2) AS customers_growth_pct
FROM yearly
ORDER BY year;
--Im Jahr 2025 verzeichnete das Unternehmen im Vergleich zu 2024 ein Wachstum: Die Anzahl der Bestellungen stieg um 60,23 % (21.111 → 33.827), der GMV um 60,82 % (≈12,12 Mio. → ≈19,49 Mio. UAH), der Umsatz des Dienstes um 60,95 % (≈2,56 Mio. → ≈4,13 Mio. UAH) und die Anzahl der aktiven Kunden um 40,54 % (3.229 → 4.538). Die Stornierungsquote sank von 4,38 % auf 3,90 %. Der durchschnittliche Bestellwert blieb praktisch unverändert (600,46 → 599,66 UAH), daher ist der Anstieg des GMV auf die gestiegene Anzahl der Bestellungen und nicht auf den höheren durchschnittlichen Bestellwert zurückzuführen. Die Zahl der Bestellungen stieg stärker an als die der Kunden, d. h., ein aktiver Kunde tätigt im Durchschnitt mehr Bestellungen (basierend auf Ihren Zahlen: ≈6,5 im Jahr 2024 und ≈7,5 im Jahr 2025).

--2.7 Städte und Küchen. GMV, Serviceumsatz und durchschnittlicher Rechnungsbetrag: nach Küchen
-- а) nach Städten
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
  WHERE order_id IS NOT NULL
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    r.cuisine,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    CASE WHEN d.distance_km = 0 THEN NULL ELSE d.distance_km END AS distance_km,
    CASE
      WHEN d.delivery_time_min < 0 OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,
    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue
  FROM dedup AS d
  LEFT JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)
SELECT
  k.city,
  k.delivered_orders,
  k.gmv_uah,
  k.service_revenue_uah,
  k.avg_check_uah,
  ROUND(SAFE_DIVIDE(k.delivered_orders, c.population_k), 2) AS orders_per_1000_residents
FROM (
  SELECT
    city,
    COUNTIF(status = 'delivered')                AS delivered_orders,
    SUM(IF(status = 'delivered', total_uah, 0))  AS gmv_uah,
    SUM(platform_revenue)                        AS service_revenue_uah,
    SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                COUNTIF(status = 'delivered'))   AS avg_check_uah
  FROM orders_clean
  GROUP BY city
) AS k
LEFT JOIN `my-final-project-515710.final.cities` AS c
  ON k.city = c.city
ORDER BY gmv_uah DESC;

-- б) nach Restaurants (mehr als 1.000 ausgelieferte Bestellungen)
WITH dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `my-final-project-515710.final.orders`
  WHERE order_id IS NOT NULL
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn, payment_method, discount_uah, distance_km, delivery_time_min),
    r.city,
    r.cuisine,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    CASE WHEN d.distance_km = 0 THEN NULL ELSE d.distance_km END AS distance_km,
    CASE
      WHEN d.delivery_time_min < 0 OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,
    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue
  FROM dedup AS d
  LEFT JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)
SELECT
  cuisine,
  COUNTIF(status = 'delivered')                AS delivered_orders,
  SUM(IF(status = 'delivered', total_uah, 0))  AS gmv_uah,
  SUM(platform_revenue)                        AS service_revenue_uah,
  SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
              COUNTIF(status = 'delivered'))   AS avg_check_uah
FROM orders_clean
GROUP BY cuisine
HAVING COUNTIF(status = 'delivered') > 1000
ORDER BY gmv_uah DESC;

--Kyiv liegt beim GMV (≈12,75 Mio. UAH) und bei den Serviceeinnahmen (≈2,74 Mio. UAH) an der Spitze; sein GMV ist höher als der von Lemberg und Odesa zusammen. Bei den Bestellungen pro 1.000 Einwohner liegt Lemberg jedoch an erster Stelle (13,51), fast doppelt so viele wie in Kyiv (7,35); den niedrigsten Wert weist Kharkiv auf (5,07). Der durchschnittliche Bestellwert ist in Dnipro am höchsten (655,89 UAH), in Lemberg am niedrigsten (561,98 UAH). Nach Küchenart gibt es die meisten Bestellungen für Pizza (11.925), doch beim GMV liegt Sushi an erster Stelle (≈7,68 Mio. gegenüber ≈7,26 Mio. UAH) dank des höchsten Durchschnittsbetrags (806,71 gegenüber 609,19 UAH). Pizza bringt dem Dienst dabei einen etwas höheren Umsatz ein (≈1,504 Mio. gegenüber ≈1,503 Mio. UAH). Den niedrigsten GMV und den niedrigsten Durchschnittsbeleg verzeichnet der Bereich Kaffee (≈0,46 Mio. UAH; 314,81 UAH).

--Teil B. Verknüpfungen (JOIN)
--2.8. Die Falle der Duplikate nach einem JOIN.
WITH dedup AS (
  SELECT 
    *, 
    ROW_NUMBER() OVER(PARTITION BY order_id ORDER BY order_datetime) AS rn 
  FROM `my-final-project-515710.final.orders`
), 

orders_clean AS (
  SELECT 
    d.* EXCEPT(rn, payment_method, discount_uah, distance_km, delivery_time_min), 
    r.city, 
    DATE(d.order_datetime) AS order_date, 
    LOWER(TRIM(d.payment_method)) AS payment_method, 
    ABS(d.discount_uah) AS discount_uah, 
    -- Виправлено: крапка замість дефіса
    CASE WHEN d.distance_km = 0 THEN NULL ELSE d.distance_km END AS distance_km, 
    CASE WHEN d.delivery_time_min < 0 OR d.delivery_time_min > 300 THEN NULL ELSE d.delivery_time_min END AS delivery_time_min, 
    CASE WHEN d.status = 'delivered' THEN d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah) ELSE 0 END AS platform_revenue, 
    CASE WHEN d.delivery_time_min IS NULL OR d.delivery_time_min < 0 OR d.delivery_time_min > 300 THEN NULL ELSE d.delivery_time_min > d.promised_time_min END AS is_late 
  FROM dedup AS d 
  JOIN `my-final-project-515710.final.restaurants` AS r 
    ON d.restaurant_id = r.restaurant_id 
  WHERE d.rn = 1
), 

customers_dedup AS (
  SELECT 
    *, 
    ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY signup_date) AS rn 
  FROM `my-final-project-515710.final.customers`
), 

customers_clean AS (
  SELECT 
    * EXCEPT(rn, city), 
    CASE 
      WHEN LOWER(TRIM(city)) IN ('kyiv', 'kiev') THEN 'Kyiv' 
      WHEN LOWER(TRIM(city)) IN ('lviv', 'lvov') THEN 'Lviv' 
      WHEN LOWER(TRIM(city)) IN ('odesa', 'odessa') THEN 'Odesa' 
      WHEN LOWER(TRIM(city)) IN ('kharkiv', 'kharkov') THEN 'Kharkiv' 
      WHEN LOWER(TRIM(city)) IN ('dnipro', 'dnepr') THEN 'Dnipro' 
      ELSE TRIM(city) 
    END AS city 
  FROM customers_dedup 
  WHERE rn = 1
) 

SELECT 
  (SELECT COUNT(*) FROM orders_clean) AS orders_clean_rows, 
  (SELECT COUNT(*) FROM orders_clean o JOIN `my-final-project-515710.final.customers` c ON o.customer_id = c.customer_id) AS rows_after_join_raw_customers, 
  (SELECT COUNT(*) FROM orders_clean o JOIN customers_clean c ON o.customer_id = c.customer_id) AS rows_after_join_customers_clean;
--In der Rohdaten-Kundentabelle (customers) gibt es Duplikate. Beim Verknüpfen der bereinigten Bestellungen (54.938 Zeilen) mit der Rohdaten-Kundentabelle stieg die Anzahl der Zeilen auf 55.133 (+195 überzählige Datensätze aufgrund der Vervielfachung der Zeilen beim JOIN).
-- Nach der Verknüpfung mit der bereinigten Tabelle (customers_clean) belief sich die Anzahl der Zeilen wieder genau auf 54.938 – die Duplikate wurden erfolgreich entfernt, und es ging keine Bestellung verloren.
--Alle Kunden aus der Bestelldatenbank sind im Verzeichnis vorhanden. Da die JOIN-Abfrage mit „customers_clean“ genau dieselbe Anzahl an Zeilen (54.938) ergab wie die Tabelle „orders_clean“ selbst, gibt es in der Datenbank keine „verwaisten“ Bestellungen (Bestellungen mit einer „customer_id“, die nicht in der Kundentabelle vorkommt oder den Wert NULL hat).


--2.9 INNER- oder LEFT-JOIN mit Wetterdaten.
-- 2.9 Порівняння INNER JOIN та LEFT JOIN з погодою

WITH dedup AS (
  SELECT 
    *, 
    ROW_NUMBER() OVER(
      PARTITION BY order_id 
      ORDER BY order_datetime
    ) AS rn
  FROM `my-final-project-515710.final.orders`
),

orders_clean AS (
  SELECT 
    d.* EXCEPT(
      rn, 
      payment_method, 
      discount_uah, 
      distance_km, 
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,
    CASE 
      WHEN d.distance_km = 0 THEN NULL 
      ELSE d.distance_km 
    END AS distance_km,
    CASE 
      WHEN d.delivery_time_min < 0 OR d.delivery_time_min > 300 THEN NULL 
      ELSE d.delivery_time_min 
    END AS delivery_time_min,
    CASE 
      WHEN d.status = 'delivered' 
      THEN d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah)
      ELSE 0 
    END AS platform_revenue,
    CASE 
      WHEN d.delivery_time_min IS NULL 
        OR d.delivery_time_min < 0 
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min 
    END AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

inner_join_result AS (
  SELECT
    o.order_id,
    o.status,
    o.total_uah
  FROM orders_clean AS o
  INNER JOIN `my-final-project-515710.final.weather_daily` AS w
    ON o.city = w.city
    AND o.order_date = w.date
),

left_join_result AS (
  SELECT
    o.order_id,
    o.status,
    o.total_uah,
    w.date AS weather_date
  FROM orders_clean AS o
  LEFT JOIN `my-final-project-515710.final.weather_daily` AS w
    ON o.city = w.city
    AND o.order_date = w.date
)

SELECT
  (SELECT COUNT(*) FROM orders_clean) AS orders_clean_count,
  (SELECT COUNT(*) FROM inner_join_result) AS inner_join_count,
  (SELECT COUNT(*) FROM left_join_result) AS left_join_count,
  (SELECT COUNT(*) FROM orders_clean) - (SELECT COUNT(*) FROM inner_join_result) AS orders_lost_by_inner_join,
  (SELECT COUNTIF(weather_date IS NULL) FROM left_join_result) AS orders_without_weather,
  (SELECT SUM(IF(status = 'delivered', total_uah, 0)) FROM inner_join_result) AS inner_join_gmv,
  (SELECT SUM(IF(status = 'delivered', total_uah, 0)) FROM left_join_result) AS left_join_gmv;

-- Zur Berechnung des Gesamt-GMV ist es sinnvoller, einen LEFT JOIN zu verwenden, da dabei alle Bestellungen unabhängig vom Vorhandensein von Wetterdaten erhalten bleiben.
-- INNER JOIN schließt Bestellungen ohne entsprechenden Wetterdatensatz aus und führt zu einer zu niedrigen GMV-Angabe. Zur Analyse der Auswirkungen des Wetters empfiehlt es sich, INNER JOIN zu verwenden, um nur jene Bestellungen zu berücksichtigen, für die Wetterdaten vorliegen.


--2.10. Was verzögert die Lieferung?
-- 2.10.1 Durchschnittliche Lieferzeit und Anteil der Verspätungen: nach Wetterbedingungen (condition) und Art des Kuriertransports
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)

SELECT
  w.condition,
  c.vehicle_type,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(o.delivery_time_min), 2)
    AS avg_delivery_time_min,
  ROUND(
    SAFE_DIVIDE(
      COUNTIF(o.is_late = TRUE),
      COUNTIF(o.is_late IS NOT NULL)
    ) * 100,
    2
  ) AS late_delivery_rate_pct
FROM orders_clean AS o
LEFT JOIN `my-final-project-515710.final.weather_daily` AS w
  ON o.city = w.city
  AND o.order_date = w.date
LEFT JOIN `my-final-project-515710.final.couriers` AS c
  ON o.courier_id = c.courier_id
WHERE o.status = 'delivered'
  AND w.condition IS NOT NULL
GROUP BY
  w.condition,
  c.vehicle_type
ORDER BY
  w.condition,
  c.vehicle_type;
-- Bei den zugestellten Bestellungen hängen die durchschnittliche Lieferzeit und der Anteil der Verspätungen vom Wetter und der Art des Transportmittels ab. Am schlechtesten schneidet der Fahrradversand ab: Bei Schnee beträgt die durchschnittliche Lieferzeit 48,68 Minuten, der Anteil der Verspätungen 71,74 %; bei Regen liegt der Anteil der Verspätungen bei 55,99 %, bei klarem Wetter bei 34,92 %. Bei klarem Wetter ist der Anteil der Verspätungen bei Motorrollern am geringsten (16,33 %). Autos kommen unter allen Wetterbedingungen seltener zu spät als Fahrräder. Bei 549 Lieferungen ist die Art des Kurierfahrzeugs nicht angegeben; diese werden daher nicht in den Vergleich nach Verkehrsmitteln einbezogen. Schlechte Wetterbedingungen, insbesondere Schnee und Regen, gehen mit längeren Lieferzeiten und einem höheren Verspätungsanteil einher.

---- 2.10.2 Durchschnittliche Lieferzeit und Verspätung nach Uhrzeit der Bestellung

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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)

SELECT
  EXTRACT(HOUR FROM o.order_datetime) AS order_hour,

  COUNT(*) AS delivered_orders,

  ROUND(AVG(o.delivery_time_min), 2)
    AS avg_delivery_time_min,

  ROUND(
    SAFE_DIVIDE(
      COUNTIF(o.is_late = TRUE),
      COUNTIF(o.is_late IS NOT NULL)
    ) * 100,
    2
  ) AS late_delivery_rate_pct

FROM orders_clean AS o

WHERE o.status = 'delivered'

GROUP BY order_hour

ORDER BY order_hour;
-- Die Zustellung verlangsamt sich zu den Stoßzeiten: zwischen 12 und 13 Uhr sowie zwischen 18 und 20 Uhr. In diesen fünf Stunden entfällt fast die Hälfte aller zugestellten Bestellungen (25.578 von 52.694), die durchschnittliche Lieferzeit beträgt etwa 40 Minuten gegenüber 34–35 Minuten zu anderen Zeiten, und der Anteil der Verspätungen verdoppelt sich fast (38–39 % gegenüber 18–21 %). Der Unterschied tritt sprunghaft und nicht schrittweise auf: In benachbarten Stunden mit hoher Auslastung (11, 14, 17, 21) verschlechtern sich die Kennzahlen nicht. Nachts (3–5 Uhr) gibt es nur wenige Bestellungen (31–61 pro Stunde), daher ist der Anteil der Verspätungen dort schwankend (von 10,34 % bis 24,59 %) und eignet sich nicht für Schlussfolgerungen.

-- 2.10.3 Durchschnittliche Lieferzeit und Verspätungen nach Entfernungsgruppen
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)

SELECT
  CASE
    WHEN o.distance_km < 2 THEN '0-2 km'
    WHEN o.distance_km < 4 THEN '2-4 km'
    WHEN o.distance_km < 6 THEN '4-6 km'
    ELSE '6+ km'
  END AS distance_group,

  COUNT(*) AS delivered_orders,

  ROUND(AVG(o.delivery_time_min), 2)
    AS avg_delivery_time_min,

  ROUND(
    SAFE_DIVIDE(
      COUNTIF(o.is_late = TRUE),
      COUNTIF(o.is_late IS NOT NULL)
    ) * 100,
    2
  ) AS late_delivery_rate_pct

FROM orders_clean AS o

WHERE o.status = 'delivered'
  AND o.distance_km IS NOT NULL

GROUP BY distance_group

ORDER BY MIN(o.distance_km);
-- Je weiter der Kunde vom Restaurant entfernt ist, desto länger dauert die Lieferung: Die durchschnittliche Lieferzeit steigt von 30,96 Minuten (0–2 km) auf 53,81 Minuten (6+ km), wobei der Anstieg mit jeder Gruppe größer ausfällt (+4,7, +6,6, +11,5 Minuten). Der Anteil der Verspätungen verhält sich anders: In den ersten drei Gruppen ist er nahezu gleich (27–30 %) und steigt erst ab 6+ km deutlich an (36,09 %). Die meisten Bestellungen entfallen auf die 2–4-km-Entfernung (26.910). Im Vergleich zur stundenbezogenen Analyse hat die Entfernung einen stärkeren Einfluss auf die Lieferdauer (31–54 Min. gegenüber 34–41 Min.), während die Uhrzeit der Bestellung den Anteil der Verspätungen stärker beeinflusst (bis zu 39 % gegenüber 36 %). Bei 12 ausgelieferten Bestellungen ohne korrekte Entfernungsangabe lässt sich keine Gruppe bestimmen.

--2.10.4 Durchschnittliche Lieferzeit und Verspätungen nach Erfahrung des Kuriers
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

experience_groups AS (
  SELECT
    o.*,
    CASE
      WHEN c.hire_date IS NULL THEN 'Unknown'
      WHEN DATE_DIFF(o.order_date, c.hire_date, DAY) < 0 THEN 'Before hire date'
      WHEN DATE_DIFF(o.order_date, c.hire_date, DAY) < 60 THEN '0-59 days'
      WHEN DATE_DIFF(o.order_date, c.hire_date, DAY) <= 180 THEN '60-180 days'
      ELSE '180+ days'
    END AS experience_group
  FROM orders_clean AS o
  LEFT JOIN `my-final-project-515710.final.couriers` AS c
    ON o.courier_id = c.courier_id
)

SELECT
  experience_group,

  COUNT(*) AS delivered_orders,

  ROUND(AVG(delivery_time_min), 2)
    AS avg_delivery_time_min,

  ROUND(
    SAFE_DIVIDE(
      COUNTIF(is_late = TRUE),
      COUNTIF(is_late IS NOT NULL)
    ) * 100,
    2
  ) AS late_delivery_rate_pct

FROM experience_groups

WHERE status = 'delivered'

GROUP BY experience_group

ORDER BY
  CASE experience_group
    WHEN '0-59 days' THEN 1
    WHEN '60-180 days' THEN 2
    WHEN '180+ days' THEN 3
    WHEN 'Before hire date' THEN 4
    ELSE 5
  END;
-- Die Erfahrung eines Kuriers wirkt sich deutlich auf die Geschwindigkeit und Pünktlichkeit der Zustellung aus. Je kürzer die Betriebszugehörigkeit, desto länger dauert die Zustellung und desto häufiger kommt es zu Verspätungen: Bei Kurieren mit einer Berufserfahrung von bis zu 60 Tagen beträgt die durchschnittliche Lieferzeit 41,59 Minuten gegenüber 36,59 Minuten bei denen, die seit mehr als 180 Tagen im Einsatz sind (eine Differenz von 5 Minuten), und der Anteil der Verspätungen liegt bei 45,71 % gegenüber 25,29 %, ist also fast doppelt so hoch. Die Gruppe mit 60–180 Tagen liegt dazwischen (38,52 Minuten, 32,20 %), sodass sich eine schrittweise Verbesserung abzeichnet. Neue Kuriere erledigen etwa jeden zehnten Auftrag, während mehr als zwei Drittel auf erfahrene Kuriere entfallen. Unter den untersuchten Faktoren (Uhrzeit des Auftrags, Entfernung, Wetter) führt die Erfahrung zu einem der größten Unterschiede beim Anteil der Verspätungen, weshalb die Einarbeitung und Unterstützung neuer Kuriere die Verspätungen verringern könnte.

-- 2.11.1 Середня оцінка: вчасно і із запізненням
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)

SELECT
  CASE
    WHEN is_late THEN 'late'
    ELSE 'on_time'
  END AS delivery_status,

  COUNT(*) AS delivered_orders,

  COUNT(customer_rating) AS rated_orders,

  ROUND(AVG(customer_rating), 2) AS avg_rating

FROM orders_clean

WHERE status = 'delivered'
  AND is_late IS NOT NULL

GROUP BY delivery_status

ORDER BY delivery_status DESC;
-- Verspätungen wirken sich stark auf die Kundenzufriedenheit aus. Die durchschnittliche Bewertung für pünktlich gelieferte Bestellungen liegt bei 4,51, für verspätet gelieferte bei 3,35, also 1,16 Punkte niedriger. Etwa jede vierte bis dritte Lieferung war verspätet (15.205 von 52.675). Der Anteil der Bestellungen mit einer Bewertung ist in beiden Gruppen nahezu gleich (≈0,45), daher lässt sich der Unterschied nicht dadurch erklären, dass Kunden bei Verspätungen häufiger oder seltener Bewertungen abgeben. Daraus folgt, dass eine Verringerung der Verspätungen, insbesondere zu Stoßzeiten, über große Entfernungen und bei neuen Kurieren (wo sie nach vorläufigen Berechnungen am häufigsten auftreten), die Bewertungen direkt verbessert.

-- 2.11.2 Середня оцінка за розміром запізнення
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

delay_groups AS (
  SELECT
    *,
    delivery_time_min - promised_time_min AS delay_min,
    CASE
      WHEN delivery_time_min - promised_time_min <= 0 THEN 'on_time'
      WHEN delivery_time_min - promised_time_min <= 10 THEN '0-10 min late'
      WHEN delivery_time_min - promised_time_min <= 20 THEN '10-20 min late'
      ELSE '20+ min late'
    END AS delay_group
  FROM orders_clean
  WHERE status = 'delivered'
    AND delivery_time_min IS NOT NULL
    AND promised_time_min IS NOT NULL
)

SELECT
  delay_group,

  COUNT(*) AS delivered_orders,

  COUNT(customer_rating) AS rated_orders,

  ROUND(AVG(customer_rating), 2) AS avg_rating

FROM delay_groups

GROUP BY delay_group

ORDER BY
  CASE delay_group
    WHEN 'on_time' THEN 1
    WHEN '0-10 min late' THEN 2
    WHEN '10-20 min late' THEN 3
    ELSE 4
  END;
-- Die Bewertung sinkt mit zunehmender Verspätungsdauer: von 4,51 bei pünktlichen Bestellungen auf 2,56 bei Verspätungen von mehr als 20 Minuten. Den größten Rückgang verursacht bereits die Tatsache der Verspätung selbst: Selbst eine Verspätung von bis zu 10 Minuten senkt die Durchschnittsbewertung um 1,06 Punkte (4,51 → 3,45), während jede weitere Gruppe einen geringeren Rückgang bewirkt (−0,38 bzw. −0,51 Punkte). Die meisten Verspätungen sind kurz: 11.918 der 15.205 verspäteten Lieferungen betragen bis zu 10 Minuten. Daher wirkt sich die Reduzierung selbst kurzer Verspätungen – und nicht nur der längsten – am stärksten auf die Kundenbewertungen aus.

---- 2.11.3 Anteil der wetterbedingten Absagen und die häufigsten Gründe für Absagen.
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)

SELECT
  COALESCE(cancel_reason, 'not_specified') AS reason,

  COUNT(*) AS cancelled_orders,

  ROUND(
    SAFE_DIVIDE(
      COUNT(*),
      SUM(COUNT(*)) OVER ()
    ) * 100,
    2
  ) AS share_of_cancellations_pct

FROM orders_clean
WHERE status = 'cancelled'
GROUP BY reason
ORDER BY cancelled_orders DESC;


-- 2.12. Kundengewinnungskanäle und CAC.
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

customers_dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY customer_id
      ORDER BY signup_date
    ) AS rn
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

-- 1. Kunden- und Umsatzkennzahlen nach Vertriebskanälen
channel_metrics AS (
  SELECT
    c.acquisition_channel,

    COUNT(DISTINCT c.customer_id) AS customers_count,

    ROUND(
      SAFE_DIVIDE(
        COUNT(DISTINCT IF(
          o.status = 'delivered',
          o.order_id,
          NULL
        )),
        COUNT(DISTINCT c.customer_id)
      ),
      2
    ) AS orders_per_customer,

    ROUND(
      SAFE_DIVIDE(
        SUM(IF(o.status = 'delivered', o.total_uah, 0)),
        COUNT(DISTINCT c.customer_id)
      ),
      2
    ) AS gmv_per_customer_uah,

    ROUND(
      SAFE_DIVIDE(
        SUM(IF(o.status = 'delivered', o.platform_revenue, 0)),
        COUNT(DISTINCT c.customer_id)
      ),
      2
    ) AS service_revenue_per_customer_uah

  FROM customers_clean AS c
  LEFT JOIN orders_clean AS o
    ON c.customer_id = o.customer_id

  GROUP BY c.acquisition_channel
),

-- 2. Anzahl der Neukunden nach Vertriebskanälen in den Jahren 2024–2025
new_customers AS (
  SELECT
    acquisition_channel,
    COUNT(DISTINCT customer_id) AS new_customers_2024_2025
  FROM customers_clean
  WHERE signup_date BETWEEN DATE '2024-01-01'
                        AND DATE '2025-12-31'
  GROUP BY acquisition_channel
),

-- 3. Marketingausgaben nach Kanälen in den Jahren 2024–2025
marketing_costs AS (
  SELECT
    LOWER(TRIM(channel)) AS acquisition_channel,
    SUM(spend_uah) AS marketing_spend_uah
  FROM `my-final-project-515710.final.marketing_spend`
  WHERE month BETWEEN DATE '2024-01-01'
                  AND DATE '2025-12-31'
  GROUP BY acquisition_channel
),

-- 4. CAC
cac_metrics AS (
  SELECT
    n.acquisition_channel,
    n.new_customers_2024_2025,
    m.marketing_spend_uah,

    ROUND(
      SAFE_DIVIDE(
        m.marketing_spend_uah,
        n.new_customers_2024_2025
      ),
      2
    ) AS cac_uah

  FROM new_customers AS n
  LEFT JOIN marketing_costs AS m
    ON n.acquisition_channel = m.acquisition_channel
)

-- 5. Vergleich des Umsatzes pro Kunde mit den CAC
SELECT
  cm.acquisition_channel,
  cm.customers_count,
  cm.orders_per_customer,
  cm.gmv_per_customer_uah,
  cm.service_revenue_per_customer_uah,

  cac.new_customers_2024_2025,
  ROUND(cac.marketing_spend_uah, 2) AS marketing_spend_uah,
  cac.cac_uah,

  ROUND(
    cm.service_revenue_per_customer_uah - cac.cac_uah,
    2
  ) AS revenue_minus_cac_uah

FROM channel_metrics AS cm
LEFT JOIN cac_metrics AS cac
  ON cm.acquisition_channel = cac.acquisition_channel
ORDER BY cac.cac_uah DESC;
-- Der effektivste Kanal ist die Weiterempfehlung: Der höchste Umsatz pro Kunde (1.590,34 UAH) bei den niedrigsten Kundenakquisitionskosten (CAC) (100 UAH), d. h., der Umsatz übersteigt die Akquisitionskosten um fast das 16-Fache, und die Kunden tätigen die meisten Bestellungen (12,67). Google Ads (959,18 UAH gegenüber einem CAC von 402,95 UAH) und Instagram (665,99 UAH gegenüber 365,80 UAH) machen sich bezahlt, allerdings mit einer geringeren Marge (≈2,4- bzw. ≈1,8-fach). Am wenigsten effektiv ist TikTok: Der Umsatz pro Kunde (348,49 UAH) liegt unter dem CAC (413,77 UAH), die Differenz beträgt −65,28 UAH, sodass der Kanal die Akquisitionskosten nicht deckt. Seine Kunden tätigen nur 2,9 Bestellungen gegenüber 5,3–12,7 bei den anderen kostenpflichtigen Kanälen. „Organic“ ist der größte Kanal (2.108 Kunden) mit dem zweithöchsten Umsatz pro Kunde (1.178,78 UAH); der CAC wurde hierfür nicht berechnet, da keine Werbeausgaben anfallen. Empfehlung: Das Budget für TikTok-Werbung sollte überprüft werden; das Potenzial des Empfehlungsprogramms sollte separat geprüft werden, da sich aus diesen Daten keine Skalierbarkeit ableiten lässt.


-- 2.13. Gutscheincodes.
-- Gutscheincodes: Bestellungen, durchschnittlicher Zwischensumme, Rabatte, Einnahmen des Dienstes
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
)
SELECT
  COALESCE(NULLIF(UPPER(TRIM(promo_code)), ''), 'no_promo') AS promo,
  COUNT(*) AS total_orders,
  COUNTIF(status = 'delivered') AS delivered_orders,
  ROUND(AVG(subtotal_uah), 2) AS avg_subtotal_uah,
  ROUND(SUM(discount_uah), 2) AS total_discount_uah,
  ROUND(SUM(platform_revenue), 2) AS service_revenue_uah
FROM orders_clean
GROUP BY promo
ORDER BY total_orders DESC;

-- Anteil der Kunden mit dem Code „WELCOME20“, die mindestens eine weitere Bestellung aufgegeben haben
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late
  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),
welcome_customers AS (
  SELECT
    customer_id,
    MIN(order_datetime) AS welcome_order_datetime
  FROM orders_clean
  WHERE UPPER(TRIM(promo_code)) = 'WELCOME20'
  GROUP BY customer_id
),
repeat_check AS (
  SELECT
    w.customer_id,
    COUNTIF(o.order_datetime > w.welcome_order_datetime) AS later_orders
  FROM welcome_customers AS w
  LEFT JOIN orders_clean AS o
    ON o.customer_id = w.customer_id
  GROUP BY w.customer_id
)
SELECT
  COUNT(*) AS welcome20_customers,
  COUNTIF(later_orders >= 1) AS customers_with_repeat_order,
  ROUND(
    SAFE_DIVIDE(
      COUNTIF(later_orders >= 1),
      COUNT(*)
    ) * 100,
    2
  ) AS repeat_share_pct
FROM repeat_check;
--Fast vier von fünf Bestellungen (43.979 von 54.938) wurden ohne Aktionscode aufgegeben, und genau diese Bestellungen machen den Großteil des Umsatzes des Dienstes aus (≈5,92 Mio. von ≈6,69 Mio. UAH). Der durchschnittliche Zwischensumme mit Aktionscode (594–623 UAH) liegt nur geringfügig über dem Wert ohne Aktionscode (586 UAH), sodass Aktionscodes den Rechnungsbetrag nicht nennenswert erhöhen. Die größten Rabatte gewährt WELCOME20 (371.754 UAH), gefolgt von FRIDAY15 (230.474 UAH) und SUMMER10 (86.847 UAH); daher sinkt der Erlös des Dienstes pro ausgelieferter Bestellung von 140,28 UAH (ohne Aktionscode) auf 41,27 UAH (WELCOME20), 52,67 UAH (FRIDAY15) und 85,18 UAH (SUMMER10). FREEDEL bietet keinen Rabatt in „discount_uah“ (0) an, doch der Erlös pro Bestellung (117,69 UAH) ist niedriger als ohne Aktionscode, vermutlich aufgrund entgangener Versandkosten. Gleichzeitig macht sich WELCOME20 durch die Kundenbindung bezahlt: 71,38 % der Neukunden haben mindestens eine weitere Bestellung aufgegeben.


-- 2.14 A/B-Test
-- 2.14.1 A/B-Test: Kennzahlen nach Gruppen
SELECT
  test_group,
  COUNT(*) AS sessions_count,
  ROUND(
    SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100,
    2
  ) AS share_of_sessions_pct,
  ROUND(
    AVG(converted) * 100,
    2
  ) AS conversion_rate_pct,
  ROUND(
    AVG(IF(converted = 1, order_value_uah, NULL)),
    2
  ) AS avg_order_value_uah,
  ROUND(
    APPROX_QUANTILES(checkout_time_sec, 2)[OFFSET(1)],
    2
  ) AS median_checkout_time_sec
FROM `my-final-project-515710.final.ab_test_sessions`
GROUP BY test_group
ORDER BY test_group;

-- Vergleich zwischen Kontroll- und Testgruppe:
-- Kontrollgruppe: 15.802 Sitzungen, Konversionsrate 11,20 %, durchschnittlicher Warenkorbwert 576,77 UAH, mediane Checkout-Zeit – 83 Sekunden.
-- Testgruppe: 16.198 Sitzungen, Konversionsrate 12,42 %, durchschnittlicher Bestellwert 569,33 UAH, Median der Checkout-Zeit: 70 Sekunden.
-- In der Testgruppe ist die Konversionsrate um 1,22 Prozentpunkte höher und die Median-Checkout-Zeit um 13 Sekunden kürzer.
-- Gleichzeitig ist der durchschnittliche Bestellwert um 7,44 UAH niedriger.
-- Die Gruppen sind in etwa gleich groß: 49,38 % bzw. 50,62 % der Sitzungen, eine Differenz von 396 Sitzungen.
-- Vorläufiges Fazit: Die Testversion führt zu einer höheren Konversionsrate und einer schnelleren Bestellabwicklung, jedoch zu einem etwas niedrigeren durchschnittlichen Bestellwert.
-- Die statistische Signifikanz der Unterschiede muss in Python überprüft werden.

-- 2.14.2 A/B-Test: Kennzahlen nach Gruppen und device_os
SELECT
  test_group,
  device_os,
  COUNT(*) AS sessions_count,
  ROUND(
    SAFE_DIVIDE(
      COUNT(*),
      SUM(COUNT(*)) OVER (PARTITION BY device_os)
    ) * 100,
    2
  ) AS share_of_sessions_in_os_pct,
  ROUND(
    AVG(converted) * 100,
    2
  ) AS conversion_rate_pct,
  ROUND(
    AVG(IF(converted = 1, order_value_uah, NULL)),
    2
  ) AS avg_order_value_uah,
  ROUND(
    APPROX_QUANTILES(checkout_time_sec, 2)[OFFSET(1)],
    2
  ) AS median_checkout_time_sec
FROM `my-final-project-515710.final.ab_test_sessions`
GROUP BY test_group, device_os
ORDER BY device_os, test_group;
-- Vergleich der Kontroll- und Testgruppe nach Gerätetyp:
-- Android: Die Konversionsrate stieg von 11,60 % auf 12,07 % (+0,47 Prozentpunkte).
-- Web: Die Konversionsrate stieg von 9,12 % auf 10,39 % (+1,27 Prozentpunkte).
-- iOS: Die Konversionsrate stieg von 11,45 % auf 13,46 % (+2,01 Prozentpunkte).
-- Die mediane Checkout-Dauer verkürzte sich auf allen Plattformen: von 82–83 Sekunden auf 70 Sekunden.
-- Die Größe der Kontroll- und Testgruppe ist innerhalb jedes Betriebssystems in etwa gleich (siehe Spalte „share_of_sessions_in_os_pct“).
-- Vorläufiges Ergebnis: Die Testversion zeigt eine positive Entwicklung der Konversionsrate auf Android, im Web und auf iOS.
-- Der größte Anstieg ist auf iOS zu beobachten; der geringste auf Android.
-- Auf allen Plattformen hat sich die mediane Dauer des Bestellvorgangs verkürzt.
-- Die statistische Signifikanz der Ergebnisse muss separat in Python überprüft werden.


-- 2.15 ROW_NUMBER: Bestellnummer im Kundenverlauf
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

customer_orders AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY customer_id
      ORDER BY order_datetime, order_id
    ) AS order_number
  FROM orders_clean
)
SELECT
  CASE
    WHEN order_number = 1 THEN 'Перше замовлення'
    ELSE 'Наступні замовлення'
  END AS order_type,
  COUNT(*) AS orders_count,
  COUNT(DISTINCT customer_id) AS customers_count,
  ROUND(
    AVG(IF(status = 'delivered', total_uah, NULL)),
    2
  ) AS avg_check_uah,
  ROUND(
    AVG(IF(status = 'delivered', subtotal_uah, NULL)),
    2
  ) AS avg_subtotal_uah,
  ROUND(
    SAFE_DIVIDE(
      COUNTIF(promo_code IS NOT NULL AND TRIM(promo_code) != ''),
      COUNT(*)
    ) * 100,
    2
  ) AS promo_share_pct,
  COUNTIF(UPPER(TRIM(promo_code)) = 'WELCOME20') AS welcome20_orders
FROM customer_orders
GROUP BY order_type
ORDER BY
  CASE order_type
    WHEN 'Перше замовлення' THEN 1
    ELSE 2
  END;
-- Mithilfe von ROW_NUMBER wurden die Bestellungen jedes Kunden nummeriert und die ersten mit den nachfolgenden verglichen.
-- Erste Bestellungen: 6.292 (jeweils eine pro Kunde), durchschnittlicher Bestellwert 558,29 UAH, Promo-Code in 63,35 % der Bestellungen.
-- Folgebestellungen: 48.646, durchschnittlicher Bestellwert 605,35 UAH, Promo-Code in 14,33 % der Bestellungen.
-- Der durchschnittliche Bestellwert der Folgebestellungen ist um 47,06 UAH höher, allerdings wird der Bestellwert nach Abzug des Rabatts berechnet, und bei den Erstbestellungen wird dieser deutlich häufiger gewährt; ob der Umfang der Bestellung geringer ist, zeigt avg_subtotal_uah. Promo-Codes werden überwiegend bei der ersten Bestellung verwendet; zusammen mit der Rücklaufquote von 71,38 % der Kunden, die den Code „WELCOME20“ (2,13) genutzt haben, deutet dies darauf hin, dass der Promo-Code den Erstkauf wirksam fördert.
-- Einschränkung: Die Daten beginnen am 01.01.2024, während sich die Kunden bereits seit Juni 2023 registriert haben; daher ist die „erste Bestellung“ in den Daten möglicherweise nicht die tatsächlich erste.


---- 2.16 RANK: Die Top-3-Restaurants nach GMV in jeder Stadt im Jahr 2025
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

restaurant_gmv AS (
  SELECT
    r.city,
    r.restaurant_id,
    r.restaurant_name,
    COUNT(*) AS delivered_orders,
    SUM(o.total_uah) AS gmv_uah
  FROM orders_clean AS o
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
  WHERE o.status = 'delivered'
    AND EXTRACT(YEAR FROM o.order_datetime) = 2025
  GROUP BY
    r.city,
    r.restaurant_id,
    r.restaurant_name
),

ranked_restaurants AS (
  SELECT
    *,
    RANK() OVER (
      PARTITION BY city
      ORDER BY gmv_uah DESC
    ) AS rnk,
    SUM(gmv_uah) OVER (PARTITION BY city) AS city_gmv_uah
  FROM restaurant_gmv
)

SELECT
  city,
  rnk,
  restaurant_name,
  delivered_orders,
  ROUND(gmv_uah, 2) AS gmv_uah,
  ROUND(SAFE_DIVIDE(gmv_uah, city_gmv_uah) * 100, 2) AS share_of_city_gmv_pct

FROM ranked_restaurants
WHERE rnk <= 3
ORDER BY city, rnk;

-- Mithilfe von RANK wurden in jeder Stadt die drei Restaurants mit dem höchsten GMV ermittelt (nur ausgelieferte Bestellungen aus dem Jahr 2025).
-- Spitzenreiter der Städte: Dnipro – Little Maki (426.252 UAH), Kiew – Big Patty (424.583 UAH), Lemberg – Fresh Patty (277.945 UAH), Odessa – Lucky Pizzeria (262.171 UAH), Charkiw – Happy Maki (256.745 UAH).
-- Den höchsten GMV unter den Spitzenreitern verzeichnet Little Maki (Dnipro), das Big Patty (Kiew) nur um 1.669 UAH übertrifft.
-- Kiew hat den höchsten GMV aller Städte (≈12,75 Mio. UAH für 2024–2025 gegenüber ≈4,09 Mio. in Dnipro), doch sein Marktführer liegt nicht an erster Stelle, sodass der GMV von Kiew vermutlich auf eine größere Anzahl von Restaurants verteilt ist (zu überprüfen unter share_of_city_gmv_pct).
-- Die Anzahl der Bestellungen bestimmt nicht immer die Führung beim GMV: In Charkiw hat Golden Pizza mehr ausgelieferte Bestellungen als Happy Maki, liegt aber beim Umsatz zurück.


--2.17 LAG: Monatliche GMV-Entwicklung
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

monthly_gmv AS (
  SELECT
    DATE_TRUNC(DATE(order_datetime), MONTH) AS month,
    SUM(total_uah) AS gmv_uah
  FROM orders_clean
  WHERE status = 'delivered'
  GROUP BY month
),

gmv_with_lags AS (
  SELECT
    month,
    gmv_uah,
    LAG(gmv_uah, 1) OVER (ORDER BY month) AS previous_month_gmv,
    LAG(gmv_uah, 12) OVER (ORDER BY month) AS previous_year_gmv
  FROM monthly_gmv
)

SELECT
  month,
  ROUND(gmv_uah, 2) AS gmv_uah,
  ROUND(
    SAFE_DIVIDE(gmv_uah - previous_month_gmv, previous_month_gmv) * 100,
    2
  ) AS gmv_change_mom_pct,
  ROUND(
    SAFE_DIVIDE(gmv_uah - previous_year_gmv, previous_year_gmv) * 100,
    2
  ) AS gmv_change_yoy_pct
FROM gmv_with_lags
ORDER BY month;
-- Mithilfe von LAG wurde die Veränderung des GMV gegenüber dem Vormonat (MoM) und gegenüber dem gleichen Monat des Vorjahres (YoY) berechnet.
-- Das stärkste monatliche Wachstum im Jahr 2025 wurde im Oktober verzeichnet (+18,63 %), der stärkste Rückgang im April (−11,21 %). Alle Monate des Jahres 2025 weisen ein positives GMV-Jahreswachstum auf: von +124,50 % im Januar bis zu +42,50 % im Dezember.
-- Das jährliche Wachstum verlangsamte sich: Der Wachstumsfaktor von Januar bis Dezember im Jahr 2025 beträgt nur ≈0,63 des entsprechenden Faktors aus dem Jahr 2024 (1,425 / 2,245). Dies steht im Einklang mit dem Gesamtjahreswachstum des GMV von +60,82 % (2,5) und deutet auf einen Übergang von einer raschen Skalierung zu einem moderateren Tempo hin, jedoch nicht auf einen Geschäftsrückgang.


-- 2.18.1  Kumuliertes GMV seit Jahresbeginn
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

monthly_gmv AS (
  SELECT
    EXTRACT(YEAR FROM order_datetime) AS year,
    DATE_TRUNC(DATE(order_datetime), MONTH) AS month,
    SUM(total_uah) AS gmv_uah
  FROM orders_clean
  WHERE status = 'delivered'
  GROUP BY year, month
),

cumulative AS (
  SELECT
    year,
    month,
    gmv_uah,
    SUM(gmv_uah) OVER (
      PARTITION BY year
      ORDER BY month
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_gmv_uah
  FROM monthly_gmv
)

SELECT
  year,
  month,
  ROUND(gmv_uah, 2) AS gmv_uah,
  ROUND(cumulative_gmv_uah, 2) AS cumulative_gmv_uah,
  ROUND(
    LAG(cumulative_gmv_uah, 12) OVER (ORDER BY month),
    2
  ) AS prev_year_cumulative_gmv_uah

FROM cumulative
ORDER BY year, month;
-- Der kumulierte GMV zum Jahresende entspricht dem Jahreswert: 12.121.478 UAH für das Jahr 2024 und 19.493.195 UAH für das Jahr 2025, das Wachstum beträgt 60,82 % (entspricht 2,5).
-- Der kumulierte Betrag steigt per Definition nur an, daher lässt sich die Dynamik anhand eines Vergleichs des kumulierten GMV im selben Monat zweier Jahre. Da die Veränderung des GMV gegenüber dem gleichen Monat des Vorjahres in jedem Monat des Jahres 2025 positiv ist (2.17), liegt die kumulierte Kurve des Jahres 2025 über das gesamte Jahr hinweg über der Kurve des Jahres 2024.

-- 2.18.2 Das Pareto-Prinzip: der kumulierte Anteil am GMV der Restaurants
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

restaurant_gmv AS (
  SELECT
    r.restaurant_id,
    r.restaurant_name,
    r.city,
    SUM(o.total_uah) AS gmv_uah
  FROM orders_clean AS o
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON o.restaurant_id = r.restaurant_id
  WHERE o.status = 'delivered'
  GROUP BY
    r.restaurant_id,
    r.restaurant_name,
    r.city
),

pareto AS (
  SELECT
    *,
    SUM(gmv_uah) OVER (
      ORDER BY gmv_uah DESC, restaurant_id
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_gmv,
    SUM(gmv_uah) OVER () AS total_gmv
  FROM restaurant_gmv
),

pareto_share AS (
  SELECT
    *,
    SAFE_DIVIDE(cumulative_gmv, total_gmv) * 100 AS cumulative_gmv_share_pct,
    ROW_NUMBER() OVER (
      ORDER BY gmv_uah DESC, restaurant_id
    ) AS restaurant_rank
  FROM pareto
)

SELECT
  restaurant_rank,
  restaurant_name,
  city,
  ROUND(gmv_uah, 2) AS gmv_uah,
  ROUND(cumulative_gmv_share_pct, 2) AS cumulative_gmv_share_pct

FROM pareto_share
ORDER BY restaurant_rank;
-- Um 80 % des gesamten GMV zu erreichen, sind 103 von 186 Restaurants (55,38 %) erforderlich: Die ersten 102 machen 79,71 % des GMV aus, die ersten 103 – 80,09 %.
-- Die klassische Pareto-Regel (20 % der Restaurants erwirtschaften 80 % des GMV) trifft hier nicht zu.
-- Zum Vergleich: Bei einer vollkommen gleichmäßigen Verteilung wären für 80 % des GMV ≈149 Restaurants (80 % von 186) erforderlich, es besteht also eine Konzentration, die jedoch moderat ist: Die restlichen 83 Restaurants (44,62 %) erwirtschaften nur ≈20 % des GMV.
-- Der Umsatz des Dienstes konzentriert sich nicht auf eine kleine Gruppe von Partnern.


-- 2.19 LEAD: Zeitabstand zwischen den Bestellungen eines Kunden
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
  SELECT
    d.* EXCEPT (
      rn,
      payment_method,
      discount_uah,
      distance_km,
      delivery_time_min
    ),
    r.city,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_method,
    ABS(d.discount_uah) AS discount_uah,

    CASE
      WHEN d.distance_km = 0 THEN NULL
      ELSE d.distance_km
    END AS distance_km,

    CASE
      WHEN d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min
    END AS delivery_time_min,

    CASE
      WHEN d.status = 'delivered'
      THEN d.subtotal_uah * r.commission_rate
         + d.delivery_fee_uah
         - ABS(d.discount_uah)
      ELSE 0
    END AS platform_revenue,

    CASE
      WHEN d.delivery_time_min IS NULL
        OR d.delivery_time_min < 0
        OR d.delivery_time_min > 300 THEN NULL
      ELSE d.delivery_time_min > d.promised_time_min
    END AS is_late

  FROM dedup AS d
  JOIN `my-final-project-515710.final.restaurants` AS r
    ON d.restaurant_id = r.restaurant_id
  WHERE d.rn = 1
),

customer_order_history AS (
  SELECT
    o.order_id,
    o.customer_id,
    o.order_datetime,

    LEAD(o.order_datetime) OVER (
      PARTITION BY o.customer_id
      ORDER BY o.order_datetime, o.order_id
    ) AS next_order_datetime

  FROM orders_clean AS o
),

order_intervals AS (
  SELECT
    h.customer_id,
    h.order_id,
    h.order_datetime,
    h.next_order_datetime,

    DATE_DIFF(
      DATE(h.next_order_datetime),
      DATE(h.order_datetime),
      DAY
    ) AS days_to_next_order

  FROM customer_order_history AS h
  WHERE h.next_order_datetime IS NOT NULL
),

-- Entfernung von Duplikaten bei „customer_id“ vor dem JOIN
customers_dedup AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY customer_id
      ORDER BY signup_date
    ) AS rn
  FROM `my-final-project-515710.final.customers`
  WHERE customer_id IS NOT NULL
),

customer_segments AS (
  SELECT
    customer_id,
    LOWER(TRIM(acquisition_channel)) AS acquisition_channel,
    loyalty_member
  FROM customers_dedup
  WHERE rn = 1
)

SELECT
  c.acquisition_channel,
  c.loyalty_member,
  COUNT(*) AS order_intervals_count,
  ROUND(AVG(i.days_to_next_order), 2)
    AS avg_days_to_next_order,
  APPROX_QUANTILES(i.days_to_next_order, 2)[OFFSET(1)]
    AS median_days_to_next_order

FROM order_intervals AS i
JOIN customer_segments AS c
  ON i.customer_id = c.customer_id
GROUP BY
  c.acquisition_channel,
  c.loyalty_member
ORDER BY
  c.acquisition_channel,
  c.loyalty_member;
-- In allen fünf Akquisitionskanälen weisen die Teilnehmer des Treueprogramms ein kürzeres durchschnittliches Intervall zwischen den Bestellungen auf.
-- Das kürzeste durchschnittliche Intervall findet sich bei „Referral“ unter den Treueprogramm-Teilnehmern (14,12 Tage), das längste bei TikTok unter den Kunden ohne Treueprogramm (27,63 Tage) – fast doppelt so lang.
-- Die Reihenfolge der Kanäle stimmt mit 2.12 überein: „Referral“ verzeichnet die meisten Bestellungen pro Kunde (12,67), „TikTok“ die wenigsten (2,9).
-- Die Ergebnisse weisen auf einen Zusammenhang zwischen der Teilnahme am Treueprogramm und häufigeren Wiederholungsbestellungen hin, belegen jedoch keinen Kausalzusammenhang: Kunden, die häufiger bestellen, könnten von sich aus dem Programm beigetreten sein (kostenloser Versand ist für sie vorteilhafter).
-- Einschränkungen: Intervalle liegen nur bei Kunden mit zwei oder mehr Bestellungen vor; Kunden mit einer größeren Anzahl von Bestellungen weisen mehr Intervalle auf, und in die Berechnung fließen alle Bestellungen ein, insbesondere auch stornierte.
