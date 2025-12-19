# 911 Calls – Montgomery County (EDA + Power BI Dashboard)

This project explores 911 emergency calls from Montgomery County, Pennsylvania.  
The goal was to perform end‑to‑end analysis – from raw CSV to an interactive Power BI dashboard – and extract actionable insights about emergency demand over **time**, **day of week**, **call type**, and **location**.

---

## 1. Dataset

- **Source:** 911 calls data for Montgomery County, PA (commonly used on Kaggle / public open data portals).
- **Granularity:** One row = one 911 call.
- **Example columns:**
  - `lat`, `lng` – geographic coordinates of the call
  - `desc` / `title` – textual description of the incident
  - `timeStamp` – timestamp of the call
  - `twp` – township / municipality
  - `addr` – address
  - `zip` – ZIP code
  - `title` – broader category of the incident (e.g. EMS, Fire, Traffic)

In the Power BI model I created several derived columns, such as:

- `date` – date (without time)
- `hour` – hour of day (0–23)
- `dayofweek` – weekday name (Monday–Sunday)
- `DayOfWeekDisplay` – helper field for correct sorting of weekdays (e.g. `1 Mon`, `2 Tue`, …)

---

## 2. Tech Stack

- **Python** – initial exploration and sanity checks (Jupyter).
- **Pandas / NumPy** – basic data wrangling.
- **Power BI Desktop** – main BI tool:
  - Power Query for data cleaning and type conversions,
  - data modelling (Calendar table, relationships),
  - DAX for measures and time‑series logic,
  - interactive dashboards.
- **DAX** – key measures:
  - `Total Calls`
  - `Total Traffic Calls`
  - `Daily Calls`
  - `7-Day Moving Avg`
  - date range measures (`Min Date`, `Max Date`, `Date Range`).

---

## 3. Data Modelling & DAX

### 3.1. Data model

The final model consists of:

- **Fact table**: `Calls`
  - cleaned and typed 911 calls data,
  - derived time columns (`date`, `hour`, `dayofweek`, etc.).
- **Dimension table**: `Calendar`
  - generated in DAX (`CALENDAR ( MIN(Calls[date]), MAX(Calls[date]) )`),
  - columns for `Year`, `Month`, `MonthName`, `Quarter`, `DayOfWeek`, etc.
- Relationship:
  - `Calendar[Date]` 1‑:* `Calls[date]` (single direction, from Calendar to Calls).

### 3.2. Example measures

```dax
Total Calls =
COUNTROWS ( Calls )

Total Traffic Calls =
CALCULATE (
    [Total Calls],
    Calls[category] = "Traffic"
)

Daily Calls =
CALCULATE (
    [Total Calls],
    ALLEXCEPT ( Calls, Calls[date] )
)

7-Day Moving Avg =
VAR CurrentDate = MAX ( Calls[date] )
RETURN
AVERAGEX (
    DATESINPERIOD ( Calendar[Date], CurrentDate, -7, DAY ),
    [Daily Calls]
)

Min Date = MIN ( Calls[date] )
Max Date = MAX ( Calls[date] )

Date Range =
VAR MinD = [Min Date]
VAR MaxD = [Max Date]
RETURN
FORMAT ( MinD, "yyyy-MM-dd" ) & " – " & FORMAT ( MaxD, "yyyy-MM-dd" )


## 4. Power BI Dashboard
The report is organised into four main pages.

### 4.1. Overview
High‑level summary of overall 911 demand.

Key elements:

KPI cards
Total number of 911 calls
Total number of Traffic calls
Dynamic Date Range (Min Date – Max Date)
Time‑series chart
Line chart: Daily Calls
Smoothed line: 7-Day Moving Avg
Date slicer for interactive filtering.
Calls by Category
Donut / bar chart splitting calls into main categories (EMS, Fire, Traffic).
Purpose: understand overall volume, trend, and category mix.

### 4.2. Traffic
Dedicated page for traffic‑related incidents.

Key visuals:

Traffic Heatmap – Day of Week vs Hour
Matrix with:
Rows: DayOfWeekDisplay
Columns: hour
Values: Total Traffic Calls
Conditional background colouring to highlight hotspots.
Top Townships by Traffic Calls
Bar chart:
Axis: twp
Values: Total Traffic Calls
Filter: Top N (e.g. Top 10–15 townships).
Purpose: show when and where traffic incidents are concentrated.

### 4.3. Time of Day / Day of Week
Temporal patterns for all calls (not only Traffic).

Visuals:

Total Calls by Hour
Column chart with hours 0–23 on X‑axis.
Total Calls by Day of Week
Bar chart using DayOfWeekDisplay to ensure Monday–Sunday order.
Slicers
Date range (shared logic with other pages),
Category (EMS / Fire / Traffic).
Purpose: identify peak hours and busier days of the week for emergency services.

### 4.4. Geography
Spatial distribution of 911 demand.

Visuals:

Point map of all calls
Latitude = Calls[lat]
Longitude = Calls[lng]
Size = Total Calls (aggregated per coordinate)
Interacts with date & category slicers.
Top Townships by Total Calls
Horizontal bar chart ranking townships by call volume.
Purpose: highlight geographical hotspots and compare demand across townships.

##5. Key Insights
### 5.1 In the period from 2015‑12‑10 to 2020‑07‑29 there were over 663k recorded 911 calls. Roughly half of them were EMS incidents, about one third were traffic related and the remaining part were fire calls. This shows that medical emergencies are the main driver of workload for the dispatch centre.
### 5.2 Daily call counts fluctuate quite a lot and there are visible one‑day spikes, but once a 7‑day moving average is applied the overall level of demand looks fairly stable and repeatable. Apart from occasional unusual events, the system operates in relatively predictable conditions.
### 5.3 Traffic‑related calls are concentrated mainly on weekdays in the afternoon. On the day‑of‑week by hour heatmap the strongest area is roughly between 14:00 and 17:00, which matches typical afternoon rush‑hour traffic.
### 5.4 When all categories are combined, call volume is lowest at night, especially between about 03:00 and 05:00, then gradually increases and reaches its maximum in the late afternoon and evening. This suggests that staffing and scheduling should explicitly account for higher demand towards the end of the day.
### 5.5 The week is not uniform. Wednesday, Thursday and Friday tend to be slightly busier than the weekend, which is consistent with the traffic analysis. The map and the “Top townships” chart also show that a small group of municipalities generates noticeably more calls than the rest. These areas are natural candidates for priority resource planning and targeted prevention efforts.