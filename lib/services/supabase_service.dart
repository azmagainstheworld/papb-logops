import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  final _supabase = Supabase.instance.client;

  static String loggedInUser = '';
  static String loggedInRole =
      'user'; // ✅ Simpan role aktif ('admin' atau 'user')
  static final ValueNotifier<int> refreshTrigger = ValueNotifier(0);

  // ==================== 1. ACTIVITIES SERVICE ====================
  Future<List<dynamic>> fetchActivities() async {
    if (loggedInRole == 'admin') {
      final activities = await _supabase
          .from('activities')
          .select()
          .order('created_at', ascending: false);

      // Ambil daftar username staf yang masih aktif di tabel users
      final activeUsersData = await _supabase
          .from('users')
          .select('username')
          .neq('role', 'admin');

      final activeUsernames = activeUsersData
          .map((u) => (u['username'] ?? '').toString())
          .where((name) => name.isNotEmpty)
          .toSet();

      // Hanya tampilkan aktivitas milik staf yang masih terdaftar
      return activities.where((item) {
        final owner = (item['username'] ?? '').toString();
        return owner.isNotEmpty && activeUsernames.contains(owner);
      }).toList();
    } else {
      return await _supabase
          .from('activities')
          .select()
          .eq('username', loggedInUser)
          .order('created_at', ascending: true);
    }
  }

  Future<void> addActivity(String title, String status) async {
    await _supabase.from('activities').insert({
      'title': title,
      'status': status,
      'username': loggedInUser,
    });
    await addAuditLog(
      'TAMBAH DATA',
      '$loggedInUser mencatat aktivitas operasional baru "$title".',
    );
  }

  Future<void> updateActivity(int id, String title, String status) async {
    await _supabase
        .from('activities')
        .update({'title': title, 'status': status})
        .eq('id', id);
    await addAuditLog(
      'UBAH STATUS',
      '$loggedInUser mengubah status aktivitas "$title" menjadi $status.',
    );
  }

  Future<void> deleteActivity(int id) async {
    await _supabase.from('activities').delete().eq('id', id);
    await addAuditLog(
      'HAPUS DATA',
      '$loggedInUser menghapus catatan tugas operasional.',
    );
  }

  // ==================== 2. ATTENDANCE SERVICE ====================
  Future<int> insertAttendance(String date, String jamMasuk) async {
    final response = await _supabase
        .from('attendance')
        .insert({
          'tanggal': date,
          'jam_masuk': jamMasuk,
          'jam_keluar': '-',
          'username': loggedInUser,
        })
        .select()
        .single();

    await addAuditLog(
      'ABSEN MASUK',
      '$loggedInUser merekam jam masuk pada pukul $jamMasuk.',
    );
    return response['id'];
  }

  Future<void> updateAttendanceExit(int id, String jamKeluar) async {
    await _supabase
        .from('attendance')
        .update({'jam_keluar': jamKeluar})
        .eq('id', id);

    await addAuditLog(
      'ABSEN KELUAR',
      '$loggedInUser merekam jam keluar pada pukul $jamKeluar.',
    );
  }

  Future<List<dynamic>> fetchAttendance() async {
    return await _supabase
        .from('attendance')
        .select()
        .order('created_at', ascending: false);
  }

  // ==================== 3. AUDIT LOGS SERVICE ====================
  Future<void> addAuditLog(String action, String description) async {
    await _supabase.from('audit_logs').insert({
      'action': action,
      'description': description,
      'username': loggedInUser,
    });
  }

  Future<List<dynamic>> fetchAuditLogs() async {
    return await _supabase
        .from('audit_logs')
        .select()
        .order('created_at', ascending: false);
  }

  // ==================== 4. USERS / AUTH & ADMIN SERVICE ====================
  Future<bool> loginUser(String username, String password) async {
    final data = await _supabase
        .from('users')
        .select()
        .eq('username', username)
        .eq('password', password);

    if (data.isNotEmpty) {
      loggedInUser = username;
      loggedInRole = data.first['role'] ?? 'user';
      return true;
    }
    return false;
  }

  // Ubah Password (untuk User & Admin)
  Future<void> changePassword(
    String username,
    String oldPassword,
    String newPassword,
  ) async {
    final check = await _supabase
        .from('users')
        .select()
        .eq('username', username)
        .eq('password', oldPassword);

    if (check.isEmpty) {
      throw Exception('Password lama tidak sesuai!');
    }

    await _supabase
        .from('users')
        .update({'password': newPassword})
        .eq('username', username);

    await addAuditLog(
      'UBAH PASSWORD',
      '$username memperbarui kata sandi akun.',
    );
  }

  // Manajemen User Khusus Admin
  Future<List<dynamic>> fetchAllUsers() async {
    final response = await _supabase
        .from('users')
        .select()
        .order('created_at', ascending: false);

    final List<dynamic> users = List<dynamic>.from(response);
    users.sort((a, b) {
      final isAdminA = (a['role'] ?? '').toString().toLowerCase() == 'admin';
      final isAdminB = (b['role'] ?? '').toString().toLowerCase() == 'admin';
      if (isAdminA != isAdminB) {
        return isAdminA ? -1 : 1;
      }
      final dateA =
          DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(0);
      final dateB =
          DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime(0);
      return dateB.compareTo(dateA);
    });
    return users;
  }

  Future<void> createUserByAdmin(
    String username,
    String password,
    String role,
  ) async {
    final existing = await _supabase
        .from('users')
        .select()
        .eq('username', username);
    if (existing.isNotEmpty) {
      throw Exception('Username sudah digunakan!');
    }

    await _supabase.from('users').insert({
      'username': username,
      'password': password,
      'role': role,
    });
    await addAuditLog(
      'KELOLA USER',
      'Admin menambahkan akun baru "$username" ($role).',
    );
  }

  Future<void> deleteUserByAdmin(int id, String targetUsername) async {
    // Hapus tugas aktif milik user tersebut dari tabel activities
    await _supabase.from('activities').delete().eq('username', targetUsername);

    // Hapus akun dari tabel users (attendance & audit_logs tetap disimpan)
    await _supabase.from('users').delete().eq('id', id);

    await addAuditLog('KELOLA USER', 'Admin menghapus akun "$targetUsername".');
  }
}
