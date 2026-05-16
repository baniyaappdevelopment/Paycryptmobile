"use client";

import { useEffect, useState } from 'react';
import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, Legend, ResponsiveContainer, PieChart, Pie, Cell, BarChart, Bar } from 'recharts';
import { TrendingUp, TrendingDown, DollarSign, Users, Activity, Clock, CheckCircle, XCircle } from 'lucide-react';
import { io, Socket } from 'socket.io-client';

interface AnalyticsData {
  totalVolume: number;
  volumeChange: number;
  totalTransactions: number;
  transactionsChange: number;
  successRate: number;
  successRateChange: number;
  avgTransactionValue: number;
  avgProcessingTime: number;
  customerSatisfaction: number;
  activeUsers: number;
  volumeData: Array<{ name: string; value: number }>;
  statusData: Array<{ name: string; value: number; color: string }>;
  performanceData: Array<{ name: string; value: number }>;
  transactionTypes: Array<{ name: string; count: number; volume: number }>;
  insights: Array<{ type: string; message: string }>;
}

export default function AnalyticsPage() {
  const [data, setData] = useState<AnalyticsData | null>(null);
  const [loading, setLoading] = useState(true);
  const [selectedPeriod, setSelectedPeriod] = useState('7d');
  const [socket, setSocket] = useState<Socket | null>(null);

  useEffect(() => {
    loadAnalytics();
    
    // Setup WebSocket connection
    const newSocket = io(process.env.NEXT_PUBLIC_API_URL || 'http://localhost:3001');
    setSocket(newSocket);
    
    newSocket.on('analytics_update', (newData: AnalyticsData) => {
      setData(newData);
    });
    
    return () => {
      newSocket.close();
    };
  }, [selectedPeriod]);

  const loadAnalytics = async () => {
    setLoading(true);
    try {
      const response = await fetch(`/api/analytics?period=${selectedPeriod}`);
      const analyticsData = await response.json();
      setData(analyticsData);
    } catch (error) {
      console.error('Failed to load analytics:', error);
    } finally {
      setLoading(false);
    }
  };

  const statusColors = {
    paid: '#10b981',
    queued: '#f59e0b',
    pending_txn: '#3b82f6',
    failed: '#ef4444',
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center h-64">
        <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-blue-500"></div>
      </div>
    );
  }

  if (!data) {
    return (
      <div className="text-center text-gray-400 py-8">
        <Activity className="w-16 h-16 mx-auto mb-4" />
        <p>No analytics data available</p>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-white">Analytics Dashboard</h1>
          <p className="text-gray-400 mt-1">Comprehensive insights and performance metrics</p>
        </div>
        <div className="flex items-center space-x-4">
          <select
            value={selectedPeriod}
            onChange={(e) => setSelectedPeriod(e.target.value)}
            className="bg-white/10 border border-white/20 rounded-lg px-4 py-2 text-white"
          >
            <option value="24h">Last 24 Hours</option>
            <option value="7d">Last 7 Days</option>
            <option value="30d">Last 30 Days</option>
            <option value="90d">Last 90 Days</option>
          </select>
          <button
            onClick={loadAnalytics}
            className="px-4 py-2 bg-blue-500 text-white rounded-lg hover:bg-blue-600 transition-colors"
          >
            Refresh
          </button>
        </div>
      </div>

      {/* Key Metrics */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        <MetricCard
          title="Total Volume"
          value={`$${data.totalVolume.toLocaleString()}`}
          change={data.volumeChange}
          icon={DollarSign}
          color="blue"
        />
        <MetricCard
          title="Transactions"
          value={data.totalTransactions.toLocaleString()}
          change={data.transactionsChange}
          icon={Activity}
          color="green"
        />
        <MetricCard
          title="Success Rate"
          value={`${data.successRate.toFixed(1)}%`}
          change={data.successRateChange}
          icon={CheckCircle}
          color="purple"
        />
        <MetricCard
          title="Active Users"
          value={data.activeUsers.toLocaleString()}
          change={5.2}
          icon={Users}
          color="orange"
        />
      </div>

      {/* Charts Row */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Volume Trend Chart */}
        <div className="glass rounded-2xl p-6 border border-white/10">
          <h3 className="text-xl font-semibold text-white mb-4">Volume Trend</h3>
          <ResponsiveContainer width="100%" height={300}>
            <LineChart data={data.volumeData}>
              <CartesianGrid strokeDasharray="3 3" stroke="#374151" />
              <XAxis dataKey="name" stroke="#9ca3af" />
              <YAxis stroke="#9ca3af" />
              <Tooltip 
                contentStyle={{ backgroundColor: '#1f2937', border: '1px solid #374151' }}
                labelStyle={{ color: '#f3f4f6' }}
              />
              <Legend />
              <Line 
                type="monotone" 
                dataKey="value" 
                stroke="#3b82f6" 
                strokeWidth={3}
                dot={{ fill: '#3b82f6', strokeWidth: 2, r: 4 }}
                activeDot={{ r: 6 }}
              />
            </LineChart>
          </ResponsiveContainer>
        </div>

        {/* Status Distribution */}
        <div className="glass rounded-2xl p-6 border border-white/10">
          <h3 className="text-xl font-semibold text-white mb-4">Transaction Status Distribution</h3>
          <ResponsiveContainer width="100%" height={300}>
            <PieChart>
              <Pie
                data={data.statusData}
                cx="50%"
                cy="50%"
                labelLine={false}
                label={({ name, percent }) => `${name} ${(percent * 100).toFixed(0)}%`}
                outerRadius={80}
                fill="#8884d8"
                dataKey="value"
              >
                {data.statusData.map((entry, index) => (
                  <Cell key={`cell-${index}`} fill={entry.color} />
                ))}
              </Pie>
              <Tooltip />
            </PieChart>
          </ResponsiveContainer>
        </div>
      </div>

      {/* Performance and Transaction Types */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Performance Chart */}
        <div className="glass rounded-2xl p-6 border border-white/10">
          <h3 className="text-xl font-semibold text-white mb-4">Performance Metrics</h3>
          <ResponsiveContainer width="100%" height={300}>
            <BarChart data={data.performanceData}>
              <CartesianGrid strokeDasharray="3 3" stroke="#374151" />
              <XAxis dataKey="name" stroke="#9ca3af" />
              <YAxis stroke="#9ca3af" />
              <Tooltip 
                contentStyle={{ backgroundColor: '#1f2937', border: '1px solid #374151' }}
                labelStyle={{ color: '#f3f4f6' }}
              />
              <Bar dataKey="value" fill="#8b5cf6" />
            </BarChart>
          </ResponsiveContainer>
        </div>

        {/* Transaction Types */}
        <div className="glass rounded-2xl p-6 border border-white/10">
          <h3 className="text-xl font-semibold text-white mb-4">Transaction Types</h3>
          <div className="space-y-4">
            {data.transactionTypes.map((type, index) => (
              <div key={index} className="flex items-center justify-between p-3 bg-white/5 rounded-lg">
                <div className="flex items-center space-x-3">
                  <div className={`w-3 h-3 rounded-full bg-${['blue', 'green', 'orange'][index]}-500`}></div>
                  <span className="text-white font-medium">{type.name}</span>
                </div>
                <div className="flex items-center space-x-4">
                  <span className="text-gray-400">{type.count} tx</span>
                  <span className="text-white font-semibold">${type.volume.toLocaleString()}</span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Additional Metrics */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div className="glass rounded-2xl p-6 border border-white/10">
          <div className="flex items-center space-x-3 mb-2">
            <DollarSign className="w-8 h-8 text-blue-500" />
            <span className="text-gray-400">Avg Transaction Value</span>
          </div>
          <p className="text-2xl font-bold text-white">${data.avgTransactionValue.toFixed(2)}</p>
        </div>
        
        <div className="glass rounded-2xl p-6 border border-white/10">
          <div className="flex items-center space-x-3 mb-2">
            <Clock className="w-8 h-8 text-orange-500" />
            <span className="text-gray-400">Avg Processing Time</span>
          </div>
          <p className="text-2xl font-bold text-white">{data.avgProcessingTime} min</p>
        </div>
        
        <div className="glass rounded-2xl p-6 border border-white/10">
          <div className="flex items-center space-x-3 mb-2">
            <CheckCircle className="w-8 h-8 text-green-500" />
            <span className="text-gray-400">Customer Satisfaction</span>
          </div>
          <p className="text-2xl font-bold text-white">{data.customerSatisfaction}/5.0</p>
        </div>
      </div>

      {/* Insights */}
      <div className="glass rounded-2xl p-6 border border-white/10">
        <h3 className="text-xl font-semibold text-white mb-4">Key Insights</h3>
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {data.insights.map((insight, index) => (
            <div
              key={index}
              className={`p-4 rounded-lg border ${
                insight.type === 'positive' 
                  ? 'bg-green-500/10 border-green-500/30' 
                  : insight.type === 'negative'
                    ? 'bg-red-500/10 border-red-500/30'
                    : 'bg-blue-500/10 border-blue-500/30'
              }`}
            >
              <div className="flex items-start space-x-3">
                {insight.type === 'positive' ? (
                  <TrendingUp className="w-5 h-5 text-green-500 mt-0.5" />
                ) : insight.type === 'negative' ? (
                  <TrendingDown className="w-5 h-5 text-red-500 mt-0.5" />
                ) : (
                  <Activity className="w-5 h-5 text-blue-500 mt-0.5" />
                )}
                <p className="text-white text-sm">{insight.message}</p>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

interface MetricCardProps {
  title: string;
  value: string;
  change: number;
  icon: React.ElementType;
  color: string;
}

function MetricCard({ title, value, change, icon: Icon, color }: MetricCardProps) {
  const isPositive = change > 0;
  
  return (
    <div className="glass rounded-2xl p-6 border border-white/10">
      <div className="flex items-center justify-between mb-4">
        <div className={`w-12 h-12 rounded-xl bg-gradient-to-br from-${color}-500 to-${color}-600 flex items-center justify-center`}>
          <Icon className="w-6 h-6 text-white" />
        </div>
        <div className={`flex items-center space-x-1 ${
          isPositive ? 'text-green-400' : 'text-red-400'
        }`}>
          {isPositive ? (
            <TrendingUp className="w-4 h-4" />
          ) : (
            <TrendingDown className="w-4 h-4" />
          )}
          <span className="text-sm font-medium">
            {isPositive ? '+' : ''}{change.toFixed(1)}%
          </span>
        </div>
      </div>
      <div>
        <p className="text-2xl font-bold text-white">{value}</p>
        <p className="text-sm text-gray-400">{title}</p>
      </div>
    </div>
  );
}
