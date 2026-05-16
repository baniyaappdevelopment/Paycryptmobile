import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';

class SellForm extends StatefulWidget {
  final VoidCallback onDone;
  const SellForm({super.key, required this.onDone});

  @override
  State<SellForm> createState() => _SellFormState();
}

class _SellFormState extends State<SellForm> with TickerProviderStateMixin {
  final usdtAmount = TextEditingController();
  final bankName = TextEditingController();
  final accountNumber = TextEditingController();
  final ifscCode = TextEditingController();
  final branchName = TextEditingController();
  final fullName = TextEditingController();
  final phone = TextEditingController();
  final telegramId = TextEditingController();
  final upiId = TextEditingController();
  final referralCode = TextEditingController();
  final pushToken = TextEditingController();

  String payoutMode = 'IMPS';
  String accountType = 'SAVINGS';
  File? receiptImage;
  String? receiptUrl;
  bool loading = false;
  bool uploadingReceipt = false;
  
  late AnimationController _formController;
  late Animation<Offset> _slideAnimation;

  final String apiBaseUrl = 'http://localhost:3001';

  @override
  void initState() {
    super.initState();
    _formController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _formController,
      curve: Curves.easeOutCubic,
    ));
    _formController.forward();
  }

  @override
  void dispose() {
    _formController.dispose();
    usdtAmount.dispose();
    bankName.dispose();
    accountNumber.dispose();
    ifscCode.dispose();
    branchName.dispose();
    fullName.dispose();
    phone.dispose();
    telegramId.dispose();
    upiId.dispose();
    referralCode.dispose();
    pushToken.dispose();
    super.dispose();
  }

  Future<void> pickReceipt() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImagePicker.gallery);
    if (picked != null) {
      setState(() => receiptImage = File(picked.path));
    }
  }

  Future<void> uploadReceipt() async {
    if (receiptImage == null) return;
    setState(() => uploadingReceipt = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      final bytes = await receiptImage!.readAsBytes();
      final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      final response = await Supabase.instance.client.storage
          .from('receipts')
          .uploadBinary(fileName, bytes);

      if (response.isNotEmpty) {
        final publicUrl = Supabase.instance.client.storage
            .from('receipts')
            .getPublicUrl(fileName);
        setState(() => receiptUrl = publicUrl);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    }
    setState(() => uploadingReceipt = false);
  }

  Future<void> registerPushToken() async {
    final token = pushToken.text.trim();
    if (token.isEmpty) return;
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      await http.post(
        Uri.parse('$apiBaseUrl/api/push/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': user.id,
          'token': token,
          'platform': 'android',
        }),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Push token registered')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to register token: $e')),
        );
      }
    }
  }

  Future<void> submit() async {
    setState(() => loading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('Not authenticated');

      final payload = {
        'userId': user.id,
        'usdtAmount': double.parse(usdtAmount.text),
        'payoutMode': payoutMode,
        'bankName': bankName.text.trim(),
        'accountType': accountType,
        'ifscCode': ifscCode.text.trim(),
        'branchName': branchName.text.trim(),
        'fullName': fullName.text.trim(),
        'phone': phone.text.trim(),
        'telegramId': telegramId.text.trim(),
        if (upiId.text.trim().isNotEmpty) 'upiId': upiId.text.trim(),
        if (accountNumber.text.trim().isNotEmpty) 'accountNumber': accountNumber.text.trim(),
        if (receiptUrl != null) 'receiptUrl': receiptUrl,
        if (referralCode.text.trim().isNotEmpty) 'referralCode': referralCode.text.trim(),
      };

      final response = await http.post(
        Uri.parse('$apiBaseUrl/api/sell'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sell request submitted successfully')),
          );
          widget.onDone();
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: $e')),
        );
      }
    }
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: SlideTransition(
        position: _slideAnimation,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            GlassmorphicContainer(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sell_rounded,
                    color: AppTheme.primaryBlue,
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Sell USDT',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Fill in the details to submit your sell request',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // USDT Amount
            GlassmorphicContainer(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'USDT Amount',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: usdtAmount,
                    decoration: const InputDecoration(
                      labelText: 'Enter USDT amount',
                      prefixIcon: Icon(Icons.currency_bitcoin),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Payout Mode
            GlassmorphicContainer(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Payout Mode',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: payoutMode,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.payment),
                    ),
                    items: ['UPI', 'IMPS', 'RTGS'].map((mode) {
                      return DropdownMenuItem(value: mode, child: Text(mode));
                    }).toList(),
                    onChanged: (value) => setState(() => payoutMode = value!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bank Details
            GlassmorphicContainer(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bank Details',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: bankName, decoration: const InputDecoration(labelText: 'Bank Name')),
                  const SizedBox(height: 8),
                  TextField(controller: accountNumber, decoration: const InputDecoration(labelText: 'Account Number')),
                  const SizedBox(height: 8),
                  TextField(controller: ifscCode, decoration: const InputDecoration(labelText: 'IFSC Code')),
                  const SizedBox(height: 8),
                  TextField(controller: branchName, decoration: const InputDecoration(labelText: 'Branch Name')),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: accountType,
                    decoration: const InputDecoration(labelText: 'Account Type'),
                    items: ['SAVINGS', 'CURRENT'].map((type) {
                      return DropdownMenuItem(value: type, child: Text(type));
                    }).toList(),
                    onChanged: (value) => setState(() => accountType = value!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Personal Details
            GlassmorphicContainer(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Personal Details',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: fullName, decoration: const InputDecoration(labelText: 'Full Name')),
                  const SizedBox(height: 8),
                  TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone Number')),
                  const SizedBox(height: 8),
                  TextField(controller: telegramId, decoration: const InputDecoration(labelText: 'Telegram ID')),
                  const SizedBox(height: 8),
                  if (payoutMode == 'UPI')
                    TextField(controller: upiId, decoration: const InputDecoration(labelText: 'UPI ID')),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Optional Fields
            GlassmorphicContainer(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Optional',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: referralCode,
                    decoration: const InputDecoration(labelText: 'Referral code (optional)'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: pickReceipt,
                          icon: const Icon(Icons.upload_file),
                          label: const Text('Upload Receipt'),
                        ),
                      ),
                      if (receiptImage != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: uploadReceipt,
                          icon: uploadingReceipt
                              ? const CircularProgressIndicator()
                              : const Icon(Icons.cloud_upload),
                        ),
                      ],
                    ],
                  ),
                  if (receiptUrl != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        'Receipt uploaded successfully',
                        style: TextStyle(color: Colors.green.shade400),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Submit Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: loading ? null : submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                ),
                child: loading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Submit Sell Request',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
