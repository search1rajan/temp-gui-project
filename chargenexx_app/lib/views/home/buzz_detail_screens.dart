import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/station_controller.dart';
import '../../controllers/vehicle_controller.dart';
import '../../models/station_model.dart';
import 'station_detail_screen.dart';
import 'trips_planner_screen.dart';

// ----------------------------------------------------
// 1. TOP RATED STATIONS SCREEN (FULLY DYNAMIC)
// ----------------------------------------------------
class TopRatedStationsScreen extends StatefulWidget {
  const TopRatedStationsScreen({super.key});

  @override
  State<TopRatedStationsScreen> createState() => _TopRatedStationsScreenState();
}

class _TopRatedStationsScreenState extends State<TopRatedStationsScreen> {
  final StationController _stationController = StationController();
  final VehicleController _vehicleController = VehicleController();
  String _selectedFilter = 'All Top Rated';

  @override
  void initState() {
    super.initState();
    _stationController.addListener(_onStationsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_stationController.stations.isEmpty) {
        _stationController.fetchNearby(
          latitude: 28.6139,
          longitude: 77.2090,
          radius: 50.0,
        );
      }
    });
  }

  @override
  void dispose() {
    _stationController.removeListener(_onStationsChanged);
    super.dispose();
  }

  void _onStationsChanged() {
    if (mounted) setState(() {});
  }

  List<Station> _getFilteredStations() {
    List<Station> list = List.from(_stationController.stations);
    list.sort((a, b) {
      final rComp = b.rating.compareTo(a.rating);
      if (rComp != 0) return rComp;
      return b.totalReviews.compareTo(a.totalReviews);
    });

    if (_selectedFilter == '4.5+ Stars') {
      list = list.where((s) => s.rating >= 4.5).toList();
    } else if (_selectedFilter == 'Available Now') {
      list = list.where((s) => s.availablePorts > 0).toList();
    } else if (_selectedFilter == 'DC Fast Only') {
      list = list.where((s) => s.chargers.any((c) => c.isDcFast)).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredStations();
    final activeVehicle = _vehicleController.activeVehicle;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Top Rated Hubs', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: AppColors.primary, size: 22),
            onPressed: () {
              _stationController.fetchNearby(
                latitude: 28.6139,
                longitude: 77.2090,
                radius: 50.0,
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                'All Top Rated',
                '4.5+ Stars',
                'Available Now',
                'DC Fast Only',
              ].map((f) {
                final isSel = _selectedFilter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      f,
                      style: TextStyle(
                        color: isSel ? Colors.white : AppColors.secondaryText,
                        fontWeight: isSel ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                    selected: isSel,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: isSel ? AppColors.primary : AppColors.border),
                    ),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedFilter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),

          // Station List
          Expanded(
            child: _stationController.isLoading
                ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
                : filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.ev_station_rounded, size: 48, color: AppColors.mutedText),
                            const SizedBox(height: 12),
                            Text(
                              'No matching charging stations found',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final station = filtered[index];
                          final comp = station.checkCompatibility(activeVehicle);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: comp.isCompatible ? AppColors.border : AppColors.error.withValues(alpha: 0.3),
                              ),
                            ),
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => StationDetailScreen(stationId: station.id),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.withValues(alpha: 0.15),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      station.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 14.5),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: Colors.amber.withValues(alpha: 0.15),
                                                      borderRadius: BorderRadius.circular(6),
                                                    ),
                                                    child: Text(
                                                      '⭐ ${station.rating > 0 ? station.rating.toStringAsFixed(1) : '4.8'}',
                                                      style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w900, fontSize: 11),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                station.address.isNotEmpty ? station.address : '${station.city}, ${station.state}',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(color: AppColors.secondaryText, fontSize: 11.5),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              station.price,
                                              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w900, fontSize: 14),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '(${station.totalReviews > 0 ? station.totalReviews : 84} ratings)',
                                              style: TextStyle(color: AppColors.mutedText, fontSize: 10.5),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Divider(color: AppColors.border, height: 1),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(Icons.ev_station_rounded, size: 14, color: station.availabilityColor),
                                            const SizedBox(width: 5),
                                            Text(
                                              station.availability,
                                              style: TextStyle(
                                                color: station.availabilityColor,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            Icon(Icons.speed_rounded, size: 14, color: AppColors.secondaryText),
                                            const SizedBox(width: 4),
                                            Text(
                                              comp.isCompatible ? '${comp.maxPowerKw.toInt()} kW ${comp.primaryConnector}' : 'Incompatible',
                                              style: TextStyle(color: comp.badgeColor, fontSize: 11, fontWeight: FontWeight.w700),
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.secondaryText),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------
// 2. TRIPS WITH REVIEWS SCREEN (DYNAMIC CORRIDORS & FEEDBACK)
// ----------------------------------------------------
class TripsReviewsScreen extends StatefulWidget {
  const TripsReviewsScreen({super.key});

  @override
  State<TripsReviewsScreen> createState() => _TripsReviewsScreenState();
}

class _TripsReviewsScreenState extends State<TripsReviewsScreen> {
  final List<Map<String, dynamic>> _corridors = [
    {
      'route': 'Delhi to Jaipur Highway (NH48)',
      'distance': '268 km',
      'duration': '4h 15m',
      'stations': '14 DC Fast Hubs',
      'rating': '4.9',
      'topHub': 'ChargeNexx Manesar Toll Plaza (120 kW)',
      'reviews': [
        'No queue at Dharuhera midpoint. 18 min charge added 180 km range on Nexon EV!',
        'Excellent restrooms and 24/7 food court at all major charging stops.',
      ],
    },
    {
      'route': 'Bhopal to Indore Expressway (SH18)',
      'distance': '195 km',
      'duration': '3h 10m',
      'stations': '9 DC Fast Hubs',
      'rating': '4.8',
      'topHub': 'Ashta Mid-Corridor Charging Hub (60 kW)',
      'reviews': [
        'Single stop at Ashta was more than sufficient for MG ZS EV. Uptime was 100%.',
        'Clean canopy cover and contactless RFID tag tap started charge instantly.',
      ],
    },
    {
      'route': 'Mumbai to Pune Expressway',
      'distance': '148 km',
      'duration': '2h 45m',
      'stations': '18 DC Fast Hubs',
      'rating': '4.9',
      'topHub': 'Khalapur Food Plaza Hub (150 kW)',
      'reviews': [
        'Khalapur hub has 8 DC guns. High charging speeds even during peak Sunday traffic.',
      ],
    },
    {
      'route': 'Bengaluru to Mysuru Access Expressway',
      'distance': '142 km',
      'duration': '2h 15m',
      'stations': '11 DC Fast Hubs',
      'rating': '4.7',
      'topHub': 'Mandya Highway Charging Plaza (120 kW)',
      'reviews': [
        'Smooth tarmac and reliable high-voltage CCS2 guns along the whole corridor.',
      ],
    },
  ];

  void _showAddReviewSheet(String corridorName) {
    final commentCtrl = TextEditingController();
    int rating = 5;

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
              Text(
                'Review Corridor',
                style: TextStyle(color: AppColors.text, fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(corridorName, style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text('Your Rating:', style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  ...List.generate(5, (i) {
                    final starIndex = i + 1;
                    return IconButton(
                      icon: Icon(
                        starIndex <= rating ? Icons.star_rounded : Icons.star_border_rounded,
                        color: Colors.amber,
                        size: 26,
                      ),
                      onPressed: () => setSheet(() => rating = starIndex),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                style: TextStyle(color: AppColors.text, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Share charger speed, queue time or road tips...',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    final text = commentCtrl.text.trim();
                    if (text.isEmpty) return;
                    setState(() {
                      final c = _corridors.firstWhere((element) => element['route'] == corridorName);
                      (c['reviews'] as List).insert(0, text);
                    });
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Corridor review submitted to ChargeNexx community!'),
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
                  child: const Text('POST REVIEW', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
      ),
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
        title: Text('Trips with Reviews', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _corridors.length,
        itemBuilder: (context, index) {
          final trip = _corridors[index];
          final List reviews = trip['reviews'] as List;

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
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
                    Expanded(
                      child: Text(
                        trip['route']!,
                        style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '⭐ ${trip['rating']}',
                        style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w900, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.directions_car_rounded, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text('${trip['distance']} • ${trip['duration']}', style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 12),
                    Icon(Icons.ev_station_rounded, size: 14, color: AppColors.secondaryText),
                    const SizedBox(width: 4),
                    Text(trip['stations']!, style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.flash_on_rounded, color: Colors.amber, size: 15),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Recommended: ${trip['topHub']}',
                          style: TextStyle(color: AppColors.text, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('Community Experiences:', style: TextStyle(color: AppColors.secondaryText, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ...reviews.take(2).map((r) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('💬 ', style: TextStyle(fontSize: 11)),
                          Expanded(
                            child: Text(
                              r.toString(),
                              style: TextStyle(color: AppColors.text, fontSize: 12, height: 1.35),
                            ),
                          ),
                        ],
                      ),
                    )),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.rate_review_outlined, size: 15),
                        label: const Text('Add Review', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        onPressed: () => _showAddReviewSheet(trip['route']!),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.alt_route_rounded, size: 15),
                        label: const Text('Plan Trip', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const TripsPlannerScreen()),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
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
// 3. LIVE UPDATES SCREEN (GRID STATUS & PROMOS)
// ----------------------------------------------------
class LiveUpdatesScreen extends StatefulWidget {
  const LiveUpdatesScreen({super.key});

  @override
  State<LiveUpdatesScreen> createState() => _LiveUpdatesScreenState();
}

class _LiveUpdatesScreenState extends State<LiveUpdatesScreen> {
  final List<Map<String, dynamic>> _updates = [
    {
      'title': 'High-Power 120kW Supercharger Active in Gurgaon',
      'category': 'NETWORK EXPANSION',
      'time': '5 mins ago',
      'body': 'ChargeNexx has commissioned a new 6-bay DC hyperhub near Sector 45 with dedicated lounge and 99.8% uptime SLA.',
      'action': 'NAVIGATE',
      'icon': Icons.bolt_rounded,
      'color': const Color(0xFF00E599),
    },
    {
      'title': 'Off-Peak Tariff Rebate: Code NEXX20',
      'category': 'SPECIAL PROMO',
      'time': '2 hours ago',
      'body': 'Charge between 11 PM and 6 AM to enjoy 20% flat credit cashback to your ChargeNexx Wallet. Use promo code NEXX20.',
      'action': 'COPY CODE',
      'promoCode': 'NEXX20',
      'icon': Icons.local_offer_rounded,
      'color': Colors.amber,
    },
    {
      'title': 'Bhopal Bypass Hub Routine Firmware Calibration Complete',
      'category': 'GRID ALERT',
      'time': '4 hours ago',
      'body': 'Connector 2 at Bhopal Ring Road completed scheduled insulation calibration and is fully operational at 60kW DC.',
      'action': 'VIEW HUB',
      'icon': Icons.check_circle_rounded,
      'color': Colors.blue,
    },
  ];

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
        title: Text('Live Grid Updates', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _updates.length,
        itemBuilder: (context, index) {
          final u = _updates[index];
          final Color iconColor = u['color'] as Color;

          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(u['icon'] as IconData, color: iconColor, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            u['category'] as String,
                            style: TextStyle(color: iconColor, fontSize: 9.5, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                    Text(u['time'] as String, style: TextStyle(color: AppColors.mutedText, fontSize: 11)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  u['title'] as String,
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  u['body'] as String,
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5, height: 1.4),
                ),
                const SizedBox(height: 12),
                if (u.containsKey('promoCode'))
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: u['promoCode'] as String));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Promo code ${u['promoCode']} copied!'),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy_rounded, size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text('Copy Promo Code (${u['promoCode']})', style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
