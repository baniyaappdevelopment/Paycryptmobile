"use client";

import { useEffect, useState } from 'react';
import { Activity, Users, DollarSign, Clock, CheckCircle, XCircle, TrendingUp } from 'lucide-react';
import { io, Socket } from 'socket.io-client';

type Metrics = {
  totalRequests: number;
  pendingCount: number;
  queuedCount: number;
  paidCount: number;
  failedCount: number;
  totalUsdtVolume: number;
  activeUsers: number;
  recentActivity: Array<{
    id: string;
    type: string;
    message: string;
    timestamp: string;
  }>;
};

export default function DashboardPage() {
  const [metrics, setMetrics] = useState<Metrics | null>(null);
  const [socket, setSocket] = useState<Socket | null>(null);
  const [lastUpdated, setLastUpdated] = useState<Date>(new Date());

  useEffect(() => {
    // Initial fetch
    fetchMetrics();
    
    // Setup WebSocket connection
    const newSocket = io(process.env.NEXT_PUBLIC_API_URL || 'http://localhost:3001');
    setSocket(newSocket);
    
    newSocket.on('metrics_update', (data: Metrics) => {
      setMetrics(data);
      setLastUpdated(new Date());
    });
    
    newSocket.on('new_request', (data) => {
      fetchMetrics(); // Refresh metrics when new request comes in
    });
    
    // Polling fallback
    const interval = setInterval(fetchMetrics, 10000);
    
    return () => {
      clearInterval(interval);
      newSocket.close();
    };
  }, []);

  const fetchMetrics = async () => {
    try {
      const response = await fetch('/api/admin/metrics', { cache: 'no-store' });
      const data = await response.json();
      setMetrics(data);
      setLastUpdated(new Date());
    } catch (error) {
      console.error('Failed to fetch metrics:', error);
    }
  };

  const metricCards = [
    {
      label: 'Total Requests',
      value: metrics?.totalRequests ?? 0,
      icon: Activity,
      color: 'from-blue-500 to-blue-600',
      change: '+12%',
    },
    {
      label: 'Pending Verification',
      value: metrics?.pendingCount ?? 0,
      icon: Clock,
      color: 'from-orange-500 to-orange-600',
      change: '+5%',
    },
    {
      label: 'In Queue',
      value: metrics?.queuedCount ?? 0,
      icon: Users,
      color: 'from-purple-500 to-purple-600',
      change: '+8%',
    },
    {
      label: 'Completed',
      value: metrics?.paidCount ?? 0,
      icon: CheckCircle,
      color: 'from-green-500 to-green-600',
      change: '+15%',
    },
    {
      label: 'Failed',
      value: metrics?.failedCount ?? 0,
      icon: XCircle,
      color: 'from-red-500 to-red-600',
      change: '-2%',
    },
    {
      label: 'USDT Volume',
      value: `$${(metrics?.totalUsdtVolume ?? 0).toLocaleString()}`,
      icon: DollarSign,
      color: 'from-cyan-500 to-cyan-600',
      change: '+22%',
    },
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-white">Dashboard</h1>
          <p className="text-gray-400 mt-1">Real-time monitoring and analytics</p>
        </div>
        <div className="flex items-center space-x-4">
          <div className="flex items-center space-x-2">
            <div className="w-2 h-2 bg-green-500 rounded-full animate-pulse"></div>
            <span className="text-sm text-gray-400">
              Last updated: {lastUpdated.toLocaleTimeString()}
            </span>
          </div>
          <button
            onClick={fetchMetrics}
            className="px-4 py-2 bg-blue-500 text-white rounded-lg hover:bg-blue-600 transition-colors"
          >
            Refresh
          </button>
        </div>
      </div>

      {/* Metrics Grid */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
        {metricCards.map((card) => {
          const Icon = card.icon;
          return (
            <div key={card.label} className="glass rounded-2xl p-6 border border-white/10 hover:border-white/20 transition-all">
              <div className="flex items-center justify-between mb-4">
                <div className={`w-12 h-12 rounded-xl bg-gradient-to-br ${card.color} flex items-center justify-center`}>
                  <Icon className="w-6 h-6 text-white" />
                </div>
                <div className="flex items-center space-x-1">
                  <TrendingUp className="w-4 h-4 text-green-400" />
                  <span className="text-sm text-green-400">{card.change}</span>
                </div>
              </div>
              <div>
                <p className="text-2xl font-bold text-white">{card.value}</p>
                <p className="text-sm text-gray-400 mt-1">{card.label}</p>
              </div>
            </div>
          );
        })}
      </div>

      {/* Recent Activity */}
      {metrics?.recentActivity && metrics.recentActivity.length > 0 && (
        <div className="glass rounded-2xl p-6 border border-white/10">
          <h2 className="text-xl font-semibold text-white mb-4">Recent Activity</h2>
          <div className="space-y-3">
            {metrics.recentActivity.slice(0, 5).map((activity) => (
              <div key={activity.id} className="flex items-center justify-between p-3 rounded-lg bg-white/5 border border-white/10">
                <div className="flex items-center space-x-3">
                  <div className={`w-2 h-2 rounded-full ${
                    activity.type === 'success' ? 'bg-green-500' :
                    activity.type === 'warning' ? 'bg-orange-500' :
                    activity.type === 'error' ? 'bg-red-500' : 'bg-blue-500'
                  }`}></div>
                  <span className="text-white">{activity.message}</span>
                </div>
                <span className="text-sm text-gray-400">
                  {new Date(activity.timestamp).toLocaleTimeString()}
                </span>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
