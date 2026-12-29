-- 01. Create the car_quality database and its four tables.
-- Running this again empties and recreates only these four tables.

CREATE DATABASE IF NOT EXISTS car_quality CHARACTER SET utf8mb4;
USE car_quality;

DROP TABLE IF EXISTS complaint_components;
DROP TABLE IF EXISTS complaints;
DROP TABLE IF EXISTS components;
DROP TABLE IF EXISTS vehicles;

-- One row per make, model and model year
CREATE TABLE vehicles (
    vehicle_id   INT PRIMARY KEY,
    make         VARCHAR(50) NOT NULL,
    model        VARCHAR(80) NOT NULL,
    model_year   SMALLINT,                      -- NULL if unknown
    UNIQUE (make, model, model_year)
);

-- main_component is the top level group, component_name the full original name
CREATE TABLE components (
    component_id    INT PRIMARY KEY,
    main_component  VARCHAR(100) NOT NULL,
    component_name  VARCHAR(200) NOT NULL UNIQUE
);

-- One row per complaint
CREATE TABLE complaints (
    complaint_id   INT PRIMARY KEY,             -- ODINO in the source file
    vehicle_id     INT NOT NULL,
    received_date  DATE NOT NULL,
    incident_date  DATE,
    state          CHAR(2),
    crash          BOOLEAN NOT NULL,
    fire           BOOLEAN NOT NULL,
    injured        SMALLINT NOT NULL,
    deaths         SMALLINT NOT NULL,
    description    TEXT,
    FOREIGN KEY (vehicle_id) REFERENCES vehicles (vehicle_id)
);

-- One complaint can name several components
CREATE TABLE complaint_components (
    complaint_id  INT NOT NULL,
    component_id  INT NOT NULL,
    PRIMARY KEY (complaint_id, component_id),
    FOREIGN KEY (complaint_id) REFERENCES complaints (complaint_id),
    FOREIGN KEY (component_id) REFERENCES components (component_id)
);

SHOW TABLES;
