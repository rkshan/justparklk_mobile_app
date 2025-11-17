-- Create slot_status_log table for IoT slot monitoring
CREATE TABLE IF NOT EXISTS slot_status_log (
    id INT AUTO_INCREMENT PRIMARY KEY,
    parking_id INT NOT NULL,
    slot_number INT NOT NULL,
    status ENUM('available', 'occupied') NOT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_parking_slot (parking_id, slot_number),
    INDEX idx_timestamp (timestamp),
    FOREIGN KEY (parking_id) REFERENCES parking(id) ON DELETE CASCADE
);

-- Insert sample data for testing
INSERT INTO slot_status_log (parking_id, slot_number, status, timestamp) VALUES
(18, 1, 'available', NOW() - INTERVAL 1 HOUR),
(18, 1, 'occupied', NOW() - INTERVAL 30 MINUTE),
(18, 1, 'available', NOW() - INTERVAL 10 MINUTE);
