# Datenwörterbuch: „Їжа Поруч“

Datensatz eines Lieferdienstes für Essen in 5 ukrainischen Städten. Bestellzeitraum: **01.01.2024 – 31.12.2025**; in `new_orders` und `weather_daily` zusätzlich Januar 2026. Alle Geldbeträge sind in **Hrywnja (UAH)** angegeben. Die Daten liegen in BigQuery, Dataset `final` (9 Tabellen, 76 Spalten). Beziehungsschema: [`er_diagram.png`](er_diagram.png).

Legende: **PK** – Primärschlüssel, **FK** – Fremdschlüssel. BigQuery prüft Schlüssel nicht automatisch; die Beziehungen sind daher logisch aus den Daten abgeleitet.

## 1. Übersicht der Tabellen

| Tabelle | Zeilen (roh) | Eine Zeile entspricht | PK | FK |
|---|---:|---|---|---|
| `orders` | 55.078 | einer Bestellung | `order_id` | `customer_id`, `restaurant_id`, `courier_id` |
| `customers` | 7.025 | einem Kunden | `customer_id` | `city` → `cities` |
| `restaurants` | 186 | einem Partnerrestaurant | `restaurant_id` | `city` → `cities` |
| `couriers` | 375 | einem Kurier | `courier_id` | `city` → `cities` |
| `cities` | 5 | einer Stadt | `city` | — |
| `weather_daily` | 3.798 | dem Wetter pro Tag und Stadt (bis 31.01.2026) | `city` + `date` | `city` → `cities` |
| `marketing_spend` | 480 | den Ausgaben pro Monat, Stadt und Kanal | `month` + `city` + `channel` | `city` → `cities` |
| `ab_test_sessions` | 32.000 | einer Checkout-Sitzung im A/B-Test | `session_id` | `customer_id` → `customers`, `city` → `cities` |
| `new_orders` | 300 | einer Bestellung im Januar 2026 ohne tatsächliche Lieferzeit | `order_id` | `customer_id`, `restaurant_id`, `courier_id` |

**Wie die Tabellen verknüpft werden**
- `orders` hat keine Spalte `city`: Die Stadt der Bestellung stammt vom Restaurant (`orders.restaurant_id = restaurants.restaurant_id`, dann `restaurants.city`).
- `weather_daily` wird über zwei Felder mit `orders` verknüpft: `restaurants.city = weather_daily.city` und `DATE(orders.order_datetime) = weather_daily.date`. Für 163 Bestellungen gibt es keine Wetterdaten, deshalb wird ein `LEFT JOIN` verwendet.

## 2. Beschreibung der Tabellen

### 2.1. orders – Bestellungen

55.078 Zeilen → 54.938 nach der Bereinigung.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `order_id` | STRING | Bestellkennung (**PK**) | in den Rohdaten gibt es Duplikate |
| `customer_id` | STRING | Kunde (**FK** → `customers`) | |
| `restaurant_id` | STRING | Restaurant (**FK** → `restaurants`) | |
| `courier_id` | STRING | Kurier (**FK** → `couriers`) | |
| `order_datetime` | TIMESTAMP | Datum und Uhrzeit der Bestellung | 01.01.2024 – 31.12.2025 |
| `platform` | STRING | Bestellplattform | `ios`, `android`, `web` |
| `payment_method` | STRING | Zahlungsart | 4 Werte; in den Rohdaten uneinheitliche Groß-/Kleinschreibung und überflüssige Leerzeichen |
| `items_count` | INT64 | Anzahl der Positionen | positive ganze Zahl |
| `subtotal_uah` | FLOAT64 | Warenwert ohne Rabatt und Liefergebühr, UAH | Basis für die Provision des Restaurants |
| `discount_uah` | FLOAT64 | Rabatt durch Promo-Code, UAH | in den Rohdaten gibt es negative Werte, in Berechnungen wird `ABS` verwendet |
| `delivery_fee_uah` | FLOAT64 | Liefergebühr, UAH | 0 für Treuemitglieder und den Code `FREEDEL` |
| `total_uah` | FLOAT64 | Zahlbetrag, UAH | `subtotal_uah − discount_uah + delivery_fee_uah` |
| `tip_uah` | INT64 | Trinkgeld für den Kurier, UAH | |
| `promo_code` | STRING | angewendeter Promo-Code | `WELCOME20` (−20 % erste Bestellung), `FRIDAY15` (−15 % freitags), `FREEDEL` (kostenlose Lieferung), `SUMMER10` (−10 % im Sommer 2025); leer = kein Code |
| `distance_km` | FLOAT64 | Entfernung Restaurant–Kunde, km | in den Rohdaten gibt es Werte von 0 und bis zu 392 km |
| `status` | STRING | Ergebnis der Bestellung | `delivered`, `cancelled`; Umsatz wird nur für `delivered` berechnet |
| `cancel_reason` | STRING | Stornogrund | nur bei `cancelled` gefüllt |
| `prep_time_min` | FLOAT64 | tatsächliche Zubereitungszeit, Min. | |
| `promised_time_min` | FLOAT64 | zugesagte Lieferzeit, Min. | |
| `delivery_time_min` | FLOAT64 | tatsächliche Zeit von der Bestellung bis zur Lieferung, Min. | bei `cancelled` leer; in den Rohdaten gibt es Werte < 0 und bis zu 890 |
| `customer_rating` | FLOAT64 | Kundenbewertung, 1–5 | optional, viele leere Werte sind normal |

### 2.2. customers – Kunden

7.025 Zeilen → 7.000 nach der Bereinigung.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `customer_id` | STRING | Kundenkennung (**PK**) | 25 Duplikate in den Rohdaten |
| `signup_date` | DATE | Registrierungsdatum | ab Juni 2023 |
| `city` | STRING | Stadt (**FK** → `cities`) | in den Rohdaten verschiedene Schreibweisen (`Kiev`, `kyiv`, `Odessa` usw.), vereinheitlicht auf 5 Städte: Kyiv, Lviv, Odesa, Kharkiv, Dnipro |
| `age` | FLOAT64 | Alter in Jahren | es gibt leere und unmögliche Werte (z. B. 0 und 150) |
| `gender` | STRING | Geschlecht | `F`, `M` |
| `acquisition_channel` | STRING | Akquisekanal | `organic`, `google_ads`, `instagram`, `tiktok`, `referral` |
| `device_os` | STRING | Betriebssystem | `iOS`, `Android`, `Web` |
| `loyalty_member` | INT64 | Treueprogramm | 1 = Mitglied (kostenlose Lieferung), 0 = nein |

### 2.3. restaurants – Restaurants

186 Zeilen.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `restaurant_id` | STRING | Restaurantkennung (**PK**) | |
| `restaurant_name` | STRING | Name | |
| `city` | STRING | Stadt (**FK** → `cities`) | bestimmt die Stadt der Bestellung |
| `cuisine` | STRING | Küche | z. B. Pizza, Sushi, Burgers, Desserts, Ukrainian |
| `price_level` | INT64 | Preisniveau | 1 = günstig, 2 = mittel, 3 = Premium |
| `avg_prep_time_min` | FLOAT64 | angegebene durchschnittliche Zubereitungszeit, Min. | |
| `commission_rate` | FLOAT64 | Provision der Plattform auf `subtotal_uah`, Anteil 0–1 | z. B. 0.22 |
| `partner_since` | DATE | Beginn der Partnerschaft | |

### 2.4. couriers – Kuriere

375 Zeilen.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `courier_id` | STRING | Kurierkennung (**PK**) | |
| `city` | STRING | Einsatzstadt (**FK** → `cities`) | |
| `vehicle_type` | STRING | Fahrzeugtyp | `bike`, `scooter`, `car` |
| `employment_type` | STRING | Beschäftigungsart | `full-time`, `part-time` |
| `hire_date` | DATE | Einstellungsdatum | |
| `courier_age` | INT64 | Alter des Kuriers in Jahren | |

### 2.5. cities – Städte

5 Zeilen.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `city` | STRING | Stadtname (**PK**) | Kyiv, Lviv, Odesa, Kharkiv, Dnipro |
| `region` | STRING | Verwaltungsgebiet (Oblast) | |
| `latitude` | FLOAT64 | Breitengrad des Stadtzentrums | wird für die Karte in Tableau verwendet |
| `longitude` | FLOAT64 | Längengrad des Stadtzentrums | wird für die Karte in Tableau verwendet |
| `population_k` | INT64 | Einwohnerzahl in Tausend | ermöglicht Bestellungen pro 1.000 Einwohner |
| `launch_date` | DATE | Startdatum des Dienstes in der Stadt | |

### 2.6. weather_daily – Wetter

3.798 Zeilen; 01.01.2024 – 31.01.2026. Zusammengesetzter **PK**: `city` + `date`.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `date` | DATE | Beobachtungsdatum | |
| `city` | STRING | Stadt (**FK** → `cities`) | |
| `condition` | STRING | vorherrschendes Tageswetter | `clear`, `cloudy`, `rain`, `snow` |
| `temp_c` | FLOAT64 | Tagesmitteltemperatur, °C | |
| `precipitation_mm` | FLOAT64 | Niederschlag pro Tag, mm | |

### 2.7. marketing_spend – Marketingausgaben

480 Zeilen. Zusammengesetzter **PK**: `month` + `city` + `channel`.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `month` | DATE | erster Tag des Monats | 24 Monate (2024–2025) |
| `city` | STRING | Stadt (**FK** → `cities`) | |
| `channel` | STRING | Akquisekanal | `google_ads`, `instagram`, `tiktok`, `referral`; für `organic` gibt es keine Ausgaben |
| `spend_uah` | FLOAT64 | Ausgaben im Monat (bei `referral` Boni), UAH | für CAC: `spend_uah / Neukunden des Kanals` |

### 2.8. ab_test_sessions – Sitzungen des A/B-Tests

32.000 Zeilen. Test einer neuen Checkout-Variante: 15.10.2025 – 30.11.2025.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `session_id` | STRING | Sitzungskennung (**PK**) | |
| `customer_id` | STRING | Kunde (**FK** → `customers`) | |
| `session_datetime` | TIMESTAMP | Datum und Uhrzeit der Sitzung | |
| `test_group` | STRING | Testvariante | `Control` (alter Checkout), `Treatment` (neu) |
| `device_os` | STRING | Betriebssystem | `Android`, `Web`, `iOS` |
| `city` | STRING | Stadt (**FK** → `cities`) | |
| `checkout_time_sec` | FLOAT64 | Zeit auf dem Checkout-Bildschirm, Sek. | rechtsschiefe Verteilung, daher Vergleich über den Median |
| `converted` | INT64 | ob die Sitzung mit einer Bestellung endete | 1 = ja, 0 = nein |
| `order_value_uah` | FLOAT64 | Bestellwert, UAH | nur bei `converted = 1` gefüllt |

### 2.9. new_orders – neue Bestellungen (Januar 2026)

300 Zeilen. Bestellungen ohne tatsächliche Lieferzeit.

| Spalte | Typ | Beschreibung | Werte, Hinweise |
|---|---|---|---|
| `order_id` | STRING | Bestellkennung (**PK**) | |
| `customer_id` | STRING | Kunde (**FK** → `customers`) | |
| `restaurant_id` | STRING | Restaurant (**FK** → `restaurants`) | |
| `courier_id` | STRING | Kurier (**FK** → `couriers`) | |
| `order_datetime` | TIMESTAMP | Datum und Uhrzeit der Bestellung | Januar 2026 |
| `platform` | STRING | Plattform | `ios`, `android`, `web` |
| `items_count` | INT64 | Anzahl der Positionen | |
| `distance_km` | FLOAT64 | Lieferentfernung, km | |
| `promised_time_min` | FLOAT64 | zugesagte Lieferzeit, Min. | |

## 3. Datenbereinigung

Die Bereinigung erfolgt in den CTEs `orders_clean` und `customers_clean` (`sql/02_quality_checks.sql`).

| Problem | Zeilen | Lösung |
|---|---:|---|
| Duplikate in `orders` | 140 (55.078 → 54.938) | pro `order_id` bleibt eine Zeile erhalten (`ROW_NUMBER()`) |
| Duplikate in `customers` | 25 (7.025 → 7.000) | pro `customer_id` bleibt eine Zeile erhalten |
| Uneinheitliche Schreibweise der Städte in `customers` | <!-- TODO: aus Tabelle 2.3 --> | auf 5 Städte vereinheitlicht |
| `distance_km = 0` | <!-- TODO --> | durch NULL ersetzt |
| `delivery_time_min` < 0 oder > 300 | <!-- TODO --> | durch NULL ersetzt |
| Negative Werte in `discount_uah` | <!-- TODO --> | `ABS(discount_uah)` |
| Uneinheitliche Groß-/Kleinschreibung und Leerzeichen in `payment_method` | <!-- TODO --> | `LOWER(TRIM(...))` |

## 4. Abgeleitete Felder

| Feld | Formel |
|---|---|
| `city` | Stadt des Restaurants (`restaurants.city`) |
| `date` | `DATE(order_datetime)` |
| `platform_revenue` | bei `delivered`: `subtotal_uah × commission_rate + delivery_fee_uah − ABS(discount_uah)`, sonst 0 |
| `is_late` | `delivery_time_min > promised_time_min` (NULL, wenn die Zeit ungültig ist) |

## 5. Kennzahlen

Umsatzkennzahlen werden nur für `status = 'delivered'` berechnet.

| Kennzahl | Formel |
|---|---|
| GMV | `SUM(total_uah)` |
| AOV (durchschnittlicher Bestellwert) | GMV / Anzahl gelieferter Bestellungen |
| Plattformumsatz | `SUM(platform_revenue)` |
| Stornoquote | Bestellungen mit `status = 'cancelled'` / alle Bestellungen |
| Verspätungsquote | Bestellungen mit `is_late` / gelieferte Bestellungen |
| CAC | Ausgaben des Kanals / vom Kanal gewonnene Neukunden |
| A/B-Konversionsrate | Sitzungen mit `converted = 1` / alle Sitzungen der Gruppe |
