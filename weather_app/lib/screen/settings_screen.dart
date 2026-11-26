import 'package:flutter/material.dart';
import 'package:weather_app/screen/weather_bottom_navigation.dart';
import 'package:weather_app/weather_theme.dart';

class SettingsScreen extends StatefulWidget {
  final ValueChanged<ThemeMode> onThemeChanged;

  const SettingsScreen({super.key, required this.onThemeChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _useCelsius = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WeatherPalette.page(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  _SettingsGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Units',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            _ChoiceChip(
                              label: '°C',
                              selected: _useCelsius,
                              onTap: () => setState(() => _useCelsius = true),
                            ),
                            const SizedBox(width: 8),
                            _ChoiceChip(
                              label: '°F',
                              selected: !_useCelsius,
                              onTap: () => setState(() => _useCelsius = false),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Theme',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            _ChoiceChip(
                              label: '☀ Light',
                              selected: !WeatherPalette.isDark(context),
                              onTap: () =>
                                  widget.onThemeChanged(ThemeMode.light),
                            ),
                            const SizedBox(width: 8),
                            _ChoiceChip(
                              label: '☾ Dark',
                              selected: WeatherPalette.isDark(context),
                              onTap: () =>
                                  widget.onThemeChanged(ThemeMode.dark),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SettingsGroup(
                    children: [
                      _SettingsTile(
                        icon: Icons.info,
                        color: const Color(0xFF2878D5),
                        title: 'About App',
                        onTap: () => _showInfo(context, 'Weather App'),
                      ),
                      _SettingsTile(
                        icon: Icons.star_outline,
                        color: const Color(0xFFFF9C58),
                        title: 'Rate Us',
                        onTap: () => _showInfo(context, 'Rate Us'),
                      ),
                      _SettingsTile(
                        icon: Icons.share,
                        color: const Color(0xFF2878D5),
                        title: 'Share App',
                        onTap: () => _showInfo(context, 'Share App'),
                      ),
                      _SettingsTile(
                        icon: Icons.shield,
                        color: const Color(0xFF2878D5),
                        title: 'Privacy Policy',
                        onTap: () => _showInfo(context, 'Privacy Policy'),
                      ),
                      _SettingsTile(
                        icon: Icons.article,
                        color: const Color(0xFF2878D5),
                        title: 'Terms & Conditions',
                        onTap: () => _showInfo(context, 'Terms & Conditions'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _showInfo(context, 'Cache cleared'),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Clear Cache'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0869E8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const WeatherBottomNavigation(selectedIndex: 3),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, String title) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: const Text('This is a hard-coded weather app demo screen.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WeatherPalette.surface(context),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF0869E8)
              : WeatherPalette.isDark(context)
              ? const Color(0xFF344A66)
              : const Color(0xFFE7EFF8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? Colors.white : WeatherPalette.text(context),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      dense: true,
      leading: Icon(icon, color: color, size: 21),
      title: Text(title, style: const TextStyle(fontSize: 13)),
      trailing: const Icon(
        Icons.chevron_right,
        size: 20,
        color: Color(0xFF52617A),
      ),
    );
  }
}
