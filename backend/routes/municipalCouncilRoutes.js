import React, { useState, useEffect } from 'react';
import { MapPin, FileText, Image, User, Calendar, MessageSquare } from 'lucide-react';
import MunicipleNavbar from './MunicipleNavbar';
import axios from 'axios';

// Supabase config
const SUPABASE_URL = "https://wcrswripftjkydzpxwor.supabase.co";
const SUPABASE_BUCKET = "pdfs"; // Change if your bucket name is different

function getSupabaseFileUrl(filename) {
  if (!filename) return "#";
  return `${SUPABASE_URL}/storage/v1/object/public/${SUPABASE_BUCKET}/${filename}`;
}

function VerifyUsersNew() {
  const [activeFilter, setActiveFilter] = useState('All');
  const [adminComment, setAdminComment] = useState('');
  const [pendingSpots, setPendingSpots] = useState([]);
  const [selectedListing, setSelectedListing] = useState(null);
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);

  useEffect(() => {
    fetchPendingSpots();
  }, []);

  const fetchPendingSpots = async () => {
    try {
      const token = localStorage.getItem('token');
      const response = await axios.get('http://localhost:5000/api/municipal/verify/parking', {
        headers: {
          Authorization: `Bearer ${token}`
        }
      });

      if (response.data.success) {
        setPendingSpots(response.data.pendingSpots);
        if (response.data.pendingSpots.length > 0) {
          setSelectedListing(response.data.pendingSpots[0]);
        }
      }
    } catch (error) {
      console.error('Error fetching pending spots:', error);
      setError('Failed to load pending spots. Please check your connection or login.');
    } finally {
      setLoading(false);
    }
  };

  const filters = ['All', 'Pending', 'Approved', 'Rejected'];

  const getStatusBadgeClass = (status) => {
    switch (status?.toLowerCase()) {
      case 'pending':
        return 'bg-yellow-500 text-white';
      case 'approved':
        return 'bg-green-500 text-white';
      case 'rejected':
        return 'bg-red-500 text-white';
      default:
        return 'bg-gray-500 text-white';
    }
  };

  const handleApprove = async () => {
    if (!selectedListing) return;

    setSubmitting(true);
    try {
      const token = localStorage.getItem('token');
      const response = await axios.post('http://localhost:5000/api/municipal/verify/parking', {
        parkingId: selectedListing.id,
        action: 'approve',
        adminComment: adminComment
      }, {
        headers: {
          Authorization: `Bearer ${token}`
        }
      });

      if (response.data.success) {
        alert('Parking spot approved successfully!');
        setAdminComment('');
        fetchPendingSpots();
      } else {
        alert('Failed to approve parking spot');
      }
    } catch (error) {
      console.error('Error approving parking spot:', error);
      alert('Error approving parking spot');
    } finally {
      setSubmitting(false);
    }
  };

  const handleReject = async () => {
    if (!selectedListing) return;

    setSubmitting(true);
    try {
      const token = localStorage.getItem('token');
      const response = await axios.post('http://localhost:5000/api/municipal/verify/parking', {
        parkingId: selectedListing.id,
        action: 'reject',
        adminComment: adminComment
      }, {
        headers: {
          Authorization: `Bearer ${token}`
        }
      });

      if (response.data.success) {
        alert('Parking spot rejected successfully!');
        setAdminComment('');
        fetchPendingSpots();
      } else {
        alert('Failed to reject parking spot');
      }
    } catch (error) {
      console.error('Error rejecting parking spot:', error);
      alert('Error rejecting parking spot');
    } finally {
      setSubmitting(false);
    }
  };

  const getDocumentCount = () => {
    if (!selectedListing || !selectedListing.documents) return 0;
    let count = 0;
    if (selectedListing.documents.proofOfOwnership) count++;
    if (selectedListing.documents.approvalLetter) count++;
    return count;
  };

  if (loading) {
    return (
      <div className="min-h-screen bg-gray-50">
        <MunicipleNavbar />
        <div className="max-w-6xl mx-auto m-6">
          <div className="text-center py-12">
            <p className="text-gray-600">Loading pending parking spots...</p>
          </div>
        </div>
      </div>
    );
  }

  if (pendingSpots.length === 0) {
    return (
      <div className="min-h-screen bg-gray-50">
        <MunicipleNavbar />
        <div className="max-w-6xl mx-auto m-6">
          <div className="text-center py-12">
            <p className="text-gray-600">No pending parking spots to verify.</p>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gray-50">
      <MunicipleNavbar />
      <div className="max-w-6xl mx-auto m-6">
        {/* Header */}
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900 mb-2">Verify Listings</h1>
          <p className="text-gray-600">Review and approve parking spot submissions.</p>
        </div>

        {/* Filter Buttons */}
        <div className="flex gap-3 mb-8">
          {filters.map((filter) => (
            <button
              key={filter}
              onClick={() => setActiveFilter(filter)}
              className={`px-6 py-2 rounded-full font-medium transition-all duration-200 ${
                activeFilter === filter
                  ? 'bg-green-600 text-white shadow-md'
                  : 'bg-green-100 text-green-700 hover:bg-green-200'
              }`}
            >
              {filter}
            </button>
          ))}
        </div>

        {/* Listing Card */}
        <div className="bg-white rounded-2xl shadow-lg p-8 border border-gray-100">
          {/* Header with Title and Status */}
          <div className="flex justify-between items-start mb-6">
            <div>
              <h2 className="text-2xl font-bold text-gray-900 mb-3">
                {selectedListing.title}
              </h2>
              <div className="flex items-center text-gray-600 mb-2">
                <MapPin className="h-4 w-4 mr-2" />
                <span>{selectedListing.location}</span>
              </div>
              <div className="flex items-center text-gray-500 text-sm">
                <Calendar className="h-4 w-4 mr-1" />
                <span>Submitted: {new Date(selectedListing.created_at).toLocaleDateString()}</span>
              </div>
            </div>
            <span className={`px-4 py-2 rounded-full text-sm font-medium capitalize ${getStatusBadgeClass(selectedListing.status)}`}>
              {selectedListing.status}
            </span>
          </div>

          {/* Parking Details */}
          <div className="grid grid-cols-2 md:grid-cols-4 gap-4 mb-8">
            <div className="bg-gray-50 p-4 rounded-lg">
              <h4 className="font-semibold text-gray-700">Total Slots</h4>
              <p className="text-2xl font-bold text-gray-900">{selectedListing.total_slots}</p>
            </div>
            <div className="bg-gray-50 p-4 rounded-lg">
              <h4 className="font-semibold text-gray-700">Price/Hour</h4>
              <p className="text-2xl font-bold text-gray-900">${selectedListing.price_per_hour}</p>
            </div>
            <div className="bg-gray-50 p-4 rounded-lg">
              <h4 className="font-semibold text-gray-700">Vehicle Types</h4>
              <p className="text-sm text-gray-600">{JSON.parse(selectedListing.vehicle_types || '[]').join(', ')}</p>
            </div>
            <div className="bg-gray-50 p-4 rounded-lg">
              <h4 className="font-semibold text-gray-700">Available Date</h4>
              <p className="text-sm text-gray-600">{selectedListing.available_date}</p>
            </div>
          </div>

          {/* Uploaded Photos Section */}
          <div className="mb-8">
            <div className="flex items-center mb-4">
              <Image className="h-5 w-5 mr-2 text-gray-700" />
              <h3 className="text-lg font-semibold text-gray-900">
                Uploaded Photos (0)
              </h3>
            </div>
            <div className="flex gap-4">
              <div className="w-24 h-24 bg-gray-200 rounded-lg flex items-center justify-center border-2 border-gray-300 hover:border-gray-400 transition-colors cursor-pointer">
                <div className="text-center">
                  <Image className="h-6 w-6 mx-auto mb-1 text-gray-600" />
                  <span className="text-xs text-gray-600 font-medium">+</span>
                </div>
              </div>
            </div>
          </div>

          {/* Documents Section */}
          <div className="mb-8">
            <div className="flex items-center mb-4">
              <FileText className="h-5 w-5 mr-2 text-gray-700" />
              <h3 className="text-lg font-semibold text-gray-900">
                Documents ({getDocumentCount()})
              </h3>
            </div>
            <div className="space-y-3">
              {getDocumentCount() > 0 ? (
                <>
                  {selectedListing.documents.proofOfOwnership && (
                    <div className="flex items-center justify-between p-3 bg-gray-50 rounded-lg">
                      <span className="text-gray-700">Proof of Ownership</span>
                      <a
                        href={getSupabaseFileUrl(selectedListing.documents.proofOfOwnership)}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="text-green-600 hover:text-green-700 font-medium"
                      >
                        View
                      </a>
                    </div>
                  )}
                  {selectedListing.documents.approvalLetter && (
                    <div className="flex items-center justify-between p-3 bg-gray-50 rounded-lg">
                      <span className="text-gray-700">Approval Letter</span>
                      <a
                        href={getSupabaseFileUrl(selectedListing.documents.approvalLetter)}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="text-green-600 hover:text-green-700 font-medium"
                      >
                        View
                      </a>
                    </div>
                  )}
                </>
              ) : (
                <p className="text-gray-500">No documents uploaded</p>
              )}
            </div>
          </div>

          {/* Admin Comments Section */}
          <div className="mb-8">
            <div className="flex items-center mb-4">
              <MessageSquare className="h-5 w-5 mr-2 text-gray-700" />
              <h3 className="text-lg font-semibold text-gray-900">Admin Comments</h3>
            </div>
            <textarea
              value={adminComment}
              onChange={(e) => setAdminComment(e.target.value)}
              placeholder="Add your feedback or comments here..."
              className="w-full h-32 p-4 border border-gray-300 rounded-lg resize-none focus:ring-2 focus:ring-green-500 focus:border-transparent"
            />
          </div>

          {/* Action Buttons */}
          <div className="flex gap-4">
            <button
              onClick={handleApprove}
              disabled={submitting}
              className="px-8 py-3 bg-green-600 text-white rounded-lg hover:bg-green-700 transition-colors font-semibold shadow-md hover:shadow-lg disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {submitting ? 'Processing...' : 'Approve'}
            </button>
            <button
              onClick={handleReject}
              disabled={submitting}
              className="px-8 py-3 bg-red-600 text-white rounded-lg hover:bg-red-700 transition-colors font-semibold shadow-md hover:shadow-lg disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {submitting ? 'Processing...' : 'Reject'}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}

export default VerifyUsersNew;