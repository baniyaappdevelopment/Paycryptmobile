import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

class RequestList extends StatelessWidget {
  const RequestList({super.key, required this.items, required this.title});
  final List<dynamic> items;
  final String title;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              title == 'Queue' ? Icons.hourglass_empty_rounded : Icons.check_circle_outline,
              size: 64,
              color: AppTheme.borderGlass,
            ),
            const SizedBox(height: 16),
            Text(
              'No $title items yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title == 'Queue' 
                ? 'Your queue items will appear here'
                : 'Your completed transactions will appear here',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        final eta = DateTime.tryParse(item['queue_release_at'] ?? '');
        final status = item['status'] as String;
        final amount = (item['usdt_amount'] as num?)?.toDouble() ?? 0.0;
        
        Color statusColor;
        IconData statusIcon;
        String statusText;

        switch (status) {
          case 'pending_txn':
            statusColor = Colors.orange;
            statusIcon = Icons.pending_rounded;
            statusText = 'Pending Transaction';
            break;
          case 'verified':
            statusColor = Colors.blue;
            statusIcon = Icons.verified_rounded;
            statusText = 'Verified';
            break;
          case 'queued':
            statusColor = Colors.purple;
            statusIcon = Icons.queue_rounded;
            statusText = 'In Queue';
            break;
          case 'paid':
            statusColor = Colors.green;
            statusIcon = Icons.paid_rounded;
            statusText = 'Paid';
            break;
          case 'failed':
            statusColor = Colors.red;
            statusIcon = Icons.error_rounded;
            statusText = 'Failed';
            break;
          default:
            statusColor = Colors.grey;
            statusIcon = Icons.help_outline;
            statusText = 'Unknown';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: GlassmorphicContainer(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header with amount and status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '\$${amount.toStringAsFixed(2)} USDT',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Request #${item['id'].toString().substring(0, 8).toUpperCase()}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withOpacity(0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            statusIcon,
                            size: 16,
                            color: statusColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            statusText,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Bank/UPI Details
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardGlass,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (item['upi_id'] != null) ...[
                        Row(
                          children: [
                            Icon(Icons.account_balance, size: 16, color: AppTheme.lightBlue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'UPI: ${item['upi_id']}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Icon(Icons.account_balance, size: 16, color: AppTheme.lightBlue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${item['bank_name']} - ${item['account_number']}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.account_balance_wallet, size: 16, color: AppTheme.lightBlue),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'IFSC: ${item['ifsc_code']}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                
                // ETA if in queue
                if (eta != null && ['pending_txn', 'verified', 'queued'].contains(status)) ...[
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
                        Icon(Icons.schedule, size: 16, color: AppTheme.primaryBlue),
                        const SizedBox(width: 8),
                        Text(
                          'ETA: ${DateFormat('MMM dd, HH:mm').format(eta)}',
                          style: TextStyle(
                            color: AppTheme.primaryBlue,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                
                // Admin note if available
                if (item['admin_note'] != null && item['admin_note'].toString().isNotEmpty) ...[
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
                            item['admin_note'].toString(),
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
                
                // Created at
                const SizedBox(height: 8),
                Text(
                  'Created: ${DateFormat('MMM dd, yyyy HH:mm').format(DateTime.parse(item['created_at']))}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
