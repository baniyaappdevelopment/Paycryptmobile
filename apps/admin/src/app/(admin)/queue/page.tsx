"use client";

import { useEffect, useMemo, useState } from 'react';
import { Clock, CheckCircle, XCircle, Users, DollarSign, ExternalLink, RefreshCw, Search, Filter } from 'lucide-react';
import { io, Socket } from 'socket.io-client';

type SellRequest = {
  id: string;
  full_name: string;
  usdt_amount: number;
  status: 'pending_txn'|'verified'|'queued'|'paid'|'failed';
  created_at: string;
  queue_release_at: string;
  admin_note?: string;
  phone: string;
  telegram_id: string;
  payout_mode: 'UPI'|'IMPS'|'RTGS';
  upi_id?: string;
  account_number?: string;
  bank_name: string;
  ifsc_code: string;
  wallet_tx_hash?: string;
};

const tabs = [
  { key: 'pending_txn', label: 'Pending Transaction', icon: Clock, color: 'orange' },
  { key: 'verified', label: 'Verified', icon: CheckCircle, color: 'blue' },
  { key: 'queued', label: 'In Queue', icon: Users, color: 'purple' },
  { key: 'paid', label: 'Paid', icon: DollarSign, color: 'green' },
  { key: 'failed', label: 'Failed', icon: XCircle, color: 'red' },
] as const;

export default function QueuePage() {
  const [data, setData] = useState<SellRequest[]>([]);
  const [tab, setTab] = useState<'pending_txn'>('pending_txn');
  const [socket, setSocket] = useState<Socket | null>(null);
  const [searchTerm, setSearchTerm] = useState('');
  const [lastUpdated, setLastUpdated] = useState<Date>(new Date());
  const [loading, setLoading] = useState(false);

  const load = async () => {
    setLoading(true);
    try {
      const res = await fetch('/api/admin/requests', { cache: 'no-store' });
      const requests = await res.json();
      setData(requests);
      setLastUpdated(new Date());
    } catch (error) {
      console.error('Failed to load requests:', error);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    load();
    
    // Setup WebSocket connection
    const newSocket = io(process.env.NEXT_PUBLIC_API_URL || 'http://localhost:3001');
    setSocket(newSocket);
    
    newSocket.on('request_updated', () => {
      load(); // Refresh when request is updated
    });
    
    newSocket.on('new_request', () => {
      load(); // Refresh when new request comes in
    });
    
    return () => {
      newSocket.close();
    };
  }, []);

  const filteredRows = useMemo(() => {
    return data.filter((d) => {
      const matchesTab = d.status === tab;
      const matchesSearch = searchTerm === '' || 
        d.full_name.toLowerCase().includes(searchTerm.toLowerCase()) ||
        d.phone.includes(searchTerm) ||
        d.telegram_id.toLowerCase().includes(searchTerm.toLowerCase());
      return matchesTab && matchesSearch;
    });
  }, [data, tab, searchTerm]);

  const handleStatusUpdate = async (requestId: string, newStatus: string, note?: string) => {
    try {
      const response = await fetch(`/api/admin/requests/${requestId}/status`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ status: newStatus, admin_note: note }),
      });
      
      if (response.ok) {
        load(); // Refresh data
      }
    } catch (error) {
      console.error('Failed to update status:', error);
    }
  };

  const getStatusColor = (status: string) => {
    const tabConfig = tabs.find(t => t.key === status);
    return tabConfig?.color || 'gray';
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-white">Queue Management</h1>
          <p className="text-gray-400 mt-1">Manage and verify USDT transactions</p>
        </div>
        <div className="flex items-center space-x-4">
          <div className="flex items-center space-x-2">
            <div className="w-2 h-2 bg-green-500 rounded-full animate-pulse"></div>
            <span className="text-sm text-gray-400">
              Last updated: {lastUpdated.toLocaleTimeString()}
            </span>
          </div>
          <button
            onClick={load}
            disabled={loading}
            className="px-4 py-2 bg-blue-500 text-white rounded-lg hover:bg-blue-600 transition-colors disabled:opacity-50"
          >
            <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
          </button>
        </div>
      </div>

      {/* Search and Filter */}
      <div className="glass rounded-2xl p-4 border border-white/10">
        <div className="flex flex-col sm:flex-row gap-4">
          <div className="flex-1 relative">
            <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 w-5 h-5 text-gray-400" />
            <input
              type="text"
              placeholder="Search by name, phone, or Telegram ID..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              className="w-full pl-10 pr-4 py-2 bg-white/5 border border-white/10 rounded-lg text-white placeholder-gray-400 focus:outline-none focus:border-blue-500"
            />
          </div>
        </div>
      </div>

      {/* Tabs */}
      <div className="glass rounded-2xl p-2 border border-white/10">
        <div className="flex flex-wrap gap-2">
          {tabs.map((t) => {
            const Icon = t.icon;
            const isActive = tab === t.key;
            const count = data.filter(d => d.status === t.key).length;
            
            return (
              <button
                key={t.key}
                onClick={() => setTab(t.key as any)}
                className={`flex items-center space-x-2 px-4 py-2 rounded-lg transition-all ${
                  isActive
                    ? `bg-${t.color}-500 text-white`
                    : 'text-gray-400 hover:text-white hover:bg-white/5'
                }`}
              >
                <Icon className="w-4 h-4" />
                <span>{t.label}</span>
                <span className={`px-2 py-1 rounded-full text-xs ${
                  isActive ? 'bg-white/20' : 'bg-white/10'
                }`}>
                  {count}
                </span>
              </button>
            );
          })}
        </div>
      </div>

      {/* Requests List */}
      <div className="space-y-4">
        {filteredRows.length === 0 ? (
          <div className="glass rounded-2xl p-8 border border-white/10 text-center">
            <div className="w-16 h-16 bg-gray-500/20 rounded-full flex items-center justify-center mx-auto mb-4">
              <Search className="w-8 h-8 text-gray-400" />
            </div>
            <p className="text-gray-400">No requests found</p>
          </div>
        ) : (
          filteredRows.map((request) => (
            <div key={request.id} className="glass rounded-2xl p-6 border border-white/10 hover:border-white/20 transition-all">
              <div className="flex items-start justify-between mb-4">
                <div className="flex-1">
                  <div className="flex items-center space-x-3 mb-2">
                    <h3 className="text-lg font-semibold text-white">{request.full_name}</h3>
                    <span className={`px-3 py-1 rounded-full text-xs font-medium bg-${getStatusColor(request.status)}-500/20 text-${getStatusColor(request.status)}-400 border border-${getStatusColor(request.status)}-500/30`}>
                      {request.status.replace('_', ' ').toUpperCase()}
                    </span>
                  </div>
                  
                  <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4 text-sm">
                    <div className="flex items-center space-x-2">
                      <DollarSign className="w-4 h-4 text-blue-400" />
                      <span className="text-white font-medium">{request.usdt_amount} USDT</span>
                    </div>
                    
                    <div className="flex items-center space-x-2">
                      <Users className="w-4 h-4 text-green-400" />
                      <span className="text-gray-300">{request.phone}</span>
                    </div>
                    
                    <div className="flex items-center space-x-2">
                      <ExternalLink className="w-4 h-4 text-purple-400" />
                      <span className="text-gray-300">@{request.telegram_id}</span>
                    </div>
                    
                    <div className="flex items-center space-x-2">
                      <Clock className="w-4 h-4 text-orange-400" />
                      <span className="text-gray-300">{new Date(request.created_at).toLocaleString()}</span>
                    </div>
                    
                    {request.queue_release_at && (
                      <div className="flex items-center space-x-2">
                        <CheckCircle className="w-4 h-4 text-green-400" />
                        <span className="text-gray-300">ETA: {new Date(request.queue_release_at).toLocaleString()}</span>
                      </div>
                    )}
                  </div>
                  
                  {/* Payout Details */}
                  <div className="mt-4 p-3 bg-white/5 rounded-lg border border-white/10">
                    <p className="text-sm font-medium text-gray-300 mb-2">Payout Details:</p>
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-2 text-sm">
                      <span className="text-gray-400">Mode: <span className="text-white">{request.payout_mode}</span></span>
                      <span className="text-gray-400">Bank: <span className="text-white">{request.bank_name}</span></span>
                      {request.upi_id ? (
                        <span className="text-gray-400">UPI: <span className="text-white">{request.upi_id}</span></span>
                      ) : (
                        <span className="text-gray-400">Account: <span className="text-white">{request.account_number}</span></span>
                      )}
                      <span className="text-gray-400">IFSC: <span className="text-white">{request.ifsc_code}</span></span>
                    </div>
                  </div>
                  
                  {/* Transaction Hash */}
                  {request.wallet_tx_hash && (
                    <div className="mt-4 p-3 bg-blue-500/10 rounded-lg border border-blue-500/30">
                      <p className="text-sm font-medium text-blue-400">Transaction Hash:</p>
                      <p className="text-xs text-gray-300 font-mono mt-1">{request.wallet_tx_hash}</p>
                    </div>
                  )}
                  
                  {/* Admin Note */}
                  {request.admin_note && (
                    <div className="mt-4 p-3 bg-orange-500/10 rounded-lg border border-orange-500/30">
                      <p className="text-sm font-medium text-orange-400">Admin Note:</p>
                      <p className="text-sm text-gray-300 mt-1">{request.admin_note}</p>
                    </div>
                  )}
                </div>
                
                {/* Action Buttons */}
                <div className="flex flex-col space-y-2 ml-4">
                  {request.status === 'pending_txn' && (
                    <>
                      <button
                        onClick={() => handleStatusUpdate(request.id, 'verified')}
                        className="px-4 py-2 bg-blue-500 text-white rounded-lg hover:bg-blue-600 transition-colors text-sm"
                      >
                        Verify
                      </button>
                      <button
                        onClick={() => handleStatusUpdate(request.id, 'failed', 'Transaction verification failed')}
                        className="px-4 py-2 bg-red-500 text-white rounded-lg hover:bg-red-600 transition-colors text-sm"
                      >
                        Mark Failed
                      </button>
                    </>
                  )}
                  
                  {request.status === 'verified' && (
                    <button
                      onClick={() => handleStatusUpdate(request.id, 'queued')}
                      className="px-4 py-2 bg-purple-500 text-white rounded-lg hover:bg-purple-600 transition-colors text-sm"
                    >
                      Add to Queue
                    </button>
                  )}
                  
                  {request.status === 'queued' && (
                    <button
                      onClick={() => handleStatusUpdate(request.id, 'paid')}
                      className="px-4 py-2 bg-green-500 text-white rounded-lg hover:bg-green-600 transition-colors text-sm"
                    >
                      Mark Paid
                    </button>
                  )}
                </div>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
}
