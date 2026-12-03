<div align="center">

# 🍕 „Їжа Поруч“
### Analyse eines Lieferdienstes für Essen in 5 ukrainischen Städten

![SQL](https://img.shields.io/badge/SQL-BigQuery-4285F4?logo=googlebigquery&logoColor=white)
![Tableau](https://img.shields.io/badge/Dashboards-Tableau%20Public-E97627?logo=tableau&logoColor=white)
![Zeitraum](https://img.shields.io/badge/Zeitraum-2024--2025-2EA44F)

</div>

---

## 📑 Inhalt

[Aufgabe](#-aufgabe) · [Auf einen Blick](#-auf-einen-blick)  · [Daten](#-daten) · [Schlüsselfragen](#-schlüsselfragen-und-antworten) · [Werkzeuge](#-werkzeuge) · [Empfehlungen](#-empfehlungen-für-das-unternehmen) · [Einschränkungen](#-einschränkungen-und-nächste-schritte) · [Struktur](#-struktur-des-repositorys) · [Links](#-links)

---

## 🎯 Aufgabe

Gegeben ist der Datensatz eines Lieferdienstes (Bestellungen, Kunden, Restaurants, Kuriere, Marketingausgaben, A/B-Test, Wetter). Ziel des Projekts:

1. 🔍 die **Datenqualität** prüfen und bereinigte Tabellen erstellen,
2. ❓ **7 Schlüsselfragen** des Unternehmens mit SQL beantworten,
3. 📈 die Ergebnisse in **Tableau-Dashboards** darstellen,
4. 🧪 den **A/B-Test** mit Python statistisch auswerten,
5. 💡 daraus **Empfehlungen** ableiten.

---

## 📊 Auf einen Blick

| | |
|---|---|
| 🗓️ **Zeitraum der Bestellungen** | 01.01.2024 – 31.12.2025 (plus Januar 2026 in `new_orders`) |
| 🏙️ **Städte** | Kyiv, Lviv, Odesa, Kharkiv, Dnipro |
| 🧾 **Bestellungen** | 55.078 roh → **54.938** bereinigt |
| 👥 **Kunden** | 7.025 roh → **7.000** bereinigt |
| 🍽️ **Restaurants** | 186 |
| 🛵 **Kuriere** | 375 |
| 🧪 **A/B-Test-Sitzungen** | 32.000 |
| 💰 **Währung** | UAH (Hrywnja) |

---

## 🗂️ Daten

Vollständige Beschreibung aller Spalten: 👉 [`docs/data_dictionary_de.md`](docs/data_dictionary_de.md) (auch auf Ukrainisch: [`docs/data_dictionary.md`](docs/data_dictionary.md))

### Tabellen

| Tabelle | Inhalt | Zeilen |
|---|---|---:|
| `orders` | Bestellungen | 55.078 |
| `customers` | Kunden | 7.025 |
| `restaurants` | Partnerrestaurants | 186 |
| `couriers` | Kuriere | 375 |
| `cities` | Städte | 5 |
| `weather_daily` | Wetter pro Tag und Stadt | 3.798 |
| `marketing_spend` | Marketingausgaben pro Monat, Stadt, Kanal | 480 |
| `ab_test_sessions` | Sitzungen des A/B-Tests | 32.000 |
| `new_orders` | Bestellungen im Januar 2026 | 300 |

### 🧹 Datenqualität und Bereinigung

| Problem | Zeilen | Lösung |
|---|---:|---|
| Duplikate in `orders` | 140 | pro `order_id` eine Zeile behalten |
| Duplikate in `customers` | 25 | pro `customer_id` eine Zeile behalten |
| Uneinheitliche Städtenamen (`Kiev`, `kyiv`, `Odessa` …) | <!-- TODO --> | auf 5 Städte vereinheitlicht |
| `distance_km = 0` | <!--0--> | durch `NULL` ersetzt |
| `delivery_time_min` < 0 oder > 300 | <!-- 0--> | durch `NULL` ersetzt |
| Negative Rabatte in `discount_uah` | <!-- 0--> | `ABS(discount_uah)` |
| Leere Bewertungen `customer_rating` | viele | unverändert (Kunde hat nicht bewertet) |

---

## ❓ Schlüsselfragen und Antworten

Alle Abfragen: [`sql/03_key_questions.sql`](sql/03_key_questions.sql)

| # | Frage | Antwort |
|:-:|---|---|
| 1 | Bestellungen, Umsatz & Saisonalität (2024–2025) | Bestellungen (+60,23 %), GMV (+60,82 %) und Serviceeinnahmen (+60,95 %) stiegen stark an, während der Warenkorb stabil blieb (~600 UAH); stärkster monatlicher Rückgang im April 2025 (-11,21 %). |
| 2 | Städte, Küchen & Restaurants | Kyiv generiert die höchsten Einnahmen (~2,74 Mio. UAH); Pizza führt bei den Serviceeinnahmen (~1,50 Mio. UAH), Sushi beim GMV (~7,68 Mio. UAH); 80 % des GMV stammen von 103 der 186 Restaurants.|
| 3 | Lieferzeit & Verspätungen | Distanzen 6+ km dauern Ø 53,81 Min. (vs. 30,96 Min. bei 0–2 km); höchste Verspätungsquoten zu Stoßzeiten (~38–39 %) sowie bei Schnee mit dem Fahrrad (71,74 %). |
| 4 | Bewertungen & Stornierungen | Bewertungen sinken von 4,51 (pünktlich) auf 2,62 (>20 Min. Verspätung); Stornierungen gipfeln bei Schnee (6,49 %), Hauptgründe sind Meinungsänderung (918) und lange Wartezeit (653). |
| 5 | Marketingkanäle (Umsatz vs. CAC) | Referral ist am rentabelsten (1.590,34 UAH Umsatz bei 100 UAH CAC); TikTok ist unrentabel (348,49 UAH Umsatz vs. 413,77 UAH CAC). |
| 6 | Gutscheincodes | FREEDEL erzielt die höchsten Serviceeinnahmen (388.719 UAH); WELCOME20 bringt die meisten Bestellungen (3.476), aber weniger Einnahmen (143.456 UAH). |
| 7 | A/B-Test (One-Click-Checkout) | Erhöht die Konversionsrate um +1,22 Prozentpunkte (11,20 % → 12,42 %) und verkürzt die mediane Checkout-Zeit um 13 Sekunden (83 → 70 Sek.). |

---


## 🛠️ Werkzeuge

| Werkzeug | Einsatz |
|---|---|
| 🗄️ **SQL (BigQuery)** | Laden, Qualitätsprüfung, Bereinigung, Schlüsselfragen (CTE, Fensterfunktionen `ROW_NUMBER`, `RANK`, `LAG`, `LEAD`) |
| 📈 **Tableau Public** | drei interaktive Dashboards |
| 📋 **Google Sheets** | Erste Datenprüfung, Datenbereinigung und Formatierung |



### 📈 Dashboards

| Dashboard | Inhalt |
|---|---|
| **Business Overview** | KPI-Kacheln, monatlicher GMV 2024 vs. 2025, Karte der Städte, Top-Restaurants, Umsatz nach Küche |
| **Delivery Performance** | Heatmap Stunde × Wochentag, Wetter × Fahrzeug, Bewertung nach Verspätung, Entfernungs-Boxplots |
| **Customers & Marketing** | CAC vs. Service pro Kunde, neue vs. wiederkehrende Kunden, Bestellhäufigkeit, Promo-Tabelle |

---

## 💡 Empfehlungen für das Unternehmen


1. ⚡ **Skalierung des Empfehlungsprogramms und Umschichtung des Marketingbudgets von TikTok hin zu profitableren Kanälen wie Google Ads und Instagram.
2. ⚡ **Dynamische Begrenzung des Lieferradius für Fahrradkuriere bei schlechtem Wetter und Zuweisung von Langstrecken an Autofahrer.
3. ⚡**Bessere operative Abstimmung mit Top-Restaurants, um Verspätungen zu Spitzenzeiten zu reduzieren.

---

## ⚠️ Einschränkungen und nächste Schritte

- Python/A/B: (z-Test für die Konversionsrate, t-Test und Bootstrap-Verfahren für den Check und den Umsatz pro Sitzung, SRM-Prüfung).
- Datenlücken schließen: 549 Lieferungen ohne Transportmittel klären, 12 fehlende Wetterdaten ergänzen, Kosten für Kuriere zur Berechnung der Marge hinzufügen.
- Test im Marketing: Den TikTok-Anteil am Budget reduzieren, das Empfehlungsprogramm an einer größeren Zielgruppe testen und die Codes FRIDAY15 und SUMMER10 anhand einer Kontrollgruppe überprüfen.
- Pilotprojekt zu Verspätungen: Den Fahrplan in den Spitzenzeiten um 2–3 Wochen anpassen und ein Mentoring-Programm in einer Stadt einführen; den Anteil der Verspätungen, die Bewertungen und die Ausfälle erfassen.

---

## 📁 Struktur des Repositorys

```text
final-project/
├── README.md
├── data/                      
├── docs/
│   ├── data_dictionary_de.md  
│   └── er_diagram.png        
├── sql/
│   ├── 01_load.sql            
│   ├── 02_quality_checks.sql  
│   └── 03_key_questions.sql   
├── tableau/
│   └── dashboard.twbx         
├── presentation/            
│   └── presentation.pdf
```

---


## 🔗 Links

| | |
|---|---|
| 📈 Dashboards (Tableau Public) | https://public.tableau.com:9443/views/AnalytikdesEssenslieferdienstes_/DeliveryPerformance?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link |
| 🎤 Präsentation | [`presentation/index.html`](https://canva.link/n4x4mpfestcwb8t) |
| 📘 Datenwörterbuch | [`docs/data_dictionary_de.md`](docs/data_dictionary_de.md) |

