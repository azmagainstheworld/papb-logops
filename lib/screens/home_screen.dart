import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../services/supabase_service.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onProfileTapped;
  const HomeScreen({super.key, required this.onProfileTapped});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final SupabaseService _supabaseService = SupabaseService();
  final bool _isAdmin = SupabaseService.loggedInRole == 'admin';

  String? _jamMasuk;
  String? _jamKeluar;
  int? _attendanceId;
  int _completedCount = 0;
  int _pendingCount = 0;
  List<dynamic> _todayAllAttendances = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchActivityStats();
    _checkTodayAttendance();
    SupabaseService.refreshTrigger.addListener(_onGlobalRefresh);
  }

  @override
  void dispose() {
    SupabaseService.refreshTrigger.removeListener(_onGlobalRefresh);
    super.dispose();
  }

  void _onGlobalRefresh() {
    if (mounted) {
      _fetchActivityStats();
      _checkTodayAttendance();
    }
  }

  Future<void> _fetchActivityStats() async {
    try {
      final activities = await _supabaseService.fetchActivities();
      int completed = 0;
      int pending = 0;
      for (var item in activities) {
        if (item['status'] == 'Selesai') completed++;
        if (item['status'] == 'Menunggu') pending++;
      }
      if (mounted) {
        setState(() {
          _completedCount = completed;
          _pendingCount = pending;
        });
      }
    } catch (e) {
      print('Gagal menarik status: $e');
    }
  }

  Future<void> _checkTodayAttendance() async {
    try {
      final date = _getCurrentDate();
      final attendanceList = await _supabaseService.fetchAttendance();

      if (_isAdmin) {
        if (mounted) {
          setState(() {
            _todayAllAttendances = attendanceList
                .where((item) => item['tanggal'] == date)
                .toList();
          });
        }
      } else {
        final todayRecord = attendanceList.firstWhere(
          (item) =>
              item['tanggal'] == date &&
              item['username'] == SupabaseService.loggedInUser,
          orElse: () => <String, dynamic>{},
        );

        if (todayRecord.isNotEmpty && mounted) {
          setState(() {
            _attendanceId = todayRecord['id'];
            _jamMasuk = todayRecord['jam_masuk'];
            final keluar = todayRecord['jam_keluar'];
            _jamKeluar = (keluar != null && keluar != '-') ? keluar : null;
          });
        }
      }
    } catch (e) {
      print('Gagal mengecek absensi: $e');
    }
  }

  String _getCurrentWitaTime() {
    DateTime nowWita = DateTime.now().toUtc().add(const Duration(hours: 8));
    return '${nowWita.hour.toString().padLeft(2, '0')}:${nowWita.minute.toString().padLeft(2, '0')}:${nowWita.second.toString().padLeft(2, '0')} WITA';
  }

  String _getCurrentDate() {
    DateTime now = DateTime.now().toUtc().add(const Duration(hours: 8));
    List<String> months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${now.day} ${months[now.month - 1]}${now.year}';
  }

  String _getFormattedDisplayDate() {
    DateTime now = DateTime.now().toUtc().add(const Duration(hours: 8));
    List<String> months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  void _handleAbsen() async {
    final time = _getCurrentWitaTime();
    final date = _getCurrentDate();

    setState(() => _isLoading = true);

    try {
      if (_jamMasuk == null) {
        final insertedId = await _supabaseService.insertAttendance(date, time);
        setState(() {
          _jamMasuk = time;
          _attendanceId = insertedId;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Berhasil merekam Jam Masuk!'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else if (_jamKeluar == null && _attendanceId != null) {
        await _supabaseService.updateAttendanceExit(_attendanceId!, time);
        setState(() {
          _jamKeluar = time;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sif Selesai. Jam Keluar terekam!'),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }

      SupabaseService.refreshTrigger.value++;
    } catch (e) {
      print('Gagal merekam absen: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getButtonText() {
    if (_jamMasuk == null) return 'Absen Masuk Sekarang';
    if (_jamKeluar == null) return 'Akhiri Sif (Absen Keluar)';
    return 'Sif Hari Ini Selesai';
  }

  Color _getButtonColor() {
    if (_isLoading) return Colors.grey;
    if (_jamMasuk == null) return AppColors.primary;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(24.0),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isAdmin
                              ? 'Halo, Admin!'
                              : 'Halo, ${SupabaseService.loggedInUser}!',
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: widget.onProfileTapped,
                      child: const CircleAvatar(
                        radius: 24,
                        backgroundColor: Color(0xFFFFE5E5),
                        child: Icon(
                          Icons.person_outline,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // TAMPILAN KHUSUS ADMIN VS USER
                if (_isAdmin) ...[
                  Text(
                    'Monitoring Sif Staf (${_getFormattedDisplayDate()})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textMain,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_todayAllAttendances.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Text(
                          'Belum ada staf yang memulai sif hari ini.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    )
                  else
                    ..._todayAllAttendances.map((item) {
                      final isOngoing =
                          item['jam_keluar'] == '-' ||
                          item['jam_keluar'] == null;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['username'] ?? 'Staff',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Masuk: ${item['jam_masuk']}  •  Keluar: ${item['jam_keluar']}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSub,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isOngoing
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.grey[200],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isOngoing ? 'Bertugas' : 'Selesai',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isOngoing
                                      ? Colors.green[700]
                                      : Colors.grey[700],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _jamKeluar != null
                                ? Colors.grey[200]
                                : (_jamMasuk != null
                                      ? Colors.green.withOpacity(0.1)
                                      : Colors.pink[50]),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _jamKeluar != null
                                ? 'Status: Sif Telah Berakhir'
                                : (_jamMasuk != null
                                      ? 'Status: Sedang Bertugas'
                                      : 'Status: Belum Mulai Sif'),
                            style: TextStyle(
                              color: _jamKeluar != null
                                  ? AppColors.textSub
                                  : (_jamMasuk != null
                                        ? Colors.green[700]
                                        : AppColors.primary),
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTimeBox(
                                label: 'Jam Masuk',
                                time: _jamMasuk,
                                icon: Icons.login,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildTimeBox(
                                label: 'Jam Keluar',
                                time: _jamKeluar,
                                icon: Icons.logout,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: (_jamKeluar != null || _isLoading)
                                ? null
                                : _handleAbsen,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _getButtonColor(),
                              disabledBackgroundColor: Colors.grey[400],
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    _getButtonText(),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),
                Text(
                  _isAdmin
                      ? 'Ringkasan Aktivitas Semua Staf'
                      : 'Ringkasan Hari Ini',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Tugas Selesai',
                        value: _completedCount.toString(),
                        icon: Icons.task_alt,
                        iconColor: Colors.green,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Menunggu',
                        value: _pendingCount.toString(),
                        icon: Icons.pending_actions,
                        iconColor: Colors.orange,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeBox({
    required String label,
    required String? time,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: time != null ? color.withOpacity(0.05) : Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: time != null ? color.withOpacity(0.3) : Colors.grey[200]!,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: time != null ? color : Colors.grey, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 4),
          Text(
            time ?? '--:--',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: time != null ? AppColors.textMain : Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textMain,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
