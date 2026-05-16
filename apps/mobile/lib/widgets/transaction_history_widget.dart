import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class TransactionHistoryWidget extends StatefulWidget {
  const TransactionHistoryWidget({super.key});

  @override
  State<TransactionHistoryWidget> createState() => _TransactionHistoryWidgetState();
}

class _TransactionHistoryWidgetState extends State<TransactionHistoryWidget> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Transaction> _allTransactions = [];
  bool _loading = true;
  String _searchQuery = '';
  String _selectedTimeFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadTransactions();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    // Simulate API call - replace with actual implementation
    await Future.delayed(const Duration(seconds: 1));
    
    setState(() {
      _allTransactions = [
        Transaction(
          id: '1',
          amount: 100.0,
          status: 'paid',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          payoutMode: 'UPI',
          upiId: 'user@paytm',
          walletTxHash: '0x123...abc',
        ),
        Transaction(
          id: '2',
          amount: 250.0,
          status: 'queued',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          payoutMode: 'IMPS',
          bankName: 'State Bank of India',
          accountNumber: '****1234',
          queueReleaseAt: DateTime.now().add(const Duration(minutes: 45)),
        ),
        Transaction(
          id: '3',
          amount: 500.0,
          status: 'failed',
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
          payoutMode: 'RTGS',
          bankName: 'HDFC Bank',
          accountNumber: '****5678',
          adminNote: 'Transaction verification failed',
        ),
      ];
      _loading = false;
    });
  }

  List<Transaction> get _filteredTransactions {
    var filtered = _allTransactions.where((tx) {
      if (_searchQuery.isNotEmpty) {
        return tx.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               tx.amount.toString().contains(_searchQuery);
      }
      return true;
    }).toList();

    // Apply time filter
    final now = DateTime.now();
    switch (_selectedTimeFilter) {
      case 'today':
        filtered = filtered.where((tx) => 
          tx.createdAt.day == now.day && 
          tx.createdAt.month == now.month && 
          tx.createdAt.year == now.year
        ).toList();
        break;
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        filtered = filtered.where((tx) => tx.createdAt.isAfter(weekAgo)).toList();
        break;
      case 'month':
        final monthAgo = now.subtract(const Duration(days: 30));
        filtered = filtered.where((tx) => tx.createdAt.isAfter(monthAgo)).toList();
        break;
    }

    return filtered;
  }

  List<Transaction> _getTransactionsByStatus(String status) {
    return _filteredTransactions.where((tx) => tx.status == status).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Search and Filter Bar
        GlassmorphicContainer(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Search Bar
              TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search transactions...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: DropdownButton<String>(
                    value: _selectedTimeFilter,
                    underline: const SizedBox(),
                    items: [
                      const DropdownMenuItem(value: 'all', child: Text('All Time')),
                      const DropdownMenuItem(value: 'today', child: Text('Today')),
                      const DropdownMenuItem(value: 'week', child: Text('This Week')),
                      const DropdownMenuItem(value: 'month', child: Text('This Month')),
                    ],
                    onChanged: (value) => setState(() => _selectedTimeFilter = value!),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Stats Cards
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Total Volume',
                      '\$${_filteredTransactions.fold(0.0, (sum, tx) => sum + tx.amount).toStringAsFixed(2)}',
                      Icons.trending_up,
                      AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Completed',
                      '${_getTransactionsByStatus('paid').length}',
                      Icons.check_circle,
                      Colors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Pending',
                      '${_getTransactionsByStatus('queued').length}',
                      Icons.pending,
                      Colors.orange,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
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
            tabs: [
              Tab(text: 'Active (${_getTransactionsByStatus('queued').length})'),
              Tab(text: 'Completed (${_getTransactionsByStatus('paid').length})'),
              Tab(text: 'All (${_filteredTransactions.length})'),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Transaction List
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildTransactionList(_getTransactionsByStatus('queued')),
              _buildTransactionList(_getTransactionsByStatus('paid')),
              _buildTransactionList(_filteredTransactions),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return GlassmorphicContainer(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: const Color(0xFF94A3B8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList(List<Transaction> transactions) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: AppTheme.borderGlass,
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        return _buildTransactionCard(transactions[index]);
      },
    );
  }

  Widget _buildTransactionCard(Transaction transaction) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassmorphicContainer(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '\$${transaction.amount.toStringAsFixed(2)} USDT',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'ID: ${transaction.id}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                _buildStatusBadge(transaction.status),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Payout Details
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardGlass,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payout Details',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (transaction.upiId != null) ...[
                    _buildDetailRow('UPI ID', transaction.upiId!),
                  ] else ...[
                    _buildDetailRow('Bank', transaction.bankName ?? 'N/A'),
                    _buildDetailRow('Account', transaction.accountNumber ?? 'N/A'),
                  ],
                  _buildDetailRow('Mode', transaction.payoutMode),
                ],
              ),
            ),
            
            // Transaction Hash
            if (transaction.walletTxHash != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.primaryBlue.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tx: ${transaction.walletTxHash}',
                        style: TextStyle(
                          color: AppTheme.primaryBlue,
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _copyToClipboard(transaction.walletTxHash!),
                      icon: Icon(Icons.copy, size: 16, color: AppTheme.primaryBlue),
                    ),
                    IconButton(
                      onPressed: () => _openTransactionUrl(transaction.walletTxHash!),
                      icon: Icon(Icons.open_in_new, size: 16, color: AppTheme.primaryBlue),
                    ),
                  ],
                ),
              ),
            ],
            
            // ETA for queued transactions
            if (transaction.status == 'queued' && transaction.queueReleaseAt != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.schedule, size: 16, color: AppTheme.primaryBlue),
                  const SizedBox(width: 4),
                  Text(
                    'ETA: ${DateFormat('MMM dd, HH:mm').format(transaction.queueReleaseAt!)}',
                    style: TextStyle(
                      color: AppTheme.primaryBlue,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
            
            // Admin Note
            if (transaction.adminNote != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 14, color: Colors.orange),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        transaction.adminNote!,
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            // Actions
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _shareTransaction(transaction),
                  icon: const Icon(Icons.share, size: 16),
                  label: const Text('Share'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _showTransactionDetails(transaction),
                  icon: const Icon(Icons.info_outline, size: 16),
                  label: const Text('Details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    IconData icon;
    String text;

    switch (status) {
      case 'paid':
        color = Colors.green;
        icon = Icons.check_circle;
        text = 'Completed';
        break;
      case 'queued':
        color = Colors.orange;
        icon = Icons.pending;
        text = 'In Queue';
        break;
      case 'failed':
        color = Colors.red;
        icon = Icons.error;
        text = 'Failed';
        break;
      default:
        color = Colors.grey;
        icon = Icons.help_outline;
        text = 'Unknown';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _copyToClipboard(String text) {
    // Implement clipboard functionality
  }

  void _openTransactionUrl(String txHash) async {
    final url = 'https://bscscan.com/tx/$txHash';
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    }
  }

  void _shareTransaction(Transaction transaction) {
    final text = 'PayCrypt Transaction #${transaction.id}\n'
                'Amount: \$${transaction.amount.toStringAsFixed(2)} USDT\n'
                'Status: ${transaction.status}\n'
                'Date: ${DateFormat('MMM dd, yyyy').format(transaction.createdAt)}';
    
    Share.share(text);
  }

  void _showTransactionDetails(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Transaction #${transaction.id}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Amount', '\$${transaction.amount.toStringAsFixed(2)} USDT'),
              _buildDetailRow('Status', transaction.status),
              _buildDetailRow('Created', DateFormat('MMM dd, yyyy HH:mm').format(transaction.createdAt)),
              if (transaction.walletTxHash != null)
                _buildDetailRow('Transaction Hash', transaction.walletTxHash!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class Transaction {
  final String id;
  final double amount;
  final String status;
  final DateTime createdAt;
  final String payoutMode;
  final String? upiId;
  final String? bankName;
  final String? accountNumber;
  final String? walletTxHash;
  final DateTime? queueReleaseAt;
  final String? adminNote;

  Transaction({
    required this.id,
    required this.amount,
    required this.status,
    required this.createdAt,
    required this.payoutMode,
    this.upiId,
    this.bankName,
    this.accountNumber,
    this.walletTxHash,
    this.queueReleaseAt,
    this.adminNote,
  });
}
