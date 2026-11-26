import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../services/supabase_service.dart';
import 'home_screen.dart';
import 'activity_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'admin_users_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final argUser = ModalRoute.of(context)?.settings.arguments as String?;
    if (argUser != null && argUser.isNotEmpty) {
      SupabaseService.loggedInUser = argUser;
    }

    // Jika sesi kosong (misal setelah refresh browser di Web), kembalikan ke halaman Login
    if (SupabaseService.loggedInUser.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (SupabaseService.loggedInUser.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final String username = SupabaseService.loggedInUser;
    final bool isAdmin = SupabaseService.loggedInRole == 'admin';

    final List<Widget> screens = isAdmin
        ? [
            HomeScreen(
              onProfileTapped: () => setState(() => _currentIndex = 4),
            ),
            const ActivityScreen(),
            const HistoryScreen(),
            const AdminUsersScreen(),
            ProfileScreen(username: username),
          ]
        : [
            HomeScreen(
              onProfileTapped: () => setState(() => _currentIndex = 3),
            ),
            const ActivityScreen(),
            const HistoryScreen(),
            ProfileScreen(username: username),
          ];

    final List<BottomNavigationBarItem> navItems = isAdmin
        ? const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt_outlined),
              activeIcon: Icon(Icons.list_alt),
              label: 'Aktivitas',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.manage_accounts_outlined),
              activeIcon: Icon(Icons.manage_accounts),
              label: 'Users',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ]
        : const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt_outlined),
              activeIcon: Icon(Icons.list_alt),
              label: 'Aktivitas',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_outlined),
              activeIcon: Icon(Icons.history),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSub,
        backgroundColor: Colors.white,
        elevation: 16,
        type: BottomNavigationBarType.fixed,
        items: navItems,
      ),
    );
  }
}
