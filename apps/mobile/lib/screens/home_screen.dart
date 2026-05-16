import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_theme.dart';
import '../widgets/sell_form.dart';
import '../widgets/request_list.dart';
import '../widgets/referral_tab.dart';
import '../widgets/wallet_qr_widget.dart';
import '../widgets/transaction_history_widget.dart';
import '../widgets/analytics_widget.dart';
import '../widgets/customer_support_widget.dart';
import '../widgets/push_notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late TabController tabController;
  List<dynamic> requests = [];
  List<dynamic> referralEvents = [];
  String referralCode = '';
  bool loading = true;
  Timer? refreshTimer;
  final PushNotificationService _notificationService = PushNotificationService();
  
  late AnimationController _fabController;
  late Animation<double> _fabAnimation;

  final String apiBaseUrl = 'http://localhost:3001';

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 7, vsync: this);
    
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fabController,
      curve: Curves.easeInOut,
    ));
    
    _fabController.forward();
    
    // Initialize notification service
    _notificationService.initialize();
    _notificationService.registerDeviceToken();
    
    bootstrapAndLoad();
    refreshTimer = Timer.periodic(const Duration(seconds: 8), (_) => load());
  }

  Future<void> bootstrapAndLoad() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    
    try {
      await http.post(
        Uri.parse('$apiBaseUrl/api/profile/bootstrap'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userId': user.id}),
      );
      await load();
    } catch (e) {
      debugPrint('Bootstrap error: $e');
    }
  }

  Future<void> load() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final queueResponse = await http.get(Uri.parse('$apiBaseUrl/api/queue'));
      final queueDecoded = jsonDecode(queueResponse.body) as List<dynamic>;

      final referralResponse = await http.get(Uri.parse('$apiBaseUrl/api/referrals/${user.id}'));
      final referralDecoded = jsonDecode(referralResponse.body) as Map<String, dynamic>;

      setState(() {
        requests = queueDecoded.where((e) => e['user_id'] == user.id).toList();
        referralCode = (referralDecoded['referralCode'] ?? '').toString();
        referralEvents = (referralDecoded['events'] as List<dynamic>? ?? []);
        loading = false;
      });
    } catch (e) {
      debugPrint('Load error: $e');
    }
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    tabController.dispose();
    _fabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queue = requests.where((e) => ['pending_txn', 'verified', 'queued'].contains(e['status'])).toList();
    final paid = requests.where((e) => e['status'] == 'paid').toList();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PayCrypt',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            Text(
              'Dashboard',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) context.go('/auth');
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
        bottom: TabBar(
          controller: tabController,
          isScrollable: true,
          labelPadding: const EdgeInsets.symmetric(horizontal: 12),
          tabs: const [
            Tab(text: 'Queue'),
            Tab(text: 'Completed'),
            Tab(text: 'Sell USDT'),
            Tab(text: 'Wallet'),
            Tab(text: 'History'),
            Tab(text: 'Analytics'),
            Tab(text: 'Support'),
          ],
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.backgroundDark,
              AppTheme.surfaceDark,
            ],
          ),
        ),
        child: SafeArea(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryBlue),
                  ),
                )
              : TabBarView(
                  controller: tabController,
                  children: [
                    RequestList(items: queue, title: 'Queue'),
                    RequestList(items: paid, title: 'Completed'),
                    SellForm(onDone: load),
                    const WalletQRWidget(),
                    const TransactionHistoryWidget(),
                    const AnalyticsWidget(),
                    const CustomerSupportWidget(),
                  ],
                ),
        ),
      ),
      floatingActionButton: tabController.index == 2
          ? ScaleTransition(
              scale: _fabAnimation,
              child: FloatingActionButton.extended(
                onPressed: () {
                  // Refresh sell form
                  setState(() {});
                },
                backgroundColor: AppTheme.primaryBlue,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Refresh'),
              ),
            )
          : null,
    );
  }
}
