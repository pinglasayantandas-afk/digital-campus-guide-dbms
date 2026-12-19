-- =====================================================================
-- DIGITAL CAMPUS GUIDE - FULL DBMS PROJECT SCRIPT (Phase 3 + Phase 4)
-- Academic DBMS project
-- Target: MySQL 8.0 (MySQL Workbench)
--
-- HOW TO RUN
--   Run the whole file in one go (Ctrl+Shift+Enter) for PART 1 to PART 4.
--   PART 5 (demonstrations): run each block separately to take screenshots.
--
-- NOTE: The next line drops the database if it already exists so the
--       script can be re-run from scratch. Remove it if you want to keep
--       an existing digital_campus_guide database.
-- =====================================================================

DROP DATABASE IF EXISTS digital_campus_guide;
CREATE DATABASE digital_campus_guide;
USE digital_campus_guide;

-- =====================================================================
-- PART 1: CREATE TABLES (12 BCNF tables)
-- =====================================================================

CREATE TABLE Building (
    building_id      INT PRIMARY KEY AUTO_INCREMENT,
    building_name    VARCHAR(100) NOT NULL UNIQUE,
    building_code    VARCHAR(10) NOT NULL,
    number_of_floors INT NOT NULL CHECK (number_of_floors > 0),
    latitude         DECIMAL(9,6) NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude        DECIMAL(9,6) NOT NULL CHECK (longitude BETWEEN -180 AND 180)
);

CREATE TABLE Category (
    category_id    INT PRIMARY KEY AUTO_INCREMENT,
    category_name  VARCHAR(50) NOT NULL UNIQUE,
    icon_reference VARCHAR(100)
);

CREATE TABLE Location (
    location_id   INT PRIMARY KEY AUTO_INCREMENT,
    building_id   INT NOT NULL,
    location_name VARCHAR(100) NOT NULL,
    floor_number  INT NOT NULL DEFAULT 0,
    room_number   VARCHAR(20),
    description   VARCHAR(255),
    status        VARCHAR(25) NOT NULL DEFAULT 'Active'
                  CHECK (status IN ('Active', 'Temporarily Closed', 'Under Renovation')),
    FOREIGN KEY (building_id) REFERENCES Building(building_id)
);

CREATE TABLE Location_Category (
    location_category_id INT PRIMARY KEY AUTO_INCREMENT,
    location_id          INT NOT NULL,
    category_id          INT NOT NULL,
    is_primary_category  BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (location_id, category_id),
    FOREIGN KEY (location_id) REFERENCES Location(location_id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES Category(category_id)
);

CREATE TABLE Operating_Hours (
    hours_id          INT PRIMARY KEY AUTO_INCREMENT,
    location_id       INT NOT NULL,
    day_of_week       VARCHAR(10) NOT NULL
                      CHECK (day_of_week IN ('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday')),
    opening_time      TIME,
    closing_time      TIME,
    is_closed_all_day BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (location_id, day_of_week),
    CHECK (is_closed_all_day = TRUE
           OR (opening_time IS NOT NULL AND closing_time IS NOT NULL AND opening_time < closing_time)),
    FOREIGN KEY (location_id) REFERENCES Location(location_id) ON DELETE CASCADE
);

CREATE TABLE Starting_Point (
    starting_point_id INT PRIMARY KEY AUTO_INCREMENT,
    point_name        VARCHAR(100) NOT NULL UNIQUE,
    latitude          DECIMAL(9,6) NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude         DECIMAL(9,6) NOT NULL CHECK (longitude BETWEEN -180 AND 180)
);

CREATE TABLE Route_Estimate (
    estimate_id            INT PRIMARY KEY AUTO_INCREMENT,
    starting_point_id      INT NOT NULL,
    location_id            INT NOT NULL,
    distance_meters        INT NOT NULL CHECK (distance_meters >= 0),
    estimated_walk_minutes INT NOT NULL CHECK (estimated_walk_minutes > 0),
    last_calculated_date   DATE NOT NULL,
    UNIQUE (starting_point_id, location_id),
    FOREIGN KEY (starting_point_id) REFERENCES Starting_Point(starting_point_id) ON DELETE CASCADE,
    FOREIGN KEY (location_id) REFERENCES Location(location_id) ON DELETE CASCADE
);

CREATE TABLE Users (
    user_id       INT PRIMARY KEY AUTO_INCREMENT,
    full_name     VARCHAR(100) NOT NULL,
    email         VARCHAR(100) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(10) NOT NULL CHECK (role IN ('Staff', 'Admin')),
    date_joined   DATE NOT NULL DEFAULT (CURRENT_DATE)
);

CREATE TABLE Staff_Location (
    staff_location_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id           INT NOT NULL,
    location_id       INT NOT NULL,
    designation       VARCHAR(100),
    UNIQUE (user_id, location_id),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (location_id) REFERENCES Location(location_id) ON DELETE CASCADE
);

CREATE TABLE Correction_Request (
    request_id        INT PRIMARY KEY AUTO_INCREMENT,
    submitted_by      INT NOT NULL,
    location_id       INT NOT NULL,
    resolved_by       INT,
    issue_description VARCHAR(500) NOT NULL,
    date_submitted    DATE NOT NULL DEFAULT (CURRENT_DATE),
    status            VARCHAR(10) NOT NULL DEFAULT 'Pending'
                      CHECK (status IN ('Pending', 'Approved', 'Rejected')),
    resolution_date   DATE,
    CHECK ((status = 'Pending' AND resolution_date IS NULL AND resolved_by IS NULL)
        OR (status <> 'Pending' AND resolution_date IS NOT NULL AND resolved_by IS NOT NULL)),
    CHECK (resolution_date IS NULL OR resolution_date >= date_submitted),
    FOREIGN KEY (submitted_by) REFERENCES Users(user_id),
    FOREIGN KEY (location_id)  REFERENCES Location(location_id),
    FOREIGN KEY (resolved_by)  REFERENCES Users(user_id)
);

CREATE TABLE Admin_Log (
    log_id      INT PRIMARY KEY AUTO_INCREMENT,
    user_id     INT NOT NULL,
    action_type VARCHAR(30) NOT NULL
                CHECK (action_type IN ('Add Building','Add Location','Edit Location','Close Location','Resolve Correction Request')),
    action_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    notes       VARCHAR(255),
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

CREATE TABLE Search_Log (
    search_log_id INT PRIMARY KEY AUTO_INCREMENT,
    location_id   INT,
    search_term   VARCHAR(100) NOT NULL,
    search_date   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    result_found  BOOLEAN NOT NULL,
    FOREIGN KEY (location_id) REFERENCES Location(location_id) ON DELETE SET NULL
);

-- =====================================================================
-- PART 2: SAMPLE DATA (parent tables first)
-- =====================================================================

INSERT INTO Building (building_name, building_code, number_of_floors, latitude, longitude) VALUES
 ('Central Library Block', 'LIB', 4, 30.516240, 76.659780),
 ('Turing Computer Science Block', 'CSB', 5, 30.517110, 76.660420),
 ('Student Activity & Cafeteria Center', 'SAC', 2, 30.515480, 76.658910);

INSERT INTO Category (category_name, icon_reference) VALUES
 ('Library & Study', 'icon_library.svg'),
 ('Academic Lab', 'icon_lab.svg'),
 ('Dining & Cafeteria', 'icon_cafeteria.svg');

INSERT INTO Location (building_id, location_name, floor_number, room_number, description, status) VALUES
 (1, 'Digital Reading Hall', 2, '204', 'Quiet study zone with high-speed Wi-Fi and power outlets', 'Active'),
 (2, 'Database Systems Lab', 3, '308', 'DBMS and SQL workstation lab for CSE students', 'Active'),
 (3, 'Main Campus Food Court', 0, NULL, 'Ground floor multi-cuisine dining hall', 'Active');

INSERT INTO Location_Category (location_id, category_id, is_primary_category) VALUES
 (1, 1, TRUE),
 (2, 2, TRUE),
 (3, 3, TRUE);

INSERT INTO Operating_Hours (location_id, day_of_week, opening_time, closing_time, is_closed_all_day) VALUES
 (1, 'Monday', '08:00:00', '22:00:00', FALSE),
 (1, 'Sunday', NULL, NULL, TRUE),
 (2, 'Monday', '09:00:00', '17:00:00', FALSE),
 (3, 'Monday', '07:30:00', '21:30:00', FALSE);

INSERT INTO Starting_Point (point_name, latitude, longitude) VALUES
 ('Main Campus Gate 1', 30.514900, 76.658100),
 ('Boys Hostel Quadrangle', 30.518050, 76.661200);

INSERT INTO Route_Estimate (starting_point_id, location_id, distance_meters, estimated_walk_minutes, last_calculated_date) VALUES
 (1, 1, 240, 3, '2026-10-15'),
 (1, 2, 380, 5, '2026-10-15'),
 (2, 3, 450, 6, '2026-10-20');

INSERT INTO Users (full_name, email, password_hash, role, date_joined) VALUES
 ('Demo Staff One', 'staff.one@example.com', 'hash_pw_901a', 'Staff', '2025-07-10'),
 ('Demo Staff Two', 'staff.two@example.com', 'hash_pw_902b', 'Staff', '2025-08-01'),
 ('Demo Admin', 'admin@example.com', 'hash_pw_999z', 'Admin', '2025-06-15');

INSERT INTO Staff_Location (user_id, location_id, designation) VALUES
 (1, 2, 'Lab In-Charge'),
 (2, 1, 'Chief Librarian');

INSERT INTO Correction_Request (submitted_by, location_id, resolved_by, issue_description, date_submitted, status, resolution_date) VALUES
 (1, 2, 3, 'Update Monday closing time from 17:00 to 18:00 during project week', '2026-11-01', 'Approved', '2026-11-02'),
 (2, 1, NULL, 'Add wheelchair ramp accessibility note in description', '2026-11-10', 'Pending', NULL);

INSERT INTO Admin_Log (user_id, action_type, action_date, notes) VALUES
 (3, 'Add Building', '2026-10-12 10:15:00', 'Added Central Library Block (LIB)'),
 (3, 'Resolve Correction Request', '2026-11-02 14:30:00', 'Approved request #1 for Database Systems Lab');

INSERT INTO Search_Log (location_id, search_term, search_date, result_found) VALUES
 (2, 'Database Lab', '2026-11-11 09:45:00', TRUE),
 (NULL, 'Swimming Pool', '2026-11-11 11:20:00', FALSE);

-- =====================================================================
-- PART 3: PHASE 3 JOIN QUERIES (run separately for screenshots)
-- =====================================================================

-- Query 1: Locations with building and primary category (4-table join)
SELECT l.location_id, l.location_name, b.building_name, b.building_code,
       l.floor_number, l.room_number, c.category_name
FROM Location l
JOIN Building b ON l.building_id = b.building_id
JOIN Location_Category lc ON l.location_id = lc.location_id AND lc.is_primary_category = TRUE
JOIN Category c ON lc.category_id = c.category_id;

-- Query 2: Route estimates (M:N through Route_Estimate)
SELECT sp.point_name, l.location_name, b.building_code,
       re.distance_meters, re.estimated_walk_minutes, re.last_calculated_date
FROM Route_Estimate re
JOIN Starting_Point sp ON re.starting_point_id = sp.starting_point_id
JOIN Location l ON re.location_id = l.location_id
JOIN Building b ON l.building_id = b.building_id;

-- Query 3: Correction request workflow
SELECT cr.request_id, u_sub.full_name AS Submitted_By, l.location_name,
       cr.status, u_res.full_name AS Resolved_By, cr.resolution_date
FROM Correction_Request cr
JOIN Users u_sub ON cr.submitted_by = u_sub.user_id
JOIN Location l ON cr.location_id = l.location_id
LEFT JOIN Users u_res ON cr.resolved_by = u_res.user_id;

-- Query 4: Operating hours
SELECT l.location_name, oh.day_of_week, oh.opening_time, oh.closing_time, oh.is_closed_all_day
FROM Operating_Hours oh
JOIN Location l ON oh.location_id = l.location_id;

-- Query 5: Foreign key violation demo (EXPECTED TO FAIL - Error 1452).
-- Uncomment only when you want the error screenshot; it stops a full-script run.
-- INSERT INTO Location (building_id, location_name, floor_number)
-- VALUES (999, 'Invalid Block Room', 1);

-- =====================================================================
-- PART 4: PHASE 4 STORED PROGRAMS
-- Creation order: functions -> cursors -> procedures -> triggers
-- (triggers are created after the sample data, as in the report)
-- =====================================================================

DELIMITER $$

-- ---------------------------------------------------------------------
-- FUNCTION 1: fn_location_open_status
-- ---------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_location_open_status$$
CREATE FUNCTION fn_location_open_status(
    p_location_id INT,
    p_day         VARCHAR(10),
    p_check_time  TIME
)
RETURNS VARCHAR(20)
READS SQL DATA
BEGIN
    DECLARE v_status VARCHAR(25);
    DECLARE v_open   TIME;
    DECLARE v_close  TIME;
    DECLARE v_closed BOOLEAN;
    DECLARE v_found  INT DEFAULT 1;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    IF p_location_id IS NULL OR p_location_id <= 0
       OR p_day IS NULL OR p_check_time IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Valid location, day and time are required';
    END IF;

    SELECT l.status, oh.opening_time, oh.closing_time, oh.is_closed_all_day
    INTO v_status, v_open, v_close, v_closed
    FROM Location AS l
    LEFT JOIN Operating_Hours AS oh
           ON oh.location_id = l.location_id
          AND oh.day_of_week = p_day
    WHERE l.location_id = p_location_id;

    IF v_found = 0 THEN
        RETURN 'NOT FOUND';
    END IF;

    IF v_status <> 'Active' THEN
        RETURN 'INACTIVE';
    END IF;

    IF v_closed IS NULL OR v_closed = TRUE THEN
        RETURN 'CLOSED';
    END IF;

    IF p_check_time >= v_open AND p_check_time < v_close THEN
        RETURN 'OPEN';
    END IF;

    RETURN 'CLOSED';
END$$

-- ---------------------------------------------------------------------
-- FUNCTION 2: fn_route_walk_minutes
-- ---------------------------------------------------------------------
DROP FUNCTION IF EXISTS fn_route_walk_minutes$$
CREATE FUNCTION fn_route_walk_minutes(
    p_starting_point_id INT,
    p_location_id       INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_minutes INT;
    DECLARE v_found   INT DEFAULT 1;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    IF p_starting_point_id IS NULL OR p_starting_point_id <= 0
       OR p_location_id IS NULL OR p_location_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Starting point and location IDs must be positive';
    END IF;

    SELECT estimated_walk_minutes
    INTO v_minutes
    FROM Route_Estimate
    WHERE starting_point_id = p_starting_point_id
      AND location_id = p_location_id;

    IF v_found = 0 THEN
        RETURN NULL;
    END IF;

    RETURN v_minutes;
END$$

-- ---------------------------------------------------------------------
-- CURSOR 1: cur_location_pending_requests
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS cur_location_pending_requests$$
CREATE PROCEDURE cur_location_pending_requests()
BEGIN
    DECLARE v_done          INT DEFAULT 0;
    DECLARE v_location_id   INT;
    DECLARE v_location_name VARCHAR(100);
    DECLARE v_pending_count INT DEFAULT 0;

    DECLARE location_cursor CURSOR FOR
        SELECT l.location_id, l.location_name,
               COUNT(cr.request_id) AS pending_count
        FROM Location AS l
        LEFT JOIN Correction_Request AS cr
               ON cr.location_id = l.location_id
              AND cr.status = 'Pending'
        GROUP BY l.location_id, l.location_name
        ORDER BY l.location_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_location_pending_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_location_pending_report;
    CREATE TEMPORARY TABLE tmp_location_pending_report (
        location_id           INT,
        location_name         VARCHAR(100),
        pending_request_count INT
    );

    OPEN location_cursor;
    location_loop: LOOP
        FETCH location_cursor
        INTO v_location_id, v_location_name, v_pending_count;

        IF v_done = 1 THEN
            LEAVE location_loop;
        END IF;

        INSERT INTO tmp_location_pending_report
        VALUES (v_location_id, v_location_name, v_pending_count);
    END LOOP;
    CLOSE location_cursor;

    SELECT location_id, location_name, pending_request_count
    FROM tmp_location_pending_report
    ORDER BY location_id;
END$$

-- ---------------------------------------------------------------------
-- CURSOR 2: cur_route_distance_review
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS cur_route_distance_review$$
CREATE PROCEDURE cur_route_distance_review()
BEGIN
    DECLARE v_done          INT DEFAULT 0;
    DECLARE v_point_name    VARCHAR(100);
    DECLARE v_location_name VARCHAR(100);
    DECLARE v_distance      INT;
    DECLARE v_walk_minutes  INT;
    DECLARE v_route_class   VARCHAR(20);

    DECLARE route_cursor CURSOR FOR
        SELECT sp.point_name, l.location_name,
               re.distance_meters, re.estimated_walk_minutes
        FROM Route_Estimate AS re
        JOIN Starting_Point AS sp
          ON sp.starting_point_id = re.starting_point_id
        JOIN Location AS l
          ON l.location_id = re.location_id
        ORDER BY re.estimate_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_route_review;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_route_review;
    CREATE TEMPORARY TABLE tmp_route_review (
        starting_point         VARCHAR(100),
        destination_location   VARCHAR(100),
        distance_meters        INT,
        estimated_walk_minutes INT,
        route_classification   VARCHAR(20)
    );

    OPEN route_cursor;
    route_loop: LOOP
        FETCH route_cursor
        INTO v_point_name, v_location_name, v_distance, v_walk_minutes;

        IF v_done = 1 THEN
            LEAVE route_loop;
        END IF;

        IF v_distance <= 300 THEN
            SET v_route_class = 'Very Short';
        ELSEIF v_distance <= 600 THEN
            SET v_route_class = 'Short';
        ELSEIF v_distance <= 1000 THEN
            SET v_route_class = 'Moderate';
        ELSE
            SET v_route_class = 'Long';
        END IF;

        INSERT INTO tmp_route_review
        VALUES (v_point_name, v_location_name, v_distance, v_walk_minutes, v_route_class);
    END LOOP;
    CLOSE route_cursor;

    SELECT starting_point, destination_location, distance_meters,
           estimated_walk_minutes, route_classification
    FROM tmp_route_review;
END$$

-- ---------------------------------------------------------------------
-- PROCEDURE 1: sp_resolve_correction_request
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_resolve_correction_request$$
CREATE PROCEDURE sp_resolve_correction_request(
    IN  p_request_id INT,
    IN  p_admin_id   INT,
    IN  p_decision   VARCHAR(10),
    OUT p_message    VARCHAR(255)
)
BEGIN
    DECLARE v_status  VARCHAR(10);
    DECLARE v_role    VARCHAR(10);
    DECLARE v_missing INT DEFAULT 0;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_missing = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_message = NULL;

    IF p_decision NOT IN ('Approved', 'Rejected') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Decision must be Approved or Rejected';
    END IF;

    START TRANSACTION;

    SELECT status
    INTO v_status
    FROM Correction_Request
    WHERE request_id = p_request_id
    FOR UPDATE;

    IF v_missing = 1 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Correction request does not exist';
    END IF;

    SET v_missing = 0;

    SELECT role
    INTO v_role
    FROM Users
    WHERE user_id = p_admin_id;

    IF v_missing = 1 OR v_role <> 'Admin' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only a valid Admin user can resolve requests';
    END IF;

    IF v_status <> 'Pending' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only Pending requests can be resolved';
    END IF;

    UPDATE Correction_Request
    SET status = p_decision,
        resolved_by = p_admin_id,
        resolution_date = CURRENT_DATE
    WHERE request_id = p_request_id;

    COMMIT;

    SET p_message = CONCAT('Request ', p_request_id, ' was ', p_decision, '.');
END$$

-- ---------------------------------------------------------------------
-- PROCEDURE 2: sp_assign_staff_to_location
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS sp_assign_staff_to_location$$
CREATE PROCEDURE sp_assign_staff_to_location(
    IN  p_user_id     INT,
    IN  p_location_id INT,
    IN  p_designation VARCHAR(100),
    OUT p_message     VARCHAR(255)
)
BEGIN
    DECLARE v_role    VARCHAR(10);
    DECLARE v_count   INT DEFAULT 0;
    DECLARE v_missing INT DEFAULT 0;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_missing = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_message = NULL;

    IF p_designation IS NULL OR TRIM(p_designation) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Designation cannot be empty';
    END IF;

    START TRANSACTION;

    SELECT role
    INTO v_role
    FROM Users
    WHERE user_id = p_user_id;

    IF v_missing = 1 OR v_role <> 'Staff' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'The selected user must be an existing Staff member';
    END IF;

    SELECT COUNT(*)
    INTO v_count
    FROM Location
    WHERE location_id = p_location_id;

    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Location does not exist';
    END IF;

    INSERT INTO Staff_Location (user_id, location_id, designation)
    VALUES (p_user_id, p_location_id, p_designation);

    COMMIT;

    SET p_message = CONCAT('Staff member ', p_user_id,
                           ' assigned to location ', p_location_id, '.');
END$$

-- ---------------------------------------------------------------------
-- TRIGGER 1: trg_correction_request_before_insert
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_correction_request_before_insert$$
CREATE TRIGGER trg_correction_request_before_insert
BEFORE INSERT ON Correction_Request
FOR EACH ROW
BEGIN
    DECLARE v_role    VARCHAR(10);
    DECLARE v_missing INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_missing = 1;

    SELECT role
    INTO v_role
    FROM Users
    WHERE user_id = NEW.submitted_by;

    IF v_missing = 1 OR v_role <> 'Staff' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A correction request must be submitted by an existing Staff user';
    END IF;

    IF NEW.status <> 'Pending'
       OR NEW.resolved_by IS NOT NULL
       OR NEW.resolution_date IS NOT NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'New correction requests must begin in Pending status';
    END IF;

    IF TRIM(NEW.issue_description) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Issue description cannot be empty';
    END IF;
END$$

-- ---------------------------------------------------------------------
-- TRIGGER 2: trg_correction_request_after_update
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS trg_correction_request_after_update$$
CREATE TRIGGER trg_correction_request_after_update
AFTER UPDATE ON Correction_Request
FOR EACH ROW
BEGIN
    DECLARE v_role    VARCHAR(10);
    DECLARE v_missing INT DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_missing = 1;

    IF OLD.status = 'Pending'
       AND NEW.status IN ('Approved', 'Rejected') THEN

        SELECT role
        INTO v_role
        FROM Users
        WHERE user_id = NEW.resolved_by;

        IF v_missing = 1 OR v_role <> 'Admin' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'A correction request must be resolved by a valid Admin user';
        END IF;

        IF NEW.resolved_by IS NULL OR NEW.resolution_date IS NULL THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Resolution requires an Admin ID and resolution date';
        END IF;

        INSERT INTO Admin_Log (user_id, action_type, action_date, notes)
        VALUES (
            NEW.resolved_by,
            'Resolve Correction Request',
            CURRENT_TIMESTAMP,
            CONCAT('Request #', NEW.request_id, ' changed from Pending to ', NEW.status)
        );
    END IF;
END$$

DELIMITER ;

-- =====================================================================
-- PART 5: DEMONSTRATIONS (run each block separately for screenshots)
-- =====================================================================

-- A. CURSOR 1
CALL cur_location_pending_requests();

-- B. CURSOR 2
CALL cur_route_distance_review();

-- C. STORED PROCEDURE 1 (request 2 is Pending, user 3 is Admin)
SET @result_message = '';
CALL sp_resolve_correction_request(2, 3, 'Approved', @result_message);
SELECT @result_message AS result_message;

SELECT request_id, status, resolved_by, resolution_date
FROM Correction_Request
WHERE request_id = 2;

-- The AFTER UPDATE trigger should have added this audit row
SELECT log_id, user_id, action_type, action_date, notes
FROM Admin_Log
ORDER BY log_id DESC
LIMIT 1;

-- C-error (optional). Invalid decision -> error. Uncomment to demo, run alone.
-- SET @error_message = '';
-- CALL sp_resolve_correction_request(2, 3, 'Waiting', @error_message);

-- D. STORED PROCEDURE 2 (user 1 is Staff, not yet assigned to location 3)
SET @assignment_message = '';
CALL sp_assign_staff_to_location(1, 3, 'Cafeteria Supervisor', @assignment_message);
SELECT @assignment_message AS result_message;

SELECT user_id, location_id, designation
FROM Staff_Location
WHERE user_id = 1 AND location_id = 3;

-- E. FUNCTION 1
SELECT fn_location_open_status(1, 'Monday', '10:00:00')   AS monday_status;
SELECT fn_location_open_status(1, 'Sunday', '10:00:00')   AS sunday_status;
SELECT fn_location_open_status(999, 'Monday', '10:00:00') AS unknown_location_status;

-- F. FUNCTION 2
SELECT fn_route_walk_minutes(1, 1) AS walk_minutes_to_reading_hall;
SELECT fn_route_walk_minutes(1, 2) AS walk_minutes_to_database_lab;
SELECT fn_route_walk_minutes(1, 3) AS missing_route_minutes;

-- G. TRIGGER 1 - valid insert (should succeed; user 1 is Staff)
INSERT INTO Correction_Request (submitted_by, location_id, issue_description)
VALUES (1, 3, 'The cafeteria location sign needs correction.');

SELECT request_id, submitted_by, location_id, issue_description, status
FROM Correction_Request
ORDER BY request_id DESC
LIMIT 1;

-- G-error (optional). Admin (user 3) cannot submit -> trigger error. Run alone.
-- INSERT INTO Correction_Request (submitted_by, location_id, issue_description)
-- VALUES (3, 3, 'Invalid request submitted by Admin');

-- H. TRIGGER 2 - automatic audit (resolve the newest Pending request)
SET @new_request_id = (SELECT MAX(request_id) FROM Correction_Request);

UPDATE Correction_Request
SET status = 'Rejected',
    resolved_by = 3,
    resolution_date = CURRENT_DATE
WHERE request_id = @new_request_id
  AND status = 'Pending';

SELECT request_id, status, resolved_by, resolution_date
FROM Correction_Request
WHERE request_id = @new_request_id;

SELECT log_id, user_id, action_type, notes
FROM Admin_Log
ORDER BY log_id DESC
LIMIT 1;

-- =====================================================================
-- PART 6: FINAL VERIFICATION
-- =====================================================================
SHOW TABLES;

SELECT 'Building' AS table_name, COUNT(*) AS total_rows FROM Building
UNION ALL SELECT 'Category', COUNT(*) FROM Category
UNION ALL SELECT 'Location', COUNT(*) FROM Location
UNION ALL SELECT 'Location_Category', COUNT(*) FROM Location_Category
UNION ALL SELECT 'Operating_Hours', COUNT(*) FROM Operating_Hours
UNION ALL SELECT 'Starting_Point', COUNT(*) FROM Starting_Point
UNION ALL SELECT 'Route_Estimate', COUNT(*) FROM Route_Estimate
UNION ALL SELECT 'Users', COUNT(*) FROM Users
UNION ALL SELECT 'Staff_Location', COUNT(*) FROM Staff_Location
UNION ALL SELECT 'Correction_Request', COUNT(*) FROM Correction_Request
UNION ALL SELECT 'Admin_Log', COUNT(*) FROM Admin_Log
UNION ALL SELECT 'Search_Log', COUNT(*) FROM Search_Log;
