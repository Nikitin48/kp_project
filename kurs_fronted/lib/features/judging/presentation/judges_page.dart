import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/services/judge_service.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/services/auth_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class JudgesPage extends StatefulWidget {
  const JudgesPage({super.key});

  @override
  State<JudgesPage> createState() => _JudgesPageState();
}

class _JudgesPageState extends State<JudgesPage> {
  final _judgeService = getIt<JudgeService>();
  final _searchController = TextEditingController();

  List<Judge> _judges = [];
  List<Judge> _filteredJudges = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadJudges();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadJudges() async {
    setState(() => _isLoading = true);
    try {
      debugPrint('🔄 Загрузка списка судей...');
      final judges = await _judgeService.getJudges();
      debugPrint('✅ Загружено судей: ${judges.length}');

      for (final judge in judges) {
        if (judge.userId != null) {
          debugPrint('   Судья ${judge.judgeFullName} (ID: ${judge.id}) привязан к userId: ${judge.userId}');
        }
      }

      setState(() {
        _judges = judges;
        _filteredJudges = judges;
      });
    } catch (e) {
      debugPrint('❌ Ошибка загрузки судей: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки судей: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _searchJudges(String query) {
    if (query.isEmpty) {
      setState(() => _filteredJudges = _judges);
    } else {
      setState(() {
        _filteredJudges = _judges
            .where(
              (judge) => judge.judgeFullName.toLowerCase().contains(query.toLowerCase()),
            )
            .toList();
      });
    }
  }

  Future<void> _deleteJudge(Judge judge) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить судью?'),
        content: Text('Удалить судью ${judge.judgeFullName}?'),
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
        await _judgeService.deleteJudge(judge.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Судья удален')),
          );
        }
        _loadJudges();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ошибка: $e')),
          );
        }
      }
    }
  }

  void _showJudgeDialog({Judge? judge}) {
    showDialog(
      context: context,
      builder: (context) => _JudgeDialog(
        judge: judge,
        onSaved: _loadJudges,
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Дата рождения не указана';
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Судьи'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadJudges,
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
                hintText: 'Поиск судьи...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchJudges('');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: _searchJudges,
            ),
          ),
          // Список судей
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredJudges.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.gavel,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'Судьи не найдены'
                                  : 'Нет судей',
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
                        itemCount: _filteredJudges.length,
                        itemBuilder: (context, index) {
                          final judge = _filteredJudges[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () {
                                final authState = context.read<AuthBloc>().state;
                                if (authState is AuthAuthenticated) {
                                  final user = authState.user;
                                  final isAdmin = user.isAdmin;
                                  final isJudge = user.isJudge;
                                  final canEdit = isAdmin || (isJudge && user.judgeId == judge.id);

                                  if (canEdit) {
                                    _showJudgeDialog(judge: judge);
                                  }
                                }
                              },
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Text(
                                    judge.judgeFullName.isNotEmpty
                                        ? judge.judgeFullName[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  judge.judgeFullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.cake,
                                          size: 14,
                                          color: Colors.grey[600],
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatDate(judge.judgeDateBirth),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    if (judge.judgeGender != null)
                                      Row(
                                        children: [
                                          Icon(
                                            (judge.judgeGender == 'М' || judge.judgeGender == 'Мужской')
                                                ? Icons.male
                                                : Icons.female,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            judge.judgeGender!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    if (judge.judgeNumberPhone != null) ...[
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
                                            judge.judgeNumberPhone!,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (judge.judgeExperience != null) ...[
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.workspace_premium,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Опыт: ${judge.judgeExperience} лет',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 2),
                                    Row(
                                      children: [
                                        if (judge.userId != null) ...[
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
                                ),
                                trailing: BlocBuilder<AuthBloc, AuthState>(
                                  builder: (context, state) {
                                    if (state is! AuthAuthenticated) {
                                      return const SizedBox.shrink();
                                    }

                                    final user = state.user;
                                    final isAdmin = user.isAdmin;
                                    final isJudge = user.isJudge;

                                    final canEdit = isAdmin || (isJudge && user.judgeId == judge.id);
                                    final canDelete = isAdmin;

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
                                          _showJudgeDialog(judge: judge);
                                        } else if (value == 'delete') {
                                          _deleteJudge(judge);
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
          onPressed: () => _showJudgeDialog(),
          icon: const Icon(Icons.add),
          label: const Text('Добавить судью'),
        ),
      ),
    );
  }
}

class _JudgeDialog extends StatefulWidget {
  final Judge? judge;
  final VoidCallback onSaved;

  const _JudgeDialog({this.judge, required this.onSaved});

  @override
  State<_JudgeDialog> createState() => _JudgeDialogState();
}

class _JudgeDialogState extends State<_JudgeDialog> with PermissionMixin {
  final _judgeService = getIt<JudgeService>();
  final _authService = getIt<AuthService>();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _birthDateController;
  late TextEditingController _phoneController;
  late TextEditingController _experienceController;

  String _selectedGender = 'М';
  DateTime? _selectedBirthDate;
  List<User> _judgeUsers = [];
  User? _selectedUserId;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.judge?.judgeFullName);
    _phoneController = TextEditingController(text: widget.judge?.judgeNumberPhone);
    _experienceController = TextEditingController(
      text: widget.judge?.judgeExperience?.toString() ?? '',
    );

    _selectedGender = widget.judge?.judgeGender ?? 'М';
    _selectedBirthDate = widget.judge?.judgeDateBirth;

    if (_selectedBirthDate != null) {
      _birthDateController = TextEditingController(
        text: '${_selectedBirthDate!.day.toString().padLeft(2, '0')}.${_selectedBirthDate!.month.toString().padLeft(2, '0')}.${_selectedBirthDate!.year}',
      );
    } else {
      _birthDateController = TextEditingController();
    }

    _loadJudgeUsers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _loadJudgeUsers() async {
    try {
      final allUsers = await _authService.getAllUsers();
      final judgeUsers = allUsers.where((u) => u.role == UserRole.judge).toList();
      setState(() {
        _judgeUsers = judgeUsers;
        if (widget.judge?.userId != null) {
          try {
            final existingUser = judgeUsers.firstWhere(
              (u) => u.id == widget.judge!.userId,
            );
            _selectedUserId = existingUser;
          } catch (_) {
            _selectedUserId = null;
          }
        }
      });
    } catch (e) {
      if (mounted) {
        debugPrint('Ошибка загрузки пользователей-судей: $e');
      }
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if (date != null) {
      setState(() {
        _selectedBirthDate = date;
        _birthDateController.text =
            '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
      });
    }
  }

  Future<void> _saveJudge() async {
    debugPrint('');
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('⚖️ НАЧАЛО ПРОЦЕССА ОБНОВЛЕНИЯ ДАННЫХ СУДЬИ');
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('');
    
    if (!_formKey.currentState!.validate()) {
      debugPrint('❌ Валидация формы не пройдена');
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Логируем исходные данные судьи
      debugPrint('');
      debugPrint('📋 ИСХОДНЫЕ ДАННЫЕ СУДЬИ:');
      debugPrint('   Режим: ${widget.judge == null ? "СОЗДАНИЕ НОВОГО" : "ОБНОВЛЕНИЕ СУЩЕСТВУЮЩЕГО"}');
      if (widget.judge != null) {
        debugPrint('   ID судьи: ${widget.judge!.id}');
        debugPrint('   Текущий userId: ${widget.judge!.userId ?? "не привязан"}');
        debugPrint('   Текущее ФИО: ${widget.judge!.judgeFullName}');
        debugPrint('   Текущая дата рождения: ${widget.judge!.judgeDateBirth}');
        debugPrint('   Текущий пол: ${widget.judge!.judgeGender}');
        debugPrint('   Текущий телефон: ${widget.judge!.judgeNumberPhone ?? "не указан"}');
        debugPrint('   Текущий опыт: ${widget.judge!.judgeExperience ?? "не указан"}');
      }
      debugPrint('');
      
      // Логируем новые данные из формы
      debugPrint('📝 НОВЫЕ ДАННЫЕ ИЗ ФОРМЫ:');
      debugPrint('   ФИО: ${_nameController.text}');
      debugPrint('   Дата рождения: $_selectedBirthDate');
      debugPrint('   Пол: $_selectedGender');
      debugPrint('   Телефон: ${_phoneController.text.isEmpty ? "не указан" : _phoneController.text}');
      debugPrint('   Опыт: ${_experienceController.text.isEmpty ? "не указан" : _experienceController.text}');
      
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
        debugPrint('   ⚠️ Пользователь НЕ выбран (судья будет без привязки)');
      }
      
      if (widget.judge != null) {
        final oldUserId = widget.judge!.userId;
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

      final judge = Judge(
        id: widget.judge?.id ?? 0,
        userId: _selectedUserId?.id, // Сохраняем userId (может быть null)
        judgeFullName: _nameController.text.trim(),
        judgeDateBirth: _selectedBirthDate,
        judgeGender: _selectedGender,
        judgeNumberPhone: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        judgeExperience: _experienceController.text.isNotEmpty
            ? int.tryParse(_experienceController.text)
            : null,
      );

      debugPrint('💾 ПОДГОТОВКА ДАННЫХ ДЛЯ ОТПРАВКИ НА СЕРВЕР:');
      final jsonData = judge.toJson();
      debugPrint('   Структура JSON:');
      jsonData.forEach((key, value) {
        debugPrint('      - $key: $value (${value.runtimeType})');
      });
      debugPrint('');

      Judge savedJudge;
      if (widget.judge == null) {
        debugPrint('🆕 РЕЖИМ СОЗДАНИЯ НОВОГО СУДЬИ');
        debugPrint('   Отправка POST запроса на judges/');
        try {
          savedJudge = await _judgeService.createJudge(judge);
          debugPrint('   ✅ Судья успешно создан на сервере');
          debugPrint('   📊 Ответ сервера:');
          debugPrint('      - ID созданного судьи: ${savedJudge.id}');
          debugPrint('      - userId после создания: ${savedJudge.userId ?? "не привязан"}');
          debugPrint('      - ФИО: ${savedJudge.judgeFullName}');
        } catch (e) {
          debugPrint('   ❌ ОШИБКА создания судьи: $e');
          rethrow;
        }
      } else {
        debugPrint('🔄 РЕЖИМ ОБНОВЛЕНИЯ СУЩЕСТВУЮЩЕГО СУДЬИ');
        debugPrint('   ID судьи для обновления: ${judge.id}');
        
        // Проверяем, изменился ли userId
        final userIdChanged = widget.judge?.userId != _selectedUserId?.id;
        if (userIdChanged) {
          debugPrint('');
          debugPrint('⚠️ ОБНАРУЖЕНО ИЗМЕНЕНИЕ userId:');
          debugPrint('   Было: ${widget.judge?.userId ?? "null"}');
          debugPrint('   Стало: ${_selectedUserId?.id ?? "null"}');
        }
        
        debugPrint('');
        debugPrint('📤 Отправка PUT запроса с полными данными');
        debugPrint('   Endpoint: PUT judges/${judge.id}/');
        final jsonToSend = judge.toJson();
        debugPrint('   JSON данные:');
        jsonToSend.forEach((key, value) {
          debugPrint('      "$key": ${value is String ? '"$value"' : value}');
        });
        
        savedJudge = await _judgeService.updateJudge(judge.id, judge);
        debugPrint('');
        debugPrint('   ✅ PUT запрос выполнен успешно');
        debugPrint('   📊 Результат после PUT:');
        debugPrint('      - userId в ответе: ${savedJudge.userId ?? "null"}');
        debugPrint('      - Ожидалось: ${_selectedUserId?.id ?? "null"}');
        debugPrint('      - ФИО: ${savedJudge.judgeFullName}');
        
        // Финальная проверка - если userId все еще не совпадает
        if (savedJudge.userId != _selectedUserId?.id) {
          debugPrint('');
          debugPrint('⚠️ ВНИМАНИЕ: userId не совпадает после PUT запроса!');
          debugPrint('   Ожидалось: ${_selectedUserId?.id ?? "null"}');
          debugPrint('   Получено с сервера: ${savedJudge.userId ?? "null"}');
          debugPrint('');
          debugPrint('   🔍 Возможные причины:');
          debugPrint('      1. Сервер не принимает поле "user_id"');
          debugPrint('      2. Проблема с правами доступа (только админ может привязывать)');
          debugPrint('      3. Пользователь с таким ID не существует');
          debugPrint('      4. Сервер требует другой формат данных');
          
          // Попытка повторного PUT с полными данными (как в тренерах)
          debugPrint('');
          debugPrint('🔄 ПОПЫТКА: Повторный PUT запрос с полными данными');
          try {
            debugPrint('   Отправка повторного PUT judges/${judge.id}/ с полными данными');
            // Перезагружаем судью с сервера, чтобы получить актуальные данные
            final currentJudge = await _judgeService.getJudge(judge.id);
            // Создаем обновленного судью с правильным userId
            final updatedJudge = Judge(
              id: currentJudge.id,
              userId: _selectedUserId?.id,
              judgeFullName: currentJudge.judgeFullName,
              judgeDateBirth: currentJudge.judgeDateBirth,
              judgeGender: currentJudge.judgeGender,
              judgeNumberPhone: currentJudge.judgeNumberPhone,
              judgeExperience: currentJudge.judgeExperience,
            );
            savedJudge = await _judgeService.updateJudge(judge.id, updatedJudge);
            debugPrint('   ✅ Повторный PUT запрос выполнен');
            debugPrint('   📊 userId после повторного PUT: ${savedJudge.userId ?? "null"}');
            if (savedJudge.userId == _selectedUserId?.id) {
              debugPrint('   ✅ userId успешно исправлен через повторный PUT!');
            } else {
              debugPrint('   ❌ userId все еще не совпадает после повторного PUT');
              debugPrint('   ⚠️ Проблема сохраняется - возможно, требуется проверка сервера');
            }
          } catch (e) {
            debugPrint('   ❌ Не удалось исправить userId через повторный PUT: $e');
            debugPrint('   ⚠️ Возможно, проблема на стороне сервера или с правами доступа');
          }
        } else {
          debugPrint('');
          debugPrint('   ✅ userId успешно обновлен и совпадает!');
        }
      }

      debugPrint('');
      debugPrint('🔄 ШАГ ФИНАЛЬНОЙ ПРОВЕРКИ: Загрузка судьи с сервера');
      debugPrint('   Цель: Получить актуальное состояние судьи после всех обновлений');
      debugPrint('   Endpoint: GET judges/${savedJudge.id}/');
      try {
        final reloadedJudge = await _judgeService.getJudge(savedJudge.id);
        savedJudge = reloadedJudge;
        debugPrint('   ✅ Судья успешно загружен с сервера');
        debugPrint('   📊 Актуальные данные с сервера:');
        debugPrint('      - ID: ${savedJudge.id}');
        debugPrint('      - userId: ${savedJudge.userId ?? "не привязан"}');
        debugPrint('      - ФИО: ${savedJudge.judgeFullName}');
        debugPrint('      - Дата рождения: ${savedJudge.judgeDateBirth}');
        debugPrint('      - Пол: ${savedJudge.judgeGender}');
        debugPrint('      - Телефон: ${savedJudge.judgeNumberPhone ?? "не указан"}');
        debugPrint('      - Опыт: ${savedJudge.judgeExperience ?? "не указан"}');
      } catch (e) {
        debugPrint('   ⚠️ Не удалось загрузить судью для проверки: $e');
        debugPrint('   Будем использовать данные из предыдущего ответа');
      }

      if (mounted) {
        Navigator.pop(context);
        
        // Финальная проверка результата после загрузки с сервера
        final finalUserId = savedJudge.userId;
        final expectedUserId = _selectedUserId?.id;
        
        debugPrint('');
        debugPrint('📊 ИТОГОВАЯ ПРОВЕРКА РЕЗУЛЬТАТА:');
        debugPrint('   Судья ID: ${savedJudge.id}');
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
                  'Судья обновлен, но привязка пользователя не сохранилась. Проверьте права доступа или попробуйте еще раз.',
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
                content: Text('Судья обновлен'),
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
                widget.judge == null
                    ? 'Судья создан${finalUserId != null ? " и привязан к пользователю" : ""}'
                    : 'Судья обновлен${finalUserId != null ? " и привязан к пользователю" : ""}',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
        
        debugPrint('');
        debugPrint('🔄 Обновление списка судей...');
        // Вызываем обновление списка с небольшой задержкой для гарантии
        await Future.delayed(const Duration(milliseconds: 500));
        widget.onSaved();
        debugPrint('✅ Список судей обновлен');
      }
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('❌ КРИТИЧЕСКАЯ ОШИБКА при сохранении судьи:');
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
      debugPrint('🏁 ЗАВЕРШЕНИЕ ПРОЦЕССА ОБНОВЛЕНИЯ ДАННЫХ СУДЬИ');
      debugPrint('═══════════════════════════════════════════════════════════');
      debugPrint('');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.judge == null ? 'Создать судью' : 'Редактировать судью'),
      content: _isLoading && _judgeUsers.isEmpty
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
                      controller: _birthDateController,
                      decoration: const InputDecoration(
                        labelText: 'Дата рождения',
                        border: OutlineInputBorder(),
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      readOnly: true,
                      onTap: _selectDate,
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
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _experienceController,
                      decoration: const InputDecoration(
                        labelText: 'Опыт работы (лет, опционально)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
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
                          hintText: 'Выберите пользователя с ролью "Судья"',
                          helperText:
                              'Привязка позволяет пользователю войти в систему как судья',
                        ),
                        selectedItemBuilder: (BuildContext context) {
                          return [
                            const Text(
                              'Не привязывать',
                              overflow: TextOverflow.ellipsis,
                            ),
                            ..._judgeUsers.map((user) {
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
                              height: 48,
                              child: const Align(
                                alignment: Alignment.centerLeft,
                                child: Text('Не привязывать'),
                              ),
                            ),
                          ),
                          ..._judgeUsers.map((user) {
                            return DropdownMenuItem<User>(
                              value: user,
                              child: SizedBox(
                                height: 48,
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
                                      user.fullName,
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
                        isExpanded: true,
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
          onPressed: _isLoading ? null : _saveJudge,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.judge == null ? 'Создать' : 'Сохранить'),
        ),
      ],
    );
  }
}


