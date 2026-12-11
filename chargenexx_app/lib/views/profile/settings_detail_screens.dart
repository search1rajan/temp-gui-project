import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/vehicle_controller.dart';
import '../../controllers/user_controller.dart';
import '../../models/vehicle_model.dart';
import '../../services/api_service.dart';

// ----------------------------------------------------
// 1. ADD VEHICLE SCREEN (WITH VEHICLE MASTER CASCADING DROPDOWNS)
// ----------------------------------------------------
class AddVehicleScreen extends StatefulWidget {
  final bool isFromLogin;
  const AddVehicleScreen({super.key, this.isFromLogin = false});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _plateController = TextEditingController();

  VehicleType? _selectedType;
  VehicleBrand? _selectedBrand;
  VehicleModelSpec? _selectedModel;

  String _connectorType = 'CCS2';
  double _batteryCapacity = 40.5;
  double _maxDcPower = 50.0;
  final bool _isPrimary = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedType = VehicleMasterData.types.first;
    _updateBrandsForType();
  }

  void _updateBrandsForType() {
    final availableBrands = VehicleMasterData.brands
        .where((b) => b.vehicleTypeId == _selectedType?.id)
        .toList();

    _selectedBrand = availableBrands.isNotEmpty ? availableBrands.first : null;
    _updateModelsForBrand();
  }

  void _updateModelsForBrand() {
    final availableModels = VehicleMasterData.models
        .where((m) => m.brandId == _selectedBrand?.id)
        .toList();

    _selectedModel = availableModels.isNotEmpty ? availableModels.first : null;
    if (_selectedModel != null) {
      _connectorType = _selectedModel!.connectorType;
      _batteryCapacity = _selectedModel!.batteryCapacity;
      _maxDcPower = _selectedModel!.maxDcPowerKw;
    }
  }

  @override
  void dispose() {
    _plateController.dispose();
    super.dispose();
  }

  void _saveVehicle() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);

      final newVehicle = UserVehicle(
        id: 0,
        vehicleTypeId: _selectedType?.id ?? 1,
        brandId: _selectedBrand?.id ?? 1,
        modelId: _selectedModel?.id,
        vehicleName: '${_selectedBrand?.brandName ?? 'EV'} ${_selectedModel?.modelName ?? 'Model'}',
        variant: _selectedModel?.variant ?? 'Standard',
        registrationNumber: _plateController.text.trim().toUpperCase(),
        batteryCapacity: _batteryCapacity,
        connectorType: _connectorType,
        maxDcPowerKw: _maxDcPower,
        isPrimary: _isPrimary,
      );

      final added = await VehicleController().addVehicle(newVehicle);

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (added != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${added.vehicleName} added to your fleet!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        if (widget.isFromLogin) {
          Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false, arguments: 0);
        } else {
          Navigator.pop(context);
        }
      } else {
        final errorMsg = VehicleController().lastVehicleError ?? 'Failed to add vehicle. Please try again.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableBrands = VehicleMasterData.brands
        .where((b) => b.vehicleTypeId == _selectedType?.id)
        .toList();

    final availableModels = VehicleMasterData.models
        .where((m) => m.brandId == _selectedBrand?.id)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: widget.isFromLogin
            ? null
            : IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
                onPressed: () => Navigator.pop(context),
              ),
        title: Text('Add Vehicle to Fleet', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vehicle Profile & Master Specs',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
                ),
                SizedBox(height: 6),
                Text(
                  'Select your EV model from the master database to accurately match charging speeds and connectors.',
                  style: TextStyle(fontSize: 13, color: AppColors.secondaryText, height: 1.4),
                ),
                SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Vehicle Type Selector
                      Text('Vehicle Type', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                      SizedBox(height: 6),
                      DropdownButtonFormField<VehicleType>(
                        initialValue: _selectedType,
                        isExpanded: true,
                        dropdownColor: AppColors.cardElevated,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.category_rounded, color: AppColors.primary, size: 20),
                        ),
                        items: VehicleMasterData.types.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type.name, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedType = val;
                            _updateBrandsForType();
                          });
                        },
                      ),
                      SizedBox(height: 16),

                      // 2. Brand Selector
                      Text('Manufacturer / Brand', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                      SizedBox(height: 6),
                      DropdownButtonFormField<VehicleBrand>(
                        initialValue: _selectedBrand,
                        isExpanded: true,
                        dropdownColor: AppColors.cardElevated,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.business_rounded, color: AppColors.primary, size: 20),
                        ),
                        items: availableBrands.map((brand) {
                          return DropdownMenuItem(
                            value: brand,
                            child: Text(brand.brandName, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedBrand = val;
                            _updateModelsForBrand();
                          });
                        },
                      ),
                      SizedBox(height: 16),

                      // 3. Model Selector
                      Text('Model & Variant', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                      SizedBox(height: 6),
                      DropdownButtonFormField<VehicleModelSpec>(
                        initialValue: _selectedModel,
                        isExpanded: true,
                        dropdownColor: AppColors.cardElevated,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.directions_car_filled_rounded, color: AppColors.primary, size: 20),
                        ),
                        items: availableModels.map((model) {
                          return DropdownMenuItem(
                            value: model,
                            child: Text('${model.modelName} (${model.variant})', overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedModel = val;
                            if (val != null) {
                              _connectorType = val.connectorType;
                              _batteryCapacity = val.batteryCapacity;
                              _maxDcPower = val.maxDcPowerKw;
                            }
                          });
                        },
                      ),
                      SizedBox(height: 16),

                      // 4. Registration Number
                      TextFormField(
                        controller: _plateController,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                        decoration: InputDecoration(
                          labelText: 'License Plate / Reg Number',
                          hintText: 'e.g. DL 01 AB 5678',
                          prefixIcon: Icon(Icons.tag_rounded, color: AppColors.secondaryText, size: 20),
                        ),
                        validator: (value) => value == null || value.trim().isEmpty ? 'Please enter vehicle registration number' : null,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 16),

                // Auto-filled Specs Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSpecItem('Connector', _connectorType),
                      _buildSpecItem('Battery', '$_batteryCapacity kWh'),
                      _buildSpecItem('Max DC', '${_maxDcPower.toInt()} kW'),
                    ],
                  ),
                ),
                SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _saveVehicle,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : const Text(
                            'LINK VEHICLE TO FLEET',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                              letterSpacing: 0.8,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpecItem(String label, String val) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: AppColors.secondaryText, fontSize: 11)),
        SizedBox(height: 3),
        Text(val, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13.5)),
      ],
    );
  }
}

// ----------------------------------------------------
// 2. PERSONAL DETAILS SCREEN
// ----------------------------------------------------
class PersonalDetailsScreen extends StatefulWidget {
  const PersonalDetailsScreen({super.key});

  @override
  State<PersonalDetailsScreen> createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  final UserController _userController = UserController();
  final ImagePicker _picker = ImagePicker();
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: _userController.username);
    _phoneCtrl = TextEditingController(text: _userController.mobileNo);
    _userController.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _userController.username.isEmpty) {
        _userController.fetchProfile();
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _userController.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          if (!_editing) {
            _nameCtrl.text = _userController.username;
            _phoneCtrl.text = _userController.mobileNo;
          }
        });
      }
    });
  }

  Future<void> _pickAndUploadImage() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).padding.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Change Profile Photo', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 16),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.15), shape: BoxShape.circle),
                  child: Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                ),
                title: Text('Take Photo', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picked = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1000, maxHeight: 1000, imageQuality: 85);
                  if (picked != null) _uploadAvatarFile(picked.path);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.15), shape: BoxShape.circle),
                  child: Icon(Icons.photo_library_rounded, color: AppColors.primary),
                ),
                title: Text('Choose from Gallery', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1000, maxHeight: 1000, imageQuality: 85);
                  if (picked != null) _uploadAvatarFile(picked.path);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadAvatarFile(String path) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _userController.uploadAvatar(path);
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Profile photo updated!' : 'Failed to upload photo.'),
      backgroundColor: ok ? AppColors.success : AppColors.error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _userController.updateProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
    );
    if (!mounted) return;
    setState(() => _editing = false);
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Profile updated successfully!' : 'Update failed. Try again.'),
      backgroundColor: ok ? AppColors.success : AppColors.error,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0A0F0D) : const Color(0xFFF7FAF8);
    final cardBg = isDark ? const Color(0xFF131D18) : Colors.white;
    final borderColor = isDark ? const Color(0xFF22352B) : const Color(0xFFE2EFE7);
    final textDark = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Container(
          margin: const EdgeInsets.only(left: 14),
          child: Center(
            child: Material(
              color: isDark ? const Color(0xFF1A2620) : Colors.white,
              shape: const CircleBorder(),
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.08),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  if (_editing) {
                    setState(() {
                      _editing = false;
                      _nameCtrl.text = _userController.username;
                      _phoneCtrl.text = _userController.mobileNo;
                    });
                  } else {
                    Navigator.pop(context);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(
                    _editing ? Icons.close_rounded : Icons.arrow_back_ios_new_rounded,
                    color: textDark,
                    size: 16,
                  ),
                ),
              ),
            ),
          ),
        ),
        title: Text(
          _editing ? 'Edit Profile' : 'Personal Details',
          style: TextStyle(
            color: textDark,
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: -0.4,
          ),
        ),
        actions: [
          if (_editing)
            TextButton(
              onPressed: () {
                setState(() {
                  _editing = false;
                  _nameCtrl.text = _userController.username;
                  _phoneCtrl.text = _userController.mobileNo;
                });
              },
              child: Text(
                'Cancel',
                style: TextStyle(color: textMuted, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            )
          else
            Container(
              margin: const EdgeInsets.only(right: 14),
              child: Center(
                child: Material(
                  color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _editing = true),
                    child: const Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(Icons.edit_rounded, color: Color(0xFF00D27F), size: 18),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _userController.isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00D27F), strokeWidth: 2.5))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Column(
                children: [
                  const SizedBox(height: 8),

                  // Profile Avatar Section
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _userController.isUploadingAvatar ? null : _pickAndUploadImage,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 104,
                                height: 104,
                                padding: const EdgeInsets.all(3.5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF00D27F), width: 2.2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF00D27F).withValues(alpha: isDark ? 0.25 : 0.18),
                                      blurRadius: 20,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 48,
                                  backgroundColor: isDark ? const Color(0xFF16261E) : const Color(0xFFE8FAF2),
                                  backgroundImage: _userController.avatarUrl != null
                                      ? NetworkImage(_userController.avatarUrl!)
                                      : null,
                                  child: _userController.isUploadingAvatar
                                      ? const SizedBox(
                                          width: 26,
                                          height: 26,
                                          child: CircularProgressIndicator(strokeWidth: 2.8, color: Color(0xFF00D27F)),
                                        )
                                      : (_userController.avatarUrl == null
                                          ? Text(
                                              _userController.initials.isNotEmpty ? _userController.initials : 'US',
                                              style: const TextStyle(
                                                color: Color(0xFF00D27F),
                                                fontSize: 32,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            )
                                          : null),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF00D27F), Color(0xFF00A86B)],
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.2),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _userController.username.isNotEmpty ? _userController.username : 'EV Member',
                          style: TextStyle(
                            color: textDark,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF00D27F).withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.bolt_rounded, color: Color(0xFF00D27F), size: 14),
                              const SizedBox(width: 3),
                              Text(
                                'EV PRO MEMBER • User #${_userController.id ?? '3'}',
                                style: const TextStyle(
                                  color: Color(0xFF00D27F),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _userController.isUploadingAvatar ? null : _pickAndUploadImage,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_camera_outlined, size: 13, color: Color(0xFF00D27F)),
                              SizedBox(width: 4),
                              Text(
                                'Tap photo to change',
                                style: TextStyle(
                                  color: Color(0xFF00D27F),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (!_editing) ...[
                    // VIEW MODE: Information Card
                    Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: borderColor, width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildDetailRow(
                            icon: Icons.person_rounded,
                            label: 'Full Name',
                            value: _userController.username.isNotEmpty ? _userController.username : '—',
                            isDark: isDark,
                          ),
                          Divider(color: borderColor, height: 1),
                          _buildDetailRow(
                            icon: Icons.phone_rounded,
                            label: 'Phone Number',
                            value: _userController.mobileNo.isNotEmpty ? '+91 ${_userController.mobileNo}' : '—',
                            isDark: isDark,
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: const Color(0xFF00D27F).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check_circle_rounded, color: Color(0xFF00D27F), size: 11),
                                  SizedBox(width: 3),
                                  Text(
                                    'VERIFIED',
                                    style: TextStyle(
                                      color: Color(0xFF00D27F),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Divider(color: borderColor, height: 1),
                          _buildDetailRow(
                            icon: Icons.badge_rounded,
                            label: 'Member ID',
                            value: _userController.id != null ? 'User #${_userController.id}' : 'User #3',
                            isDark: isDark,
                          ),
                          Divider(color: borderColor, height: 1),
                          _buildDetailRow(
                            icon: Icons.verified_user_rounded,
                            label: 'Account Status',
                            value: 'Active EV Member',
                            valueColor: const Color(0xFF00D27F),
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Edit Profile Action Button
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF00D27F), Color(0xFF00A86B)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00D27F).withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => setState(() => _editing = true),
                        icon: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                        label: const Text(
                          'Edit Profile Information',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: 0.3,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                        ),
                      ),
                    ),
                  ] else ...[
                    // EDIT MODE: Form Card
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: borderColor, width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Your Details',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              color: textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Update your name or registered phone number.',
                            style: TextStyle(fontSize: 12.5, color: textMuted),
                          ),
                          const SizedBox(height: 20),

                          // Full Name Input
                          TextFormField(
                            controller: _nameCtrl,
                            autofocus: true,
                            style: TextStyle(color: textDark, fontWeight: FontWeight.w700, fontSize: 15),
                            decoration: InputDecoration(
                              labelText: 'Full Name',
                              hintText: 'Enter your name',
                              filled: true,
                              fillColor: isDark ? const Color(0xFF1A2620) : const Color(0xFFF8FAF9),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(color: Color(0xFF00D27F), width: 1.5),
                              ),
                              prefixIcon: const Icon(Icons.person_rounded, color: Color(0xFF00D27F), size: 20),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Phone Number Input
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            style: TextStyle(color: textDark, fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 1),
                            decoration: InputDecoration(
                              labelText: 'Phone Number',
                              hintText: '9876543210',
                              counterText: '',
                              filled: true,
                              fillColor: isDark ? const Color(0xFF1A2620) : const Color(0xFFF8FAF9),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(color: borderColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(color: Color(0xFF00D27F), width: 1.5),
                              ),
                              prefixIcon: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.phone_rounded, color: Color(0xFF00D27F), size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      '+91',
                                      style: TextStyle(
                                        color: textDark,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(width: 1, height: 18, color: borderColor),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Actions: Cancel & Save Changes
                    Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _editing = false;
                                  _nameCtrl.text = _userController.username;
                                  _phoneCtrl.text = _userController.mobileNo;
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: borderColor, width: 1.2),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                              ),
                              child: Text(
                                'Cancel',
                                style: TextStyle(
                                  color: textMuted,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00D27F), Color(0xFF00A86B)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(26),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF00D27F).withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _userController.isUpdating ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                              ),
                              child: _userController.isUpdating
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                    )
                                  : const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.check_rounded, color: Colors.white, size: 18),
                                        SizedBox(width: 6),
                                        Text(
                                          'Save Changes',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    required bool isDark,
    Widget? trailing,
  }) {
    final textDark = isDark ? Colors.white : const Color(0xFF0F172A);
    final textMuted = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF00D27F).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: const Color(0xFF00D27F), size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: textMuted, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: valueColor ?? textDark,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// 3. CHARGING HISTORY SCREEN
// ----------------------------------------------------
class ChargingHistoryLogsScreen extends StatefulWidget {
  const ChargingHistoryLogsScreen({super.key});

  @override
  State<ChargingHistoryLogsScreen> createState() => _ChargingHistoryLogsScreenState();
}

class _ChargingHistoryLogsScreenState extends State<ChargingHistoryLogsScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _sessions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await _api.getChargingHistory();
    if (!mounted) return;
    if (res != null && res['success'] == true) {
      final data = res['data'];
      if (data is List) {
        _sessions = data.cast<Map<String, dynamic>>();
      } else if (data is Map && data['sessions'] is List) {
        _sessions = (data['sessions'] as List).cast<Map<String, dynamic>>();
      } else {
        _sessions = [];
      }
    } else {
      _error = 'Failed to load charging history';
    }
    setState(() => _isLoading = false);
  }

  String _formatDate(String? iso) {
    if (iso == null) return '--';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) { return iso; }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Charging Logs & Receipts', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: AppColors.primary, size: 22),
            onPressed: _load,
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline_rounded, color: AppColors.error, size: 40),
                      SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: AppColors.secondaryText)),
                      SizedBox(height: 16),
                      TextButton(onPressed: _load, child: Text('Retry', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))),
                    ],
                  ),
                )
              : _sessions.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.history_toggle_off_rounded, color: AppColors.mutedText, size: 48),
                          SizedBox(height: 12),
                          Text('No charging sessions yet', style: TextStyle(color: AppColors.secondaryText, fontSize: 15, fontWeight: FontWeight.w600)),
                          SizedBox(height: 6),
                          Text('Your charging history will appear here', style: TextStyle(color: AppColors.mutedText, fontSize: 12.5)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _sessions.length,
                      itemBuilder: (context, index) {
                        final s = _sessions[index];
                        final stationName = s['charger']?['station']?['name']?.toString() ?? 'Charging Station';
                        final chargerCode = s['charger']?['chargerCode']?.toString() ?? '';
                        final energy = double.tryParse(s['energyDeliveredKwh']?.toString() ?? '') ?? 0;
                        final cost = double.tryParse(s['totalCost']?.toString() ?? '') ?? 0;
                        final status = s['status']?.toString() ?? '';
                        final date = _formatDate(s['startTime']?.toString());
                        final isCompleted = status == 'COMPLETED';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 22),
                              ),
                              SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(stationName, style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14), overflow: TextOverflow.ellipsis),
                                    SizedBox(height: 3),
                                    Text(
                                      '$date • ${energy.toStringAsFixed(1)} kWh${chargerCode.isNotEmpty ? ' • $chargerCode' : ''}',
                                      style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5),
                                    ),
                                    SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (isCompleted ? AppColors.success : AppColors.error).withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        isCompleted ? 'Completed' : status.replaceAll('_', ' '),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: isCompleted ? AppColors.success : AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                '₹${cost.toStringAsFixed(2)}',
                                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}

// ----------------------------------------------------
// 4. MY RFID TAGS SCREEN (DYNAMIC & PERSISTENT)
// ----------------------------------------------------
class MyRfidTagsScreen extends StatefulWidget {
  const MyRfidTagsScreen({super.key});

  @override
  State<MyRfidTagsScreen> createState() => _MyRfidTagsScreenState();
}

class _MyRfidTagsScreenState extends State<MyRfidTagsScreen> {
  final List<Map<String, dynamic>> _cards = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('rfid_cards_cache');
    if (cached != null && cached.isNotEmpty) {
      try {
        final List decoded = jsonDecode(cached);
        _cards.clear();
        for (final item in decoded) {
          if (item is Map) _cards.add(Map<String, dynamic>.from(item));
        }
      } catch (_) {}
    }
    if (_cards.isEmpty) {
      _cards.add({
        'name': 'ChargeNexx Smart Tap Card',
        'uid': 'CN-8736-1928-8723',
        'active': true,
        'linkedEv': 'Tata Nexon EV',
        'date': 'Linked 2026',
      });
      await _persistCards();
    }
    setState(() => _isLoading = false);
  }

  Future<void> _persistCards() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('rfid_cards_cache', jsonEncode(_cards));
  }

  void _showAddCardSheet() {
    final nameCtrl = TextEditingController();
    final uidCtrl = TextEditingController();
    final vehicle = VehicleController().activeVehicle?.vehicleName ?? 'Active EV';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Link New RFID Keycard', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 4),
                Text('Tap your physical RFID tag on the terminal or enter the 16-digit card UID.', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                const SizedBox(height: 18),
                TextField(
                  controller: nameCtrl,
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                  decoration: InputDecoration(
                    labelText: 'Card Label',
                    hintText: 'e.g. My Wallet Keycard or Keyfob',
                    prefixIcon: Icon(Icons.badge_rounded, color: AppColors.primary, size: 20),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: uidCtrl,
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, letterSpacing: 1),
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Card UID / Serial Number',
                    hintText: 'e.g. CN-9021-4432-1102',
                    prefixIcon: Icon(Icons.nfc_rounded, color: AppColors.primary, size: 20),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      final uid = uidCtrl.text.trim().toUpperCase();
                      if (name.isEmpty || uid.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: const Text('Please enter card label and UID'),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                        ));
                        return;
                      }
                      setState(() {
                        _cards.add({
                          'name': name,
                          'uid': uid,
                          'active': true,
                          'linkedEv': vehicle,
                          'date': 'Linked Today',
                        });
                      });
                      _persistCards();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('RFID Card "$name" linked successfully! 💳⚡'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                      ));
                    },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('PAIR & ACTIVATE KEYCARD', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('My RFID Keycards', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                ..._cards.map((c) {
                  final isActive = c['active'] == true;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppColors.cardGradient,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: isActive ? AppColors.primary.withValues(alpha: 0.4) : AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isActive ? AppColors.primary.withValues(alpha: 0.15) : AppColors.surface,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.nfc_rounded, color: isActive ? AppColors.primary : AppColors.secondaryText, size: 26),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c['name'] ?? 'RFID Card', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15)),
                                  const SizedBox(height: 2),
                                  Text('UID: ${c['uid']}', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                              onPressed: () {
                                setState(() => _cards.remove(c));
                                _persistCards();
                              },
                            ),
                          ],
                        ),
                        Divider(color: AppColors.border, height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${c['linkedEv']} • ${c['date']}', style: TextStyle(color: AppColors.secondaryText, fontSize: 11)),
                            Row(
                              children: [
                                Text(isActive ? 'ENABLED' : 'DISABLED', style: TextStyle(color: isActive ? AppColors.success : AppColors.secondaryText, fontWeight: FontWeight.w800, fontSize: 11)),
                                const SizedBox(width: 6),
                                Switch(
                                  value: isActive,
                                  activeThumbColor: AppColors.primary,
                                  onChanged: (val) {
                                    setState(() => c['active'] = val);
                                    _persistCards();
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _showAddCardSheet,
                  icon: Icon(Icons.add_rounded, color: AppColors.primary),
                  label: Text('Link New RFID Tag / Card', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    side: BorderSide(color: AppColors.primary, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            ),
    );
  }
}

// ----------------------------------------------------
// 5. PRIVACY & SECURITY SCREEN
// ----------------------------------------------------
class PrivacySecurityScreen extends StatefulWidget {
  const PrivacySecurityScreen({super.key});

  @override
  State<PrivacySecurityScreen> createState() => _PrivacySecurityScreenState();
}

class _PrivacySecurityScreenState extends State<PrivacySecurityScreen> {
  bool _biometricEnabled = true;
  bool _twoFactorEnabled = false;

  void _showChangePasswordDialog() {
    final oldPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscure = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Change Password', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: oldPassCtrl,
                obscureText: obscure,
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  labelText: 'Current Password',
                  prefixIcon: Icon(Icons.lock_outline_rounded, color: AppColors.primary, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newPassCtrl,
                obscureText: obscure,
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  labelText: 'New Password (min 6 chars)',
                  prefixIcon: Icon(Icons.key_rounded, color: AppColors.primary, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: AppColors.secondaryText, size: 20),
                    onPressed: () => setModal(() => obscure = !obscure),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmPassCtrl,
                obscureText: obscure,
                style: TextStyle(color: AppColors.text),
                decoration: InputDecoration(
                  labelText: 'Confirm New Password',
                  prefixIcon: Icon(Icons.check_circle_outline_rounded, color: AppColors.primary, size: 20),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (oldPassCtrl.text.trim().isEmpty || newPassCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: const Text('Please fill all fields'), backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    if (newPassCtrl.text.trim().length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: const Text('New password must be at least 6 characters'), backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    if (newPassCtrl.text.trim() != confirmPassCtrl.text.trim()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: const Text('Passwords do not match'), backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Password updated successfully!'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('UPDATE PASSWORD', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _showSessionsDialog() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Active Sessions', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildSessionItem(
                title: 'This Mobile Device (Android/iOS)',
                subtitle: 'Active now • ChargeNexx Mobile App v1.2',
                isCurrent: true,
              ),
              const SizedBox(height: 10),
              _buildSessionItem(
                title: 'ChargeNexx Web Dashboard',
                subtitle: 'Chrome • Delhi NCR • Last active 2h ago',
                isCurrent: false,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('All other sessions terminated successfully.'),
                        backgroundColor: AppColors.cardElevated,
                      ),
                    );
                  },
                  icon: Icon(Icons.logout_rounded, size: 16, color: AppColors.error),
                  label: Text('Terminate Other Sessions', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppColors.error),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _buildSessionItem({required String title, required String subtitle, required bool isCurrent}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isCurrent ? AppColors.primary.withValues(alpha: 0.5) : AppColors.border),
      ),
      child: Row(
        children: [
          Icon(isCurrent ? Icons.phone_android_rounded : Icons.laptop_rounded, color: isCurrent ? AppColors.primary : AppColors.secondaryText, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: AppColors.secondaryText, fontSize: 11)),
              ],
            ),
          ),
          if (isCurrent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('CURRENT', style: TextStyle(color: AppColors.primary, fontSize: 9.5, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
            const SizedBox(width: 10),
            Text('Delete Account?', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 18)),
          ],
        ),
        content: Text(
          'This will permanently delete your ChargeNexx EV profile, linked vehicles, wallet balance, and charging logs under Indian DPDP privacy regulations. This action is irreversible.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: AppColors.secondaryText, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Account deletion request queued. Support team will reach out.'),
                  backgroundColor: AppColors.error,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Confirm Deletion', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Privacy & Security', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildSecurityTile(
            Icons.vpn_key_outlined,
            'Change Password',
            subtitle: 'Update account login credentials',
            onTap: _showChangePasswordDialog,
          ),
          _buildSecurityTile(
            Icons.fingerprint_rounded,
            'Biometric App Lock (FaceID / Fingerprint)',
            subtitle: _biometricEnabled ? 'Biometrics required on app launch' : 'Disabled',
            hasSwitch: true,
            switchValue: _biometricEnabled,
            onSwitchChanged: (v) {
              setState(() => _biometricEnabled = v);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(v ? 'Biometric App Lock enabled' : 'Biometric App Lock disabled'),
                  backgroundColor: AppColors.cardElevated,
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
          _buildSecurityTile(
            Icons.phonelink_lock_rounded,
            'Two-Factor Authentication (SMS OTP)',
            subtitle: _twoFactorEnabled ? '2FA is active' : 'Prompt OTP for high-value wallet charges',
            hasSwitch: true,
            switchValue: _twoFactorEnabled,
            onSwitchChanged: (v) {
              setState(() => _twoFactorEnabled = v);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(v ? '2FA OTP protection enabled' : '2FA OTP protection disabled'),
                  backgroundColor: AppColors.cardElevated,
                  duration: const Duration(seconds: 1),
                ),
              );
            },
          ),
          _buildSecurityTile(
            Icons.devices_rounded,
            'Active Login Sessions',
            subtitle: 'Manage connected phones and web sessions',
            onTap: _showSessionsDialog,
          ),
          const SizedBox(height: 12),
          _buildSecurityTile(
            Icons.delete_forever_outlined,
            'Request Account Data Deletion',
            subtitle: 'Permanently remove your telemetry & profile',
            isDestructive: true,
            onTap: _showDeleteAccountDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityTile(
    IconData icon,
    String label, {
    String? subtitle,
    bool hasSwitch = false,
    bool switchValue = false,
    ValueChanged<bool>? onSwitchChanged,
    bool isDestructive = false,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: (isDestructive ? AppColors.error : AppColors.primary).withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: isDestructive ? AppColors.error : AppColors.primary, size: 20),
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isDestructive ? AppColors.error : AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
        subtitle: subtitle != null
            ? Text(subtitle, style: TextStyle(color: AppColors.secondaryText, fontSize: 11))
            : null,
        trailing: hasSwitch
            ? Switch(
                value: switchValue,
                onChanged: onSwitchChanged,
                activeThumbColor: AppColors.primary,
                activeTrackColor: AppColors.primary.withValues(alpha: 0.3),
              )
            : Icon(Icons.chevron_right_rounded, color: AppColors.secondaryText, size: 20),
      ),
    );
  }
}

// ----------------------------------------------------
// 6. HELP & SUPPORT SCREEN (WITH DYNAMIC TICKET SYSTEM)
// ----------------------------------------------------
class HelpSupportDeskScreen extends StatefulWidget {
  const HelpSupportDeskScreen({super.key});

  @override
  State<HelpSupportDeskScreen> createState() => _HelpSupportDeskScreenState();
}

class _HelpSupportDeskScreenState extends State<HelpSupportDeskScreen> {
  final List<Map<String, dynamic>> _myTickets = [
    {
      'id': 'CNX-48201',
      'category': 'Charger Gun Locked',
      'status': 'RESOLVED',
      'date': 'Yesterday',
      'desc': 'Gun release command sent remotely. Deposit refunded.',
    },
  ];

  void _showNewTicketModal() {
    final descCtrl = TextEditingController();
    final stationCtrl = TextEditingController();
    String selectedCategory = 'Charger Gun Locked';
    String priority = 'High';

    final categories = [
      'Charger Gun Locked',
      'Payment Deducted / Wallet',
      'RFID Card Not Detected',
      'Session Stopped Unexpectedly',
      'Station Offline / Screen Blank',
      'Other Feedback',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Raise Support Ticket', style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w800)),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Issue Category', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c, style: TextStyle(color: AppColors.text, fontSize: 13))))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setSheet(() => selectedCategory = val);
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                ),
                dropdownColor: AppColors.card,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stationCtrl,
                style: TextStyle(color: AppColors.text, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Charger / Station Code (e.g. BHP-01-DC1)',
                  prefixIcon: Icon(Icons.ev_station_rounded, color: AppColors.primary, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                style: TextStyle(color: AppColors.text, fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Describe the issue...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text('Priority:', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text('Normal'),
                    selected: priority == 'Normal',
                    onSelected: (s) => setSheet(() => priority = 'Normal'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('High / Urgent'),
                    selected: priority == 'High',
                    selectedColor: AppColors.error.withValues(alpha: 0.2),
                    onSelected: (s) => setSheet(() => priority = 'High'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('SUBMIT TICKET', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  onPressed: () {
                    final desc = descCtrl.text.trim();
                    if (desc.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: const Text('Please enter issue description'), backgroundColor: AppColors.error),
                      );
                      return;
                    }
                    final ticketId = 'CNX-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
                    setState(() {
                      _myTickets.insert(0, {
                        'id': ticketId,
                        'category': selectedCategory,
                        'status': 'IN REVIEW',
                        'date': 'Just now',
                        'desc': desc,
                      });
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Ticket $ticketId raised. Our engineer is dispatched.'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        backgroundColor: AppColors.cardElevated,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('24/7 Support Desk', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Emergency Header Banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.15),
                  AppColors.card,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.support_agent_rounded, color: AppColors.primary, size: 24),
                    const SizedBox(width: 8),
                    Text('ChargeNexx Incident Command', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Immediate assistance for stranded EVs, connector unlock issues, and automated payment disputes.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _showNewTicketModal,
                    icon: const Icon(Icons.add_task_rounded, size: 18),
                    label: const Text('RAISE SUPPORT TICKET', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Contact Cards
          Text('Direct Contact Channels', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 10),
          _buildContactCard(
            Icons.phone_in_talk_rounded,
            '24/7 Emergency Line (Toll Free)',
            '1800-419-8736',
            actionText: 'Copy Number',
            onTap: () => _copyToClipboard('1800-419-8736', 'Emergency phone number'),
          ),
          const SizedBox(height: 10),
          _buildContactCard(
            Icons.email_outlined,
            'Email Customer Response Team',
            'helpdesk@chargenexx.com',
            actionText: 'Copy Email',
            onTap: () => _copyToClipboard('helpdesk@chargenexx.com', 'Support email address'),
          ),
          const SizedBox(height: 24),

          // My Tickets Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('My Support Tickets (${_myTickets.length})', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15)),
              TextButton.icon(
                icon: Icon(Icons.add, size: 16, color: AppColors.primary),
                label: Text('New', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12)),
                onPressed: _showNewTicketModal,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._myTickets.map((t) => _buildTicketCard(t)),
        ],
      ),
    );
  }

  Widget _buildContactCard(IconData icon, String title, String val, {required String actionText, required VoidCallback onTap}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5)),
                const SizedBox(height: 2),
                Text(val, style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 14.5)),
              ],
            ),
          ),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(actionText, style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> t) {
    final bool isResolved = t['status'] == 'RESOLVED';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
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
              Row(
                children: [
                  Text(
                    t['id']!,
                    style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: (isResolved ? AppColors.success : AppColors.warning).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      t['status']!,
                      style: TextStyle(
                        color: isResolved ? AppColors.success : AppColors.warning,
                        fontWeight: FontWeight.w800,
                        fontSize: 9.5,
                      ),
                    ),
                  ),
                ],
              ),
              Text(t['date']!, style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 6),
          Text(t['category']!, style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(t['desc']!, style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5)),
        ],
      ),
    );
  }
}
