-- Add latitude and longitude columns to parking table for Google Maps integration
ALTER TABLE parking ADD COLUMN latitude DECIMAL(10, 8) NULL;
ALTER TABLE parking ADD COLUMN longitude DECIMAL(11, 8) NULL;

-- Add index for location-based queries
ALTER TABLE parking ADD INDEX idx_location_coords (latitude, longitude);

-- Optional: Update existing records with sample coordinates (replace with actual geocoding)
-- For demonstration, setting sample coordinates for Colombo, Sri Lanka
-- UPDATE parking SET latitude = 6.9271, longitude = 79.8612 WHERE id = 1;
-- Add more updates as needed for existing data
