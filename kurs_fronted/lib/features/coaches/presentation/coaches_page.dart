import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/services/coach_service.dart';
import 'package:basketmanager/core/services/team_service.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/services/auth_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class CoachesPage extends StatefulWidget {
  const CoachesPage({super.key});

  @override
  State<CoachesPage> createState() => _CoachesPageState();
}

class _CoachesPageState extends State<CoachesPage> {
  final _coachService = getIt<CoachService>();
  final _teamService = getIt<TeamService>();
  final _searchController = TextEditingController();

  List<Coach> _coaches = [];
  List<Coach> _filteredCoaches = [];
  List<Team> _teams = [];
  bool _isLoading = false;
  
  // Фильтры
  String? _sortBy; // 'name', 'age', 'team'
  String? _order; // 'asc', 'desc'
  int? _selectedTeamId;

  @override
  void initState() {
    super.initState();
    _loadTeams();
    _loadCoaches();
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await _teamService.getTeams();
      setState(() {
        _teams = teams;
      });
    } catch (e) {
      debugPrint('Ошибка загрузки команд: $e');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCoaches() async {
    setState(() => _isLoading = true);
    try {
      debugPrint('🔄 Загрузка списка тренеров...');
      
      List<Coach> coaches;
      // Если есть фильтры, используем filtered endpoint
      if (_sortBy != null || _selectedTeamId != null) {
        coaches = await _coachService.getFilteredCoaches(
          teamId: _selectedTeamId,
          sortBy: _sortBy,
          order: _order ?? 'asc',
        );
      } else {
        coaches = await _coachService.getCoaches();
      }
      
      debugPrint('✅ Загружено тренеров: ${coaches.length}');
      
      // Проверяем userId у каждого тренера
      for (final coach in coaches) {
        if (coach.userId != null) {
          debugPrint('   Тренер ${coach.coachFullName} (ID: ${coach.id}) привязан к userId: ${coach.userId}');
        }
      }
      
      setState(() {
        _coaches = coaches;
        _filteredCoaches = coaches;
      });
    } catch (e) {
      debugPrint('❌ Ошибка загрузки тренеров: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки тренеров: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _loadCoaches();
  }

  void _resetFilters() {
    setState(() {
      _sortBy = null;
      _order = null;
      _selectedTeamId = null;
    });
    _loadCoaches();
  }

  void _searchCoaches(String query) {
    if (query.isEmpty) {
      setState(() => _filteredCoaches = _coaches);
    } else {
      setState(() {
        _filteredCoaches = _coaches
            .where((coach) =>
                coach.coachFullName.toLowerCase().contains(query.toLowerCase()))
            .toList();
      });
    }
  }

  Future<void> _deleteCoach(Coach coach) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить тренера?'),
        content: Text('Удалить тренера ${coach.coachFullName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _coachService.deleteCoach(coach.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Тренер удален')),
        );
        _loadCoaches();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  void _showCoachDialog({Coach? coach}) {
    showDialog(
      context: context,
      builder: (context) => _CoachDialog(
        coach: coach,
        onSaved: _loadCoaches,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Тренеры'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadCoaches,
          ),
        ],
      ),
      body: Column(
        children: [
          // Поиск
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск тренера...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchCoaches('');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: _searchCoaches,
            ),
          ),
          // Фильтры
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              border: Border(
                bottom: BorderSide(color: Colors.grey[300]!),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _sortBy,
                        decoration: const InputDecoration(
                          labelText: 'Сортировка',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'name', child: Text('По имени', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'age', child: Text('По возрасту', overflow: TextOverflow.ellipsis)),
                          DropdownMenuItem(value: 'team', child: Text('По команде', overflow: TextOverflow.ellipsis)),
                        ],
                        isExpanded: true,
                        onChanged: (value) {
                          setState(() {
                            _sortBy = value;
                            if (_sortBy != null && _order == null) {
                              _order = 'asc';
                            }
                          });
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_sortBy != null)
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _order ?? 'asc',
                          decoration: const InputDecoration(
                            labelText: 'Порядок',
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(value: 'asc', child: Text('Возрастание', overflow: TextOverflow.ellipsis)),
                            DropdownMenuItem(value: 'desc', child: Text('Убывание', overflow: TextOverflow.ellipsis)),
                          ],
                          isExpanded: true,
                          onChanged: (value) {
                            setState(() {
                              _order = value;
                            });
                            _applyFilters();
                          },
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _selectedTeamId,
                        decoration: const InputDecoration(
                          labelText: 'Команда',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          isDense: true,
                        ),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('Все команды', overflow: TextOverflow.ellipsis)),
                          ..._teams.map((team) => DropdownMenuItem(
                                value: team.id,
                                child: Text(team.teamName, overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        isExpanded: true,
                        onChanged: (value) {
                          setState(() {
                            _selectedTeamId = value;
                          });
                          _applyFilters();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_sortBy != null || _selectedTeamId != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Сбросить фильтры',
                        onPressed: _resetFilters,
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Список тренеров
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredCoaches.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sports,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'Тренеры не найдены'
                                  : 'Нет тренеров',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filteredCoaches.length,
                        itemBuilder: (context, index) {
                          final coach = _filteredCoaches[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () {
                                // При клике на карточку показываем меню для админов
                                final authState = context.read<AuthBloc>().state;
                                if (authState is AuthAuthenticated) {
                                  final user = authState.user;
                                  final isAdmin = user.isAdmin;
                                  final isCoach = user.isCoach;
                                  final canEdit = isAdmin || (isCoach && user.coachId == coach.id);
                                  
                                  if (canEdit) {
                                    _showCoachDialog(coach: coach);
                                  }
                                }
                              },
                              child: ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  coach.coachFullName[0].toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(
                                coach.coachFullName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: FutureBuilder<Team>(
                                future: _teamService.getTeam(coach.teamId),
                                builder: (context, snapshot) {
                                  if (snapshot.hasData) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.group,
                                              size: 14,
                                              color: Colors.grey,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                snapshot.data!.teamName,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.cake,
                                              size: 14,
                                              color: Colors.grey[600],
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${coach.coachAge} лет',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Icon(
                                              coach.coachGender == 'М'
                                                  ? Icons.male
                                                  : Icons.female,
                                              size: 14,
                                              color: Colors.grey[600],
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              coach.coachGender,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (coach.coachNumberPhone != null) ...[
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.phone,
                                                size: 14,
                                                color: Colors.grey[600],
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                coach.coachNumberPhone!,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                        // Индикатор привязки пользователя - отдельной строкой
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            if (coach.userId != null) ...[
                                              Icon(
                                                Icons.link,
                                                size: 14,
                                                color: Colors.green[600],
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Привязан',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.green[600],
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ] else ...[
                                              Icon(
                                                Icons.link_off,
                                                size: 14,
                                                color: Colors.grey[400],
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Не привязан',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[400],
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    );
                                  }
                                  return const Text('Загрузка...');
                                },
                              ),
                              trailing: BlocBuilder<AuthBloc, AuthState>(
                                builder: (context, state) {
                                  if (state is! AuthAuthenticated) {
                                    return const SizedBox.shrink();
                                  }
                                  
                                  final user = state.user;
                                  final isAdmin = user.isAdmin;
                                  final isCoach = user.isCoach;
                                  
                                  // Тренер может редактировать только свой профиль
                                  final canEdit = isAdmin || 
                                    (isCoach && user.coachId == coach.id);
                                  
                                  // Удалять может только админ
                                  final canDelete = isAdmin;
                                  
                                  // Если нет прав ни на что - не показываем меню
                                  if (!canEdit && !canDelete) {
                                    return const SizedBox.shrink();
                                  }
                                  
                                  return PopupMenuButton(
                                    itemBuilder: (context) => [
                                      if (canEdit)
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            children: [
                                              Icon(Icons.edit, color: Colors.blue),
                                              SizedBox(width: 8),
                                              Text('Редактировать'),
                                            ],
                                          ),
                                        ),
                                      if (canDelete)
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            children: [
                                              Icon(Icons.delete, color: Colors.red),
                                              SizedBox(width: 8),
                                              Text('Удалить'),
                                            ],
                                          ),
                                        ),
                                    ],
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _showCoachDialog(coach: coach);
                                      } else if (value == 'delete') {
                                        _deleteCoach(coach);
                                      }
                                    },
                                  );
                                },
                              ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: AdminOnlyWidget(
        child: FloatingActionButton.extended(
          onPressed: () => _showCoachDialog(),
          icon: const Icon(Icons.add),
          label: const Text('Добавить тренера'),
        ),
      ),
    );
  }
}

class _CoachDialog extends StatefulWidget {
  final Coach? coach;
  final VoidCallback onSaved;

  const _CoachDialog({this.coach, required this.onSaved});

  @override
  State<_CoachDialog> createState() => _CoachDialogState();
}

class _CoachDialogState extends State<_CoachDialog> with PermissionMixin {
  final _coachService = getIt<CoachService>();
  final _teamService = getIt<TeamService>();
  final _authService = getIt<AuthService>();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _phoneController;

  Team? _selectedTeam;
  String _selectedGender = 'М';
  List<Team> _teams = [];
  List<User> _coachUsers = []; // Пользователи с ролью coach
  User? _selectedUserId; // Выбранный пользователь для привязки
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.coach?.coachFullName);
    _ageController =
        TextEditingController(text: widget.coach?.coachAge.toString());
    _phoneController =
        TextEditingController(text: widget.coach?.coachNumberPhone);
    _selectedGender = widget.coach?.coachGender ?? 'М';
    _loadTeams();
    _loadCoachUsers(); // Загружаем пользователей, чтобы найти нужного
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadTeams() async {
    try {
      final teams = await _teamService.getTeams();
      setState(() {
        _teams = teams;
        if (widget.coach != null) {
          _selectedTeam = teams.firstWhere(
            (t) => t.id == widget.coach!.teamId,
            orElse: () => teams.first,
          );
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки команд: $e')),
        );
      }
    }
  }

  Future<void> _loadCoachUsers() async {
    try {
      final allUsers = await _authService.getAllUsers();
      // Фильтруем только пользователей с ролью coach
      final coachUsers = allUsers.where((u) => u.role == UserRole.coach).toList();
      setState(() {
        _coachUsers = coachUsers;
        // Если редактируем тренера и у него есть userId, находим этого пользователя
        if (widget.coach?.userId != null) {
          try {
            final existingUser = coachUsers.firstWhere(
              (u) => u.id == widget.coach!.userId,
            );
            _selectedUserId = existingUser;
          } catch (_) {
            // Пользователь не найден, оставляем null
            _selectedUserId = null;
          }
        }
      });
    } catch (e) {
      if (mounted) {
        debugPrint('Ошибка загрузки пользователей-тренеров: $e');
      }
    }
  }

  Future<void> _saveCoach() async {
    debugPrint('');
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('🏋️ НАЧАЛО ПРОЦЕССА ОБНОВЛЕНИЯ ДАННЫХ ТРЕНЕРА');
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('');
    
    if (!_formKey.currentState!.validate()) {
      debugPrint('❌ Валидация формы не пройдена');
      return;
    }
    if (_selectedTeam == null) {
      debugPrint('❌ Команда не выбрана');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите команду')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Логируем исходные данные тренера
      debugPrint('');
      debugPrint('📋 ИСХОДНЫЕ ДАННЫЕ ТРЕНЕРА:');
      debugPrint('   Режим: ${widget.coach == null ? "СОЗДАНИЕ НОВОГО" : "ОБНОВЛЕНИЕ СУЩЕСТВУЮЩЕГО"}');
      if (widget.coach != null) {
        debugPrint('   ID тренера: ${widget.coach!.id}');
        debugPrint('   Текущий userId: ${widget.coach!.userId ?? "не привязан"}');
        debugPrint('   Текущая команда: ${widget.coach!.teamId}');
        debugPrint('   Текущее ФИО: ${widget.coach!.coachFullName}');
        debugPrint('   Текущий возраст: ${widget.coach!.coachAge}');
        debugPrint('   Текущий пол: ${widget.coach!.coachGender}');
        debugPrint('   Текущий телефон: ${widget.coach!.coachNumberPhone ?? "не указан"}');
      }
      debugPrint('');
      
      // Логируем новые данные из формы
      debugPrint('📝 НОВЫЕ ДАННЫЕ ИЗ ФОРМЫ:');
      debugPrint('   ФИО: ${_nameController.text}');
      debugPrint('   Возраст: ${_ageController.text}');
      debugPrint('   Пол: $_selectedGender');
      debugPrint('   Телефон: ${_phoneController.text.isEmpty ? "не указан" : _phoneController.text}');
      debugPrint('   Команда ID: ${_selectedTeam!.id}');
      debugPrint('   Команда название: ${_selectedTeam!.teamName}');
      
      // Логируем информацию о привязке к пользователю
      debugPrint('');
      debugPrint('👤 ИНФОРМАЦИЯ О ПРИВЯЗКЕ К ПОЛЬЗОВАТЕЛЮ:');
      if (_selectedUserId != null) {
        debugPrint('   ✅ Пользователь выбран для привязки:');
        debugPrint('      - userId: ${_selectedUserId!.id}');
        debugPrint('      - username: ${_selectedUserId!.username}');
        debugPrint('      - ФИО: ${_selectedUserId!.firstName} ${_selectedUserId!.lastName}');
        debugPrint('      - Роль: ${_selectedUserId!.role.name} (${_selectedUserId!.role.displayName})');
        debugPrint('      - email: ${_selectedUserId!.email}');
      } else {
        debugPrint('   ⚠️ Пользователь НЕ выбран (тренер будет без привязки)');
      }
      
      if (widget.coach != null) {
        final oldUserId = widget.coach!.userId;
        final newUserId = _selectedUserId?.id;
        if (oldUserId != newUserId) {
          debugPrint('');
          debugPrint('🔄 ОБНАРУЖЕНО ИЗМЕНЕНИЕ ПРИВЯЗКИ К ПОЛЬЗОВАТЕЛЮ:');
          debugPrint('   Было: ${oldUserId ?? "не привязан"}');
          debugPrint('   Стало: ${newUserId ?? "не привязан"}');
          if (oldUserId == null && newUserId != null) {
            debugPrint('   Действие: ДОБАВЛЕНИЕ привязки к пользователю');
          } else if (oldUserId != null && newUserId == null) {
            debugPrint('   Действие: УДАЛЕНИЕ привязки к пользователю');
          } else {
            debugPrint('   Действие: ИЗМЕНЕНИЕ привязки на другого пользователя');
          }
        } else {
          debugPrint('   ✅ Привязка к пользователю не изменена');
        }
      }
      debugPrint('');

      final coach = Coach(
        id: widget.coach?.id ?? 0,
        userId: _selectedUserId?.id, // Сохраняем userId (может быть null)
        teamId: _selectedTeam!.id,
        coachFullName: _nameController.text,
        coachAge: int.parse(_ageController.text),
        coachGender: _selectedGender,
        coachNumberPhone: _phoneController.text.isNotEmpty
            ? _phoneController.text
            : null,
      );

      debugPrint('💾 ПОДГОТОВКА ДАННЫХ ДЛЯ ОТПРАВКИ НА СЕРВЕР:');
      final jsonData = coach.toJson();
      debugPrint('   Структура JSON:');
      jsonData.forEach((key, value) {
        debugPrint('      - $key: $value (${value.runtimeType})');
      });
      debugPrint('');

      Coach savedCoach;
      if (widget.coach == null) {
        debugPrint('🆕 РЕЖИМ СОЗДАНИЯ НОВОГО ТРЕНЕРА');
        debugPrint('   Отправка POST запроса на coaches/');
        try {
          savedCoach = await _coachService.createCoach(coach);
          debugPrint('   ✅ Тренер успешно создан на сервере');
          debugPrint('   📊 Ответ сервера:');
          debugPrint('      - ID созданного тренера: ${savedCoach.id}');
          debugPrint('      - userId после создания: ${savedCoach.userId ?? "не привязан"}');
          debugPrint('      - teamId: ${savedCoach.teamId}');
          debugPrint('      - ФИО: ${savedCoach.coachFullName}');
        } catch (e) {
          debugPrint('   ❌ ОШИБКА создания тренера: $e');
          rethrow;
        }
      } else {
        debugPrint('🔄 РЕЖИМ ОБНОВЛЕНИЯ СУЩЕСТВУЮЩЕГО ТРЕНЕРА');
        debugPrint('   ID тренера для обновления: ${coach.id}');
        
        // Проверяем, изменился ли userId
        final userIdChanged = widget.coach?.userId != _selectedUserId?.id;
        if (userIdChanged) {
          debugPrint('');
          debugPrint('⚠️ ОБНАРУЖЕНО ИЗМЕНЕНИЕ userId:');
          debugPrint('   Было: ${widget.coach?.userId ?? "null"}');
          debugPrint('   Стало: ${_selectedUserId?.id ?? "null"}');
        }
        
        // ВАЖНО: Используем PUT с полными данными, так как сервер требует все обязательные поля
        // В JSON теперь отправляются оба поля: "user" и "user_id" для совместимости
        debugPrint('');
        debugPrint('📤 Отправка PUT запроса с полными данными');
        debugPrint('   Endpoint: PUT coaches/${coach.id}/');
        debugPrint('   Включаемые поля: все обязательные + user/user_id');
        final jsonToSend = coach.toJson();
        debugPrint('   JSON данные:');
        jsonToSend.forEach((key, value) {
          debugPrint('      "$key": ${value is String ? '"$value"' : value}');
        });
        
        savedCoach = await _coachService.updateCoach(coach.id, coach);
        debugPrint('');
        debugPrint('   ✅ PUT запрос выполнен успешно');
        debugPrint('   📊 Результат после PUT:');
        debugPrint('      - userId в ответе: ${savedCoach.userId ?? "null"}');
        debugPrint('      - Ожидалось: ${_selectedUserId?.id ?? "null"}');
        debugPrint('      - ФИО: ${savedCoach.coachFullName}');
        debugPrint('      - Команда: ${savedCoach.teamId}');
        
        // Финальная проверка - если userId все еще не совпадает
        if (savedCoach.userId != _selectedUserId?.id) {
          debugPrint('');
          debugPrint('⚠️ ВНИМАНИЕ: userId не совпадает после PUT запроса!');
          debugPrint('   Ожидалось: ${_selectedUserId?.id ?? "null"}');
          debugPrint('   Получено с сервера: ${savedCoach.userId ?? "null"}');
          debugPrint('');
          debugPrint('   🔍 Возможные причины:');
          debugPrint('      1. Сервер не принимает поле "user" или "user_id"');
          debugPrint('      2. Проблема с правами доступа (только админ может привязывать)');
          debugPrint('      3. Пользователь с таким ID не существует');
          debugPrint('      4. Сервер требует другой формат данных');
          
          // Попытка через PATCH с полными данными
          debugPrint('');
          debugPrint('🔄 ПОПЫТКА: PATCH запрос с полными данными');
          try {
            debugPrint('   Отправка PATCH coaches/${coach.id}/ с полными данными');
            final patchData = coach.toJson();
            savedCoach = await _coachService.patchCoach(coach.id, patchData);
            debugPrint('   ✅ PATCH запрос выполнен');
            debugPrint('   📊 userId после PATCH: ${savedCoach.userId ?? "null"}');
            if (savedCoach.userId == _selectedUserId?.id) {
              debugPrint('   ✅ userId успешно исправлен через PATCH!');
            } else {
              debugPrint('   ❌ userId все еще не совпадает после PATCH');
              debugPrint('   ⚠️ Проблема сохраняется - возможно, требуется проверка сервера');
            }
          } catch (e) {
            debugPrint('   ❌ Не удалось исправить userId через PATCH: $e');
            debugPrint('   ⚠️ Возможно, проблема на стороне сервера или с правами доступа');
          }
        } else {
          debugPrint('');
          debugPrint('   ✅ userId успешно обновлен и совпадает!');
        }
      }

      debugPrint('');
      debugPrint('🔄 ШАГ ФИНАЛЬНОЙ ПРОВЕРКИ: Загрузка тренера с сервера');
      debugPrint('   Цель: Получить актуальное состояние тренера после всех обновлений');
      debugPrint('   Endpoint: GET coaches/${savedCoach.id}/');
      try {
        final reloadedCoach = await _coachService.getCoach(savedCoach.id);
        savedCoach = reloadedCoach;
        debugPrint('   ✅ Тренер успешно загружен с сервера');
        debugPrint('   📊 Актуальные данные с сервера:');
        debugPrint('      - ID: ${savedCoach.id}');
        debugPrint('      - userId: ${savedCoach.userId ?? "не привязан"}');
        debugPrint('      - ФИО: ${savedCoach.coachFullName}');
        debugPrint('      - Команда: ${savedCoach.teamId}');
        debugPrint('      - Возраст: ${savedCoach.coachAge}');
        debugPrint('      - Пол: ${savedCoach.coachGender}');
        debugPrint('      - Телефон: ${savedCoach.coachNumberPhone ?? "не указан"}');
      } catch (e) {
        debugPrint('   ⚠️ Не удалось загрузить тренера для проверки: $e');
        debugPrint('   Будем использовать данные из предыдущего ответа');
      }

      if (mounted) {
        Navigator.pop(context);
        
        // Финальная проверка результата после загрузки с сервера
        final finalUserId = savedCoach.userId;
        final expectedUserId = _selectedUserId?.id;
        
        debugPrint('');
        debugPrint('📊 ИТОГОВАЯ ПРОВЕРКА РЕЗУЛЬТАТА:');
        debugPrint('   Тренер ID: ${savedCoach.id}');
        debugPrint('   userId на сервере: ${finalUserId ?? "не привязан"}');
        debugPrint('   Ожидаемый userId: ${expectedUserId ?? "не привязан"}');
        debugPrint('   Совпадение: ${finalUserId == expectedUserId ? "✅ ДА" : "❌ НЕТ"}');
        
        if (finalUserId != expectedUserId) {
          if (expectedUserId != null) {
            // Пытались привязать, но не получилось
            debugPrint('');
            debugPrint('⚠️ ВНИМАНИЕ: userId не сохранился на сервере!');
            debugPrint('   Причина: Возможно проблема с правами доступа или API сервера');
            debugPrint('   Рекомендация: Проверьте логи сервера и права пользователя');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text(
                  'Тренер обновлен, но привязка пользователя не сохранилась. Проверьте права доступа или попробуйте еще раз.',
                ),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Повторить',
                  textColor: Colors.white,
                  onPressed: () {
                    // Можно добавить повторную попытку
                  },
                ),
              ),
            );
          } else {
            // Отвязывали пользователя - это нормально
            debugPrint('   ✅ Пользователь успешно отвязан (это было ожидаемо)');
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Тренер обновлен'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } else {
          // Всё совпадает - успех!
          debugPrint('');
          debugPrint('✅ ВСЕ ДАННЫЕ УСПЕШНО СОХРАНЕНЫ И ПОДТВЕРЖДЕНЫ!');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.coach == null
                    ? 'Тренер создан${finalUserId != null ? " и привязан к пользователю" : ""}'
                    : 'Тренер обновлен${finalUserId != null ? " и привязан к пользователю" : ""}',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
        
        debugPrint('');
        debugPrint('🔄 Обновление списка тренеров...');
        // Вызываем обновление списка с небольшой задержкой для гарантии
        await Future.delayed(const Duration(milliseconds: 500));
        widget.onSaved();
        debugPrint('✅ Список тренеров обновлен');
      }
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('❌ КРИТИЧЕСКАЯ ОШИБКА при сохранении тренера:');
      debugPrint('   Ошибка: $e');
      debugPrint('   Тип ошибки: ${e.runtimeType}');
      debugPrint('   Stack trace:');
      debugPrint(stackTrace.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      debugPrint('');
      debugPrint('═══════════════════════════════════════════════════════════');
      debugPrint('🏁 ЗАВЕРШЕНИЕ ПРОЦЕССА ОБНОВЛЕНИЯ ДАННЫХ ТРЕНЕРА');
      debugPrint('═══════════════════════════════════════════════════════════');
      debugPrint('');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.coach == null ? 'Создать тренера' : 'Редактировать тренера'),
      content: _isLoading && _teams.isEmpty
          ? const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'ФИО',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Введите ФИО';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _ageController,
                      decoration: const InputDecoration(
                        labelText: 'Возраст',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Введите возраст';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Введите число';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text('Пол:'),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'М', label: Text('Мужской')),
                        ButtonSegment(value: 'Ж', label: Text('Женский')),
                      ],
                      selected: {_selectedGender},
                      onSelectionChanged: (Set<String> newSelection) {
                        setState(() => _selectedGender = newSelection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Телефон (опционально)',
                        border: OutlineInputBorder(),
                        hintText: '+7-900-123-45-67',
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Команда:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Тренер не может менять команду, только админ
                    DropdownButtonFormField<Team>(
                      value: _selectedTeam,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        // Показываем hint для тренеров
                        helperText: isCoach && !isAdmin
                            ? 'Команду может изменить только администратор'
                            : isAdmin
                                ? 'Выберите команду для тренера'
                                : null,
                      ),
                      items: _teams.map((team) {
                        return DropdownMenuItem(
                          value: team,
                          child: Text('${team.teamName} (${team.teamCity})'),
                        );
                      }).toList(),
                      // Тренер не может менять команду
                      onChanged: (isAdmin || widget.coach == null)
                          ? (value) {
                              setState(() => _selectedTeam = value);
                            }
                          : null, // null делает поле disabled
                      validator: (value) {
                        if (value == null) {
                          return 'Выберите команду';
                        }
                        return null;
                      },
                    ),
                    // Привязка к пользователю (только для админов) - в конце формы
                    if (isAdmin) ...[
                      const SizedBox(height: 16),
                      const Text('Привязать к пользователю (опционально):'),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<User>(
                        value: _selectedUserId,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          hintText: 'Выберите пользователя с ролью "Тренер"',
                          helperText: 'Привязка позволяет пользователю войти в систему и управлять командой',
                        ),
                        // Упрощенное отображение выбранного значения (одна строка)
                        selectedItemBuilder: (BuildContext context) {
                          return [
                            const Text(
                              'Не привязывать',
                              overflow: TextOverflow.ellipsis,
                            ),
                            ..._coachUsers.map((user) {
                              return Text(
                                user.username,
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              );
                            }),
                          ];
                        },
                        items: [
                          DropdownMenuItem<User>(
                            value: null,
                            child: SizedBox(
                              height: 48, // Фиксированная высота для предотвращения переполнения
                              child: const Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Не привязывать'),
                              ),
                            ),
                          ),
                          ..._coachUsers.map((user) {
                            return DropdownMenuItem<User>(
                              value: user,
                              child: SizedBox(
                                height: 48, // Фиксированная высота для предотвращения переполнения
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.username,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${user.firstName} ${user.lastName}'.trim(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedUserId = value);
                        },
                        isExpanded: true, // Растягиваем поле на всю ширину
                      ),
                    ],
                  ],
                ),
              ),
            ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _saveCoach,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.coach == null ? 'Создать' : 'Сохранить'),
        ),
      ],
    );
  }
}

