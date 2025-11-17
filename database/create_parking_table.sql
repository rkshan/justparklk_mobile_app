-- Create parking table for JustPark application
CREATE TABLE IF NOT EXISTS parking (
    id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    location VARCHAR(255) NOT NULL,
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),
    available_slots INT NOT NULL DEFAULT 0,
    total_slots INT NOT NULL DEFAULT 1,
    price_per_hour DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    contact_name VARCHAR(255),
    contact_number VARCHAR(20),
    status ENUM('active', 'inactive', 'pending') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- Create index for faster location searches
CREATE INDEX idx_location ON parking(location);
CREATE INDEX idx_status ON parking(status);

-- Insert some sample parking data for testing
INSERT INTO parking (title, location, latitude, longitude, available_slots, total_slots, price_per_hour, contact_name, contact_number, status) VALUES
('City Center Parking', 'Colombo', 6.9271, 79.8612, 25, 50, 150.00, 'John Silva', '0771234567', 'active'),
('Makumbura Public Parking', 'Makubura', 6.9850, 80.2143, 15, 30, 100.00, 'Nimal Perera', '0772345678', 'active'),
('Kandy City Parking', 'Kandy', 7.2906, 80.6337, 40, 60, 120.00, 'Sunil Fernando', '0773456789', 'active'),
('Galle Fort Parking', 'Galle', 6.0367, 80.2170, 10, 20, 80.00, 'Kamal Mendis', '0774567890', 'active'),
('Negombo Beach Parking', 'Negombo', 7.2083, 79.8358, 20, 35, 90.00, 'Ruwan Dias', '0775678901', 'active');
