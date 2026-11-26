import 'package:flutter/material.dart';
import 'package:weather_app/weather_theme.dart';

class WeatherBottomNavigation extends StatelessWidget {
  final int selectedIndex;

  const WeatherBottomNavigation({super.key, required this.selectedIndex});

  static const _routes = ['/home', '/forecast', '/maps', '/settings'];
  static const _items = [
    (Icons.home_filled, 'Home'),
    (Icons.calendar_month, 'Forecast'),
    (Icons.location_on, 'Maps'),
    (Icons.settings, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: WeatherPalette.navigationSurface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var index = 0; index < _items.length; index++)
            _NavigationItem(
              key: ValueKey('navigation-${_items[index].$2.toLowerCase()}'),
              icon: _items[index].$1,
              label: _items[index].$2,
              active: selectedIndex == index,
              onTap: () {
                if (selectedIndex != index) {
                  Navigator.of(context).pushNamed(_routes[index]);
                }
              },
            ),
        ],
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavigationItem({
    super.key,
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active
        ? const Color(0xFF2D70C5)
        : WeatherPalette.secondaryText(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 70,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
