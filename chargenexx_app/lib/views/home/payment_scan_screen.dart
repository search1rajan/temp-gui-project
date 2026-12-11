import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:upi_intent/upi_intent.dart';

import '../../core/theme/app_theme.dart';

class PaymentScanScreen extends StatefulWidget {
  const PaymentScanScreen({super.key});

  @override
  State<PaymentScanScreen> createState() => _PaymentScanScreenState();
}

class _PaymentScanScreenState extends State<PaymentScanScreen>
    with TickerProviderStateMixin {
  final MobileScannerController _cameraController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final TextEditingController _amountController = TextEditingController();
  late final AnimationController _scanLineController;
  late final AnimationController _resultController;

  _PaymentStep _step = _PaymentStep.scan;
  _ScannedUpiPayment? _payment;
  UpiResponse? _response;
  String? _message;
  bool _handlingScan = false;

  @override
  void initState() {
    super.initState();
    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _amountController.dispose();
    _scanLineController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_step != _PaymentStep.scan || _handlingScan) return;

    final rawValue = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .whereType<String>()
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');
    if (rawValue.isEmpty) return;

    final payment = _parsePaymentQr(rawValue);
    if (payment == null) {
      setState(() => _message = 'Please scan a valid UPI payment QR.');
      return;
    }

    _handlingScan = true;
    _payment = payment;
    _amountController.text = payment.amount?.toStringAsFixed(2) ?? '';
    _message = null;
    _scanLineController.stop();
    _cameraController.stop();
    setState(() => _step = _PaymentStep.review);
    _resultController.forward(from: 0);
  }

  _ScannedUpiPayment? _parsePaymentQr(String rawValue) {
    final uri = Uri.tryParse(rawValue);
    if (uri == null ||
        uri.scheme.toLowerCase() != 'upi' ||
        uri.host.toLowerCase() != 'pay') {
      return null;
    }

    final params = uri.queryParameters;
    final vpa = params['pa']?.trim() ?? '';
    final currency = (params['cu'] ?? 'INR').trim().toUpperCase();
    if (!UpiValidator.isValidVpa(vpa) || currency != 'INR') return null;

    final amountText = params['am']?.trim();
    final parsedAmount = amountText == null || amountText.isEmpty
        ? null
        : double.tryParse(amountText);
    if (amountText != null && amountText.isNotEmpty && parsedAmount == null) {
      return null;
    }
    final amount = parsedAmount != null && parsedAmount > 0
        ? parsedAmount
        : null;
    if (amount != null && !UpiValidator.isValidAmount(amount)) return null;

    return _ScannedUpiPayment(
      vpa: vpa,
      payeeName: params['pn']?.trim().isNotEmpty == true
          ? params['pn']!.trim()
          : vpa,
      amount: amount,
      note: params['tn']?.trim(),
      transactionRefId: params['tr']?.trim(),
      merchantCode: params['mc']?.trim(),
    );
  }

  double? get _paymentAmount {
    final fixedAmount = _payment?.amount;
    if (fixedAmount != null) return fixedAmount;
    return double.tryParse(_amountController.text.trim());
  }

  bool get _canPay {
    final amount = _paymentAmount;
    return amount != null && UpiValidator.isValidAmount(amount);
  }

  Future<void> _startPayment() async {
    final scannedPayment = _payment;
    final amount = _paymentAmount;
    if (scannedPayment == null || amount == null || !_canPay) return;

    setState(() {
      _message = null;
      _step = _PaymentStep.paying;
    });

    try {
      final response = await UpiIntent.pay(
        context: context,
        payment: UpiPayment(
          payeeVpa: scannedPayment.vpa,
          payeeName: scannedPayment.payeeName,
          amount: amount,
          transactionNote: scannedPayment.note?.isNotEmpty == true
              ? scannedPayment.note
              : 'ChargeNexx payment',
          transactionRefId: scannedPayment.transactionRefId?.isNotEmpty == true
              ? scannedPayment.transactionRefId
              : 'CN${DateTime.now().millisecondsSinceEpoch}',
          merchantCode: scannedPayment.merchantCode,
        ),
      );

      if (!mounted) return;
      if (response == null) {
        setState(() {
          _message = 'Payment was cancelled. You can try again.';
          _step = _PaymentStep.review;
        });
        return;
      }

      setState(() {
        _response = response;
        _step = _PaymentStep.result;
      });
      _resultController.forward(from: 0);
    } on UpiException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = error.message;
        _step = _PaymentStep.review;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _message = 'Could not open a UPI app. Please try again.';
        _step = _PaymentStep.review;
      });
    }
  }

  Future<void> _scanAgain() async {
    setState(() {
      _payment = null;
      _response = null;
      _message = null;
      _handlingScan = false;
      _step = _PaymentStep.scan;
    });
    _resultController.reset();
    _scanLineController.repeat(reverse: true);
    await _cameraController.start();
  }

  @override
  Widget build(BuildContext context) {
    final isScanning = _step == _PaymentStep.scan;
    return Scaffold(
      backgroundColor: isScanning ? Colors.black : AppColors.background,
      appBar: AppBar(
        backgroundColor: isScanning ? Colors.black : AppColors.background,
        foregroundColor: isScanning ? Colors.white : AppColors.text,
        elevation: 0,
        title: Text(switch (_step) {
          _PaymentStep.scan => 'Scan & Pay',
          _PaymentStep.review => 'Review payment',
          _PaymentStep.paying => 'Opening UPI app',
          _PaymentStep.result => 'Payment status',
        }, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (isScanning)
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: _cameraController,
              builder: (context, state, _) => IconButton(
                tooltip: 'Toggle flashlight',
                onPressed: _cameraController.toggleTorch,
                icon: Icon(
                  state.torchState == TorchState.on
                      ? Icons.flashlight_off_rounded
                      : Icons.flashlight_on_rounded,
                ),
              ),
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: switch (_step) {
          _PaymentStep.scan => _buildScanner(),
          _PaymentStep.review => _buildReview(),
          _PaymentStep.paying => _buildPaying(),
          _PaymentStep.result => _buildResult(),
        },
      ),
    );
  }

  Widget _buildScanner() {
    return Stack(
      key: const ValueKey('upi_scanner'),
      fit: StackFit.expand,
      children: [
        MobileScanner(controller: _cameraController, onDetect: _onDetect),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _PaymentScanOverlayPainter(_scanLineController),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
            child: Column(
              children: [
                const Text(
                  'Scan any UPI QR',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Place the QR code inside the frame',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                if (_message != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const Text(
                  'Only scan a QR from someone you trust.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReview() {
    final payment = _payment!;
    return Container(
      key: const ValueKey('payment_review'),
      color: AppColors.background,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Center(
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: _resultController,
                  curve: Curves.elasticOut,
                ),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: AppColors.primary,
                    size: 34,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Confirm payment details',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Check the recipient before continuing to your UPI app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PAYING TO',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    payment.payeeName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    payment.vpa,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (payment.amount != null) ...[
                    Text(
                      'AMOUNT',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${payment.amount!.toStringAsFixed(2)}',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ] else ...[
                    Text(
                      'ENTER AMOUNT',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        prefixText: '₹ ',
                        hintText: '0.00',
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
                      ),
                    ),
                  ],
                  if (payment.note?.isNotEmpty == true) ...[
                    const SizedBox(height: 14),
                    Text(
                      'NOTE',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      payment.note!,
                      style: TextStyle(color: AppColors.text, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            if (_message != null) ...[
              const SizedBox(height: 14),
              _MessageBanner(message: _message!, isError: true),
            ],
            const SizedBox(height: 20),
            SizedBox(
              height: 54,
              child: FilledButton.icon(
                onPressed: _canPay ? _startPayment : null,
                icon: const Icon(Icons.lock_rounded, size: 18),
                label: const Text(
                  'Continue to UPI app',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.mutedText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _scanAgain,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan a different QR'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaying() {
    return Center(
      key: const ValueKey('payment_opening'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Choose your UPI app to continue',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult() {
    final response = _response!;
    final isSuccess = response.status == UpiTransactionStatus.success;
    final isPending =
        response.status == UpiTransactionStatus.submitted ||
        response.status == UpiTransactionStatus.unknown;
    final color = isSuccess
        ? AppColors.success
        : isPending
        ? const Color(0xFFF59E0B)
        : const Color(0xFFEF4444);
    final title = isSuccess
        ? 'Payment successful'
        : isPending
        ? 'Payment status pending'
        : 'Payment failed';
    final description = isSuccess
        ? 'Your UPI app reported that this payment was successful.'
        : isPending
        ? 'The UPI app could not confirm the final status. Check your UPI app before trying again.'
        : 'The UPI app reported that this payment was not completed.';

    return SafeArea(
      key: const ValueKey('payment_result'),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: CurvedAnimation(
                  parent: _resultController,
                  curve: Curves.elasticOut,
                ),
                child: Container(
                  width: 94,
                  height: 94,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.13),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isSuccess
                        ? Icons.check_rounded
                        : isPending
                        ? Icons.hourglass_top_rounded
                        : Icons.close_rounded,
                    color: color,
                    size: 50,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              if (response.transactionId?.isNotEmpty == true) ...[
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'UPI transaction ID',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        response.transactionId!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontWeight: FontWeight.w800),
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

enum _PaymentStep { scan, review, paying, result }

class _ScannedUpiPayment {
  final String vpa;
  final String payeeName;
  final double? amount;
  final String? note;
  final String? transactionRefId;
  final String? merchantCode;

  const _ScannedUpiPayment({
    required this.vpa,
    required this.payeeName,
    required this.amount,
    required this.note,
    required this.transactionRefId,
    required this.merchantCode,
  });
}

class _PaymentScanOverlayPainter extends CustomPainter {
  final Animation<double> scanLine;

  _PaymentScanOverlayPainter(this.scanLine) : super(repaint: scanLine);

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width * 0.72, 300.0).toDouble();
    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: side,
      height: side,
    );
    final roundedRect = RRect.fromRectAndRadius(
      scanRect,
      const Radius.circular(24),
    );
    final dimmedArea = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRRect(roundedRect),
    );
    canvas.drawPath(
      dimmedArea,
      Paint()..color = Colors.black.withValues(alpha: 0.56),
    );

    final cornerPaint = Paint()
      ..color = const Color(0xFF17D68A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    const cornerSize = 26.0;
    canvas.drawLine(
      scanRect.topLeft,
      scanRect.topLeft + const Offset(cornerSize, 0),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.topLeft,
      scanRect.topLeft + const Offset(0, cornerSize),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.topRight,
      scanRect.topRight + const Offset(-cornerSize, 0),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.topRight,
      scanRect.topRight + const Offset(0, cornerSize),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.bottomLeft,
      scanRect.bottomLeft + const Offset(cornerSize, 0),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.bottomLeft,
      scanRect.bottomLeft + const Offset(0, -cornerSize),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.bottomRight,
      scanRect.bottomRight + const Offset(-cornerSize, 0),
      cornerPaint,
    );
    canvas.drawLine(
      scanRect.bottomRight,
      scanRect.bottomRight + const Offset(0, -cornerSize),
      cornerPaint,
    );

    final lineY = scanRect.top + 16 + (scanRect.height - 32) * scanLine.value;
    final lineStart = Offset(scanRect.left + 18, lineY);
    final lineEnd = Offset(scanRect.right - 18, lineY);
    canvas.drawLine(
      lineStart,
      lineEnd,
      Paint()
        ..color = const Color(0xFF17D68A).withValues(alpha: 0.55)
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawLine(
      lineStart,
      lineEnd,
      Paint()
        ..color = const Color(0xFF7CFFC4)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PaymentScanOverlayPainter oldDelegate) =>
      oldDelegate.scanLine != scanLine;
}

class _MessageBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _MessageBanner({required this.message, required this.isError});

  @override
  Widget build(BuildContext context) {
    final color = isError ? const Color(0xFFEF4444) : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
