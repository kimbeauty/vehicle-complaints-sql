-- 03. Analysis: from the overall picture to one vehicle model
USE car_quality;

-- 1. How many complaints are there?
SELECT COUNT(*)
FROM complaints;

-- 2. How many of them involved a crash?
SELECT COUNT(*)
FROM complaints
WHERE crash = 1;

-- 3. Which states report the most? (counts, not rates per registered car)
SELECT state, COUNT(*)
FROM complaints
GROUP BY state
ORDER BY COUNT(*) DESC
LIMIT 5;

-- 4. Join complaints to component names
SELECT cc.complaint_id, c.main_component
FROM complaint_components AS cc
JOIN components AS c
  ON cc.component_id = c.component_id
ORDER BY cc.complaint_id
LIMIT 8;

-- 5. Which component groups have the most complaints?
--    DISTINCT counts a complaint once even if it names several parts of a group
SELECT c.main_component,
       COUNT(DISTINCT cc.complaint_id) AS complaints
FROM complaint_components AS cc
JOIN components AS c
  ON cc.component_id = c.component_id
GROUP BY c.main_component
ORDER BY complaints DESC
LIMIT 10;

-- 6. Camera related components
SELECT c.component_name,
       COUNT(DISTINCT cc.complaint_id) AS complaints
FROM complaint_components AS cc
JOIN components AS c
  ON cc.component_id = c.component_id
WHERE c.component_name LIKE '%CAMERA%'
GROUP BY c.component_name
ORDER BY complaints DESC;

-- 7. Rear camera complaints per month
SELECT DATE_FORMAT(co.received_date, '%Y-%m') AS month,
       COUNT(DISTINCT co.complaint_id) AS complaints
FROM complaints AS co
JOIN complaint_components AS cc
  ON co.complaint_id = cc.complaint_id
JOIN components AS c
  ON cc.component_id = c.component_id
WHERE c.component_name = 'BACK OVER PREVENTION: SENSING SYSTEM: CAMERA'
GROUP BY month
ORDER BY month;

-- 8. Which make is behind the June and July 2025 peak?
SELECT v.make,
       COUNT(DISTINCT co.complaint_id) AS complaints
FROM complaints AS co
JOIN vehicles AS v
  ON co.vehicle_id = v.vehicle_id
JOIN complaint_components AS cc
  ON co.complaint_id = cc.complaint_id
JOIN components AS c
  ON cc.component_id = c.component_id
WHERE c.component_name = 'BACK OVER PREVENTION: SENSING SYSTEM: CAMERA'
  AND co.received_date >= '2025-06-01'
  AND co.received_date <  '2025-08-01'
GROUP BY v.make
ORDER BY complaints DESC
LIMIT 5;

-- 9. Change compared with the previous month (LAG)
WITH monthly AS (
  SELECT DATE_FORMAT(co.received_date, '%Y-%m') AS month,
         COUNT(DISTINCT co.complaint_id) AS complaints
  FROM complaints AS co
  JOIN complaint_components AS cc
    ON co.complaint_id = cc.complaint_id
  JOIN components AS c
    ON cc.component_id = c.component_id
  WHERE c.component_name = 'BACK OVER PREVENTION: SENSING SYSTEM: CAMERA'
  GROUP BY month
)
SELECT month,
       complaints,
       LAG(complaints) OVER (ORDER BY month) AS prev_month,
       complaints - LAG(complaints) OVER (ORDER BY month) AS diff
FROM monthly
ORDER BY month;

-- 10. Find sudden increases across all components:
--     at least 100 complaints and at least twice the previous month
WITH monthly AS (
  SELECT c.component_name,
         DATE_FORMAT(co.received_date, '%Y-%m') AS month,
         COUNT(DISTINCT co.complaint_id) AS complaints
  FROM complaints AS co
  JOIN complaint_components AS cc
    ON co.complaint_id = cc.complaint_id
  JOIN components AS c
    ON cc.component_id = c.component_id
  GROUP BY c.component_name, month
),
compared AS (
  SELECT component_name,
         month,
         complaints,
         LAG(complaints) OVER (PARTITION BY component_name ORDER BY month) AS prev_month
  FROM monthly
)
SELECT *
FROM compared
WHERE complaints >= 100
  AND complaints >= prev_month * 2
ORDER BY complaints / prev_month DESC;
