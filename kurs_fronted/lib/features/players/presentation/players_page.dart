import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/services/player_service.dart';
import 'package:basketmanager/core/services/team_service.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/core/services/auth_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class PlayersPage extends StatefulWidget {
  const PlayersPage({super.key});

  @override
  State<PlayersPage> createState() => _PlayersPageState();
}

class _PlayersPageState extends State<PlayersPage> {
  final _playerService = getIt<PlayerService>();
  final _teamService = getIt<TeamService>();
  final _searchController = TextEditingController();

  List<Player> _players = [];
  List<Player> _filteredPlayers = [];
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
    _loadPlayers();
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

  Future<void> _loadPlayers() async {
    setState(() => _isLoading = true);
    try {
      debugPrint('🔄 Загрузка списка игроков...');
      
      List<Player> players;
      // Если есть фильтры, используем filtered endpoint
      if (_sortBy != null || _selectedTeamId != null) {
        players = await _playerService.getFilteredPlayers(
          teamId: _selectedTeamId,
          sortBy: _sortBy,
          order: _order ?? 'asc',
        );
      } else {
        players = await _playerService.getPlayers();
      }
      
      debugPrint('✅ Загружено игроков: ${players.length}');
      
      // Проверяем userId у каждого игрока
      for (final player in players) {
        if (player.userId != null) {
          debugPrint('   Игрок ${player.playerFullName} (ID: ${player.id}) привязан к userId: ${player.userId}');
        }
      }
      
      setState(() {
        _players = players;
        _filteredPlayers = players;
      });
    } catch (e) {
      debugPrint('❌ Ошибка загрузки игроков: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки игроков: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _loadPlayers();
  }

  void _resetFilters() {
    setState(() {
      _sortBy = null;
      _order = null;
      _selectedTeamId = null;
    });
    _loadPlayers();
  }

  void _searchPlayers(String query) {
    if (query.isEmpty) {
      setState(() => _filteredPlayers = _players);
    } else {
      setState(() {
        _filteredPlayers = _players
            .where((player) =>
                player.playerFullName.toLowerCase().contains(query.toLowerCase()))
            .toList();
      });
    }
  }

  Future<void> _deletePlayer(Player player) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить игрока?'),
        content: Text('Удалить игрока ${player.playerFullName}?'),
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
        await _playerService.deletePlayer(player.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Игрок удален')),
        );
        _loadPlayers();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  void _showPlayerDialog({Player? player}) {
    showDialog(
      context: context,
      builder: (context) => _PlayerDialog(
        player: player,
        onSaved: _loadPlayers,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Игроки'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPlayers,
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
                hintText: 'Поиск игрока...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _searchPlayers('');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: _searchPlayers,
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
          // Список игроков
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredPlayers.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.sports_basketball,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchController.text.isNotEmpty
                                  ? 'Игроки не найдены'
                                  : 'Нет игроков',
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
                        itemCount: _filteredPlayers.length,
                        itemBuilder: (context, index) {
                          final player = _filteredPlayers[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () {
                                // При клике на карточку показываем меню для админов
                                final authState = context.read<AuthBloc>().state;
                                if (authState is AuthAuthenticated) {
                                  final user = authState.user;
                                  final isAdmin = user.isAdmin;
                                  
                                  if (isAdmin) {
                                    _showPlayerDialog(player: player);
                                  }
                                }
                              },
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Text(
                                    player.playerFullName[0].toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  player.playerFullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: FutureBuilder<Team>(
                                  future: _teamService.getTeam(player.teamId),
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
                                                '${player.playerAge} лет',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Icon(
                                                player.playerGender == 'Мужской' || player.playerGender == 'М'
                                                    ? Icons.male
                                                    : Icons.female,
                                                size: 14,
                                                color: Colors.grey[600],
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                player.playerGender == 'Мужской' || player.playerGender == 'М'
                                                    ? 'М'
                                                    : 'Ж',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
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
                                                player.playerNumberPhone,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                          // Индикатор привязки пользователя
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              if (player.userId != null) ...[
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
                                    
                                    // Удалять может только админ
                                    final canDelete = isAdmin;
                                    // Редактировать может только админ
                                    final canEdit = isAdmin;
                                    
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
                                          _showPlayerDialog(player: player);
                                        } else if (value == 'delete') {
                                          _deletePlayer(player);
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
          onPressed: () => _showPlayerDialog(),
          icon: const Icon(Icons.add),
          label: const Text('Добавить игрока'),
        ),
      ),
    );
  }
}

class _PlayerDialog extends StatefulWidget {
  final Player? player;
  final VoidCallback onSaved;

  const _PlayerDialog({this.player, required this.onSaved});

  @override
  State<_PlayerDialog> createState() => _PlayerDialogState();
}

class _PlayerDialogState extends State<_PlayerDialog> with PermissionMixin {
  final _playerService = getIt<PlayerService>();
  final _teamService = getIt<TeamService>();
  final _authService = getIt<AuthService>();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _weightController;
  late TextEditingController _heightController;
  late TextEditingController _phoneController;
  late TextEditingController _birthDateController;

  Team? _selectedTeam;
  String _selectedGender = 'Мужской';
  DateTime? _selectedBirthDate;
  List<Team> _teams = [];
  List<User> _playerUsers = []; // Пользователи с ролью player
  User? _selectedUserId; // Выбранный пользователь для привязки
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player?.playerFullName);
    _ageController = TextEditingController(text: widget.player?.playerAge.toString());
    _weightController = TextEditingController(text: widget.player?.playerWeight?.toString() ?? '');
    _heightController = TextEditingController(text: widget.player?.playerHeight?.toString() ?? '');
    _phoneController = TextEditingController(text: widget.player?.playerNumberPhone);
    _selectedGender = widget.player?.playerGender ?? 'Мужской';
    _selectedBirthDate = widget.player?.playerDateOfBirth;
    
    if (_selectedBirthDate != null) {
      _birthDateController = TextEditingController(
        text: '${_selectedBirthDate!.day.toString().padLeft(2, '0')}.${_selectedBirthDate!.month.toString().padLeft(2, '0')}.${_selectedBirthDate!.year}'
      );
    } else {
      _birthDateController = TextEditingController();
    }
    
    _loadTeams();
    _loadPlayerUsers();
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

  Future<void> _loadTeams() async {
    try {
      final teams = await _teamService.getTeams();
      setState(() {
        _teams = teams;
        if (widget.player != null) {
          _selectedTeam = teams.firstWhere(
            (t) => t.id == widget.player!.teamId,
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

  Future<void> _loadPlayerUsers() async {
    try {
      final allUsers = await _authService.getAllUsers();
      // Фильтруем только пользователей с ролью player
      final playerUsers = allUsers.where((u) => u.role == UserRole.player).toList();
      setState(() {
        _playerUsers = playerUsers;
        // Если редактируем игрока и у него есть userId, находим этого пользователя
        if (widget.player?.userId != null) {
          try {
            final existingUser = playerUsers.firstWhere(
              (u) => u.id == widget.player!.userId,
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
        debugPrint('Ошибка загрузки пользователей-игроков: $e');
      }
    }
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now().subtract(const Duration(days: 365 * 18)),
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

  Future<void> _savePlayer() async {
    debugPrint('');
    debugPrint('═══════════════════════════════════════════════════════════');
    debugPrint('🏀 НАЧАЛО ПРОЦЕССА ОБНОВЛЕНИЯ ДАННЫХ ИГРОКА');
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
    if (_selectedBirthDate == null) {
      debugPrint('❌ Дата рождения не выбрана');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите дату рождения')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      // Логируем исходные данные игрока
      debugPrint('');
      debugPrint('📋 ИСХОДНЫЕ ДАННЫЕ ИГРОКА:');
      debugPrint('   Режим: ${widget.player == null ? "СОЗДАНИЕ НОВОГО" : "ОБНОВЛЕНИЕ СУЩЕСТВУЮЩЕГО"}');
      if (widget.player != null) {
        debugPrint('   ID игрока: ${widget.player!.id}');
        debugPrint('   Текущий userId: ${widget.player!.userId ?? "не привязан"}');
        debugPrint('   Текущая команда: ${widget.player!.teamId}');
        debugPrint('   Текущее ФИО: ${widget.player!.playerFullName}');
      }
      debugPrint('');
      
      // Логируем информацию о привязке к пользователю
      debugPrint('👤 ИНФОРМАЦИЯ О ПРИВЯЗКЕ К ПОЛЬЗОВАТЕЛЮ:');
      if (_selectedUserId != null) {
        debugPrint('   ✅ Пользователь выбран для привязки:');
        debugPrint('      - userId: ${_selectedUserId!.id}');
        debugPrint('      - username: ${_selectedUserId!.username}');
        debugPrint('      - ФИО: ${_selectedUserId!.firstName} ${_selectedUserId!.lastName}');
        debugPrint('      - Роль: ${_selectedUserId!.role.name} (${_selectedUserId!.role.displayName})');
      } else {
        debugPrint('   ⚠️ Пользователь НЕ выбран (игрок будет без привязки)');
      }
      
      if (widget.player != null) {
        final oldUserId = widget.player!.userId;
        final newUserId = _selectedUserId?.id;
        if (oldUserId != newUserId) {
          debugPrint('');
          debugPrint('🔄 ОБНАРУЖЕНО ИЗМЕНЕНИЕ ПРИВЯЗКИ К ПОЛЬЗОВАТЕЛЮ:');
          debugPrint('   Было: ${oldUserId ?? "не привязан"}');
          debugPrint('   Стало: ${newUserId ?? "не привязан"}');
        }
      }
      debugPrint('');

      final player = Player(
        id: widget.player?.id ?? 0,
        userId: _selectedUserId?.id, // Сохраняем userId (может быть null)
        teamId: _selectedTeam!.id,
        playerFullName: _nameController.text.trim(),
        playerAge: int.parse(_ageController.text),
        playerWeight: _weightController.text.isNotEmpty ? int.tryParse(_weightController.text) : null,
        playerHeight: _heightController.text.isNotEmpty ? int.tryParse(_heightController.text) : null,
        playerGender: _selectedGender,
        playerNumberPhone: _phoneController.text.trim(),
        playerDateOfBirth: _selectedBirthDate!,
      );

      debugPrint('💾 ПОДГОТОВКА ДАННЫХ ДЛЯ ОТПРАВКИ НА СЕРВЕР:');
      final jsonData = player.toJson();
      debugPrint('   Структура JSON:');
      jsonData.forEach((key, value) {
        debugPrint('      - $key: $value (${value.runtimeType})');
      });
      debugPrint('');

      Player savedPlayer;
      if (widget.player == null) {
        debugPrint('🆕 РЕЖИМ СОЗДАНИЯ НОВОГО ИГРОКА');
        debugPrint('   Отправка POST запроса на players/');
        try {
          savedPlayer = await _playerService.createPlayer(player);
          debugPrint('   ✅ Игрок успешно создан на сервере');
          debugPrint('   📊 Ответ сервера:');
          debugPrint('      - ID созданного игрока: ${savedPlayer.id}');
          debugPrint('      - userId после создания: ${savedPlayer.userId ?? "не привязан"}');
        } catch (e) {
          debugPrint('   ❌ ОШИБКА создания игрока: $e');
          rethrow;
        }
      } else {
        debugPrint('🔄 РЕЖИМ ОБНОВЛЕНИЯ СУЩЕСТВУЮЩЕГО ИГРОКА');
        debugPrint('   ID игрока для обновления: ${player.id}');
        
        debugPrint('');
        debugPrint('📤 Отправка PUT запроса с полными данными');
        debugPrint('   Endpoint: PUT players/${player.id}/');
        final jsonToSend = player.toJson();
        debugPrint('   JSON данные:');
        jsonToSend.forEach((key, value) {
          debugPrint('      "$key": ${value is String ? '"$value"' : value}');
        });
        
        savedPlayer = await _playerService.updatePlayer(player);
        debugPrint('');
        debugPrint('   ✅ PUT запрос выполнен успешно');
        debugPrint('   📊 Результат после PUT:');
        debugPrint('      - userId в ответе: ${savedPlayer.userId ?? "null"}');
        debugPrint('      - Ожидалось: ${_selectedUserId?.id ?? "null"}');
        
        // Финальная проверка - если userId все еще не совпадает
        if (savedPlayer.userId != _selectedUserId?.id) {
          debugPrint('');
          debugPrint('⚠️ ВНИМАНИЕ: userId не совпадает после PUT запроса!');
          debugPrint('   Ожидалось: ${_selectedUserId?.id ?? "null"}');
          debugPrint('   Получено с сервера: ${savedPlayer.userId ?? "null"}');
          
          // Попытка повторного PUT с полными данными (как в тренерах)
          debugPrint('');
          debugPrint('🔄 ПОПЫТКА: Повторный PUT запрос с полными данными');
          try {
            debugPrint('   Отправка повторного PUT players/${player.id}/ с полными данными');
            // Перезагружаем игрока с сервера, чтобы получить актуальные данные
            final currentPlayer = await _playerService.getPlayer(player.id);
            // Создаем обновленного игрока с правильным userId
            final updatedPlayer = Player(
              id: currentPlayer.id,
              userId: _selectedUserId?.id,
              teamId: currentPlayer.teamId,
              playerFullName: currentPlayer.playerFullName,
              playerAge: currentPlayer.playerAge,
              playerWeight: currentPlayer.playerWeight,
              playerHeight: currentPlayer.playerHeight,
              playerGender: currentPlayer.playerGender,
              playerNumberPhone: currentPlayer.playerNumberPhone,
              playerDateOfBirth: currentPlayer.playerDateOfBirth,
            );
            savedPlayer = await _playerService.updatePlayer(updatedPlayer);
            debugPrint('   ✅ Повторный PUT запрос выполнен');
            debugPrint('   📊 userId после повторного PUT: ${savedPlayer.userId ?? "null"}');
            if (savedPlayer.userId == _selectedUserId?.id) {
              debugPrint('   ✅ userId успешно исправлен через повторный PUT!');
            } else {
              debugPrint('   ❌ userId все еще не совпадает после повторного PUT');
            }
          } catch (e) {
            debugPrint('   ❌ Не удалось исправить userId через повторный PUT: $e');
          }
        } else {
          debugPrint('');
          debugPrint('   ✅ userId успешно обновлен и совпадает!');
        }
      }

      debugPrint('');
      debugPrint('🔄 ШАГ ФИНАЛЬНОЙ ПРОВЕРКИ: Загрузка игрока с сервера');
      debugPrint('   Endpoint: GET players/${savedPlayer.id}/');
      try {
        final reloadedPlayer = await _playerService.getPlayer(savedPlayer.id);
        savedPlayer = reloadedPlayer;
        debugPrint('   ✅ Игрок успешно загружен с сервера');
        debugPrint('   📊 Актуальные данные с сервера:');
        debugPrint('      - ID: ${savedPlayer.id}');
        debugPrint('      - userId: ${savedPlayer.userId ?? "не привязан"}');
        debugPrint('      - ФИО: ${savedPlayer.playerFullName}');
      } catch (e) {
        debugPrint('   ⚠️ Не удалось загрузить игрока для проверки: $e');
      }

      if (mounted) {
        Navigator.pop(context);
        
        // Финальная проверка результата
        final finalUserId = savedPlayer.userId;
        final expectedUserId = _selectedUserId?.id;
        
        debugPrint('');
        debugPrint('📊 ИТОГОВАЯ ПРОВЕРКА РЕЗУЛЬТАТА:');
        debugPrint('   Игрок ID: ${savedPlayer.id}');
        debugPrint('   userId на сервере: ${finalUserId ?? "не привязан"}');
        debugPrint('   Ожидаемый userId: ${expectedUserId ?? "не привязан"}');
        debugPrint('   Совпадение: ${finalUserId == expectedUserId ? "✅ ДА" : "❌ НЕТ"}');
        
        if (finalUserId != expectedUserId && expectedUserId != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Игрок обновлен, но привязка пользователя не сохранилась. Проверьте права доступа или попробуйте еще раз.',
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 5),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.player == null
                    ? 'Игрок создан${finalUserId != null ? " и привязан к пользователю" : ""}'
                    : 'Игрок обновлен${finalUserId != null ? " и привязан к пользователю" : ""}',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
        
        debugPrint('');
        debugPrint('🔄 Обновление списка игроков...');
        await Future.delayed(const Duration(milliseconds: 500));
        widget.onSaved();
        debugPrint('✅ Список игроков обновлен');
      }
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('❌ КРИТИЧЕСКАЯ ОШИБКА при сохранении игрока:');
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
      debugPrint('🏁 ЗАВЕРШЕНИЕ ПРОЦЕССА ОБНОВЛЕНИЯ ДАННЫХ ИГРОКА');
      debugPrint('═══════════════════════════════════════════════════════════');
      debugPrint('');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.player == null ? 'Создать игрока' : 'Редактировать игрока'),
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
                        ButtonSegment(value: 'Мужской', label: Text('Мужской')),
                        ButtonSegment(value: 'Женский', label: Text('Женский')),
                      ],
                      selected: {_selectedGender},
                      onSelectionChanged: (Set<String> newSelection) {
                        setState(() => _selectedGender = newSelection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _heightController,
                      decoration: const InputDecoration(
                        labelText: 'Рост (см)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _weightController,
                      decoration: const InputDecoration(
                        labelText: 'Вес (кг)',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Телефон',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Введите телефон';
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
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Выберите дату рождения';
                        }
                        return null;
                      },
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
                    DropdownButtonFormField<Team>(
                      value: _selectedTeam,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      items: _teams.map((team) {
                        return DropdownMenuItem(
                          value: team,
                          child: Text('${team.teamName} (${team.teamCity})'),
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
                    // Привязка к пользователю (только для админов)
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
          onPressed: _isLoading ? null : _savePlayer,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.player == null ? 'Создать' : 'Сохранить'),
        ),
      ],
    );
  }
}

