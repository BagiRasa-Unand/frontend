import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/donasi/presentation/home_screen.dart';
import '../../features/klaim/data/claim_repository.dart';
import '../../features/klaim/presentation/claim_tab_screen.dart';
import '../../features/lokasi/presentation/map_screen.dart';
import '../../features/profil/presentation/profile_tab.dart';
import '../../main.dart';
import '../app_session.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_text_styles.dart';

/// Tab shell. The menus follow the active role:
/// mahasiswa — Beranda, Peta, Klaim, Profil;
/// donatur — Beranda, Permintaan (incoming claims), Profil. Donors do not
/// claim food, so they get neither the map nor "Klaim saya".
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex = widget.initialIndex;

  static const _home = _TabItem(
    Icons.home_outlined,
    Icons.home_rounded,
    'Beranda',
    HomeScreen(),
  );
  static const _profile = _TabItem(
    Icons.person_outline_rounded,
    Icons.person_rounded,
    'Profil',
    ProfileTab(),
  );

  static const _studentTabs = [
    _home,
    _TabItem(Icons.map_outlined, Icons.map_rounded, 'Peta', MapScreen()),
    _TabItem(
      Icons.shopping_bag_outlined,
      Icons.shopping_bag_rounded,
      'Klaim',
      ClaimTabScreen(),
    ),
    _profile,
  ];

  static const _donorTabs = [
    _home,
    _TabItem(
      Icons.inbox_outlined,
      Icons.inbox_rounded,
      'Permintaan',
      ClaimTabScreen(),
    ),
    _profile,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notificationService.handlePendingInitialMessage();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Real badge: incoming claims waiting for this donor's decision.
    final pending = kIsDonor
        ? context.watch<ClaimRepository>().pendingIncomingCount(kCurrentUserId)
        : 0;

    final tabs = kIsDonor ? _donorTabs : _studentTabs;
    final index = _currentIndex.clamp(0, tabs.length - 1);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: index,
        children: [for (final t in tabs) t.screen],
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: index,
        items: tabs,
        badges: {1: pending},
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class _TabItem {
  const _TabItem(this.icon, this.selectedIcon, this.label, this.screen);

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Widget screen;
}

/// White bar with a hairline on top. The selected tab gets a filled icon on a
/// soft green pill; unselected tabs are quiet grey outlines.
class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.currentIndex,
    required this.items,
    required this.badges,
    required this.onTap,
  });

  final int currentIndex;
  final List<_TabItem> items;
  final Map<int, int> badges;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavItem(
                    item: items[i],
                    selected: i == currentIndex,
                    badge: badges[i] ?? 0,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.item,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final _TabItem item;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDeep : AppColors.slate;
    return Semantics(
      selected: selected,
      button: true,
      label: badge > 0 ? '${item.label}, $badge menunggu' : item.label,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  width: 56,
                  height: 30,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primarySoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 24,
                    color: color,
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    right: 6,
                    top: -4,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.danger,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: AppTextStyles.badge.copyWith(
                          fontSize: 10,
                          height: 1,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              item.label,
              style: AppTextStyles.badge.copyWith(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
