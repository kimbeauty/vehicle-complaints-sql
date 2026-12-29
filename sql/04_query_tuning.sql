-- 04. Query tuning: complaints per make in June 2025
-- Run each EXPLAIN ANALYZE three times and compare the third runs,
-- because the first run can be slower while data is read from disk.
USE car_quality;

-- Before the index: full table scan
EXPLAIN ANALYZE
SELECT v.make, COUNT(*) AS complaints
FROM complaints AS co
JOIN vehicles AS v
  ON co.vehicle_id = v.vehicle_id
WHERE co.received_date >= '2025-06-01'
  AND co.received_date <  '2025-07-01'
GROUP BY v.make
ORDER BY complaints DESC
LIMIT 5;

-- received_date first for the WHERE range, vehicle_id second for the JOIN
CREATE INDEX idx_received_vehicle
ON complaints (received_date, vehicle_id);

-- After the index: covering index range scan
EXPLAIN ANALYZE
SELECT v.make, COUNT(*) AS complaints
FROM complaints AS co
JOIN vehicles AS v
  ON co.vehicle_id = v.vehicle_id
WHERE co.received_date >= '2025-06-01'
  AND co.received_date <  '2025-07-01'
GROUP BY v.make
ORDER BY complaints DESC
LIMIT 5;
