// utils/api.js
const API_BASE_URL = 'http://localhost:5000/api';

class ApiService {
    // Helper method for making API calls
    static async request(endpoint, options = {}) {
        const url = `${API_BASE_URL}${endpoint}`;
        const config = {
            headers: {
                'Content-Type': 'application/json',
                ...options.headers,
            },
            ...options,
        };

        try {
            const response = await fetch(url, config);
            const data = await response.json();
            
            if (!response.ok) {
                throw new Error(data.message || 'API request failed');
            }
            
            return data;
        } catch (error) {
            console.error('API Error:', error);
            throw error;
        }
    }

    // Parking related methods
    static async searchParking(location, fromTime, toTime, date) {
        const params = new URLSearchParams({
            location: location || '',
            fromTime: fromTime || '',
            toTime: toTime || '',
            date: date || ''
        });
        
        return this.request(`/parking/search?${params}`);
    }

    static async getParkingDetails(parkingId) {
        return this.request(`/parking/${parkingId}`);
    }

    static async checkAvailability(parkingLotId, arrivalTime, departureTime, date) {
        return this.request('/parking/check-availability', {
            method: 'POST',
            body: JSON.stringify({
                parkingLotId,
                arrivalTime,
                departureTime,
                date
            }),
        });
    }

    // Booking related methods
    static async createBooking(bookingData) {
        return this.request('/booking/create', {
            method: 'POST',
            body: JSON.stringify(bookingData),
        });
    }

    static async getBookingDetails(bookingId) {
        return this.request(`/booking/${bookingId}`);
    }

    static async updateBookingStatus(bookingId, status, paymentStatus) {
        return this.request(`/booking/${bookingId}/status`, {
            method: 'PATCH',
            body: JSON.stringify({ status, paymentStatus }),
        });
    }

    // Payment related methods
    static async processPayment(paymentData) {
        return this.request('/payment/process', {
            method: 'POST',
            body: JSON.stringify(paymentData),
        });
    }

    static async getPaymentDetails(bookingId) {
        return this.request(`/payment/${bookingId}`);
    }
}

export default ApiService;