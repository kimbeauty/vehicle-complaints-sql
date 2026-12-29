# Vehicle Complaint Quality Analysis with SQL

I loaded 152,676 vehicle complaints from the US road safety agency NHTSA into MySQL and used SQL to find components with a sudden rise in complaints. The strongest signal was a jump in rear camera complaints in June 2025. Most of them came from a single model, and the timing matches official recall records.

**Tools:** MySQL 8.0, Python (pandas)

## Key results

| Question | Result |
| --- | --- |
| Which component suddenly got worse? | Rear camera complaints rose from 17 in May 2025 to 134 in June 2025 |
| Who was behind it? | 230 of the 284 complaints in June and July 2025 were about the Polestar 2 |
| Can the monthly query be faster? | An index cut the run time from 79.8 ms to 5.16 ms |

## Data

[NHTSA complaint data](https://www.nhtsa.gov/nhtsa-datasets-and-apis), file `COMPLAINTS_RECEIVED_2025-2026`, received from 1 January 2025 to 23 December 2026. The file has 229,741 rows, 51 columns and no header. I kept vehicle complaints only and left out tires, child seats and equipment.

One complaint can name several components, and the source file repeats the complaint for each of them. I split the data into four tables so that every complaint is stored once.

```mermaid
erDiagram
    vehicles ||--o{ complaints : "is reported in"
    complaints ||--|{ complaint_components : names
    components ||--o{ complaint_components : "appears in"
```

| Table | Rows | One row is |
| --- | --- | --- |
| `vehicles` | 7,589 | a make, model and model year |
| `complaints` | 152,676 | a complaint |
| `components` | 516 | a component |
| `complaint_components` | 226,420 | a component named in a complaint |

## Analysis

**Counting complaints correctly.** Counting rows puts Forward Collision Avoidance in 5th place with 12,321. Counting each complaint once with `COUNT(DISTINCT ...)` gives 9,452 and 8th place.

**Finding sudden increases.** A window function (`LAG`) compares each of the 516 components with its previous month. The query keeps components with at least 100 complaints and at least twice the previous month. Two are left:

| Component | Month | Complaints | Previous month |
| --- | --- | --- | --- |
| Rear camera (Back Over Prevention: Sensing System: Camera) | 2025-06 | 134 | 17 |
| Engine and Engine Cooling | 2026-12 | 220 | 98 |

**Checking the rear camera signal.** Polestar recalled 27,816 Polestar 2 cars for rear camera failures in [May 2025](https://static.nhtsa.gov/odi/rcl/2025/RCLRPT-25V280-1675.PDF), after a first recall in 2024. NHTSA [opened an inquiry](https://static.nhtsa.gov/odi/inv/2025/INCLA-RQ25004-57280.pdf) in July 2025 because owners still reported failures after the repair. A [further recall](https://static.nhtsa.gov/odi/rcl/2025/RCLRPT-25V615-7931.pdf) followed in September 2025.

I have not looked into the cause of the engine signal yet.

## Query tuning

The query counts complaints per make for one month. `EXPLAIN ANALYZE` showed that MySQL read all 152,676 complaints to find the 6,209 it needed. I added an index on `(received_date, vehicle_id)`: the date comes first for the `WHERE` range, the vehicle second for the `JOIN`.

| | Before | After |
| --- | --- | --- |
| Access to `complaints` | Full table scan | Covering index range scan |
| Rows read | 152,676 | 6,209 |
| Run time | 79.8 ms | 5.16 ms |

I ran the query several times and used the last run, because the first run can be slower while data is read from disk. The times are from my MacBook Air.

## Limits

- These are reports from vehicle owners, not confirmed defects.
- The numbers are counts, not rates per car on the road.
- News about a recall can lead more owners to report, so the peak does not have one proven cause.
- December 2026 is incomplete.

## How to run it

1. Download `COMPLAINTS_RECEIVED_2025-2026` from the NHTSA link above and unzip it into this folder.
2. Run `sql/01_create_tables.sql` in MySQL.
3. Run `pip install -r requirements.txt` and `python etl/02_load_data.py`.
4. Run `sql/03_analysis.sql` and `sql/04_query_tuning.sql`.

I built this project with Claude as an AI coding partner.
