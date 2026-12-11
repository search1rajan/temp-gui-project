import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';

class NotificationsBottomSheet extends StatefulWidget {
  const NotificationsBottomSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const NotificationsBottomSheet(),
    );
  }

  @override
  State<NotificationsBottomSheet> createState() => _NotificationsBottomSheetState();
}

class _NotificationsBottomSheetState extends State<NotificationsBottomSheet> {
  final _api = ApiService();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final res = await _api.getNotifications(limit: 30);
    if (!mounted) return;
    if (res != null) {
      final data = res['data'];
      if (data is List) {
        _notifications = data.cast<Map<String, dynamic>>();
      } else if (data is Map && data['notifications'] is List) {
        _notifications = (data['notifications'] as List).cast<Map<String, dynamic>>();
      }
    }
    setState(() => _isLoading = false);
  }

  Future<void> _markAllRead() async {
    await _api.markAllNotificationsRead();
    setState(() {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
    });
  }

  Future<void> _markRead(Map<String, dynamic> notif) async {
    if (notif['isRead'] == true) return;
    final id = notif['id'];
    if (id != null) await _api.markNotificationRead(id is int ? id : int.tryParse(id.toString()) ?? 0);
    setState(() => notif['isRead'] = true);
  }

  IconData _iconForType(String? type) {
    switch (type) {
      case 'CHARGING_COMPLETE': return Icons.battery_charging_full_rounded;
      case 'PAYMENT': return Icons.account_balance_wallet_rounded;
      case 'PROMO': return Icons.local_offer_rounded;
      case 'STATION_UPDATE': return Icons.ev_station_rounded;
      case 'BOOKING': return Icons.calendar_today_rounded;
      default: return Icons.notifications_rounded;
    }
  }

  String _timeAgo(String? iso) {
    if (iso == null) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
      if (diff.inHours < 24) return '${diff.inHours} hrs ago';
      return '${diff.inDays} days ago';
    } catch (_) { return ''; }
  }

  int get _unreadCount => _notifications.where((n) => n['isRead'] != true).length;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border(top: BorderSide(color: AppColors.border, width: 1.5)),
        ),
        padding: EdgeInsets.only(top: 12, bottom: MediaQuery.of(context).padding.bottom + 16),
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text('Notifications', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text)),
                    if (_unreadCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                        child: Text('$_unreadCount', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ],
                ),
                if (_notifications.isNotEmpty)
                  TextButton(
                    onPressed: _markAllRead,
                    child: Text('Mark all read', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 13)),
                  ),
              ],
            ),
          ),
          Divider(color: AppColors.border, thickness: 1, height: 20),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2))
                : _notifications.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(color: AppColors.card, shape: BoxShape.circle, border: Border.all(color: AppColors.border)),
                              child: Icon(Icons.notifications_off_outlined, size: 44, color: AppColors.secondaryText),
                            ),
                            const SizedBox(height: 16),
                            Text('No Notifications', style: TextStyle(fontSize: 15, color: AppColors.text, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text("You're all caught up!", style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        itemCount: _notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final item = _notifications[index];
                          final isRead = item['isRead'] == true;
                          return GestureDetector(
                            onTap: () => _markRead(item),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isRead ? AppColors.card : AppColors.primary.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: isRead ? AppColors.border : AppColors.primary.withValues(alpha: 0.25)),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(_iconForType(item['type']?.toString()), color: AppColors.primary, size: 18),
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
                                              child: Text(
                                                item['title']?.toString() ?? '',
                                                style: TextStyle(fontSize: 14, fontWeight: isRead ? FontWeight.w600 : FontWeight.w800, color: AppColors.text),
                                              ),
                                            ),
                                            Text(_timeAgo(item['createdAt']?.toString()), style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item['body']?.toString() ?? '',
                                          style: TextStyle(fontSize: 12.5, color: AppColors.secondaryText, height: 1.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!isRead)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 8, top: 2),
                                      child: Container(width: 8, height: 8, decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                                    ),
                                ],
                              ),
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
