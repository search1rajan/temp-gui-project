import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';
import 'station_detail_screen.dart';

class FavoritesService {
  static final _api = ApiService();

  static Future<bool> isFavorite(String stationId) async {
    return _api.isStationFavorited(stationId);
  }

  static Future<bool?> toggle(String stationId) async {
    final res = await _api.toggleFavoriteStation(stationId);
    if (res != null && res['success'] == true) {
      return res['isFavorite'] as bool?;
    }
    return null;
  }
}

class FavoriteStationsScreen extends StatefulWidget {
  const FavoriteStationsScreen({super.key});

  @override
  State<FavoriteStationsScreen> createState() => _FavoriteStationsScreenState();
}

class _FavoriteStationsScreenState extends State<FavoriteStationsScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _favorites = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    final res = await _api.getMyFavoriteStations();
    if (!mounted) return;
    if (res != null && res['success'] == true) {
      final data = res['data'];
      _favorites = data is List ? data.cast<Map<String, dynamic>>() : [];
    } else {
      _error = 'Failed to load favorites';
    }
    setState(() => _isLoading = false);
  }

  Future<void> _removeFavorite(Map<String, dynamic> station) async {
    await _api.toggleFavoriteStation(station['id'].toString());
    setState(() => _favorites.remove(station));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${station['name']} removed from favorites'),
        backgroundColor: AppColors.cardElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ));
    }
  }

  String _availability(Map<String, dynamic> s) {
    final avail = s['availablePorts'] ?? 0;
    final total = s['totalPorts'] ?? 0;
    if (avail == 0) return 'All Occupied';
    return '$avail/$total Available';
  }

  Color _availabilityColor(Map<String, dynamic> s) {
    final avail = s['availablePorts'] ?? 0;
    if (avail == 0) return AppColors.error;
    if (avail <= 1) return AppColors.warning;
    return AppColors.success;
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
        title: Text('Favorite Stations', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: AppColors.primary, size: 22),
            onPressed: _load,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline_rounded, color: AppColors.error, size: 40),
                      const SizedBox(height: 12),
                      Text(_error!, style: TextStyle(color: AppColors.secondaryText)),
                      const SizedBox(height: 12),
                      TextButton(onPressed: _load, child: Text('Retry', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700))),
                    ],
                  ),
                )
              : _favorites.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(color: AppColors.card, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
                            child: Icon(Icons.favorite_border_rounded, size: 48, color: AppColors.secondaryText),
                          ),
                          const SizedBox(height: 16),
                          Text('No Favorite Hubs Saved', style: TextStyle(fontSize: 16, color: AppColors.text, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text('Tap ♡ on any station to save it here.', style: TextStyle(fontSize: 13, color: AppColors.secondaryText)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: _favorites.length,
                      itemBuilder: (context, index) {
                        final station = _favorites[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                          child: InkWell(
                            onTap: () async {
                              await Navigator.push(context, MaterialPageRoute(builder: (_) => StationDetailScreen(stationId: station['id'].toString())));
                              _load(); // refresh in case user unfavorited inside
                            },
                            borderRadius: BorderRadius.circular(18),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
                                    child: Icon(Icons.ev_station_rounded, color: AppColors.primary, size: 22),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(station['name']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.text)),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(Icons.star_rounded, color: AppColors.primary, size: 13),
                                            const SizedBox(width: 3),
                                            Text(
                                              double.tryParse(station['rating']?.toString() ?? '')?.toStringAsFixed(1) ?? '—',
                                              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(width: 3, height: 3, decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.mutedText)),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(_availability(station), maxLines: 1, overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(color: _availabilityColor(station), fontSize: 12, fontWeight: FontWeight.w700)),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: () => _removeFavorite(station),
                                    child: Icon(Icons.favorite_rounded, color: AppColors.error, size: 22),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
      ),
    );
  }
}
