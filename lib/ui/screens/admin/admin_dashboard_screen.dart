import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../routes/routes.dart';
import '../../../services/api/admin_api_service.dart';
import '../../theme/app_theme.dart';

// Экран панели администратора. Доступен только для пользователей с ролью admin или superuser.
// Показывает список всех пользователей в системе.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final AdminApiService _api = const AdminApiService();
  List<dynamic>? _users;
  String? _error;
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  // Обращается к API администратора для загрузки всех пользователей с бэкенда
  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final users = await _api.getUsers();
      if (!mounted) return;
      setState(() {
        _users = users;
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

  // Отрисовывает интерфейс админ-панели (список пользователей, поле поиска и статистику)
  @override
  Widget build(BuildContext context) {
    final filteredUsers = _users?.where((u) {
      final email = (u['email'] as String? ?? '').toLowerCase();
      final name = (u['full_name'] as String? ?? '').toLowerCase();
      final q = _searchQuery.toLowerCase();
      return email.contains(q) || name.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Панель администратора'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadUsers),
        ],
      ),
      body: Column(
        children: [
          if (_users != null) ...[
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      title: 'Всего',
                      value: '${_users!.length}',
                      icon: Icons.people,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      title: 'Админы',
                      value:
                          '${_users!.where((u) => u['role'] == 'admin' || u['role'] == 'superuser').length}',
                      icon: Icons.security,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Поиск (имя, email)',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(child: Text(_error!))
                : _users == null || filteredUsers == null
                ? const SizedBox.shrink()
                : ListView.builder(
                    itemCount: filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = filteredUsers[index];
                      final role = user['role'] as String? ?? 'user';
                      return ListTile(
                        leading: CircleAvatar(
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          user['full_name'] as String? ?? 'Без имени',
                        ),
                        subtitle: Text(user['email'] as String? ?? 'Без email'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          context.push(
                            '${Routes.adminUser}?id=${user['id']}',
                            extra: user,
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// Карточка со статистикой (например: "Всего пользователей: 10")
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              color: color.withValues(alpha: 0.8),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
