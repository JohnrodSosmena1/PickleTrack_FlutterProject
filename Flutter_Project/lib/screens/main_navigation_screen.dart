import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../providers/coaching_provider.dart';
import 'home/home_screen.dart';
import 'rooms/rooms_screen.dart';
import 'schedule/schedule_screen.dart';
import 'explore/explore_screen.dart';
import 'profile/profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;

  final List<Widget> _screens = const [
    HomeScreen(),
    RoomsScreen(),
    ScheduleScreen(),
    ExploreScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  static const List<_NavItem> _navItems = [
    _NavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
    _NavItem(icon: Icons.school_outlined, selectedIcon: Icons.school_rounded, label: 'Programs'),
    _NavItem(icon: Icons.calendar_month_outlined, selectedIcon: Icons.calendar_month_rounded, label: 'Schedule'),
    _NavItem(icon: Icons.explore_outlined, selectedIcon: Icons.explore_rounded, label: 'Explore'),
    _NavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final roomsBadgeCount = context.watch<CoachingProvider>().totalPendingInboxCount;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF0C1726),
              borderRadius: BorderRadius.circular(36),
              border: Border.all(color: const Color(0xFF1B2C42), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
              child: Row(
                children: List.generate(_navItems.length, (index) {
                  final isSelected = _currentIndex == index;
                  final item = _navItems[index];
                  final showBadge = index == 1 && !isSelected && roomsBadgeCount > 0;

                  return Expanded(
                    flex: isSelected ? 13 : 9,
                    child: Semantics(
                      label: item.label,
                      button: true,
                      selected: isSelected,
                      child: GestureDetector(
                        onTap: () => setState(() => _currentIndex = index),
                        behavior: HitTestBehavior.opaque,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOutCubic,
                            padding: EdgeInsets.symmetric(
                              horizontal: isSelected ? 8 : 4,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected ? AppColors.neonLimeCard : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: isSelected
                                ? FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          item.selectedIcon,
                                          color: AppColors.deepNavy,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          item.label,
                                          maxLines: 1,
                                          softWrap: false,
                                          style: const TextStyle(
                                            color: AppColors.deepNavy,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : Stack(
                                    clipBehavior: Clip.none,
                                    alignment: Alignment.center,
                                    children: [
                                      Icon(
                                        item.icon,
                                        color: const Color(0xFFC8D4E6),
                                        size: 21,
                                      ),
                                      if (showBadge)
                                        const Positioned(
                                          right: -3,
                                          top: -3,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: AppColors.primaryGreen,
                                              shape: BoxShape.circle,
                                            ),
                                            child: SizedBox(width: 7, height: 7),
                                          ),
                                        ),
                                      Positioned.fill(
                                        child: Center(
                                          child: ExcludeSemantics(
                                            child: Opacity(
                                              opacity: 0.0,
                                              child: Text(
                                                item.label,
                                                maxLines: 1,
                                                softWrap: false,
                                                style: const TextStyle(fontSize: 1),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}
