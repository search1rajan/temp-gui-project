import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/station_controller.dart';
import '../../controllers/vehicle_controller.dart';
import '../../services/api_service.dart';
import '../../models/station_model.dart';
import '../../models/charger_model.dart';
import 'favorite_stations_screen.dart' show FavoritesService;

class StationDetailScreen extends StatefulWidget {
  final String stationId;

  const StationDetailScreen({super.key, required this.stationId});

  @override
  State<StationDetailScreen> createState() => _StationDetailScreenState();
}

class _StationDetailScreenState extends State<StationDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final StationController _stationController = StationController();
  final VehicleController _vehicleController = VehicleController();

  Station? _station;
  bool _isLoading = true;
  bool _isFavorite = false;

  // Reviews
  List<Map<String, dynamic>> _reviews = [];
  bool _reviewsLoading = true;

  // Bookings
  List<Map<String, dynamic>> _myBookings = [];

  final _api = ApiService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadDetail();
    _loadReviews();
    _loadMyBookings();
    _loadFavoriteStatus();
    _tabController.addListener(() {
      if (_tabController.index == 2 && _reviews.isEmpty && !_reviewsLoading) _loadReviews();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFavoriteStatus() async {
    final isFav = await FavoritesService.isFavorite(widget.stationId);
    if (mounted) setState(() => _isFavorite = isFav);
  }

  Future<void> _toggleFavorite() async {
    final result = await FavoritesService.toggle(widget.stationId);
    if (!mounted) return;
    if (result != null) {
      setState(() => _isFavorite = result);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(result ? 'Added to favorites ❤️' : 'Removed from favorites'),
        backgroundColor: AppColors.cardElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 1),
      ));
    }
  }

  Future<void> _loadReviews() async {
    setState(() => _reviewsLoading = true);
    final res = await _api.getStationReviews(widget.stationId);
    if (!mounted) return;
    if (res != null) {
      final data = res['data'];
      if (data is List) {
        _reviews = data.cast<Map<String, dynamic>>();
      } else if (data is Map && data['reviews'] is List) {
        _reviews = (data['reviews'] as List).cast<Map<String, dynamic>>();
      }
    }
    setState(() => _reviewsLoading = false);
  }

  Future<void> _loadMyBookings() async {
    final res = await _api.getMyBookings();
    if (!mounted) return;
    if (res != null) {
      final data = res['data'];
      if (data is List) {
        _myBookings = data.cast<Map<String, dynamic>>();
      } else if (data is Map && data['bookings'] is List) {
        _myBookings = (data['bookings'] as List).cast<Map<String, dynamic>>();
      }
      if (mounted) setState(() {});
    }
  }

  void _showReserveSheet() {
    final station = _station;
    if (station == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ReserveSheet(
        station: station,
        vehicleId: _vehicleController.activeVehicle?.id,
        onBooked: () {
          _loadMyBookings();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: const Text('Slot reserved successfully! ✅'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ));
        },
      ),
    );
  }

  void _showSubmitReviewSheet() {
    int selectedRating = 5;
    final commentCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            top: false,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
              ),
              padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 44, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)))),
                const SizedBox(height: 18),
                Text('Write a Review', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) => GestureDetector(
                    onTap: () => setSheet(() => selectedRating = i + 1),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(Icons.star_rounded, size: 36, color: i < selectedRating ? AppColors.primary : AppColors.border),
                    ),
                  )),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  style: TextStyle(color: AppColors.text),
                  decoration: InputDecoration(
                    hintText: 'Share your experience (optional)...',
                    hintStyle: TextStyle(color: AppColors.mutedText),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final res = await _api.submitReview(
                        widget.stationId,
                        rating: selectedRating,
                        comment: commentCtrl.text.trim(),
                      );
                      if (!mounted) return;
                      final ok = res != null && res['success'] == true;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok ? 'Review submitted! Thank you ⭐' : res?['message']?.toString() ?? 'Failed to submit review'),
                        backgroundColor: ok ? AppColors.success : AppColors.error,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ));
                      if (ok) _loadReviews();
                    },
                    style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: const Text('SUBMIT REVIEW', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 0.5)),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

  Future<void> _openDirections(Station station) async {
    final lat = station.latitude;
    final lng = station.longitude;
    final name = Uri.encodeComponent('${station.name}, ${station.city}');

    final googleMapsUrl = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
    final geoUrl = Uri.parse('geo:$lat,$lng?q=$lat,$lng($name)');

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(geoUrl)) {
        await launchUrl(geoUrl);
      } else {
        await launchUrl(googleMapsUrl, mode: LaunchMode.inAppBrowserView);
      }
    } catch (_) {
      try {
        await launchUrl(googleMapsUrl, mode: LaunchMode.inAppBrowserView);
      } catch (err) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Starting navigation to ${station.name}...'),
              backgroundColor: AppColors.primary,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _loadDetail() async {
    final vehicle = _vehicleController.activeVehicle;
    final detail = await _stationController.fetchDetail(
      widget.stationId,
      vehicleId: vehicle?.id,
    );
    if (mounted) {
      setState(() {
        _station = detail;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
      );
    }

    if (_station == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.ev_station_outlined, color: AppColors.mutedText, size: 48),
              const SizedBox(height: 12),
              Text('Station not found', style: TextStyle(color: AppColors.secondaryText)),
            ],
          ),
        ),
      );
    }

    final station = _station!;
    final activeVehicle = _vehicleController.activeVehicle;
    final comp = station.checkCompatibility(activeVehicle);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 220.0,
            pinned: true,
            backgroundColor: AppColors.card,
            elevation: 0,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 16),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.8),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _isFavorite ? AppColors.error : AppColors.text,
                    size: 18,
                  ),
                ),
                onPressed: _toggleFavorite,
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (station.imageUrl != null)
                    Image.network(
                      station.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(decoration: BoxDecoration(gradient: AppColors.cardGradient)),
                    )
                  else
                    Container(decoration: BoxDecoration(gradient: AppColors.cardGradient)),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, AppColors.background.withValues(alpha: 0.9)],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 20,
                    left: 20,
                    right: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '${station.is24Hours ? 'OPEN 24/7' : 'CHECK HOURS'} • ${station.availablePorts}/${station.totalPorts} FREE',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.5),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(station.name,
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.text)),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: () => _openDirections(station),
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            children: [
                              Icon(Icons.near_me_rounded, color: AppColors.primary, size: 14),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${station.address}${station.distanceText.isNotEmpty ? ' • ${station.distanceText} away' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.directions_rounded, size: 12, color: AppColors.primary),
                                    const SizedBox(width: 2),
                                    Text('Navigate', style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        body: Column(
          children: [
            // Compatibility card
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [comp.badgeColor.withValues(alpha: 0.1), AppColors.card]),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: comp.badgeColor.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: comp.badgeColor, shape: BoxShape.circle),
                      child: Icon(
                        comp.isCompatible ? Icons.check_rounded : Icons.close_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            comp.isCompatible
                                ? '100% Compatible with ${activeVehicle?.vehicleName ?? 'your EV'}'
                                : 'Incompatible with ${activeVehicle?.vehicleName ?? 'your EV'}',
                            style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(comp.reason, style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5)),
                        ],
                      ),
                    ),
                    // Rating
                    Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.star_rounded, color: AppColors.primary, size: 14),
                            const SizedBox(width: 2),
                            Text(station.rating.toStringAsFixed(1),
                                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13)),
                          ],
                        ),
                        Text('(${station.totalReviews})', style: TextStyle(color: AppColors.mutedText, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Tab bar
            Container(
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
              child: TabBar(
                controller: _tabController,
                indicatorColor: AppColors.primary,
                indicatorWeight: 3,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.secondaryText,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                tabs: const [Tab(text: 'Connectors'), Tab(text: 'Info'), Tab(text: 'Reviews')],
              ),
            ),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildConnectorsTab(station.chargers),
                  _buildInfoTab(station),
                  _buildReviewsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(station),
    );
  }

  Widget _buildConnectorsTab(List<Charger> chargers) {
    if (chargers.isEmpty) {
      return Center(child: Text('No charger data available', style: TextStyle(color: AppColors.secondaryText)));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: chargers.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final c = chargers[index];
        final isAvail = c.status == 'AVAILABLE';
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: isAvail ? AppColors.primary.withValues(alpha: 0.25) : AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isAvail ? AppColors.primary.withValues(alpha: 0.1) : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.ev_station_rounded, color: isAvail ? AppColors.primary : AppColors.secondaryText, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(c.chargerName,
                              style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text, fontSize: 13.5)),
                        ),
                        Text('₹${c.pricePerKwh.toInt()}/kWh',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 13.5)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${c.powerKw.toInt()} kW • ${c.connectorType} • ${c.availablePorts}/${c.totalPorts} ports',
                        style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          isAvail ? Icons.check_circle_rounded : Icons.access_time_rounded,
                          size: 13,
                          color: isAvail ? AppColors.success : AppColors.secondaryText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          c.status,
                          style: TextStyle(
                            color: isAvail ? AppColors.success : AppColors.secondaryText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('+${c.taxPercent.toInt()}% GST',
                            style: TextStyle(color: AppColors.mutedText, fontSize: 10)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoTab(Station station) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildInfoRow(Icons.location_on_rounded, 'Address', station.address),
        if (station.contactNumber != null)
          _buildInfoRow(Icons.phone_rounded, 'Contact', station.contactNumber!),
        _buildInfoRow(Icons.star_rounded, 'Rating', '${station.rating} (${station.totalReviews} reviews)'),
        _buildInfoRow(Icons.ev_station_rounded, 'Total Ports', '${station.totalPorts} ports • ${station.availablePorts} available'),
        _buildInfoRow(Icons.access_time_rounded, 'Hours', station.is24Hours ? 'Open 24/7' : 'Check schedule'),
        if (station.description != null && station.description!.isNotEmpty)
          _buildInfoRow(Icons.info_outline_rounded, 'About', station.description!),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: AppColors.mutedText, fontSize: 11, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsTab() {
    if (_reviewsLoading) return Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _showSubmitReviewSheet,
            icon: Icon(Icons.rate_review_rounded, color: AppColors.primary, size: 18),
            label: Text('Write a Review', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: AppColors.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_reviews.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.reviews_outlined, color: AppColors.mutedText, size: 40),
                  const SizedBox(height: 10),
                  Text('No reviews yet', style: TextStyle(color: AppColors.secondaryText, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('Be the first to review!', style: TextStyle(color: AppColors.mutedText, fontSize: 12)),
                ],
              ),
            ),
          )
        else
          ..._reviews.map((r) {
            final name = r['user']?['username']?.toString() ?? 'EV User';
            final rating = double.tryParse(r['rating']?.toString() ?? '') ?? 0;
            final comment = r['comment']?.toString() ?? '';
            String dateStr = '';
            try {
              final dt = DateTime.parse(r['createdAt']?.toString() ?? '').toLocal();
              const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
              dateStr = '${dt.day} ${months[dt.month - 1]} ${dt.year}';
            } catch (_) {}
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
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
                        Text(name, style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.text, fontSize: 13.5)),
                        Row(
                          children: List.generate(5, (i) => Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: i < rating ? AppColors.primary : AppColors.border,
                          )),
                        ),
                      ],
                    ),
                    if (comment.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(comment, style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.4)),
                    ],
                    const SizedBox(height: 6),
                    Text(dateStr, style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildBottomBar(Station station) {
    final activeBooking = _myBookings.where((b) =>
      b['stationId']?.toString() == widget.stationId &&
      (b['status'] == 'CONFIRMED' || b['status'] == 'PENDING')
    ).firstOrNull;
    final safeBottom = math.max(
      MediaQuery.of(context).viewPadding.bottom,
      MediaQuery.of(context).padding.bottom,
    );

    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: (safeBottom > 0 ? safeBottom : 24) + 14,
        ),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border, width: 1.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: ThemeController().isDarkMode ? 0.35 : 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
        children: [
          Expanded(
            child: activeBooking != null
                ? OutlinedButton.icon(
                    onPressed: () async {
                      final res = await _api.cancelBooking(activeBooking['id'].toString(), reason: 'USER_CANCELLED');
                      if (!mounted) return;
                      final ok = res != null && res['success'] == true;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(ok ? 'Booking cancelled' : res?['message']?.toString() ?? 'Cancel failed'),
                        backgroundColor: ok ? AppColors.error : AppColors.error,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ));
                      if (ok) _loadMyBookings();
                    },
                    icon: Icon(Icons.cancel_outlined, color: AppColors.error, size: 16),
                    label: Text('Cancel Booking', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w800, fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  )
                : OutlinedButton(
                    onPressed: _showReserveSheet,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text('Reserve Port', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: const Text('Scan QR on charger gun to start session!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ));
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Start Charging', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    ),
  );
}
}

// -------------------------------------------------------
// Reserve Sheet
// -------------------------------------------------------
class _ReserveSheet extends StatefulWidget {
  final Station station;
  final int? vehicleId;
  final VoidCallback onBooked;

  const _ReserveSheet({required this.station, this.vehicleId, required this.onBooked});

  @override
  State<_ReserveSheet> createState() => _ReserveSheetState();
}

class _ReserveSheetState extends State<_ReserveSheet> {
  final _api = ApiService();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _startTime = '10:00';
  String _endTime = '11:00';
  Charger? _selectedCharger;
  bool _loading = false;
  String? _error;

  final _timeSlots = ['08:00','09:00','10:00','11:00','12:00','13:00','14:00','15:00','16:00','17:00','18:00','19:00','20:00','21:00','22:00'];

  @override
  void initState() {
    super.initState();
    if (widget.station.chargers.isNotEmpty) {
      _selectedCharger = widget.station.chargers.first;
    }
  }

  Future<void> _book() async {
    if (_selectedCharger == null) return;
    setState(() { _loading = true; _error = null; });

    final dateStr = '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2,'0')}-${_selectedDate.day.toString().padLeft(2,'0')}';
    final res = await _api.createBooking(
      stationId: widget.station.id,
      chargerId: _selectedCharger!.id,
      bookingDate: dateStr,
      startTime: _startTime,
      endTime: _endTime,
      vehicleId: widget.vehicleId,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (res != null && res['success'] == true) {
      Navigator.pop(context);
      widget.onBooked();
    } else {
      setState(() => _error = res?['message']?.toString() ?? 'Booking failed. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
          ),
          padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 44, height: 4, decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 18),
            Text('Reserve a Charging Slot', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
            Text(widget.station.name, style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText)),
            const SizedBox(height: 20),

            // Charger selector
            if (widget.station.chargers.length > 1) ...[
              Text('Select Charger', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<Charger>(
                initialValue: _selectedCharger,
                dropdownColor: AppColors.cardElevated,
                style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 13),
                decoration: InputDecoration(prefixIcon: Icon(Icons.ev_station_rounded, color: AppColors.primary, size: 20)),
                items: widget.station.chargers.map((c) => DropdownMenuItem(
                  value: c,
                  child: Text('${c.chargerName} • ${c.powerKw.toInt()} kW', overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (v) => setState(() => _selectedCharger = v),
              ),
              const SizedBox(height: 16),
            ],

            // Date picker
            Text('Date', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 30)),
                  builder: (ctx, child) => Theme(
                    data: Theme.of(ctx).copyWith(colorScheme: ColorScheme.dark(primary: AppColors.primary, surface: AppColors.card)),
                    child: child!,
                  ),
                );
                if (picked != null) setState(() => _selectedDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 18),
                    const SizedBox(width: 10),
                    Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Time slots
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Start Time', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _startTime,
                        dropdownColor: AppColors.cardElevated,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 13),
                        decoration: InputDecoration(prefixIcon: Icon(Icons.access_time_rounded, color: AppColors.primary, size: 18)),
                        items: _timeSlots.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (v) => setState(() => _startTime = v!),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('End Time', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _endTime,
                        dropdownColor: AppColors.cardElevated,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 13),
                        decoration: InputDecoration(prefixIcon: Icon(Icons.access_time_rounded, color: AppColors.primary, size: 18)),
                        items: _timeSlots.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                        onChanged: (v) => setState(() => _endTime = v!),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: AppColors.error, fontSize: 12.5)),
            ],

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _loading ? null : _book,
                style: ElevatedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : const Text('CONFIRM RESERVATION', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14, letterSpacing: 0.5)),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}
}
