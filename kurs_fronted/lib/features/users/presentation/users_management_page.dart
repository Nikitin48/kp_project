import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/services/auth_service.dart';
import 'package:basketmanager/core/services/team_service.dart';
import 'package:basketmanager/core/services/coach_service.dart';
import 'package:basketmanager/core/services/player_service.dart';
import 'package:basketmanager/core/services/judge_service.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';

@RoutePage()
class UsersManagementPage extends StatefulWidget {
  const UsersManagementPage({super.key});

  @override
  State<UsersManagementPage> createState() => _UsersManagementPageState();
}

class _UsersManagementPageState extends State<UsersManagementPage> {
  final _authService = getIt<AuthService>();
  final _teamService = getIt<TeamService>();

  List<User> _users = [];
  List<Team> _teams = [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _authService.getAllUsers(),
        _teamService.getTeams(),
      ]);

      setState(() {
        _users = results[0] as List<User>;
        _teams = results[1] as List<Team>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _showCreateUserDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateUserDialog(
        teams: _teams,
        onUserCreated: _loadData,
      ),
    );
  }

  void _showChangeRoleDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => _ChangeRoleDialog(
        user: user,
        onRoleChanged: _loadData,
      ),
    );
  }

  void _showCreateProfileDialog(User user) {
    showDialog(
      context: context,
      builder: (context) => _CreateProfileDialog(
        user: user,
        teams: _teams,
        onProfileCreated: _loadData,
      ),
    );
  }

  String _getRoleDisplayName(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'Администратор';
      case UserRole.coach:
        return 'Тренер';
      case UserRole.player:
        return 'Игрок';
      case UserRole.judge:
        return 'Судья';
    }
  }

  Color _getRoleColor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Colors.red;
      case UserRole.coach:
        return Colors.blue;
      case UserRole.player:
        return Colors.green;
      case UserRole.judge:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Управление пользователями'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ошибка загрузки',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.red[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : _users.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Пользователи не найдены',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _users.length,
                      itemBuilder: (context, index) {
                        final user = _users[index];
                        return _buildUserCard(user);
                      },
                    ),
      floatingActionButton: RoleBasedWidget(
        allowedRoles: [UserRole.admin],
        child: FloatingActionButton.extended(
          onPressed: _showCreateUserDialog,
          icon: const Icon(Icons.person_add),
          label: const Text('Создать пользователя'),
        ),
      ),
    );
  }

  Widget _buildUserCard(User user) {
    final hasProfile = _hasProfile(user);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок с именем и ролью
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: _getRoleColor(user.role).withValues(alpha: 0.1),
                  child: Icon(
                    _getRoleIcon(user.role),
                    color: _getRoleColor(user.role),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.username,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getRoleColor(user.role).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _getRoleDisplayName(user.role),
                          style: TextStyle(
                            color: _getRoleColor(user.role),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'change_role':
                        _showChangeRoleDialog(user);
                        break;
                      case 'create_profile':
                        _showCreateProfileDialog(user);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'change_role',
                      child: Row(
                        children: [
                          Icon(Icons.swap_horiz, size: 18),
                          SizedBox(width: 8),
                          Text('Изменить роль'),
                        ],
                      ),
                    ),
                    if (!hasProfile)
                      const PopupMenuItem(
                        value: 'create_profile',
                        child: Row(
                          children: [
                            Icon(Icons.person_add, size: 18),
                            SizedBox(width: 8),
                            Text('Создать профиль'),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            
            // Дополнительная информация
            if (user.email.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.email,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    user.email,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
            
            if (user.firstName.isNotEmpty || user.lastName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${user.firstName} ${user.lastName}'.trim(),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ],
            
            // Статус профиля
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: hasProfile 
                    ? Colors.green.withValues(alpha: 0.1)
                    : Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: hasProfile 
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.orange.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    hasProfile ? Icons.check_circle : Icons.warning,
                    size: 16,
                    color: hasProfile ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hasProfile 
                          ? 'Профиль создан'
                          : 'Профиль не создан',
                      style: TextStyle(
                        color: hasProfile ? Colors.green : Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  // Явная кнопка создания профиля (если профиль не создан)
                  if (!hasProfile && user.role != UserRole.admin)
                    TextButton.icon(
                      onPressed: () => _showCreateProfileDialog(user),
                      icon: const Icon(Icons.person_add, size: 16),
                      label: const Text('Создать профиль'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _hasProfile(User user) {
    switch (user.role) {
      case UserRole.coach:
        return user.coachProfile != null;
      case UserRole.player:
        return user.playerProfile != null;
      case UserRole.judge:
        return user.judgeProfile != null;
      case UserRole.admin:
        return true; // Админы не нуждаются в профиле
    }
  }

  IconData _getRoleIcon(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return Icons.admin_panel_settings;
      case UserRole.coach:
        return Icons.sports;
      case UserRole.player:
        return Icons.person;
      case UserRole.judge:
        return Icons.gavel;
    }
  }
}

class _CreateUserDialog extends StatefulWidget {
  final List<Team> teams;
  final VoidCallback onUserCreated;

  const _CreateUserDialog({
    required this.teams,
    required this.onUserCreated,
  });

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _authService = getIt<AuthService>();

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();

  UserRole _selectedRole = UserRole.player;
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final registerResponse = await _authService.register(
        username: _usernameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        passwordConfirm: _passwordConfirmController.text,
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        role: _selectedRole.name,
      );

      // Добавляем созданного пользователя в кэш
      AuthService.addUserToCache(registerResponse.user);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Пользователь создан успешно'),
            backgroundColor: Colors.green,
          ),
        );
        widget.onUserCreated();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Создать пользователя',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              
              // Роль
              DropdownButtonFormField<UserRole>(
                value: _selectedRole,
                decoration: const InputDecoration(
                  labelText: 'Роль',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: UserRole.admin, child: Text('Администратор')),
                  DropdownMenuItem(value: UserRole.coach, child: Text('Тренер')),
                  DropdownMenuItem(value: UserRole.player, child: Text('Игрок')),
                  DropdownMenuItem(value: UserRole.judge, child: Text('Судья')),
                ],
                onChanged: (value) {
                  setState(() => _selectedRole = value!);
                },
              ),
              const SizedBox(height: 16),
              
              // Username
              TextFormField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Имя пользователя',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите имя пользователя';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Email
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите email';
                  }
                  if (!value.contains('@')) {
                    return 'Введите корректный email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Имя и фамилия
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(
                        labelText: 'Имя',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(
                        labelText: 'Фамилия',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Пароль
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите пароль';
                  }
                  if (value.length < 6) {
                    return 'Пароль должен содержать минимум 6 символов';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Подтверждение пароля
              TextFormField(
                controller: _passwordConfirmController,
                decoration: const InputDecoration(
                  labelText: 'Подтверждение пароля',
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Подтвердите пароль';
                  }
                  if (value != _passwordController.text) {
                    return 'Пароли не совпадают';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              
              // Кнопки
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Отмена'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _createUser,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Создать'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChangeRoleDialog extends StatefulWidget {
  final User user;
  final VoidCallback onRoleChanged;

  const _ChangeRoleDialog({
    required this.user,
    required this.onRoleChanged,
  });

  @override
  State<_ChangeRoleDialog> createState() => _ChangeRoleDialogState();
}

class _ChangeRoleDialogState extends State<_ChangeRoleDialog> {
  final _authService = getIt<AuthService>();
  
  late UserRole _selectedRole;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.user.role;
  }

  Future<void> _changeRole() async {
    if (_selectedRole == widget.user.role) {
      Navigator.pop(context);
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _authService.changeUserRole(widget.user.id, _selectedRole.name);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Роль пользователя ${widget.user.username} изменена на ${_getRoleDisplayName(_selectedRole)}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        widget.onRoleChanged();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getRoleDisplayName(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return 'Администратор';
      case UserRole.coach:
        return 'Тренер';
      case UserRole.player:
        return 'Игрок';
      case UserRole.judge:
        return 'Судья';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Изменить роль: ${widget.user.username}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Текущая роль: ${_getRoleDisplayName(widget.user.role)}'),
          const SizedBox(height: 16),
          DropdownButtonFormField<UserRole>(
            value: _selectedRole,
            decoration: const InputDecoration(
              labelText: 'Новая роль',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: UserRole.admin, child: Text('Администратор')),
              DropdownMenuItem(value: UserRole.coach, child: Text('Тренер')),
              DropdownMenuItem(value: UserRole.player, child: Text('Игрок')),
              DropdownMenuItem(value: UserRole.judge, child: Text('Судья')),
            ],
            onChanged: (value) {
              setState(() => _selectedRole = value!);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _changeRole,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Изменить'),
        ),
      ],
    );
  }
}

class _CreateProfileDialog extends StatefulWidget {
  final User user;
  final List<Team> teams;
  final VoidCallback onProfileCreated;

  const _CreateProfileDialog({
    required this.user,
    required this.teams,
    required this.onProfileCreated,
  });

  @override
  State<_CreateProfileDialog> createState() => _CreateProfileDialogState();
}

class _CreateProfileDialogState extends State<_CreateProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  final _coachService = getIt<CoachService>();
  final _playerService = getIt<PlayerService>();
  final _judgeService = getIt<JudgeService>();

  final _fullNameController = TextEditingController();
  final _ageController = TextEditingController();
  final _phoneController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _experienceController = TextEditingController();

  Team? _selectedTeam;
  String _selectedGender = 'М';
  DateTime? _selectedDateOfBirth;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fullNameController.text = '${widget.user.firstName} ${widget.user.lastName}'.trim();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  Future<void> _createProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      switch (widget.user.role) {
        case UserRole.coach:
          if (_selectedTeam == null) {
            throw Exception('Выберите команду');
          }
          final coach = Coach(
            id: 0, // Будет присвоен сервером
            userId: widget.user.id,
            teamId: _selectedTeam!.id,
            coachFullName: _fullNameController.text,
            coachAge: int.parse(_ageController.text),
            coachGender: _selectedGender,
            coachNumberPhone: _phoneController.text,
          );
          await _coachService.createCoach(coach);
          break;
          
        case UserRole.player:
          if (_selectedTeam == null) {
            throw Exception('Выберите команду');
          }
          if (_selectedDateOfBirth == null) {
            throw Exception('Выберите дату рождения');
          }
          final player = Player(
            id: 0, // Будет присвоен сервером
            userId: widget.user.id,
            teamId: _selectedTeam!.id,
            playerFullName: _fullNameController.text,
            playerAge: int.parse(_ageController.text),
            playerWeight: int.parse(_weightController.text),
            playerHeight: int.parse(_heightController.text),
            playerGender: _selectedGender,
            playerNumberPhone: _phoneController.text,
            playerDateOfBirth: _selectedDateOfBirth!,
          );
          await _playerService.createPlayer(player);
          break;
          
        case UserRole.judge:
          if (_selectedDateOfBirth == null) {
            throw Exception('Выберите дату рождения');
          }
          final judge = Judge(
            id: 0, // Будет присвоен сервером
            userId: widget.user.id,
            judgeFullName: _fullNameController.text,
            judgeDateBirth: _selectedDateOfBirth!,
            judgeGender: _selectedGender,
            judgeNumberPhone: _phoneController.text,
            judgeExperience: int.parse(_experienceController.text),
          );
          await _judgeService.createJudge(judge);
          break;
        case UserRole.admin:
          // Админы не нуждаются в профиле
          break;
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Профиль создан успешно'),
            backgroundColor: Colors.green,
          ),
        );
        widget.onProfileCreated();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Создать профиль: ${widget.user.username}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              
              // Полное имя
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: 'Полное имя',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите полное имя';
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
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите возраст';
                  }
                  final age = int.tryParse(value);
                  if (age == null || age < 1 || age > 100) {
                    return 'Введите корректный возраст';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Пол
              DropdownButtonFormField<String>(
                value: _selectedGender,
                decoration: const InputDecoration(
                  labelText: 'Пол',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'М', child: Text('Мужской')),
                  DropdownMenuItem(value: 'Ж', child: Text('Женский')),
                ],
                onChanged: (value) {
                  setState(() => _selectedGender = value!);
                },
              ),
              const SizedBox(height: 16),
              
              // Телефон
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Телефон',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите номер телефона';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              // Команда (для тренера и игрока)
              if (widget.user.role == UserRole.coach || widget.user.role == UserRole.player) ...[
                DropdownButtonFormField<Team>(
                  value: _selectedTeam,
                  decoration: const InputDecoration(
                    labelText: 'Команда',
                    border: OutlineInputBorder(),
                  ),
                  items: widget.teams.map((team) {
                    return DropdownMenuItem(
                      value: team,
                      child: Text(team.teamName),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => _selectedTeam = value);
                  },
                  validator: (value) {
                    if (value == null) {
                      return 'Выберите команду';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],
              
              // Вес и рост (для игрока)
              if (widget.user.role == UserRole.player) ...[
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: 'Вес (кг)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите вес';
                          }
                          final weight = int.tryParse(value);
                          if (weight == null || weight < 30 || weight > 200) {
                            return 'Введите корректный вес';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _heightController,
                        decoration: const InputDecoration(
                          labelText: 'Рост (см)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Введите рост';
                          }
                          final height = int.tryParse(value);
                          if (height == null || height < 100 || height > 250) {
                            return 'Введите корректный рост';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
              
              // Опыт (для судьи)
              if (widget.user.role == UserRole.judge) ...[
                TextFormField(
                  controller: _experienceController,
                  decoration: const InputDecoration(
                    labelText: 'Опыт судейства (лет)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Введите опыт судейства';
                    }
                    final experience = int.tryParse(value);
                    if (experience == null || experience < 0 || experience > 50) {
                      return 'Введите корректный опыт';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],
              
              // Дата рождения (для игрока и судьи)
              if (widget.user.role == UserRole.player || widget.user.role == UserRole.judge) ...[
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDateOfBirth ?? DateTime.now().subtract(const Duration(days: 365 * 20)),
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() => _selectedDateOfBirth = date);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today),
                        const SizedBox(width: 12),
                        Text(
                          _selectedDateOfBirth != null
                              ? '${_selectedDateOfBirth!.day}.${_selectedDateOfBirth!.month}.${_selectedDateOfBirth!.year}'
                              : 'Выберите дату рождения',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              
              // Кнопки
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Отмена'),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _createProfile,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Создать'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
