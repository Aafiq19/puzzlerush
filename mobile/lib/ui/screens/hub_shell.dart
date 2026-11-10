import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/hub_tab_controller.dart';
import 'home_screen.dart';
import 'mode_select_screen.dart';
import 'profile_screen.dart';
import 'progress_screen.dart';

class HubShell extends StatelessWidget {
  const HubShell({super.key});

  @override
  Widget build(BuildContext context) {
    final hub = context.watch<HubTabController>();
    return Scaffold(
      body: IndexedStack(
        index: hub.index,
        children: const [
          HomeScreen(),
          ModeSelectScreen(embedded: true),
          ProgressScreen(),
          ProfileScreen(embedded: true),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: hub.index,
        onDestinationSelected: hub.goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.play_circle_outline),
            selectedIcon: Icon(
              Icons.play_circle_fill_rounded,
              color: AppColors.primary,
            ),
            label: 'Play',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(
              Icons.insights_rounded,
              color: AppColors.primary,
            ),
            label: 'Progress',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded, color: AppColors.primary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
