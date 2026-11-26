import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../services/supabase_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final SupabaseService _supabaseService = SupabaseService();

  @override
  void initState() {
    super.initState();
    SupabaseService.refreshTrigger.addListener(refreshData);
  }

  @override
  void dispose() {
    SupabaseService.refreshTrigger.removeListener(refreshData);
    super.dispose();
  }

  void refreshData() {
    if (mounted) setState(() {});
  }

  String _formatWitaTime(String? createdAt) {
    if (createdAt == null) return '-';
    try {
      DateTime utcTime = DateTime.parse(createdAt);
      DateTime witaTime = utcTime.add(const Duration(hours: 8));
      return '${witaTime.hour.toString().padLeft(2, '0')}:${witaTime.minute.toString().padLeft(2, '0')} WITA';
    } catch (e) {
      return '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text(
            'Laporan & Riwayat',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          bottom: TabBar(
            onTap: (_) => refreshData(),
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSub,
            indicatorColor: AppColors.primary,
            indicatorWeight: 6,
            tabs: const [
              Tab(text: 'Rekam Presensi'),
              Tab(text: 'Log Aktivitas'),
            ],
          ),
        ),
        body: TabBarView(children: [_buildPresensiTab(), _buildAuditTab()]),
      ),
    );
  }

  Widget _buildPresensiTab() {
    return FutureBuilder(
      future: _supabaseService.fetchAttendance(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || (snapshot.data as List).isEmpty)
          return const Center(
            child: Text(
              'Belum ada riwayat absensi.',
              style: TextStyle(color: Colors.grey),
            ),
          );

        final allPresensi = snapshot.data as List;
        final activeUser = SupabaseService.loggedInUser;
        final isAdmin = SupabaseService.loggedInRole == 'admin';

        final presensiData = allPresensi.where((item) {
          if (isAdmin) return true; // ✅ Admin bisa memantau semua staf
          final itemUser = item['username'] ?? '';
          if (activeUser.isEmpty) return true;
          return itemUser == activeUser || itemUser.isEmpty;
        }).toList();

        if (presensiData.isEmpty)
          return const Center(
            child: Text(
              'Belum ada riwayat absensi untuk akun ini.',
              style: TextStyle(color: Colors.grey),
            ),
          );

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: presensiData.length,
          itemBuilder: (context, index) {
            final item = presensiData[index];
            return _buildPresensiCard(
              date: item['tanggal'] ?? '-',
              user:
                  (item['username'] != null &&
                      item['username'].toString().isNotEmpty)
                  ? item['username']
                  : (activeUser.isNotEmpty ? activeUser : 'Staff'),
              masuk: item['jam_masuk'] ?? '-',
              keluar: item['jam_keluar'] ?? '-',
            );
          },
        );
      },
    );
  }

  Widget _buildAuditTab() {
    return FutureBuilder(
      future: _supabaseService.fetchAuditLogs(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || (snapshot.data as List).isEmpty)
          return const Center(
            child: Text(
              'Belum ada log aktivitas.',
              style: TextStyle(color: Colors.grey),
            ),
          );

        final allAuditData = snapshot.data as List;
        final activeUser = SupabaseService.loggedInUser;
        final isAdmin = SupabaseService.loggedInRole == 'admin';

        final auditData = allAuditData.where((item) {
          if (isAdmin) return true; // ✅ Admin bisa melihat audit log semua staf
          final itemUser = item['username'] ?? '';
          final desc = item['description'] ?? '';
          if (activeUser.isEmpty) return true;
          if (itemUser.isNotEmpty) return itemUser == activeUser;
          return desc.contains(activeUser);
        }).toList();

        if (auditData.isEmpty)
          return const Center(
            child: Text(
              'Belum ada log aktivitas untuk akun ini.',
              style: TextStyle(color: Colors.grey),
            ),
          );

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: auditData.length,
          itemBuilder: (context, index) {
            final item = auditData[index];
            final action = item['action'] ?? 'INFO';
            Color badgeColor = Colors.blue;
            if (action == 'TAMBAH DATA' || action == 'ABSEN MASUK')
              badgeColor = Colors.green;
            if (action == 'HAPUS DATA') badgeColor = Colors.redAccent;
            if (action == 'ABSEN KELUAR') badgeColor = Colors.orange;

            return _buildAuditCard(
              time: _formatWitaTime(item['created_at']),
              action: action,
              description: item['description'] ?? '-',
              badgeColor: badgeColor,
            );
          },
        );
      },
    );
  }

  Widget _buildPresensiCard({
    required String date,
    required String user,
    required String masuk,
    required String keluar,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textMain,
                ),
              ),
              const Icon(Icons.check_circle, color: Colors.green, size: 18),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Staf: $user',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  const Text(
                    'Masuk',
                    style: TextStyle(fontSize: 12, color: AppColors.textSub),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    masuk,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const Icon(Icons.arrow_forward_ios, size: 12, color: Colors.grey),
              Column(
                children: [
                  const Text(
                    'Keluar',
                    style: TextStyle(fontSize: 12, color: AppColors.textSub),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    keluar,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAuditCard({
    required String time,
    required String action,
    required String description,
    required Color badgeColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.015),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  action,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: badgeColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSub,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMain,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
