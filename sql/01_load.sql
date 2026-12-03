SELECT 'orders' AS table_name, COUNT(*) AS total_rows
FROM `my-final-project-515710.final.orders`
UNION ALL
SELECT 'customers', COUNT(*)
FROM `my-final-project-515710.final.customers`
UNION ALL
SELECT 'restaurants', COUNT(*)
FROM `my-final-project-515710.final.restaurants`
UNION ALL
SELECT 'couriers', COUNT(*)
FROM `my-final-project-515710.final.couriers`
UNION ALL
SELECT 'cities', COUNT(*)
FROM `my-final-project-515710.final.cities`
UNION ALL
SELECT 'weather_daily', COUNT(*)
FROM `my-final-project-515710.final.weather_daily`
UNION ALL
SELECT 'marketing_spend', COUNT(*)
FROM `my-final-project-515710.final.marketing_spend`
UNION ALL
SELECT 'ab_test_sessions', COUNT(*)
FROM `my-final-project-515710.final.ab_test_sessions`
UNION ALL
SELECT 'new_orders', COUNT(*)
FROM `my-final-project-515710.final.new_orders`;
