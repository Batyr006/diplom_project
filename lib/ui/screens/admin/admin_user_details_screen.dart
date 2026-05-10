import 'package:flutter/material.dart';

import '../../../services/api/admin_api_service.dart';
import '../../theme/app_theme.dart';

// Экран деталей пользователя (для администратора). Показывает расширенную информацию: email, роль, дату регистрации.
// Экран деталей предмета. Показывает список тем (Topics) внутри выбранного предмета.
class AdminUserDetailsScreen extends StatefulWidget {
  const AdminUserDetailsScreen({
    super.key,
    required this.userId,
    required this.userData,
  });

  final String userId;
  final Map<String, dynamic> userData;

  @override
  State<AdminUserDetailsScreen> createState() => _AdminUserDetailsScreenState();
}

class _AdminUserDetailsScreenState extends State<AdminUserDetailsScreen> {
  final AdminApiService _api = const AdminApiService();
  Map<String, dynamic>? _stats;
  String? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _api.getUserStats(widget.userId);
      if (!mounted) return;
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.userData;
    final role = user['role'] as String? ?? 'user';

    return Scaffold(
      appBar: AppBar(title: const Text('Профиль студента')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: role == 'superuser'
                    ? Colors.red
                    : role == 'admin'
                    ? Colors.orange
                    : AppTheme.primary,
                child: Text(
                  role == 'superuser'
                      ? 'SU'
                      : role == 'admin'
                      ? 'A'
                      : 'U',
                  style: const TextStyle(color: Colors.white, fontSize: 32),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildInfoRow('ID', widget.userId),
            _buildInfoRow('Имя', user['full_name'] as String? ?? 'Не указано'),
            _buildInfoRow('Email', user['email'] as String? ?? 'Не указан'),
            _buildInfoRow('Роль', role.toUpperCase()),

            const SizedBox(height: 32),
            const Text(
              'Статистика',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              Center(
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              )
            else if (_stats != null) ...[
              _buildStatRow(
                'Предметов',
                '${_stats!['subjects_count']}',
                Icons.book,
              ),
              _buildStatRow(
                'Тем (Силлабус)',
                '${_stats!['topics_count']}',
                Icons.list_alt,
              ),
              _buildStatRow(
                'Попыток квизов',
                '${_stats!['quizzes_count']}',
                Icons.quiz,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
