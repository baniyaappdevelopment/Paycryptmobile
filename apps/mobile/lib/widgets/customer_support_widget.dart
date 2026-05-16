import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';

class CustomerSupportWidget extends StatefulWidget {
  const CustomerSupportWidget({super.key});

  @override
  State<CustomerSupportWidget> createState() => _CustomerSupportWidgetState();
}

class _CustomerSupportWidgetState extends State<CustomerSupportWidget> with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late TabController _tabController;
  
  List<SupportMessage> _messages = [];
  List<SupportTicket> _tickets = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _currentTicketId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSupportData();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSupportData() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // Load tickets
      final ticketsResponse = await Supabase.instance.client
          .from('support_tickets')
          .select('*')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      setState(() {
        _tickets = (ticketsResponse.data as List<dynamic>?)
                ?.map((data) => SupportTicket.fromJson(data as Map<String, dynamic>))
                .toList() ?? [];
        _isLoading = false;
      });

      // Load messages for the first ticket if available
      if (_tickets.isNotEmpty) {
        await _loadMessages(_tickets.first.id);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint('Error loading support data: $e');
    }
  }

  Future<void> _loadMessages(String ticketId) async {
    try {
      final messagesResponse = await Supabase.instance.client
          .from('support_messages')
          .select('*')
          .eq('ticket_id', ticketId)
          .order('created_at', ascending: true);

      setState(() {
        _messages = (messagesResponse.data as List<dynamic>?)
                ?.map((data) => SupportMessage.fromJson(data as Map<String, dynamic>))
                .toList() ?? [];
        _currentTicketId = ticketId;
      });

      _scrollToBottom();
    } catch (e) {
      debugPrint('Error loading messages: $e');
    }
  }

  Future<void> _createTicket(String subject, String category) async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final response = await Supabase.instance.client
          .from('support_tickets')
          .insert({
            'user_id': user.id,
            'subject': subject,
            'category': category,
            'status': 'open',
          })
          .select()
          .single();

      final newTicket = SupportTicket.fromJson(response as Map<String, dynamic>);
      
      setState(() {
        _tickets.insert(0, newTicket);
        _currentTicketId = newTicket.id;
        _messages = [];
      });

      await _loadMessages(newTicket.id);
    } catch (e) {
      debugPrint('Error creating ticket: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create ticket: $e')),
        );
      }
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _currentTicketId == null) return;

    setState(() => _isSending = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final response = await Supabase.instance.client
          .from('support_messages')
          .insert({
            'ticket_id': _currentTicketId,
            'sender_id': user.id,
            'sender_type': 'customer',
            'message': message,
          })
          .select()
          .single();

      final newMessage = SupportMessage.fromJson(response as Map<String, dynamic>);
      
      setState(() {
        _messages.add(newMessage);
        _messageController.clear();
        _isSending = false;
      });

      _scrollToBottom();
    } catch (e) {
      setState(() => _isSending = false);
      debugPrint('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send message: $e')),
        );
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header
        GlassmorphicContainer(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Icon(
                Icons.support_agent,
                color: AppTheme.primaryBlue,
                size: 32,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer Support',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'We\'re here to help you 24/7',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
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
            tabs: const [
              Tab(text: 'Live Chat'),
              Tab(text: 'Tickets'),
            ],
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Tab Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildLiveChatTab(),
              _buildTicketsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveChatTab() {
    return Column(
      children: [
        // Ticket Selector
        if (_tickets.isNotEmpty) ...[
          GlassmorphicContainer(
            padding: const EdgeInsets.all(12.0),
            child: DropdownButton<String>(
              value: _currentTicketId,
              isExpanded: true,
              hint: const Text('Select a ticket'),
              items: _tickets.map((ticket) {
                return DropdownMenuItem(
                  value: ticket.id,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.subject,
                        style: const TextStyle(color: Colors.white),
                      ),
                      Text(
                        '${ticket.category} • ${ticket.status}',
                        style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  _loadMessages(value);
                }
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
        
        // Messages
        Expanded(
          child: _currentTicketId == null
              ? _buildNoTicketView()
              : _buildMessagesView(),
        ),
        
        // Message Input
        if (_currentTicketId != null) ...[
          GlassmorphicContainer(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: AppTheme.cardGlass,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isSending ? null : _sendMessage,
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNoTicketView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 64,
            color: AppTheme.borderGlass,
          ),
          const SizedBox(height: 16),
          Text(
            'No active chat',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: const Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create a ticket to start chatting',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => _showCreateTicketDialog(),
            child: const Text('Create Ticket'),
          ),
        ],
      ),
    );
  }

  Widget _buildMessagesView() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 64,
              color: AppTheme.borderGlass,
            ),
            const SizedBox(height: 16),
            Text(
              'Start the conversation',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        final isCustomer = message.senderType == 'customer';
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: isCustomer ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isCustomer) ...[
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.primaryBlue,
                  child: const Icon(
                    Icons.support_agent,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isCustomer ? AppTheme.primaryBlue : AppTheme.cardGlass,
                    borderRadius: BorderRadius.circular(16),
                    border: !isCustomer ? Border.all(color: AppTheme.borderGlass) : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.message,
                        style: TextStyle(
                          color: isCustomer ? Colors.white : const Color(0xFF94A3B8),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('HH:mm').format(message.createdAt),
                        style: TextStyle(
                          color: isCustomer ? Colors.white70 : const Color(0xFF64748B),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isCustomer) ...[
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.primaryBlue,
                  child: const Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildTicketsTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_tickets.isEmpty) {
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
              'No support tickets',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: const Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create a ticket to get support',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _showCreateTicketDialog(),
              child: const Text('Create Ticket'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tickets.length,
      itemBuilder: (context, index) {
        final ticket = _tickets[index];
        return _buildTicketCard(ticket);
      },
    );
  }

  Widget _buildTicketCard(SupportTicket ticket) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: GlassmorphicContainer(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    ticket.subject,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _buildStatusBadge(ticket.status),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  ticket.category,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 8),
                const Text('•'),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMM dd, yyyy').format(ticket.createdAt),
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    _tabController.animateTo(0);
                    _loadMessages(ticket.id);
                  },
                  child: const Text('View Chat'),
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
    
    switch (status) {
      case 'open':
        color = Colors.green;
        icon = Icons.circle;
        break;
      case 'pending':
        color = Colors.orange;
        icon = Icons.pending;
        break;
      case 'closed':
        color = Colors.grey;
        icon = Icons.check_circle;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help_outline;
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
          Icon(icon, size: 8, color: color),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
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

  void _showCreateTicketDialog() {
    final subjectController = TextEditingController();
    String selectedCategory = 'general';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Support Ticket'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subjectController,
              decoration: const InputDecoration(
                labelText: 'Subject',
                hintText: 'Brief description of your issue',
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem(value: 'general', child: Text('General')),
                const DropdownMenuItem(value: 'transaction', child: Text('Transaction Issue')),
                const DropdownMenuItem(value: 'account', child: Text('Account Issue')),
                const DropdownMenuItem(value: 'technical', child: Text('Technical Problem')),
                const DropdownMenuItem(value: 'feature', child: Text('Feature Request')),
              ],
              onChanged: (value) => selectedCategory = value!,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (subjectController.text.trim().isNotEmpty) {
                _createTicket(subjectController.text.trim(), selectedCategory);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class SupportTicket {
  final String id;
  final String subject;
  final String category;
  final String status;
  final DateTime createdAt;

  SupportTicket({
    required this.id,
    required this.subject,
    required this.category,
    required this.status,
    required this.createdAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    return SupportTicket(
      id: json['id'],
      subject: json['subject'],
      category: json['category'],
      status: json['status'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class SupportMessage {
  final String id;
  final String ticketId;
  final String senderId;
  final String senderType;
  final String message;
  final DateTime createdAt;

  SupportMessage({
    required this.id,
    required this.ticketId,
    required this.senderId,
    required this.senderType,
    required this.message,
    required this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    return SupportMessage(
      id: json['id'],
      ticketId: json['ticket_id'],
      senderId: json['sender_id'],
      senderType: json['sender_type'],
      message: json['message'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}
