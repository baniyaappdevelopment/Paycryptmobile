import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';

class AnalyticsWidget extends StatefulWidget {
  const AnalyticsWidget({super.key});

  @override
  State<AnalyticsWidget> createState() => _AnalyticsWidgetState();
}

class _AnalyticsWidgetState extends State<AnalyticsWidget> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedPeriod = '7d';
  bool _isLoading = true;
  
  // Analytics data
  AnalyticsData _analyticsData = AnalyticsData.empty();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAnalyticsData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalyticsData() async {
    setState(() => _isLoading = true);
    
    // Simulate API call - replace with actual implementation
    await Future.delayed(const Duration(seconds: 1));
    
    setState(() {
      _analyticsData = AnalyticsData.mock();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header with Period Selector
        GlassmorphicContainer(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    color: AppTheme.primaryBlue,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Analytics Dashboard',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Track your performance and insights',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildPeriodSelector(),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Key Metrics
        _buildKeyMetrics(),
        
        const SizedBox(height: 16),
        
        // Tabs
        GlassmorphicContainer(
          padding: const EdgeInsets.all(4.0),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: AppTheme.primaryBlue,
            ),
            labelColor: Colors.white,
            unselectedLabelColor: const Color(0xFF94A3B8),
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Transactions'),
              Tab(text: 'Performance'),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Tab Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(),
              _buildTransactionsTab(),
              _buildPerformanceTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.cardGlass,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderGlass),
      ),
      child: Row(
        children: ['24h', '7d', '30d', '90d'].map((period) {
          final isSelected = _selectedPeriod == period;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedPeriod = period);
                _loadAnalyticsData();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  period,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildKeyMetrics() {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            'Total Volume',
            '\$${_analyticsData.totalVolume.toStringAsFixed(2)}',
            '${_analyticsData.volumeChange > 0 ? '+' : ''}${_analyticsData.volumeChange.toStringAsFixed(1)}%',
            _analyticsData.volumeChange > 0 ? Icons.trending_up : Icons.trending_down,
            _analyticsData.volumeChange > 0 ? Colors.green : Colors.red,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricCard(
            'Transactions',
            _analyticsData.totalTransactions.toString(),
            '${_analyticsData.transactionsChange > 0 ? '+' : ''}${_analyticsData.transactionsChange.toStringAsFixed(1)}%',
            _analyticsData.transactionsChange > 0 ? Icons.trending_up : Icons.trending_down,
            _analyticsData.transactionsChange > 0 ? Colors.green : Colors.red,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildMetricCard(
            'Success Rate',
            '${_analyticsData.successRate.toStringAsFixed(1)}%',
            '${_analyticsData.successRateChange > 0 ? '+' : ''}${_analyticsData.successRateChange.toStringAsFixed(1)}%',
            _analyticsData.successRateChange > 0 ? Icons.trending_up : Icons.trending_down,
            _analyticsData.successRateChange > 0 ? Colors.green : Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, String change, IconData icon, Color color) {
    return GlassmorphicContainer(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: color, size: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  change,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Volume Chart
          GlassmorphicContainer(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Volume Trend',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: _buildVolumeChart(),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Status Distribution
          GlassmorphicContainer(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transaction Status Distribution',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: _buildStatusPieChart(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Transaction Types
          GlassmorphicContainer(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Transaction Types',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                ..._analyticsData.transactionTypes.map((type) {
                  return _buildTransactionTypeRow(type);
                }),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Recent Performance
          GlassmorphicContainer(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recent Performance',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: _buildPerformanceChart(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Performance Metrics
          GlassmorphicContainer(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Performance Metrics',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                _buildPerformanceMetrics(),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Insights
          GlassmorphicContainer(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Key Insights',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                ..._analyticsData.insights.map((insight) {
                  return _buildInsightCard(insight);
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeChart() {
    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1000,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: AppTheme.borderGlass,
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1000,
              getTitlesWidget: (value, meta) {
                return Text(
                  '\$${(value / 1000).toInt()}k',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                if (value.toInt() >= 0 && value.toInt() < days.length) {
                  return Text(
                    days[value.toInt()],
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: _analyticsData.volumeData.asMap().entries.map((entry) {
              return FlSpot(entry.key.toDouble(), entry.value);
            }).toList(),
            isCurved: true,
            color: AppTheme.primaryBlue,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 4,
                  color: AppTheme.primaryBlue,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryBlue.withOpacity(0.3),
                  AppTheme.primaryBlue.withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPieChart() {
    return PieChart(
      PieChartData(
        sectionsSpace: 2,
        centerSpaceRadius: 60,
        sections: _analyticsData.statusData.asMap().entries.map((entry) {
          final status = _analyticsData.statusLabels[entry.key];
          final value = entry.value;
          final color = _getStatusColor(status);
          
          return PieChartSectionData(
            value: value.toDouble(),
            title: '${value}',
            titleStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            color: color,
            radius: 50,
            titlePositionPercentageOffset: 0.6,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildPerformanceChart() {
    return BarChart(
      BarChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                if (value.toInt() >= 0 && value.toInt() < days.length) {
                  return Text(
                    days[value.toInt()],
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 10,
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: _analyticsData.performanceData.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value,
                color: AppTheme.primaryBlue,
                width: 12,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTransactionTypeRow(TransactionType type) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: type.color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              type.name,
              style: const TextStyle(color: Colors.white),
            ),
          ),
          Text(
            '${type.count}',
            style: const TextStyle(color: Color(0xFF94A3B8)),
          ),
          const SizedBox(width: 16),
          Text(
            '\$${type.volume.toStringAsFixed(2)}',
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Column(
      children: [
        _buildMetricRow('Avg. Transaction Value', '\$${_analyticsData.avgTransactionValue.toStringAsFixed(2)}'),
        _buildMetricRow('Processing Time', '${_analyticsData.avgProcessingTime} min'),
        _buildMetricRow('Success Rate', '${_analyticsData.successRate.toStringAsFixed(1)}%'),
        _buildMetricRow('Customer Satisfaction', '${_analyticsData.customerSatisfaction}/5'),
      ],
    );
  }

  Widget _buildMetricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFF94A3B8)),
          ),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightCard(Insight insight) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: insight.type == 'positive' 
            ? Colors.green.withOpacity(0.1)
            : insight.type == 'negative'
                ? Colors.red.withOpacity(0.1)
                : Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: insight.type == 'positive' 
              ? Colors.green.withOpacity(0.3)
              : insight.type == 'negative'
                  ? Colors.red.withOpacity(0.3)
                  : Colors.blue.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            insight.type == 'positive' 
                ? Icons.trending_up
                : insight.type == 'negative'
                    ? Icons.trending_down
                    : Icons.info_outline,
            size: 20,
            color: insight.type == 'positive' 
                ? Colors.green
                : insight.type == 'negative'
                    ? Colors.red
                    : Colors.blue,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              insight.message,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'paid':
        return Colors.green;
      case 'queued':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class AnalyticsData {
  final double totalVolume;
  final double volumeChange;
  final int totalTransactions;
  final double transactionsChange;
  final double successRate;
  final double successRateChange;
  final List<double> volumeData;
  final List<int> statusData;
  final List<String> statusLabels;
  final List<TransactionType> transactionTypes;
  final List<double> performanceData;
  final double avgTransactionValue;
  final int avgProcessingTime;
  final double customerSatisfaction;
  final List<Insight> insights;

  AnalyticsData({
    required this.totalVolume,
    required this.volumeChange,
    required this.totalTransactions,
    required this.transactionsChange,
    required this.successRate,
    required this.successRateChange,
    required this.volumeData,
    required this.statusData,
    required this.statusLabels,
    required this.transactionTypes,
    required this.performanceData,
    required this.avgTransactionValue,
    required this.avgProcessingTime,
    required this.customerSatisfaction,
    required this.insights,
  });

  factory AnalyticsData.empty() {
    return AnalyticsData(
      totalVolume: 0,
      volumeChange: 0,
      totalTransactions: 0,
      transactionsChange: 0,
      successRate: 0,
      successRateChange: 0,
      volumeData: [],
      statusData: [],
      statusLabels: [],
      transactionTypes: [],
      performanceData: [],
      avgTransactionValue: 0,
      avgProcessingTime: 0,
      customerSatisfaction: 0,
      insights: [],
    );
  }

  factory AnalyticsData.mock() {
    return AnalyticsData(
      totalVolume: 15420.50,
      volumeChange: 12.5,
      totalTransactions: 142,
      transactionsChange: 8.3,
      successRate: 94.2,
      successRateChange: 2.1,
      volumeData: [1200, 1800, 1500, 2200, 2800, 2400, 3200],
      statusData: [120, 15, 5, 2],
      statusLabels: ['paid', 'queued', 'pending', 'failed'],
      transactionTypes: [
        TransactionType('UPI', 85, 8500.0, Colors.blue),
        TransactionType('IMPS', 45, 5200.0, Colors.green),
        TransactionType('RTGS', 12, 1720.5, Colors.orange),
      ],
      performanceData: [85, 92, 78, 95, 88, 91, 94],
      avgTransactionValue: 108.59,
      avgProcessingTime: 25,
      customerSatisfaction: 4.7,
      insights: [
        Insight('positive', 'Transaction volume increased by 12.5% this week'),
        Insight('positive', 'Success rate improved to 94.2%'),
        Insight('neutral', 'Peak transaction hours: 2-4 PM'),
        Insight('negative', 'Processing time increased by 3 minutes'),
      ],
    );
  }
}

class TransactionType {
  final String name;
  final int count;
  final double volume;
  final Color color;

  TransactionType(this.name, this.count, this.volume, this.color);
}

class Insight {
  final String type;
  final String message;

  Insight(this.type, this.message);
}
