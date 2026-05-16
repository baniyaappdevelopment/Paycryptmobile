import express from "express";
import { z } from "zod";
import { createClient } from "@supabase/supabase-js";
import { RealtimeEmitter } from "../app";

const router = express.Router();

// Analytics schemas
const analyticsQuerySchema = z.object({
  userId: z.string().uuid().optional(),
  period: z.enum(['24h', '7d', '30d', '90d']).default('7d'),
  category: z.enum(['volume', 'transactions', 'performance', 'users']).optional(),
});

const metricsResponseSchema = z.object({
  totalVolume: z.number(),
  volumeChange: z.number(),
  totalTransactions: z.number(),
  transactionsChange: z.number(),
  successRate: z.number(),
  successRateChange: z.number(),
  avgTransactionValue: z.number(),
  avgProcessingTime: z.number(),
  customerSatisfaction: z.number(),
  activeUsers: z.number(),
  volumeData: z.array(z.number()),
  statusData: z.array(z.number()),
  performanceData: z.array(z.number()),
  transactionTypes: z.array(z.object({
    name: z.string(),
    count: z.number(),
    volume: z.number(),
  })),
  insights: z.array(z.object({
    type: z.string(),
    message: z.string(),
  })),
});

// Get analytics data
router.get("/analytics", async (req, res) => {
  try {
    const parsed = analyticsQuerySchema.safeParse(req.query);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { userId, period, category } = parsed.data;
    
    // Calculate date range based on period
    const now = new Date();
    let startDate: Date;
    
    switch (period) {
      case '24h':
        startDate = new Date(now.getTime() - 24 * 60 * 60 * 1000);
        break;
      case '7d':
        startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
        break;
      case '30d':
        startDate = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
        break;
      case '90d':
        startDate = new Date(now.getTime() - 90 * 24 * 60 * 60 * 1000);
        break;
      default:
        startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
    }

    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    // Get transaction data
    let query = supabase
      .from("sell_requests")
      .select("*")
      .gte("created_at", startDate.toISOString())
      .lte("created_at", now.toISOString());

    if (userId) {
      query = query.eq("user_id", userId);
    }

    const { data: transactions, error } = await query;
    
    if (error) {
      return res.status(500).json({ error: error.message });
    }

    // Calculate analytics
    const analytics = calculateAnalytics(transactions as any[] || [], period);
    
    // Get user analytics if requested
    if (category === 'users' || !category) {
      const { data: users } = await supabase
        .from("profiles")
        .select("created_at")
        .gte("created_at", startDate.toISOString());

      analytics.activeUsers = users?.length || 0;
    }

    res.json(analytics);
  } catch (error) {
    console.error("Analytics error:", error);
    res.status(500).json({ error: "Failed to fetch analytics" });
  }
});

// Get transaction history
router.get("/transactions/history", async (req, res) => {
  try {
    const schema = z.object({
      userId: z.string().uuid().optional(),
      status: z.enum(["pending_txn", "verified", "queued", "paid", "failed"]).optional(),
      page: z.coerce.number().min(1).default(1),
      limit: z.coerce.number().min(1).max(100).default(20),
      sortBy: z.enum(["created_at", "usdt_amount", "status"]).default("created_at"),
      sortOrder: z.enum(["asc", "desc"]).default("desc"),
    });

    const parsed = schema.safeParse(req.query);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { userId, status, page, limit, sortBy, sortOrder } = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    let query = supabase
      .from("sell_requests")
      .select("*", { count: "exact" })
      .order(sortBy, { ascending: sortOrder === "asc" })
      .range((page - 1) * limit, page * limit - 1);

    if (userId) {
      query = query.eq("user_id", userId);
    }
    
    if (status) {
      query = query.eq("status", status);
    }

    const { data, error, count } = await query;
    
    if (error) {
      return res.status(500).json({ error: error.message });
    }

    res.json({
      transactions: data || [],
      pagination: {
        page,
        limit,
        total: count || 0,
        totalPages: Math.ceil((count || 0) / limit),
      },
    });
  } catch (error) {
    console.error("Transaction history error:", error);
    res.status(500).json({ error: "Failed to fetch transaction history" });
  }
});

// Get performance metrics
router.get("/performance", async (req, res) => {
  try {
    const schema = z.object({
      period: z.enum(['24h', '7d', '30d']).default('7d'),
    });

    const parsed = schema.safeParse(req.query);
    if (!parsed.success) {
      return res.status(400).json({ error: parsed.error.flatten() });
    }

    const { period } = parsed.data;
    
    const supabase = createClient(
      process.env.SUPABASE_URL!,
      process.env.SUPABASE_SERVICE_ROLE!
    );

    // Calculate date range
    const now = new Date();
    let startDate: Date;
    
    switch (period) {
      case '24h':
        startDate = new Date(now.getTime() - 24 * 60 * 60 * 1000);
        break;
      case '7d':
        startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
        break;
      case '30d':
        startDate = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
        break;
      default:
        startDate = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
    }

    // Get performance data
    const { data: transactions } = await supabase
      .from("sell_requests")
      .select("*")
      .gte("created_at", startDate.toISOString())
      .lte("created_at", now.toISOString());

    const performance = calculatePerformanceMetrics(transactions || [], period);
    
    res.json(performance);
  } catch (error) {
    console.error("Performance metrics error:", error);
    res.status(500).json({ error: "Failed to fetch performance metrics" });
  }
});

// Helper functions
function calculateAnalytics(transactions: any[], period: string) {
  const totalVolume = transactions.reduce((sum, tx) => sum + (tx.usdt_amount || 0), 0);
  const totalTransactions = transactions.length;
  const successfulTransactions = transactions.filter(tx => tx.status === 'paid').length;
  const successRate = totalTransactions > 0 ? (successfulTransactions / totalTransactions) * 100 : 0;
  
  // Calculate previous period for change percentages
  const previousPeriodTransactions = getPreviousPeriodData(transactions, period);
  const previousVolume = previousPeriodTransactions.reduce((sum, tx) => sum + (tx.usdt_amount || 0), 0);
  const previousCount = previousPeriodTransactions.length;
  
  const volumeChange = previousVolume > 0 ? ((totalVolume - previousVolume) / previousVolume) * 100 : 0;
  const transactionsChange = previousCount > 0 ? ((totalTransactions - previousCount) / previousCount) * 100 : 0;
  
  // Transaction types
  const transactionTypes = calculateTransactionTypes(transactions);
  
  // Status distribution
  const statusData = [
    transactions.filter(tx => tx.status === 'paid').length,
    transactions.filter(tx => tx.status === 'queued').length,
    transactions.filter(tx => tx.status === 'pending_txn').length,
    transactions.filter(tx => tx.status === 'failed').length,
  ];
  
  // Generate sample volume data (would be calculated from actual time-series data)
  const volumeData = generateVolumeData(period);
  
  // Performance data
  const performanceData = generatePerformanceData(period);
  
  // Insights
  const insights = generateInsights(transactions, period);
  
  return {
    totalVolume,
    volumeChange,
    totalTransactions,
    transactionsChange,
    successRate,
    successRateChange: 2.1, // Would be calculated from previous period
    avgTransactionValue: totalTransactions > 0 ? totalVolume / totalTransactions : 0,
    avgProcessingTime: 25, // Would be calculated from actual processing times
    customerSatisfaction: 4.7, // Would be calculated from customer feedback
    activeUsers: 0, // Set separately
    volumeData,
    statusData,
    performanceData,
    transactionTypes,
    insights,
  };
}

function calculateTransactionTypes(transactions: any[]) {
  const types = transactions.reduce((acc, tx) => {
    const mode = tx.payout_mode;
    if (!acc[mode]) {
      acc[mode] = { count: 0, volume: 0 };
    }
    acc[mode].count++;
    acc[mode].volume += tx.usdt_amount || 0;
    return acc;
  }, {} as Record<string, { count: number; volume: number }>);

  return Object.entries(types).map(([name, data]) => ({
    name,
    count: data.count,
    volume: data.volume,
  }));
}

function getPreviousPeriodData(transactions: any[], period: string) {
  // This would fetch data from the previous period
  // For now, return a subset as example
  return transactions.slice(0, Math.floor(transactions.length / 2));
}

function generateVolumeData(period: string) {
  // Generate sample volume data based on period
  switch (period) {
    case '24h':
      return [1200, 1800, 1500, 2200, 2800, 2400, 3200, 2900, 3100, 2600, 2400, 2800];
    case '7d':
      return [8500, 9200, 7800, 10500, 11200, 9800, 12400];
    case '30d':
      return Array.from({ length: 30 }, () => Math.random() * 5000 + 8000);
    case '90d':
      return Array.from({ length: 90 }, () => Math.random() * 5000 + 8000);
    default:
      return [1200, 1800, 1500, 2200, 2800, 2400, 3200];
  }
}

function generatePerformanceData(period: string) {
  // Generate sample performance data
  switch (period) {
    case '24h':
      return [85, 92, 78, 95, 88, 91, 94, 89, 92, 87, 90, 93];
    case '7d':
      return [85, 92, 78, 95, 88, 91, 94];
    case '30d':
      return Array.from({ length: 30 }, () => Math.random() * 20 + 80);
    default:
      return [85, 92, 78, 95, 88, 91, 94];
  }
}

function generateInsights(transactions: any[], period: string) {
  const insights = [];
  
  if (transactions.length > 0) {
    const successRate = (transactions.filter(tx => tx.status === 'paid').length / transactions.length) * 100;
    
    if (successRate > 90) {
      insights.push({
        type: 'positive',
        message: `High success rate of ${successRate.toFixed(1)}% this ${period}`,
      });
    }
    
    const avgAmount = transactions.reduce((sum, tx) => sum + (tx.usdt_amount || 0), 0) / transactions.length;
    if (avgAmount > 100) {
      insights.push({
        type: 'positive',
        message: `Average transaction amount is \$${avgAmount.toFixed(2)}`,
      });
    }
  }
  
  insights.push({
    type: 'neutral',
    message: `Total of ${transactions.length} transactions processed this ${period}`,
  });
  
  return insights;
}

function calculatePerformanceMetrics(transactions: any[], period: string) {
  const totalTransactions = transactions.length;
  const successfulTransactions = transactions.filter(tx => tx.status === 'paid').length;
  const successRate = totalTransactions > 0 ? (successfulTransactions / totalTransactions) * 100 : 0;
  
  // Calculate average processing time (would use actual timestamps)
  const avgProcessingTime = 25; // minutes
  
  // Calculate peak hours (would analyze actual timestamps)
  const peakHours = [14, 15, 16]; // 2-4 PM
  
  return {
    totalTransactions,
    successRate,
    avgProcessingTime,
    peakHours,
    avgTransactionValue: totalTransactions > 0 
      ? transactions.reduce((sum, tx) => sum + (tx.usdt_amount || 0), 0) / totalTransactions 
      : 0,
    throughput: totalTransactions / getPeriodHours(period),
  };
}

function getPeriodHours(period: string): number {
  switch (period) {
    case '24h': return 24;
    case '7d': return 168;
    case '30d': return 720;
    default: return 24;
  }
}

export default router;
