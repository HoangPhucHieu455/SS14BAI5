DELIMITER //

CREATE PROCEDURE FindEmptyBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)
BEGIN
    SELECT bed_id INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id AND patient_id IS NULL
    LIMIT 1;
END //

DELIMITER ;
DELIMITER //

CREATE PROCEDURE EmergencyAdmission(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_dept_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_bed_id INT;

    START TRANSACTION;

    -- Kiểm tra bệnh nhân đã có giường chưa
    IF EXISTS (SELECT 1 FROM Beds WHERE patient_id = p_patient_id) THEN
        ROLLBACK;
        SET p_message = 'Từ chối: Bệnh nhân đang lưu trú';
    ELSE
        -- Gọi procedure phụ để tìm giường trống
        CALL FindEmptyBed(p_dept_id, v_bed_id);

        IF v_bed_id IS NULL THEN
            ROLLBACK;
            SET p_message = 'Từ chối: Khoa hiện đã hết giường';
        ELSE
            -- Tạo lịch khám
            INSERT INTO Appointments (appointment_id, patient_id, doctor_id, appointment_date, status)
            VALUES (UUID_SHORT(), p_patient_id, p_doctor_id, p_appointment_date, 'Pending');

            -- Gán giường
            UPDATE Beds
            SET patient_id = p_patient_id
            WHERE bed_id = v_bed_id;

            COMMIT;
            SET p_message = 'Nhập viện thành công';
        END IF;
    END IF;
END //

DELIMITER ;
CALL EmergencyAdmission(3, 101, '2026-05-12 09:00:00', 2, @msg);
SELECT @msg;
-- Kết quả: "Nhập viện thành công"
CALL EmergencyAdmission(1, 102, '2026-05-12 09:00:00', 3, @msg);
SELECT @msg;
-- Kết quả: "Từ chối: Khoa hiện đã hết giường"
CALL EmergencyAdmission(2, 101, '2026-05-12 09:00:00', 1, @msg);
SELECT @msg;
-- Kết quả: "Từ chối: Bệnh nhân đang lưu trú"
CALL EmergencyAdmission(1, 101, '2026-05-12 09:00:00', 999, @msg);
SELECT @msg;
-- Kết quả: "Từ chối: Khoa hiện đã hết giường"
