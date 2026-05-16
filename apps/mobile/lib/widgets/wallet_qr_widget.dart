import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart';

class WalletQRWidget extends StatefulWidget {
  const WalletQRWidget({super.key});

  @override
  State<WalletQRWidget> createState() => _WalletQRWidgetState();
}

class _WalletQRWidgetState extends State<WalletQRWidget> {
  String? walletAddress;
  String? walletSendLink;
  String? qrImageUrl;
  bool loading = true;
  File? pickedImage;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    _loadWalletConfig();
  }

  Future<void> _loadWalletConfig() async {
    try {
      final response = await Supabase.instance.client.functions.invoke('get-wallet-config');
      final data = response.data as Map<String, dynamic>?;
      
      if (data != null) {
        setState(() {
          walletAddress = data['wallet_address'] as String?;
          walletSendLink = data['wallet_send_link'] as String?;
          qrImageUrl = data['qr_image_url'] as String?;
          loading = false;
        });
      }
    } catch (e) {
      setState(() => loading = false);
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImagePicker.gallery);
    if (picked != null) {
      setState(() => pickedImage = File(picked.path));
    }
  }

  Future<void> _uploadQR() async {
    if (pickedImage == null) return;
    
    setState(() => uploading = true);
    try {
      final bytes = await pickedImage!.readAsBytes();
      final fileName = 'wallet_qr_${DateTime.now().millisecondsSinceEpoch}.png';
      
      await Supabase.instance.client.storage
          .from('wallet_qr')
          .uploadBinary(fileName, bytes);
      
      final publicUrl = Supabase.instance.client.storage
          .from('wallet_qr')
          .getPublicUrl(fileName);
      
      // Update wallet config with new QR image
      await Supabase.instance.client.functions.invoke('update-wallet-config', 
        body: {'qr_image_url': publicUrl});
      
      setState(() {
        qrImageUrl = publicUrl;
        pickedImage = null;
        uploading = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('QR code updated successfully')),
        );
      }
    } catch (e) {
      setState(() => uploading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload QR: $e')),
        );
      }
    }
  }

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Copied to clipboard')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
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
                  Icons.qr_code_scanner_rounded,
                  color: AppTheme.primaryBlue,
                  size: 32,
                ),
                const SizedBox(height: 12),
                Text(
                  'Wallet Information',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Send USDT to this wallet address for processing',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          if (loading) ...[
            const Center(child: CircularProgressIndicator()),
          ] else ...[
            // QR Code Display
            if (qrImageUrl != null) ...[
              GlassmorphicContainer(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Text(
                      'Scan QR Code',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderGlass),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          qrImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              decoration: BoxDecoration(
                                color: AppTheme.cardGlass,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Center(
                                child: Icon(Icons.error_outline, color: Colors.red),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Update QR Code'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ] else if (walletAddress != null) ...[
              // Generate QR from address
              GlassmorphicContainer(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Text(
                      'Wallet QR Code',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: QrImageView(
                        data: walletAddress!,
                        version: QrVersions.auto,
                        size: 200.0,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.upload_file),
                      label: const Text('Upload Custom QR'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Wallet Address
            if (walletAddress != null) ...[
              GlassmorphicContainer(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wallet Address',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardGlass,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderGlass),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              walletAddress!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontFamily: 'monospace',
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _copyToClipboard(walletAddress!),
                            icon: const Icon(Icons.copy, color: AppTheme.primaryBlue),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Wallet Send Link
            if (walletSendLink != null) ...[
              GlassmorphicContainer(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Send Link',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardGlass,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.borderGlass),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              walletSendLink!,
                              style: const TextStyle(
                                color: AppTheme.primaryBlue,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _copyToClipboard(walletSendLink!),
                            icon: const Icon(Icons.copy, color: AppTheme.primaryBlue),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Upload Custom QR
            if (pickedImage != null) ...[
              GlassmorphicContainer(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preview Custom QR',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      height: 200,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderGlass),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.file(
                          pickedImage!,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: uploading ? null : _uploadQR,
                            child: uploading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text('Upload QR'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => setState(() => pickedImage = null),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
