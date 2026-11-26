import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../services/supabase_service.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final bool _isAdmin = SupabaseService.loggedInRole == 'admin';

  List<dynamic> _activityList = [];
  final TextEditingController _taskController = TextEditingController();
  String _selectedStatus = 'Menunggu';

  @override
  void initState() {
    super.initState();
    _fetchActivities();
    SupabaseService.refreshTrigger.addListener(_onGlobalRefresh);
  }

  @override
  void dispose() {
    SupabaseService.refreshTrigger.removeListener(_onGlobalRefresh);
    _taskController.dispose();
    super.dispose();
  }

  void _onGlobalRefresh() {
    if (mounted) _fetchActivities();
  }

  Future<void> _fetchActivities() async {
    try {
      final data = await _supabaseService.fetchActivities();
      if (mounted) setState(() => _activityList = data);
    } catch (e) {
      print('Gagal menarik data: $e');
    }
  }

  void _openActivityForm({
    String? currentTitle,
    String? currentStatus,
    int? editId,
  }) {
    if (currentTitle != null) {
      _taskController.text = currentTitle;
      _selectedStatus = currentStatus ?? 'Menunggu';
    } else {
      _taskController.clear();
      _selectedStatus = 'Menunggu';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 24,
                left: 24,
                right: 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    editId != null ? 'Edit Aktivitas' : 'Tambah Aktivitas Baru',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _taskController,
                    decoration: InputDecoration(
                      labelText: 'Nama Aktivitas',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _selectedStatus,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: ['Selesai', 'Menunggu']
                        .map(
                          (String value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (newValue) =>
                        setModalState(() => _selectedStatus = newValue!),
                  ),
                  const SizedBox(height: 24),
                  GestureDetector(
                    onTap: isSubmitting
                        ? null
                        : () async {
                            if (_taskController.text.isNotEmpty) {
                              setModalState(() => isSubmitting = true);
                              try {
                                if (editId == null) {
                                  await _supabaseService.addActivity(
                                    _taskController.text,
                                    _selectedStatus,
                                  );
                                } else {
                                  await _supabaseService.updateActivity(
                                    editId,
                                    _taskController.text,
                                    _selectedStatus,
                                  );
                                }

                                await _fetchActivities();
                                SupabaseService.refreshTrigger.value++;

                                if (!context.mounted) return;
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Aktivitas berhasil disimpan!',
                                    ),
                                    backgroundColor: Colors.green,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              } catch (e) {
                                print('Error: $e');
                              } finally {
                                if (mounted)
                                  setModalState(() => isSubmitting = false);
                              }
                            }
                          },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: isSubmitting ? Colors.grey : Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Simpan',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showDeleteDialog(int id) {
    showDialog(
      context: context,
      builder: (context) {
        bool isDeleting = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Hapus Aktivitas?'),
              content: const Text('Tugas ini akan dihapus dari log.'),
              actions: [
                TextButton(
                  onPressed: isDeleting ? null : () => Navigator.pop(context),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDeleting
                        ? Colors.grey
                        : Colors.redAccent,
                  ),
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() => isDeleting = true);
                          try {
                            await _supabaseService.deleteActivity(id);
                            await _fetchActivities();
                            SupabaseService.refreshTrigger.value++;

                            if (!context.mounted) return;
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Aktivitas berhasil dihapus!'),
                                backgroundColor: Colors.redAccent,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } catch (e) {
                            print('Gagal hapus: $e');
                          } finally {
                            if (mounted)
                              setDialogState(() => isDeleting = false);
                          }
                        },
                  child: isDeleting
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Hapus',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isAdmin ? 'Pantauan Aktivitas Staf' : 'Log Aktivitas Sif',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textMain,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _activityList.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada aktivitas tercatat.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16.0),
                    itemCount: _activityList.length,
                    itemBuilder: (context, index) {
                      final activity = _activityList[index];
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
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFE5E5),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.assignment_outlined,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    activity['title'],
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textMain,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (_isAdmin) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Staf: ${activity['username'] ?? '-'}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSub,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    activity['status'],
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: activity['status'] == 'Selesai'
                                          ? Colors.green
                                          : Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!_isAdmin)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      color: Colors.blue,
                                      size: 22,
                                    ),
                                    onPressed: () => _openActivityForm(
                                      currentTitle: activity['title'],
                                      currentStatus: activity['status'],
                                      editId: activity['id'],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.redAccent,
                                      size: 22,
                                    ),
                                    onPressed: () =>
                                        _showDeleteDialog(activity['id']),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
      floatingActionButton: _isAdmin
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openActivityForm(),
              backgroundColor: AppColors.primary,
              elevation: 4,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Aktivitas',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
    );
  }
}
