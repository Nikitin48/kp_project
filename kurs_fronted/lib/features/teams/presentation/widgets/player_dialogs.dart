import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/services/auth_service.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PlayerDialogs {
  // Диалог добавления игрока
  static Future<Player?> showAddPlayerDialog(
    BuildContext context,
    int teamId,
  ) async {
    return await showDialog<Player?>(
      context: context,
      builder: (context) => _AddPlayerDialog(teamId: teamId),
    );
  }

  // Диалог редактирования игрока
  static Future<Player?> showEditPlayerDialog(
    BuildContext context,
    Player player,
  ) async {
    return await showDialog<Player?>(
      context: context,
      builder: (context) => _EditPlayerDialog(player: player),
    );
  }

  // Диалог подтверждения удаления
  static Future<bool?> showDeletePlayerDialog(
    BuildContext context,
    String playerName,
  ) async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удаление игрока'),
        content: Text('Вы уверены, что хотите удалить игрока "$playerName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}

class _AddPlayerDialog extends StatefulWidget {
  final int teamId;

  const _AddPlayerDialog({required this.teamId});

  @override
  State<_AddPlayerDialog> createState() => _AddPlayerDialogState();
}

class _AddPlayerDialogState extends State<_AddPlayerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthDateController = TextEditingController();
  
  String _selectedGender = 'Мужской';
  DateTime? _selectedBirthDate;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    
    if (date != null) {
      setState(() {
        _selectedBirthDate = date;
        _birthDateController.text = '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
      });
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final player = Player(
        id: -1, // Временный ID
        teamId: widget.teamId,
        playerFullName: _nameController.text.trim(),
        playerAge: int.parse(_ageController.text),
        playerWeight: int.tryParse(_weightController.text),
        playerHeight: int.tryParse(_heightController.text),
        playerGender: _selectedGender,
        playerNumberPhone: _phoneController.text.trim(),
        playerDateOfBirth: _selectedBirthDate ?? DateTime.now(),
      );

      Navigator.of(context).pop(player);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Добавить игрока'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Полное имя
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Полное имя',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите имя игрока';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Возраст
                TextFormField(
                  controller: _ageController,
                  decoration: const InputDecoration(
                    labelText: 'Возраст',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Введите возраст';
                    }
                    final age = int.tryParse(value);
                    if (age == null || age < 12 || age > 50) {
                      return 'Возраст должен быть от 12 до 50 лет';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Пол
                DropdownButtonFormField<String>(
                  initialValue: _selectedGender,
                  decoration: const InputDecoration(
                    labelText: 'Пол',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Мужской', child: Text('Мужской')),
                    DropdownMenuItem(value: 'Женский', child: Text('Женский')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedGender = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Рост
                TextFormField(
                  controller: _heightController,
                  decoration: const InputDecoration(
                    labelText: 'Рост (см)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final height = int.tryParse(value);
                      if (height != null && (height < 120 || height > 250)) {
                        return 'Рост должен быть от 120 до 250 см';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Вес
                TextFormField(
                  controller: _weightController,
                  decoration: const InputDecoration(
                    labelText: 'Вес (кг)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly
                  ],
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final weight = int.tryParse(value);
                      if (weight != null && (weight < 30 || weight > 150)) {
                        return 'Вес должен быть от 30 до 150 кг';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Телефон
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Телефон *',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Пожалуйста, введите номер телефона';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Дата рождения
                TextFormField(
                  controller: _birthDateController,
                  decoration: const InputDecoration(
                    labelText: 'Дата рождения *',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  readOnly: true,
                  onTap: _selectDate,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Пожалуйста, выберите дату рождения';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Добавить'),
        ),
      ],
    );
  }
}

class _EditPlayerDialog extends StatefulWidget {
  final Player player;

  const _EditPlayerDialog({required this.player});

  @override
  State<_EditPlayerDialog> createState() => _EditPlayerDialogState();
}

class _EditPlayerDialogState extends State<_EditPlayerDialog> with PermissionMixin {
  final _formKey = GlobalKey<FormState>();
  final _authService = getIt<AuthService>();
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _weightController;
  late final TextEditingController _heightController;
  late final TextEditingController _phoneController;
  late final TextEditingController _birthDateController;
  
  late String _selectedGender;
  late DateTime _selectedBirthDate;
  List<User> _playerUsers = []; // Пользователи с ролью player
  User? _selectedUserId; // Выбранный пользователь для привязки
  bool _isLoadingUsers = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player.playerFullName);
    _ageController = TextEditingController(text: widget.player.playerAge.toString());
    _weightController = TextEditingController(text: widget.player.playerWeight?.toString() ?? '');
    _heightController = TextEditingController(text: widget.player.playerHeight?.toString() ?? '');
    _phoneController = TextEditingController(text: widget.player.playerNumberPhone);
    _selectedGender = widget.player.playerGender;
    _selectedBirthDate = widget.player.playerDateOfBirth;
    
    _birthDateController = TextEditingController(
      text: '${_selectedBirthDate.day.toString().padLeft(2, '0')}.${_selectedBirthDate.month.toString().padLeft(2, '0')}.${_selectedBirthDate.year}'
    );
    
    _loadPlayerUsers();
  }
  
  Future<void> _loadPlayerUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final allUsers = await _authService.getAllUsers();
      // Фильтруем только пользователей с ролью player
      final playerUsers = allUsers.where((u) => u.role == UserRole.player).toList();
      setState(() {
        _playerUsers = playerUsers;
        // Если редактируем игрока и у него есть userId, находим этого пользователя
        if (widget.player.userId != null) {
          try {
            final existingUser = playerUsers.firstWhere(
              (u) => u.id == widget.player.userId,
            );
            _selectedUserId = existingUser;
          } catch (_) {
            // Пользователь не найден, оставляем null
            _selectedUserId = null;
          }
        }
      });
    } catch (e) {
      debugPrint('Ошибка загрузки пользователей-игроков: $e');
    } finally {
      setState(() => _isLoadingUsers = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate,
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    
    if (date != null) {
      setState(() {
        _selectedBirthDate = date;
        _birthDateController.text = '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
      });
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final updatedPlayer = widget.player.copyWith(
        playerFullName: _nameController.text.trim(),
        playerAge: int.parse(_ageController.text),
        playerWeight: int.tryParse(_weightController.text),
        playerHeight: int.tryParse(_heightController.text),
        playerGender: _selectedGender,
        playerNumberPhone: _phoneController.text.trim(),
        playerDateOfBirth: _selectedBirthDate,
        userId: _selectedUserId?.id, // Сохраняем userId (может быть null)
      );

      Navigator.of(context).pop(updatedPlayer);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Редактировать игрока'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Полное имя
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Полное имя',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Введите имя игрока';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Возраст
                TextFormField(
                  controller: _ageController,
                  decoration: const InputDecoration(
                    labelText: 'Возраст',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Введите возраст';
                    }
                    final age = int.tryParse(value);
                    if (age == null || age < 12 || age > 50) {
                      return 'Возраст должен быть от 12 до 50 лет';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Пол
                DropdownButtonFormField<String>(
                  initialValue: _selectedGender,
                  decoration: const InputDecoration(
                    labelText: 'Пол',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Мужской', child: Text('Мужской')),
                    DropdownMenuItem(value: 'Женский', child: Text('Женский')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedGender = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),

                // Рост
                TextFormField(
                  controller: _heightController,
                  decoration: const InputDecoration(
                    labelText: 'Рост (см)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final height = int.tryParse(value);
                      if (height != null && (height < 120 || height > 250)) {
                        return 'Рост должен быть от 120 до 250 см';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Вес
                TextFormField(
                  controller: _weightController,
                  decoration: const InputDecoration(
                    labelText: 'Вес (кг)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly
                  ],
                  validator: (value) {
                    if (value != null && value.isNotEmpty) {
                      final weight = int.tryParse(value);
                      if (weight != null && (weight < 30 || weight > 150)) {
                        return 'Вес должен быть от 30 до 150 кг';
                      }
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Телефон
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Телефон *',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Пожалуйста, введите номер телефона';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Дата рождения
                TextFormField(
                  controller: _birthDateController,
                  decoration: const InputDecoration(
                    labelText: 'Дата рождения *',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  readOnly: true,
                  onTap: _selectDate,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Пожалуйста, выберите дату рождения';
                    }
                    return null;
                  },
                ),
                // Привязка к пользователю (только для админов)
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    if (state is! AuthAuthenticated || !state.user.isAdmin) {
                      return const SizedBox.shrink();
                    }
                    
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        const Text('Привязать к пользователю (опционально):'),
                        const SizedBox(height: 8),
                        _isLoadingUsers
                            ? const Center(child: CircularProgressIndicator())
                            : DropdownButtonFormField<User>(
                                value: _selectedUserId,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  hintText: 'Выберите пользователя с ролью "Игрок"',
                                  helperText: 'Привязка позволяет пользователю войти в систему',
                                ),
                                selectedItemBuilder: (BuildContext context) {
                                  return [
                                    const Text(
                                      'Не привязывать',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    ..._playerUsers.map((user) {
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
                                  ..._playerUsers.map((user) {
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
                                isExpanded: true,
                              ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
