CREATE DATABASE HospitalDB;
USE HospitalDB;
CREATE TABLE Department
(
    Dept_ID INT PRIMARY KEY,
    Dept_Name VARCHAR(100)
);
CREATE TABLE Bed
(
    Bed_ID INT PRIMARY KEY,
    Dept_ID INT,
    Bed_Status VARCHAR(20),

    FOREIGN KEY (Dept_ID)
    REFERENCES Department(Dept_ID)
);
CREATE TABLE Patient
(
    Patient_ID INT PRIMARY KEY,
    Patient_Name VARCHAR(100),
    Record_Status VARCHAR(20)
);
CREATE TABLE Patient_Bed
(
    Patient_ID INT PRIMARY KEY,
    Bed_ID INT,

    FOREIGN KEY (Patient_ID)
    REFERENCES Patient(Patient_ID),

    FOREIGN KEY (Bed_ID)
    REFERENCES Bed(Bed_ID)
);

INSERT INTO Department VALUES
(1, 'Khoa Noi'),
(2, 'Khoa Ngoai'),
(3, 'ICU');
INSERT INTO Bed VALUES
(101, 1, 'OCCUPIED'),
(102, 1, 'EMPTY'),
(201, 2, 'EMPTY'),
(202, 2, 'OCCUPIED'),
(301, 3, 'OCCUPIED');
INSERT INTO Patient VALUES
(1, 'Nguyen Van A', 'ACTIVE'),
(2, 'Tran Thi B', 'ACTIVE'),
(3, 'Le Van C', 'COMPLETED');
INSERT INTO Patient_Bed VALUES
(1, 101),
(2, 202),
(3, 301);

DELIMITER $$
CREATE PROCEDURE sp_FindEmptyBed
(
    IN p_Dept_ID INT,
    OUT p_Bed_ID INT,
    OUT p_Message VARCHAR(200)
)
BEGIN

    SELECT Bed_ID
    INTO p_Bed_ID
    FROM Bed
    WHERE Dept_ID = p_Dept_ID
    AND Bed_Status = 'EMPTY'
    LIMIT 1;
    IF p_Bed_ID IS NULL THEN
        SET p_Message =
        'Tu choi: Khoa da het giuong';
    ELSE
        SET p_Message =
        'Tim thay giuong trong';
    END IF;
END $$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE sp_TransferPatient
(
    IN p_Patient_ID INT,
    IN p_Dept_ID INT
)
BEGIN

    DECLARE v_Current_Bed_ID INT;
    DECLARE v_New_Bed_ID INT;
    DECLARE v_Patient_Status VARCHAR(20);
    DECLARE v_Message VARCHAR(300);
    START TRANSACTION;
    IF NOT EXISTS
    (
        SELECT *
        FROM Department
        WHERE Dept_ID = p_Dept_ID
    )
    THEN
        SELECT 'Loi: Dept_ID khong ton tai' AS Message;
        ROLLBACK;
    ELSE
        SELECT Record_Status
        INTO v_Patient_Status
        FROM Patient
        WHERE Patient_ID = p_Patient_ID;
        IF v_Patient_Status = 'COMPLETED' THEN
            SELECT 'Loi: Benh nhan da xuat vien' AS Message;
            ROLLBACK;
        ELSE
            SELECT Bed_ID
            INTO v_Current_Bed_ID
            FROM Patient_Bed
            WHERE Patient_ID = p_Patient_ID;
            UPDATE Bed
            SET Bed_Status = 'EMPTY'
            WHERE Bed_ID = v_Current_Bed_ID;
            CALL sp_FindEmptyBed
            (
                p_Dept_ID,
                v_New_Bed_ID,
                v_Message
            );
            IF v_New_Bed_ID IS NULL THEN
                SELECT v_Message AS Message;
                ROLLBACK;
            ELSE
                UPDATE Patient_Bed
                SET Bed_ID = v_New_Bed_ID
                WHERE Patient_ID = p_Patient_ID;
                UPDATE Bed
                SET Bed_Status = 'OCCUPIED'
                WHERE Bed_ID = v_New_Bed_ID;
                COMMIT;
                SELECT
                    'Chuyen khoa thanh cong' AS Message,
                    v_New_Bed_ID AS New_Bed;
            END IF;
        END IF;
    END IF;
END $$

DELIMITER ;
CALL sp_TransferPatient(1,2);
SELECT * FROM Bed;
SELECT * FROM Patient_Bed;