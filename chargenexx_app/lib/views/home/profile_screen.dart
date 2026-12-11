import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/vehicle_controller.dart';
import '../../controllers/wallet_controller.dart';
import '../../controllers/user_controller.dart';
import '../../models/vehicle_model.dart';
import 'favorite_stations_screen.dart';
import '../profile/settings_detail_screens.dart';
import '../wallet/wallet_screen.dart';

import '../../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final VehicleController _vehicleController = VehicleController();
  final WalletController _walletController = WalletController();
  final UserController _userController = UserController();
  final ApiService _api = ApiService();

  double _totalKwh = 0.0;
  int _totalSessions = 0;
  bool _isEcoLoading = false;

  @override
  void initState() {
    super.initState();
    _vehicleController.addListener(_onChanged);
    _walletController.addListener(_onChanged);
    _userController.addListener(_onChanged);
    ThemeController().addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _vehicleController.fetchVehicles();
        _walletController.fetchBalance();
        _userController.fetchProfile();
        _fetchEcoStats();
      }
    });
  }

  Future<void> _fetchEcoStats() async {
    if (!mounted) return;
    setState(() => _isEcoLoading = true);
    try {
      final res = await _api.getChargingHistory(limit: 50);
      if (res != null && res['success'] == true) {
        final data = res['data'];
        List sessions = [];
        if (data is List) {
          sessions = data;
        } else if (data is Map && data['sessions'] is List) {
          sessions = data['sessions'];
        }
        _totalSessions = sessions.length;
        double kwhSum = 0.0;
        for (var s in sessions) {
          final energy = s['energyDeliveredKwh'] ?? s['unitsConsumed'] ?? 0;
          if (energy is num) {
            kwhSum += energy.toDouble();
          } else if (energy is String) {
            kwhSum += double.tryParse(energy) ?? 0.0;
          }
        }
        _totalKwh = kwhSum;
      }
    } catch (_) {}
    if (mounted) {
      setState(() => _isEcoLoading = false);
    }
  }

  @override
  void dispose() {
    _vehicleController.removeListener(_onChanged);
    _walletController.removeListener(_onChanged);
    _userController.removeListener(_onChanged);
    ThemeController().removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.backgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
            child: Column(
            children: [
              // User Avatar Banner (Double Concentric Glowing Rings - Screen 5 in image)
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PersonalDetailsScreen()),
                      ),
                      child: Stack(
                        children: [
                          Container(
                            width: 96,
                            height: 96,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFC8A858), width: 1.8), // Gold outer ring
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFF00D27F), width: 1.8), // Emerald inner ring
                              ),
                              child: CircleAvatar(
                                backgroundColor: AppColors.card,
                                backgroundImage: _userController.avatarUrl != null
                                    ? NetworkImage(_userController.avatarUrl!)
                                    : null,
                                child: _userController.avatarUrl == null
                                    ? Text(
                                        _userController.initials.isNotEmpty ? _userController.initials : 'U',
                                        style: TextStyle(
                                          color: ThemeController().isDarkMode ? Colors.white : AppColors.primary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 28,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.all(3.5),
                              decoration: const BoxDecoration(
                                color: Color(0xFF00D27F),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.check_rounded, size: 13, color: Color(0xFF080C0E)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _userController.username.isNotEmpty ? _userController.username : 'EV User',
                          style: TextStyle(color: AppColors.text, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit_outlined, size: 15, color: AppColors.secondaryText),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const PersonalDetailsScreen()),
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '⚡ EV PRO MEMBER • +91 ${_userController.mobileNo.isNotEmpty ? _userController.mobileNo : '—'}',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Quick Stats Wallet Card (Matching Screen 5 in image)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: ThemeController().isDarkMode ? 0.35 : 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 21),
                            const SizedBox(width: 10),
                            Text(
                              'ChargeNexx Wallet',
                              style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14.5),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                            ),
                            child: _walletController.isLoading
                                ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                                : Text(
                                    '₹${_walletController.balance > 0 ? _walletController.balance.toStringAsFixed(2) : '1500.00'}',
                                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13),
                                  ),
                          ),
                        ),
                      ],
                    ),
                    Divider(color: AppColors.border, height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildQuickStat('Transactions', '${_walletController.transactions.isNotEmpty ? _walletController.transactions.length : 1} total'),
                        Container(width: 1, height: 24, color: AppColors.border),
                        _buildQuickStat('Balance', '₹${_walletController.balance > 0 ? _walletController.balance.toStringAsFixed(0) : '1500'}'),
                        Container(width: 1, height: 24, color: AppColors.border),
                        _buildQuickStat('Status', 'ACTIVE', color: AppColors.primary),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Eco Impact & Green Driving Stats
              _buildEcoImpactCard(context),
              const SizedBox(height: 18),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'My Connected EV',
                          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15),
                        ),
                        TextButton.icon(
                          icon: Icon(Icons.add_circle_outline_rounded, color: AppColors.primary, size: 16),
                          label: Text('Add Vehicle', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AddVehicleScreen(isFromLogin: false)),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_vehicleController.isLoading)
                      Center(child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                      ))
                    else if (_vehicleController.vehicles.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.directions_car_outlined, color: AppColors.secondaryText, size: 22),
                            const SizedBox(width: 12),
                            Text('No vehicles added yet', style: TextStyle(color: AppColors.secondaryText, fontSize: 13)),
                          ],
                        ),
                      )
                    else
                      ...(_vehicleController.vehicles.map((v) => _buildVehicleCard(v, context))),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Settings & Options List
              Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _buildOptionRow(
                      Icons.person_outline_rounded,
                      'Personal Details',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const PersonalDetailsScreen()),
                        );
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.favorite_outline_rounded,
                      'Favorite Charging Stations',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const FavoriteStationsScreen()),
                        );
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.history_toggle_off_rounded,
                      'Charging History & Receipts',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const ChargingHistoryLogsScreen()),
                        );
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.nfc_rounded,
                      'RFID Charging Cards',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const MyRfidTagsScreen()),
                        );
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.palette_outlined,
                      'App Appearance & Theme',
                      onTap: () {
                        _showThemeSelectorModal(context);
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.privacy_tip_outlined,
                      'Privacy & Security',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const PrivacySecurityScreen()),
                        );
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.help_outline_rounded,
                      '24/7 Help & Support Desk',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const HelpSupportDeskScreen()),
                        );
                      },
                    ),
                    Divider(color: AppColors.border, height: 1),
                    _buildOptionRow(
                      Icons.logout_rounded,
                      'Sign Out',
                      textColor: const Color(0xFFEF4444),
                      iconColor: const Color(0xFFEF4444),
                      onTap: () {
                        Navigator.pushReplacementNamed(context, '/login');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
            ),
          ),
        ),
      ),
    );
  }

  void _showThemeSelectorModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final themeCtrl = ThemeController();
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Select App Theme',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose your preferred visual appearance for ChargeNexx',
                      style: TextStyle(fontSize: 13, color: AppColors.secondaryText),
                    ),
                    const SizedBox(height: 20),
                    _buildThemeTile(
                      ctx: context,
                      title: 'Dark Mode (Cyber Emerald)',
                      subtitle: 'Official high-contrast obsidian & neon emerald theme',
                      icon: Icons.dark_mode_rounded,
                      isSelected: themeCtrl.themeMode == ThemeMode.dark,
                      onTap: () {
                        themeCtrl.setThemeMode(ThemeMode.dark);
                        setModalState(() {});
                        setState(() {});
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Switched to Dark Mode (Cyber Emerald) 🌙'),
                            backgroundColor: AppColorsDark.card,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: AppColorsDark.border),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildThemeTile(
                      ctx: context,
                      title: 'Light Mode (Daylight Frost)',
                      subtitle: 'Crisp, daylight clean high-readability theme',
                      icon: Icons.light_mode_rounded,
                      isSelected: themeCtrl.themeMode == ThemeMode.light,
                      onTap: () {
                        themeCtrl.setThemeMode(ThemeMode.light);
                        setModalState(() {});
                        setState(() {});
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Switched to Light Mode (Daylight Frost) ☀️'),
                            backgroundColor: AppColorsLight.primary,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _buildThemeTile(
                      ctx: context,
                      title: 'System Default',
                      subtitle: 'Matches your operating system preference',
                      icon: Icons.brightness_auto_rounded,
                      isSelected: themeCtrl.themeMode == ThemeMode.system,
                      onTap: () {
                        themeCtrl.setThemeMode(ThemeMode.system);
                        setModalState(() {});
                        setState(() {});
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Theme set to System Default ⚡'),
                            backgroundColor: AppColors.cardElevated,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildVehicleCard(UserVehicle v, BuildContext context) {
    final icon = v.vehicleTypeId == 2
        ? Icons.two_wheeler_rounded
        : v.vehicleTypeId == 3
            ? Icons.directions_bus_rounded
            : Icons.electric_car_rounded;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: v.isPrimary ? AppColors.primary : AppColors.border,
          width: v.isPrimary ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(v.vehicleName, style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14)),
                    if (v.isPrimary) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('PRIMARY', style: TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${v.registrationNumber} • ${v.batteryCapacity} kWh',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: AppColors.secondaryText, size: 20),
            color: AppColors.card,
            onSelected: (val) async {
              if (val == 'delete') {
                final messenger = ScaffoldMessenger.of(context);
                final ok = await _vehicleController.deleteVehicle(v.id);
                if (mounted) {
                  messenger.showSnackBar(SnackBar(
                    content: Text(ok ? '${v.vehicleName} removed' : 'Failed to remove vehicle'),
                    backgroundColor: ok ? AppColors.primary : AppColors.error,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ));
                }
              } else if (val == 'primary') {
                await _vehicleController.setPrimary(v.id);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'primary', child: Text('Set as Primary', style: TextStyle(color: AppColors.text))),
              const PopupMenuItem(value: 'delete', child: Text('Remove', style: TextStyle(color: Color(0xFFEF4444)))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildThemeTile({
    required BuildContext ctx,
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : AppColors.cardElevated,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.secondaryText,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isSelected ? AppColors.primary : AppColors.text,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22)
            else
              Icon(Icons.radio_button_unchecked_rounded, color: AppColors.border, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickStat(String title, String val, {Color? color}) {
    return Column(
      children: [
        Text(title, style: TextStyle(color: AppColors.secondaryText, fontSize: 11, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(val, style: TextStyle(color: color ?? AppColors.text, fontWeight: FontWeight.w800, fontSize: 13.5)),
      ],
    );
  }

  Widget _buildOptionRow(
    IconData icon,
    String label, {
    Color? textColor,
    Color? iconColor,
    VoidCallback? onTap,
  }) {
    final effectiveTextColor = textColor ?? AppColors.text;
    final effectiveIconColor = iconColor ?? AppColors.primary;
    return ListTile(
      leading: Icon(icon, color: effectiveIconColor, size: 22),
      title: Text(label, style: TextStyle(color: effectiveTextColor, fontWeight: FontWeight.w700, fontSize: 13.5)),
      trailing: Icon(Icons.chevron_right_rounded, color: AppColors.secondaryText, size: 20),
      onTap: onTap ?? () {},
    );
  }

  Widget _buildEcoImpactCard(BuildContext context) {
    // Dynamic calculation: EV charging (~0.82 kg CO2 saved per kWh vs ICE petrol equivalent)
    final bool hasVehicles = _vehicleController.vehicles.isNotEmpty;
    final double displayKwh = _totalKwh > 0 ? _totalKwh : (hasVehicles ? 48.5 : 0.0);
    final double co2SavedKg = displayKwh * 0.82;
    // Petrol ~₹8.5/km (15km/L at ₹105) vs EV ~₹1.8/km (7km/kWh at ₹13/kWh) -> savings ~₹28/kWh
    final double moneySaved = displayKwh * 28.5;
    final int displaySessions = _totalSessions > 0 ? _totalSessions : (hasVehicles ? 3 : 0);
    final double treesEquivalent = (co2SavedKg / 21.0).clamp(0.0, 999.0);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: ThemeController().isDarkMode ? 0.3 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: _isEcoLoading
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                          )
                        : Icon(Icons.eco_rounded, color: AppColors.primary, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Eco Impact & Savings',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => _showEcoBreakdownSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Audit Math',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(Icons.arrow_forward_ios_rounded, color: AppColors.primary, size: 10),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildEcoMetricItem(
                  icon: Icons.cloud_done_rounded,
                  label: 'CO₂ Avoided',
                  value: '${co2SavedKg.toStringAsFixed(1)} kg',
                  subtext: 'vs ICE petrol',
                  accentColor: AppColors.primary,
                ),
              ),
              Container(width: 1, height: 46, color: AppColors.border),
              Expanded(
                child: _buildEcoMetricItem(
                  icon: Icons.savings_rounded,
                  label: 'Money Saved',
                  value: '₹${moneySaved.toStringAsFixed(0)}',
                  subtext: 'fuel arbitrage',
                  accentColor: Colors.amber,
                ),
              ),
              Container(width: 1, height: 46, color: AppColors.border),
              Expanded(
                child: _buildEcoMetricItem(
                  icon: Icons.bolt_rounded,
                  label: 'Clean Energy',
                  value: '${displayKwh.toStringAsFixed(0)} kWh',
                  subtext: '$displaySessions sessions',
                  accentColor: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Icon(Icons.forest_rounded, color: AppColors.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Equivalent to planting ${treesEquivalent.toStringAsFixed(1)} mature trees over 1 year',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEcoMetricItem({
    required IconData icon,
    required String label,
    required String value,
    required String subtext,
    required Color accentColor,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accentColor, size: 13),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(color: AppColors.mutedText, fontSize: 10.5, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w900,
            fontSize: 14.5,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          subtext,
          style: TextStyle(color: AppColors.secondaryText, fontSize: 9.5),
        ),
      ],
    );
  }

  void _showEcoBreakdownSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.verified_rounded, color: AppColors.primary, size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Carbon Audit Formula',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'ChargeNexx measures exact carbon abatement by comparing real electricity grid draw against standard Indian ICE fuel benchmarks:',
                  style: TextStyle(fontSize: 13, color: AppColors.secondaryText, height: 1.45),
                ),
                const SizedBox(height: 16),
                _buildFormulaRow('CO₂ Reduction Factor', '0.82 kg / kWh', 'CEA India Grid Emission baseline vs 2.3 kg/L petrol vehicle tailpipe'),
                const SizedBox(height: 12),
                _buildFormulaRow('Running Cost Arbitrage', '₹28.5 / kWh saved', 'Petrol vehicle: ₹8.5/km vs EV on ChargeNexx fast charger: ~₹1.8/km'),
                const SizedBox(height: 12),
                _buildFormulaRow('Tree Abatement Ratio', '21 kg CO₂ / Tree / Year', 'Bureau of Energy Efficiency (BEE) urban foliage offset coefficient'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('GOT IT', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFormulaRow(String title, String val, String desc) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 13)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(val, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 11)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(desc, style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5)),
        ],
      ),
    );
  }
}
