import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/wallet_controller.dart';
import '../../controllers/charging_controller.dart';
import '../../controllers/vehicle_controller.dart';

enum ChargingTargetMode { time, units, percentage }

class RemoteChargeScreen extends StatefulWidget {
  const RemoteChargeScreen({super.key});

  @override
  State<RemoteChargeScreen> createState() => _RemoteChargeScreenState();
}

class _RemoteChargeScreenState extends State<RemoteChargeScreen> {
  final _walletController = WalletController();
  final _chargingController = ChargingController();
  final _vehicleController = VehicleController();

  final _chargerCodeCtrl = TextEditingController(text: 'BHD-01-DC1');
  ChargingTargetMode _targetMode = ChargingTargetMode.time;
  String? _activeSessionError;

  double _targetHours = 2.0;
  double _targetKwh = 30.0;
  int _targetPercentage = 80;
  final int _currentSoc = 20;

  @override
  void initState() {
    super.initState();
    ThemeController().addListener(_onChanged);
    _walletController.addListener(_onChanged);
    _chargingController.addListener(_onChanged);
    _vehicleController.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _walletController.fetchBalance();
      _chargingController.fetchLiveSession();
    });
  }

  @override
  void dispose() {
    ThemeController().removeListener(_onChanged);
    _walletController.removeListener(_onChanged);
    _chargingController.removeListener(_onChanged);
    _vehicleController.removeListener(_onChanged);
    _chargerCodeCtrl.dispose();
    super.dispose();
  }

  void _onChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  // Dynamic calculations based on active vehicle specs
  double get _batteryCapacity =>
      _vehicleController.activeVehicle?.batteryCapacity ?? 40.5;
  double get _maxChargerPower =>
      _vehicleController.activeVehicle?.maxDcPowerKw ?? 50.0;

  // Dynamic Tariff calculation
  double get _baseRate => _maxChargerPower >= 50.0 ? 19.50 : 15.00;
  double get _networkFee => 2.00;
  double get _gstRate =>
      (_baseRate + _networkFee) * 0.05; // 5% GST on EV Charging
  double get _totalRatePerKwh => _baseRate + _networkFee + _gstRate;

  // Compute energy needed dynamically based on selected mode
  double get _computedUnits {
    switch (_targetMode) {
      case ChargingTargetMode.time:
        // Units = Power * Hours (with average 85% effective charging efficiency)
        final effectiveKw = _maxChargerPower.clamp(7.0, 60.0);
        return (_targetHours * effectiveKw * 0.85).clamp(1.0, _batteryCapacity);
      case ChargingTargetMode.units:
        return _targetKwh.clamp(1.0, _batteryCapacity);
      case ChargingTargetMode.percentage:
        final deltaSoc = (_targetPercentage - _currentSoc).clamp(0, 100);
        return ((deltaSoc / 100.0) * _batteryCapacity);
    }
  }

  double get _computedCost => _computedUnits * _totalRatePerKwh;

  double get _computedTimeMinutes {
    final effectiveKw = _maxChargerPower.clamp(7.0, 60.0);
    return (_computedUnits / effectiveKw) * 60 * 1.15; // 15% taper buffer
  }

  Future<void> _startOrStop() async {
    if (_chargingController.hasActiveSession) {
      final err = await _chargingController.stopSession();
      if (err != null && mounted) _showSnack(err, isError: true);
    } else {
      final code = _chargerCodeCtrl.text.trim();
      if (code.isEmpty) {
        _showSnack('Please enter charger code', isError: true);
        return;
      }
      final calculatedTargetSoc = _targetMode == ChargingTargetMode.percentage
          ? _targetPercentage
          : ((_currentSoc + (_computedUnits / _batteryCapacity * 100))
                .round()
                .clamp(10, 100));

      final err = await _chargingController.startSession(
        chargerCode: code,
        vehicleId: _vehicleController.activeVehicle?.id,
        currentSoc: _currentSoc,
        targetSoc: calculatedTargetSoc,
      );
      if (err != null && mounted) {
        final hasActive =
            err.toLowerCase().contains('active charging session') ||
            err.toLowerCase().contains('stop it first');
        if (hasActive) {
          setState(() => _activeSessionError = err);
        } else {
          _showSnack(err, isError: true);
        }
      }
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError
            ? const Color(0xFFEF4444)
            : const Color(0xFF00D27F),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _chargingController.session;
    final isCharging = _chargingController.hasActiveSession;
    final isBusy =
        _chargingController.isStarting || _chargingController.isStopping;
    final activeVehicle = _vehicleController.activeVehicle;
    final canPop = Navigator.canPop(context);

    return Container(
      decoration: BoxDecoration(gradient: AppColors.backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: canPop
            ? AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                leading: IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: AppColors.text,
                    size: 18,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text(
                  'Remote Charging Console',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              )
            : null,
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!canPop) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Remote Charging Console',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // Top Linked EV Hub Banner (Brushed metallic finish matching Screen 3 in image)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppColors.metallicGradient,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: ThemeController().isDarkMode ? 0.35 : 0.06,
                        ),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          activeVehicle?.vehicleTypeId == 2
                              ? Icons.two_wheeler_rounded
                              : Icons.electric_car_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeVehicle != null
                                  ? activeVehicle.vehicleName
                                  : 'Tata Nexon EV',
                              style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              activeVehicle != null
                                  ? '${activeVehicle.registrationNumber} • ${activeVehicle.batteryCapacity} kWh Pack'
                                  : 'MP 04 AB 1234 • 40.5 kWh',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          'LINKED',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Live Session Banner (when charging active)
                if (isCharging && session != null) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.18),
                          AppColors.card,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.bolt_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'CHARGING IN PROGRESS',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${(session.chargePercentage * 100).round()}%',
                              style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w900,
                                fontSize: 24,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: session.chargePercentage,
                            minHeight: 8,
                            backgroundColor: AppColors.surface,
                            valueColor: AlwaysStoppedAnimation(
                              AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _liveStat(
                              'Energy',
                              '${session.energyDeliveredKwh.toStringAsFixed(1)} kWh',
                            ),
                            _liveStat(
                              'Speed',
                              '${session.powerKw.toStringAsFixed(0)} kW',
                            ),
                            _liveStat('Est. Time', session.timeRemaining),
                            _liveStat(
                              'Cost',
                              '₹${session.currentCost.toStringAsFixed(2)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                // Target Mode Selector (Time, Units, Percentage)
                Text(
                  'Charging Target Mode',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _modeButton('Time (hrs)', ChargingTargetMode.time),
                      _modeButton('Units (kWh)', ChargingTargetMode.units),
                      _modeButton(
                        'Percentage (%)',
                        ChargingTargetMode.percentage,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Target Setpoint Slider Card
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Target Setpoint',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _targetMode == ChargingTargetMode.time
                                ? '${_targetHours == _targetHours.roundToDouble() ? _targetHours.toInt() : _targetHours.toStringAsFixed(1)} Hours'
                                : _targetMode == ChargingTargetMode.units
                                ? '${_targetKwh.round()} kWh'
                                : '$_targetPercentage%',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Slider based on mode with metallic bronze/gold thumb knob
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppColors.primary,
                          inactiveTrackColor: AppColors.border,
                          thumbColor: const Color(
                            0xFFC8A858,
                          ), // Metallic Bronze/Gold knob
                          overlayColor: const Color(
                            0xFFC8A858,
                          ).withValues(alpha: 0.2),
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 9,
                          ),
                          trackHeight: 3.5,
                        ),
                        child: _targetMode == ChargingTargetMode.time
                            ? Slider(
                                value: _targetHours,
                                min: 0.5,
                                max: 6.0,
                                divisions: 11,
                                onChanged: (v) =>
                                    setState(() => _targetHours = v),
                              )
                            : _targetMode == ChargingTargetMode.units
                            ? Slider(
                                value: _targetKwh.clamp(5.0, _batteryCapacity),
                                min: 5.0,
                                max: _batteryCapacity,
                                divisions: (_batteryCapacity - 5).round().clamp(
                                  5,
                                  50,
                                ),
                                onChanged: (v) =>
                                    setState(() => _targetKwh = v),
                              )
                            : Slider(
                                value: _targetPercentage.toDouble(),
                                min: 20,
                                max: 100,
                                divisions: 16,
                                onChanged: (v) => setState(
                                  () => _targetPercentage = v.round(),
                                ),
                              ),
                      ),

                      const SizedBox(height: 10),
                      // Dynamic Calculation metrics (Matching Screen 3)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _calcBadge(
                              'Estimated Energy',
                              '${_computedUnits.toStringAsFixed(1)} kWh',
                            ),
                            Container(
                              width: 1,
                              height: 20,
                              color: AppColors.border,
                            ),
                            _calcBadge(
                              'Est. Time',
                              '${_computedTimeMinutes.round()} mins',
                            ),
                            Container(
                              width: 1,
                              height: 20,
                              color: AppColors.border,
                            ),
                            _calcBadge(
                              'Estimated Cost',
                              '₹${_computedCost.toStringAsFixed(0)}',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Dynamic Session Tariff Breakdown matching Image 2
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: ThemeController().isDarkMode ? 0.35 : 0.05,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF00D27F),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.bolt_rounded,
                                  color: Colors.white,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Session Tariff Breakdown',
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF00D27F,
                              ).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              '#MAX DC Rate',
                              style: TextStyle(
                                color: Color(0xFF00D27F),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _tariffRow(
                        icon: Icons.bolt_rounded,
                        title: 'Base Energy Rate',
                        value: '₹${_baseRate.toStringAsFixed(2)} / kWh',
                      ),
                      Divider(color: AppColors.border, height: 16),
                      _tariffRow(
                        icon: Icons.settings_rounded,
                        title: 'Network Service Fee',
                        value: '₹${_networkFee.toStringAsFixed(2)} / kWh',
                      ),
                      Divider(color: AppColors.border, height: 16),
                      _tariffRow(
                        icon: Icons.percent_rounded,
                        title: 'GST & Taxes (5%)',
                        value: '₹${_gstRate.toStringAsFixed(2)} / kWh',
                      ),
                      Divider(color: AppColors.border, height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.bar_chart_rounded,
                                color: Color(0xFF00D27F),
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Effective Unit Rate',
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF00D27F),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '₹${_totalRatePerKwh.toStringAsFixed(2)} / kWh',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Charger Terminal Identifier Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: ThemeController().isDarkMode ? 0.35 : 0.05,
                        ),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.qr_code_2_rounded,
                            color: Color(0xFF00D27F),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Charger Terminal Identifier',
                            style: TextStyle(
                              color: AppColors.text,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: ThemeController().isDarkMode
                              ? const Color(0xFF13241F)
                              : const Color(0xFFEAF8F1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: const Color(
                              0xFF00D27F,
                            ).withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _chargerCodeCtrl,
                                textCapitalization:
                                    TextCapitalization.characters,
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: 0.5,
                                ),
                                decoration: const InputDecoration(
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(
                                    text: _chargerCodeCtrl.text.trim(),
                                  ),
                                );
                                _showSnack('Copied charger ID to clipboard!');
                              },
                              child: Icon(
                                Icons.copy_rounded,
                                color: AppColors.text,
                                size: 19,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Red Active Session Alert Banner matching Image 2 exactly
                if (_activeSessionError != null ||
                    _chargingController.hasActiveSession) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE11D48), Color(0xFFDC2626)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFDC2626,
                          ).withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.warning_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _activeSessionError ??
                                    'You already have an active charging session (${_chargingController.session?.id ?? 'SES-20261104-0A29BE'}).',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Please stop it first.',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: isBusy
                              ? null
                              : () async {
                                  final stopErr = await _chargingController
                                      .stopSession();
                                  if (mounted) {
                                    setState(() => _activeSessionError = null);
                                    _showSnack(
                                      stopErr ??
                                          'Active session stopped! You can now start fresh.',
                                    );
                                  }
                                },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Colors.white,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'STOP SESSION',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 10.5,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // Wallet & Action Button
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Available Balance',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _walletController.isLoading
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                )
                              : Text(
                                  '₹${_walletController.balance.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: isBusy ? null : _startOrStop,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isCharging
                              ? const Color(0xFFEF4444)
                              : AppColors.primary,
                          foregroundColor: isCharging
                              ? Colors.white
                              : const Color(0xFF080C0E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                        ),
                        child: isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isCharging ? 'STOP SESSION' : 'START CHARGING',
                                style: TextStyle(
                                  color: isCharging
                                      ? Colors.white
                                      : const Color(0xFF080C0E),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 70),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeButton(String title, ChargingTargetMode mode) {
    final isSelected = _targetMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _targetMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: isSelected
                    ? const Color(0xFF080C0E)
                    : AppColors.secondaryText,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _liveStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.secondaryText, fontSize: 10.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _calcBadge(String label, String val) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: AppColors.secondaryText, fontSize: 10.5),
        ),
        const SizedBox(height: 2),
        Text(
          val,
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _tariffRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFF00D27F), size: 18),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}
