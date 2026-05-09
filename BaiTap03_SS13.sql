/* 
Phân tích & Giải pháp:
	Tạo bảng Price_Changes_Log để lưu:
	- Mã log
	- Mã thuốc
	- Giá cũ
	- Giá mới
	- Trạng thái (TĂNG GIÁ / GIẢM GIÁ)
	- Số tiền chênh lệch
	- Thời gian thay đổi

Xác định thời điểm kích hoạt Trigger: BEFORE UPDATE

Luồng logic xử lý:
	- Nếu giá nhập <= 0 => báo lỗi
	- Nếu giá mới khác giá cũ thì kiểm tra:
		+ Giá mới > Giá cũ => TĂNG GIÁ
		+ Giá mới < Giá cũ => GIẢM GIÁ
	- Nếu giá không đổi => không ghi log
*/

USE RikkeiClinicDB;

-- Tạo bảng Price_Changes_Log
CREATE TABLE Price_Changes_Log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    medicine_id INT NOT NULL,
    old_price DECIMAL(18,2) NOT NULL,
    new_price DECIMAL(18,2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    price_difference DECIMAL(18,2) NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (medicine_id) REFERENCES Medicines(medicine_id)
);

-- Tạo Trigger
DELIMITER //

CREATE TRIGGER Price_Changes
BEFORE UPDATE ON Medicines
FOR EACH ROW
BEGIN
    -- Kiểm tra giá không hợp lệ
    IF NEW.price <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Lỗi: Giá thuốc mới không hợp lệ';
    END IF;

    -- Nếu giá thay đổi thì ghi log
    IF NEW.price <> OLD.price THEN

        -- Tăng giá
        IF NEW.price > OLD.price THEN
            INSERT INTO Price_Changes_Log
            (medicine_id, old_price, new_price, status, price_difference)
            VALUES
            (OLD.medicine_id, OLD.price, NEW.price, 'TĂNG GIÁ', NEW.price - OLD.price);

        -- Giảm giá
        ELSE
            INSERT INTO Price_Changes_Log
            (medicine_id, old_price, new_price, status, price_difference)
            VALUES
            (OLD.medicine_id, OLD.price, NEW.price, 'GIẢM GIÁ', OLD.price - NEW.price);

        END IF;
    END IF;

END //

DELIMITER ;

-- KIỂM THỬ

-- 1. Tăng giá hợp lệ
UPDATE Medicines
SET price = 30000
WHERE medicine_id = 1;

-- 2. Giảm giá hợp lệ
UPDATE Medicines
SET price = 3000
WHERE medicine_id = 2;

-- 3. Cập nhật tồn kho (không sinh log)
UPDATE Medicines
SET stock = 500
WHERE medicine_id = 1;

-- 4. Giá âm (bị chặn)
UPDATE Medicines
SET price = -5000
WHERE medicine_id = 1;

-- Xem log
SELECT * FROM Price_Changes_Log;