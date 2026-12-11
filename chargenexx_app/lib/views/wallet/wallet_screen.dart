import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/wallet_controller.dart';
import '../../services/api_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> with TickerProviderStateMixin {
  final WalletController _ctrl = WalletController();
  late TabController _tabCtrl;
  late AnimationController _scanPulseCtrl;
  late Animation<double> _scanIconScale;

  static const String upiMerchantId = 'chargenexx@upi';
  static const String upiMerchantName = 'ChargeNexx EV';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _scanPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scanIconScale = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _scanPulseCtrl, curve: Curves.easeInOut),
    );
    _ctrl.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _ctrl.fetchBalance();
        _ctrl.fetchTransactions();
        _ctrl.fetchMyTopupRequests();
        _ctrl.fetchAdminTopupRequests();
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _scanPulseCtrl.dispose();
    _ctrl.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  void _showAddMoneySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddMoneyQrSheet(
        ctrl: _ctrl,
        upiMerchantId: upiMerchantId,
        upiMerchantName: upiMerchantName,
        onSuccess: () {
          _ctrl.fetchBalance();
          _ctrl.fetchTransactions();
          _ctrl.fetchMyTopupRequests();
          _tabCtrl.animateTo(1); // Switch to Topup Requests tab
        },
      ),
    );
  }

  void _showAdminApprovalsSheet() {
    _ctrl.fetchAdminTopupRequests();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AdminApprovalsSheet(ctrl: _ctrl),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _ctrl.adminTopupRequests.where((r) => r.status == 'PENDING').length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('My Wallet', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
        actions: [
          // Admin quick approvals badge button
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Admin Top-up Approvals',
                icon: Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary, size: 24),
                onPressed: _showAdminApprovalsSheet,
              ),
              if (pendingCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$pendingCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: AppColors.text, size: 22),
            onPressed: () {
              _ctrl.fetchBalance();
              _ctrl.fetchTransactions();
              _ctrl.fetchMyTopupRequests();
              _ctrl.fetchAdminTopupRequests();
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _ctrl.isLoading
            ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                await _ctrl.fetchBalance();
                await _ctrl.fetchTransactions();
                await _ctrl.fetchMyTopupRequests();
                await _ctrl.fetchAdminTopupRequests();
              },
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Balance Card
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppColors.cardGradient,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          blurRadius: 24,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 20),
                            const SizedBox(width: 8),
                            Text('ChargeNexx Prepaid Wallet',
                                style: TextStyle(
                                    color: AppColors.secondaryText, fontSize: 13, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _ctrl.status.toUpperCase(),
                                style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '₹${_ctrl.balance.toStringAsFixed(2)}',
                          style: TextStyle(
                              color: AppColors.text, fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: -1),
                        ),
                        const SizedBox(height: 4),
                        Text('Available Balance for EV Charging',
                            style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: AnimatedBuilder(
                            animation: _scanPulseCtrl,
                            builder: (context, _) => ElevatedButton.icon(
                              onPressed: _showAddMoneySheet,
                              icon: ScaleTransition(
                                scale: _scanIconScale,
                                child: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                              ),
                              label: const Text('Add Money via QR Scanner',
                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 2 + _scanPulseCtrl.value * 3,
                                shadowColor: AppColors.primary.withValues(
                                  alpha: 0.18 + _scanPulseCtrl.value * 0.18,
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Tab switcher between Transactions and Top-up Requests
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TabBar(
                      controller: _tabCtrl,
                      indicatorColor: AppColors.primary,
                      indicatorWeight: 3,
                      indicatorSize: TabBarIndicatorSize.tab,
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.mutedText,
                      labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                      tabs: [
                        const Tab(text: 'Ledger History'),
                        Tab(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('Top-up Requests'),
                              if (_ctrl.topupRequests.any((r) => r.status == 'PENDING')) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Colors.amber,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Tab Content
                  AnimatedBuilder(
                    animation: _tabCtrl,
                    builder: (context, _) {
                      if (_tabCtrl.index == 0) {
                        return _buildTransactionsTab();
                      } else {
                        return _buildTopupRequestsTab();
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
      ),
    );
  }

  Widget _buildTransactionsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Transaction Ledger',
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15)),
            if (_ctrl.isTxLoading)
              SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
          ],
        ),
        const SizedBox(height: 12),
        if (_ctrl.transactions.isEmpty && !_ctrl.isTxLoading)
          _buildEmptyCard('No transactions yet', 'Add money or complete a charging session.')
        else
          ...(_ctrl.transactions.map((tx) => _buildTxCard(tx))),
        if (_ctrl.currentPage < _ctrl.totalPages)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextButton(
              onPressed: () => _ctrl.fetchTransactions(page: _ctrl.currentPage + 1),
              child: Text('Load More',
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }

  Widget _buildTopupRequestsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('UPI Top-up Verifications',
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15)),
            if (_ctrl.isTopupLoading)
              SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary)),
          ],
        ),
        const SizedBox(height: 12),
        if (_ctrl.topupRequests.isEmpty && !_ctrl.isTopupLoading)
          _buildEmptyCard(
            'No Top-up requests submitted',
            'Tap "Add Money via QR Scanner" to scan UPI QR and submit UTR.',
          )
        else
          ...(_ctrl.topupRequests.map((req) => _buildTopupRequestCard(req))),
      ],
    );
  }

  Widget _buildEmptyCard(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.receipt_long_outlined, color: AppColors.mutedText, size: 40),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(color: AppColors.secondaryText, fontSize: 14)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildTxCard(WalletTransaction tx) {
    final isCredit = tx.transactionType == 'CREDIT';
    final color = isCredit ? AppColors.success : AppColors.error;
    final icon = isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;

    String dateStr = '';
    try {
      final dt = DateTime.parse(tx.createdAt).toLocal();
      dateStr =
          '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description.isNotEmpty ? tx.description : tx.source,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(dateStr, style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isCredit ? '+' : '-'}₹${tx.amount.toStringAsFixed(2)}',
                style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                'Bal: ₹${tx.balanceAfter.toStringAsFixed(2)}',
                style: TextStyle(color: AppColors.mutedText, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTopupRequestCard(WalletTopupRequestItem req) {
    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (req.status) {
      case 'APPROVED':
        statusColor = AppColors.success;
        statusLabel = 'Approved & Credited';
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'REJECTED':
        statusColor = AppColors.error;
        statusLabel = 'Rejected';
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        statusColor = Colors.amber;
        statusLabel = 'Under Admin Review';
        statusIcon = Icons.hourglass_top_rounded;
    }

    String dateStr = '';
    try {
      final dt = DateTime.parse(req.createdAt).toLocal();
      dateStr =
          '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₹${req.amount.toStringAsFixed(2)}',
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w900, fontSize: 16),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 12),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.w700, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('UTR / Txn ID: ', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
              Text(req.upiTransactionId,
                  style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
              const Spacer(),
              Text(dateStr, style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
            ],
          ),
          if (req.userNotes != null && req.userNotes!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Note: ${req.userNotes}',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 11, fontStyle: FontStyle.italic)),
          ],
          if (req.rejectionReason != null && req.rejectionReason!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text('Reason: ${req.rejectionReason}',
                style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
          if (req.screenshotUrl != null && req.screenshotUrl!.isNotEmpty) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _viewScreenshotDialog(context, req.screenshotUrl!),
              child: Row(
                children: [
                  Icon(Icons.image_outlined, color: AppColors.primary, size: 14),
                  const SizedBox(width: 4),
                  Text('View Attached Payment Screenshot',
                      style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.underline)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _viewScreenshotDialog(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Payment Proof',
                      style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 16)),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: imageUrl.startsWith('data:image')
                    ? Image.memory(
                        base64Decode(imageUrl.split(',').last),
                        fit: BoxFit.contain,
                        height: 320,
                      )
                    : Image.network(
                        imageUrl.startsWith('http') ? imageUrl : '${ApiService.baseHost}$imageUrl',
                        fit: BoxFit.contain,
                        height: 320,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 200,
                          color: AppColors.surface,
                          child: Center(
                            child: Text('Image preview unavailable',
                                style: TextStyle(color: AppColors.mutedText)),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------
// ADD MONEY VIA QR SCANNER BOTTOM SHEET
// ----------------------------------------------------
class _AddMoneyQrSheet extends StatefulWidget {
  final WalletController ctrl;
  final String upiMerchantId;
  final String upiMerchantName;
  final VoidCallback onSuccess;

  const _AddMoneyQrSheet({
    required this.ctrl,
    required this.upiMerchantId,
    required this.upiMerchantName,
    required this.onSuccess,
  });

  @override
  State<_AddMoneyQrSheet> createState() => _AddMoneyQrSheetState();
}

class _AddMoneyQrSheetState extends State<_AddMoneyQrSheet> {
  int _currentStep = 1; // 1: Select Amount, 2: Scan QR & Submit UTR/SS
  final TextEditingController _amountCtrl = TextEditingController(text: '500');
  final TextEditingController _utrCtrl = TextEditingController();
  final TextEditingController _notesCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  double? _selected = 500;
  final List<double> _presets = [100, 200, 500, 1000, 2000];

  String? _screenshotBase64;
  String? _screenshotFileName;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _utrCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _enteredAmount => double.tryParse(_amountCtrl.text.trim()) ?? 0.0;

  String get _upiPayload {
    final amt = _enteredAmount;
    return 'upi://pay?pa=${widget.upiMerchantId}&pn=${Uri.encodeComponent(widget.upiMerchantName)}&am=${amt.toStringAsFixed(2)}&cu=INR&tn=ChargeNexx_Wallet';
  }

  Future<void> _pickScreenshot(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(source: source, imageQuality: 85);
      if (file != null) {
        final bytes = await file.readAsBytes();
        final b64 = base64Encode(bytes);
        setState(() {
          _screenshotBase64 = 'data:image/jpeg;base64,$b64';
          _screenshotFileName = file.name;
          _error = null;
        });
      }
    } catch (e) {
      if (e is PlatformException && (e.code.contains('camera_access_denied') || e.code.contains('access_denied'))) {
        setState(() => _error = 'Camera access was denied.\nPlease allow camera permission in Settings, or use "Choose from Gallery" to upload your screenshot.');
      } else {
        setState(() => _error = e.toString().replaceAll('PlatformException(', '').replaceAll(')', ''));
      }
    }
  }

  void _proceedToQr() {
    final amt = _enteredAmount;
    if (amt < 10) {
      setState(() => _error = 'Minimum amount to add is ₹10');
      return;
    }
    setState(() {
      _currentStep = 2;
      _error = null;
    });
  }

  Future<void> _submitTopup() async {
    final utr = _utrCtrl.text.trim();
    if (utr.isEmpty) {
      setState(() => _error = 'Please enter the 12-digit UPI Transaction ID / UTR');
      return;
    }
    if (utr.length < 6) {
      setState(() => _error = 'Please enter a valid Transaction Ref / UTR number');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    final res = await widget.ctrl.submitTopupRequest(
      amount: _enteredAmount,
      upiTransactionId: utr,
      screenshotUrl: _screenshotBase64,
      userNotes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (res != null && res['success'] == true) {
      Navigator.pop(context);
      widget.onSuccess();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Top-up request for ₹${_enteredAmount.toStringAsFixed(2)} submitted! Admin will verify and credit your wallet.',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      final msg = res?['message']?.toString() ?? 'Failed to submit request. Please try again.';
      setState(() => _error = msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safeBottom = math.max(
      MediaQuery.of(context).viewPadding.bottom,
      MediaQuery.of(context).padding.bottom,
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: bottomInset > 0 ? bottomInset + 16 : (safeBottom > 0 ? safeBottom : 24) + 24,
        ),
        child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sheet Header matching Image 4
            if (_currentStep == 2) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF00D27F), width: 1.8),
                          color: AppColors.card,
                        ),
                        child: ClipOval(
                          child: Image.asset('assets/logo.png', width: 28, height: 28, fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ChargeNexx',
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              letterSpacing: -0.4,
                            ),
                          ),
                          Text(
                            'Secure • Fast • Reliable',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 11, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.verified_user_rounded, color: Color(0xFF00D27F), size: 14),
                        SizedBox(width: 4),
                        Text(
                          'Safe & Secure\nPayment',
                          style: TextStyle(color: Color(0xFF00874F), fontSize: 9.5, fontWeight: FontWeight.w800, height: 1.1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add Money to Wallet',
                    style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 18),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Step 1/2: Choose or enter amount to top up',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
              ),
              const SizedBox(height: 16),
            ],

            if (_currentStep == 1) _buildStep1() else _buildStep2(),

            // Error display matching Image 4
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Could not pick image:',
                            style: TextStyle(
                              color: Color(0xFFB91C1C),
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _error!,
                            style: const TextStyle(
                              color: Color(0xFFDC2626),
                              fontSize: 11.5,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preset amounts
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _presets.map((amt) {
            final sel = _selected == amt;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selected = amt;
                  _amountCtrl.text = amt.toInt().toString();
                  _error = null;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                decoration: BoxDecoration(
                  color: sel ? AppColors.primary.withValues(alpha: 0.15) : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: sel ? AppColors.primary : AppColors.border, width: sel ? 1.5 : 1),
                ),
                child: Text(
                  '₹${amt.toInt()}',
                  style: TextStyle(
                    color: sel ? AppColors.primary : AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Custom amount input
        TextField(
          controller: _amountCtrl,
          keyboardType: TextInputType.number,
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 16),
          onChanged: (_) => setState(() {
            _selected = null;
            _error = null;
          }),
          decoration: InputDecoration(
            prefixText: '₹  ',
            prefixStyle: TextStyle(color: AppColors.secondaryText, fontSize: 16),
            hintText: 'Enter custom amount',
            hintStyle: TextStyle(color: AppColors.mutedText),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _proceedToQr,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Generate Payment QR', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepBadge(String num) {
    return Container(
      width: 20,
      height: 20,
      decoration: const BoxDecoration(
        color: Color(0xFF00D27F),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          num,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11),
        ),
      ),
    );
  }

  Widget _buildStep2() {
    final amt = _enteredAmount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Hero Card matching Image 4
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE2EFE7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: ThemeController().isDarkMode ? 0.35 : 0.05),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // QR Code with green focus corner brackets
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF00D27F), width: 1.5),
                ),
                child: QrImageView(
                  data: _upiPayload,
                  version: QrVersions.auto,
                  size: 105,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ChargeNexx EV Solutions',
                      style: TextStyle(color: Color(0xFF0F172A), fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8FAF2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Pay ₹${amt.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF00D27F),
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // EV charger icon/illustration
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF8F1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.ev_station_rounded, color: Color(0xFF00D27F), size: 36),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Copy UPI ID Bar matching Image 4
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: ThemeController().isDarkMode ? const Color(0xFF13241F) : const Color(0xFFF7FAF8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF00D27F).withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: const BoxDecoration(
                  color: Color(0xFFE8FAF2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.person_rounded, color: Color(0xFF00D27F), size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('UPI ID', style: TextStyle(color: AppColors.mutedText, fontSize: 10.5, fontWeight: FontWeight.w600)),
                    Text(
                      widget.upiMerchantId,
                      style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: widget.upiMerchantId));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('UPI ID copied to clipboard!'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF00D27F).withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.copy_rounded, color: Color(0xFF00D27F), size: 14),
                      SizedBox(width: 4),
                      Text('Copy', style: TextStyle(color: Color(0xFF00D27F), fontWeight: FontWeight.w800, fontSize: 11.5)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Step 1: UTR input with (1) badge matching Image 4
        Row(
          children: [
            _stepBadge('1'),
            const SizedBox(width: 8),
            Text(
              'Enter 12-Digit Transaction ID / UTR *',
              style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _utrCtrl,
          keyboardType: TextInputType.text,
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'e.g. 429183910291 (from GPay / PhonePe)',
            hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 13),
            filled: true,
            fillColor: AppColors.surface,
            prefixIcon: const Icon(Icons.tag_rounded, color: Color(0xFF00D27F), size: 20),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF00D27F), width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
        const SizedBox(height: 16),

        // Step 2: Upload Screenshot with (2) badge matching Image 4
        Row(
          children: [
            _stepBadge('2'),
            const SizedBox(width: 8),
            Text(
              'Upload Payment Screenshot (SS)',
              style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 13.5),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (_screenshotBase64 == null)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickScreenshot(ImageSource.gallery),
                  icon: const Icon(Icons.image_outlined, color: Color(0xFF00D27F), size: 18),
                  label: const Text('Choose from Gallery', style: TextStyle(color: Color(0xFF00874F), fontWeight: FontWeight.w700, fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFEAF8F1),
                    side: BorderSide(color: const Color(0xFF00D27F).withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickScreenshot(ImageSource.camera),
                  icon: Icon(Icons.camera_alt_outlined, color: AppColors.text, size: 18),
                  label: Text('Take Photo', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    side: BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          )
        else
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF00D27F).withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(
                    base64Decode(_screenshotBase64!.split(',').last),
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Screenshot Attached ✅',
                        style: TextStyle(color: Color(0xFF00D27F), fontWeight: FontWeight.w700, fontSize: 12),
                      ),
                      Text(
                        _screenshotFileName ?? 'payment_proof.jpg',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.mutedText, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                  onPressed: () => setState(() {
                    _screenshotBase64 = null;
                    _screenshotFileName = null;
                  }),
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),

        // Optional Remarks with Pen Icon
        TextField(
          controller: _notesCtrl,
          style: TextStyle(color: AppColors.text, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'Remarks / Sender Name (Optional)',
            hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 12),
            filled: true,
            fillColor: AppColors.surface,
            prefixIcon: Icon(Icons.edit_note_rounded, color: AppColors.secondaryText, size: 20),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF00D27F)),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Stadium Submit Button matching Image 4
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _submitting ? null : _submitTopup,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00D27F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              elevation: 0,
            ),
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.verified_rounded, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        'Submit for Admin Approval ( ₹${amt.toStringAsFixed(2)} )',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.white),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

// ----------------------------------------------------
// ADMIN APPROVALS BOTTOM SHEET
// ----------------------------------------------------
class _AdminApprovalsSheet extends StatefulWidget {
  final WalletController ctrl;

  const _AdminApprovalsSheet({required this.ctrl});

  @override
  State<_AdminApprovalsSheet> createState() => _AdminApprovalsSheetState();
}

class _AdminApprovalsSheetState extends State<_AdminApprovalsSheet> {
  int? _actioningId;

  Future<void> _approve(WalletTopupRequestItem req) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Approve Top-up?', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
        content: Text(
          'Are you sure you want to approve ₹${req.amount.toStringAsFixed(2)} for ${req.userName ?? 'User'} (UTR: ${req.upiTransactionId})? User wallet will be credited immediately.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Approve & Credit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _actioningId = req.id);
    final ok = await widget.ctrl.approveTopup(req.id);
    if (!mounted) return;
    setState(() => _actioningId = null);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: Text('✅ Approved! ₹${req.amount.toStringAsFixed(2)} credited to user wallet.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: const Text('Failed to approve request. Please try again.'),
        ),
      );
    }
  }

  Future<void> _reject(WalletTopupRequestItem req) async {
    final reasonCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Reject Top-up', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Specify reason for rejection:',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13)),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              style: TextStyle(color: AppColors.text, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'e.g. Invalid UTR / Payment not received',
                hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 12),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reject', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _actioningId = req.id);
    final ok = await widget.ctrl.rejectTopup(req.id, reason: reasonCtrl.text.trim());
    if (!mounted) return;
    setState(() => _actioningId = null);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: const Text('Top-up request rejected.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final requests = widget.ctrl.adminTopupRequests;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.admin_panel_settings_rounded, color: AppColors.primary, size: 22),
                  const SizedBox(width: 8),
                  Text('Admin Top-up Approvals',
                      style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 18)),
                ],
              ),
              IconButton(
                icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          Text(
            'Review incoming UPI payments, check UTR & proof, and credit user wallets.',
            style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: widget.ctrl.isAdminTopupLoading
                ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
                : requests.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.done_all_rounded, color: AppColors.success, size: 48),
                            const SizedBox(height: 12),
                            Text('No Pending Requests',
                                style: TextStyle(
                                    color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text('All incoming top-ups have been processed.',
                                style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: requests.length,
                        itemBuilder: (_, idx) {
                          final req = requests[idx];
                          final isPending = req.status == 'PENDING';
                          final isActioning = _actioningId == req.id;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isPending ? Colors.amber.withValues(alpha: 0.4) : AppColors.border,
                                width: isPending ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(req.userName ?? 'User #${req.userId}',
                                            style: TextStyle(
                                                color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 14)),
                                        if (req.userMobile != null && req.userMobile!.isNotEmpty)
                                          Text(req.userMobile!,
                                              style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
                                      ],
                                    ),
                                    Text(
                                      '₹${req.amount.toStringAsFixed(2)}',
                                      style: TextStyle(
                                          color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 18),
                                    ),
                                  ],
                                ),
                                Divider(height: 20, color: AppColors.border),
                                Row(
                                  children: [
                                    Text('UTR: ', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                                    SelectableText(
                                      req.upiTransactionId,
                                      style: TextStyle(
                                          color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: isPending
                                            ? Colors.amber.withValues(alpha: 0.15)
                                            : req.status == 'APPROVED'
                                                ? AppColors.success.withValues(alpha: 0.15)
                                                : AppColors.error.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        req.status,
                                        style: TextStyle(
                                          color: isPending
                                              ? Colors.amber
                                              : req.status == 'APPROVED'
                                                  ? AppColors.success
                                                  : AppColors.error,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (req.userNotes != null && req.userNotes!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text('Note: ${req.userNotes}',
                                      style: TextStyle(
                                          color: AppColors.secondaryText,
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic)),
                                ],
                                if (req.screenshotUrl != null && req.screenshotUrl!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  InkWell(
                                    onTap: () {
                                      showDialog(
                                        context: context,
                                        builder: (_) => Dialog(
                                          backgroundColor: AppColors.card,
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text('Payment Screenshot Proof',
                                                    style: TextStyle(
                                                        color: AppColors.text,
                                                        fontWeight: FontWeight.w800)),
                                                const SizedBox(height: 10),
                                                ClipRRect(
                                                  borderRadius: BorderRadius.circular(10),
                                                  child: req.screenshotUrl!.startsWith('data:image')
                                                      ? Image.memory(
                                                          base64Decode(req.screenshotUrl!.split(',').last),
                                                          height: 360,
                                                          fit: BoxFit.contain,
                                                        )
                                                      : Image.network(
                                                          req.screenshotUrl!.startsWith('http')
                                                              ? req.screenshotUrl!
                                                              : '${ApiService.baseHost}${req.screenshotUrl}',
                                                          height: 360,
                                                          fit: BoxFit.contain,
                                                        ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                    child: Row(
                                      children: [
                                        Icon(Icons.image_rounded, color: AppColors.primary, size: 14),
                                        const SizedBox(width: 4),
                                        Text('View Payment Screenshot (Proof)',
                                            style: TextStyle(
                                                color: AppColors.primary,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                decoration: TextDecoration.underline)),
                                      ],
                                    ),
                                  ),
                                ],
                                if (isPending) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: isActioning ? null : () => _reject(req),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.error,
                                            side: BorderSide(color: AppColors.error.withValues(alpha: 0.6)),
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(10)),
                                          ),
                                          child: const Text('Reject',
                                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: ElevatedButton(
                                          onPressed: isActioning ? null : () => _approve(req),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.success,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(10)),
                                          ),
                                          child: isActioning
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child: CircularProgressIndicator(
                                                      strokeWidth: 2, color: Colors.white),
                                                )
                                              : const Text('Approve & Credit',
                                                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    ),
  );
}
}
