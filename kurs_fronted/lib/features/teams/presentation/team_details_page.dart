import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:basketmanager/core/services/player_service.dart';
import 'package:basketmanager/core/services/team_service.dart';
import 'package:basketmanager/core/services/statistics_service.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/features/teams/presentation/widgets/player_dialogs.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class TeamDetailsPage extends StatefulWidget {
  final String teamId;

  const TeamDetailsPage({super.key, required this.teamId});

  @override
  State<TeamDetailsPage> createState() => _TeamDetailsPageState();
}

class _TeamDetailsPageState extends State<TeamDetailsPage> {
  final PlayerService _playerService = getIt<PlayerService>();
  final TeamService _teamService = getIt<TeamService>();
  final StatisticsService _statisticsService = getIt<StatisticsService>();
  Team? _team;
  List<Player> _players = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTeamData();
  }

  Future<void> _loadTeamData() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Загружаем информацию о команде и игроках параллельно
      final teamIdInt = int.tryParse(widget.teamId) ?? 0;
      final results = await Future.wait([
        _teamService.getTeam(teamIdInt),
        _playerService.getPlayersByTeam(teamIdInt),
      ]);
      
      setState(() {
        _team = results[0] as Team;
        _players = results[1] as List<Player>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_team?.teamName ?? 'Загрузка...'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTeamData,
          ),
        ],
      ),
      body: Column(
        children: [
          // Информация о команде
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade300),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Логотип команды
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: _team?.teamLogo != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _team!.teamLogo!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Icon(
                                    Icons.sports_basketball,
                                    color: Colors.blue.shade600,
                                    size: 30,
                                  );
                                },
                              ),
                            )
                          : Icon(
                              Icons.sports_basketball,
                              color: Colors.blue.shade600,
                              size: 30,
                            ),
                    ),
                    const SizedBox(width: 16),
                    // Информация о команде
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _team?.teamName ?? 'Загрузка...',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                color: Colors.grey.shade600,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _team?.teamCity ?? 'Загрузка...',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Статистика
                Row(
                  children: [
                    _buildStatCard('Игроки', _players.length.toString()),
                    const SizedBox(width: 16),
                    _buildStatCard('ID команды', _team?.id.toString() ?? '...'),
                  ],
                ),
              ],
            ),
          ),
          // Список игроков
          Expanded(
            child: _buildPlayersList(),
          ),
        ],
      ),
      floatingActionButton: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is! AuthAuthenticated) {
            return const SizedBox.shrink();
          }
          
          final user = state.user;
          final isPlayer = user.isPlayer;
          final isJudge = user.isJudge;
          final isAdmin = user.isAdmin;
          final isCoach = user.isCoach;
          final coachTeamId = user.coachTeamId;
          final currentTeamId = _team?.id;
          
          // Скрываем кнопку для игроков и судей
          if (isPlayer || isJudge) {
            return const SizedBox.shrink();
          }
          
          // Для тренеров показываем кнопку только для своей команды
          if (isCoach && !isAdmin) {
            if (coachTeamId == null || coachTeamId != currentTeamId) {
              return const SizedBox.shrink();
            }
          }
          
          return FloatingActionButton(
            heroTag: "team_details_fab",
            onPressed: _addPlayer,
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            child: const Icon(Icons.person_add),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayersList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              'Ошибка загрузки игроков',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadTeamData,
              child: const Text('Повторить'),
            ),
          ],
        ),
      );
    }

    if (_players.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'В команде нет игроков',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Добавьте первого игрока в команду',
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _players.length,
      itemBuilder: (context, index) {
        final player = _players[index];
        return _buildPlayerCard(player);
      },
    );
  }

  Widget _buildPlayerCard(Player player) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Аватар игрока
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(
                Icons.person,
                color: Colors.blue.shade600,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            // Информация об игроке
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.playerFullName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.cake,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${player.playerAge} лет',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        Icons.straighten,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${player.playerHeight} см',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.monitor_weight,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${player.playerWeight} кг',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Icon(
                        _isMaleGender(player.playerGender) ? Icons.male : Icons.female,
                        size: 14,
                        color: _isMaleGender(player.playerGender) 
                            ? Colors.blue.shade600 
                            : Colors.pink.shade600,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        player.playerGender,
                        style: TextStyle(
                          fontSize: 14,
                          color: _isMaleGender(player.playerGender) 
                              ? Colors.blue.shade600 
                              : Colors.pink.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Кнопка действий
            BlocBuilder<AuthBloc, AuthState>(
              builder: (context, state) {
                if (state is! AuthAuthenticated) {
                  return const SizedBox.shrink();
                }
                
                final user = state.user;
                final isAdmin = user.isAdmin;
                final isJudge = user.isJudge;
                final isCoach = user.isCoach;
                final coachTeamId = user.coachTeamId;
                final currentTeamId = _team?.id;
                
                // Определяем, может ли пользователь редактировать игроков
                // Судьи не могут редактировать игроков
                bool canEdit = false;
                if (isJudge) {
                  canEdit = false; // Судьи не могут редактировать игроков
                } else if (isAdmin) {
                  canEdit = true; // Админы могут редактировать всех
                } else if (isCoach && coachTeamId != null && coachTeamId == currentTeamId) {
                  canEdit = true; // Тренеры могут редактировать только свою команду
                }
                
                return PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'statistics':
                        _showPlayerStatistics(player);
                        break;
                      case 'edit':
                        _editPlayer(player);
                        break;
                      case 'delete':
                        _deletePlayer(player);
                        break;
                    }
                  },
                  itemBuilder: (context) {
                    final items = <PopupMenuEntry<String>>[
                      const PopupMenuItem(
                        value: 'statistics',
                        child: Row(
                          children: [
                            Icon(Icons.analytics, size: 16, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Статистика'),
                          ],
                        ),
                      ),
                    ];
                    
                    // Добавляем пункты редактирования и удаления только если пользователь может редактировать
                    if (canEdit) {
                      items.addAll([
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit, size: 16),
                              SizedBox(width: 8),
                              Text('Редактировать'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, size: 16, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Удалить', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ]);
                    }
                    
                    return items;
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // Добавить игрока
  Future<void> _addPlayer() async {
    try {
      final teamIdInt = int.tryParse(widget.teamId) ?? 0;
      final newPlayer = await PlayerDialogs.showAddPlayerDialog(context, teamIdInt);
      
      if (newPlayer != null) {
        // Показываем индикатор загрузки
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        try {
          final createdPlayer = await _playerService.createPlayer(newPlayer);
          
          // Закрываем индикатор загрузки
          if (mounted) Navigator.of(context).pop();
          
          if (mounted) {
            setState(() {
              _players.add(createdPlayer);
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Игрок ${createdPlayer.playerFullName} добавлен'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          // Закрываем индикатор загрузки
          if (mounted) Navigator.of(context).pop();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Ошибка при добавлении игрока: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Редактировать игрока
  Future<void> _editPlayer(Player player) async {
    try {
      final updatedPlayer = await PlayerDialogs.showEditPlayerDialog(context, player);
      
      if (updatedPlayer != null) {
        // Показываем индикатор загрузки
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        try {
          final savedPlayer = await _playerService.updatePlayer(updatedPlayer);
          
          // Закрываем индикатор загрузки
          if (mounted) Navigator.of(context).pop();
          
          if (mounted) {
            setState(() {
              final index = _players.indexWhere((p) => p.id == player.id);
              if (index != -1) {
                _players[index] = savedPlayer;
              }
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Игрок ${savedPlayer.playerFullName} обновлен'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          // Закрываем индикатор загрузки
          if (mounted) Navigator.of(context).pop();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Ошибка при обновлении игрока: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Удалить игрока
  Future<void> _deletePlayer(Player player) async {
    try {
      final confirmed = await PlayerDialogs.showDeletePlayerDialog(
        context, 
        player.playerFullName,
      );
      
      if (confirmed == true) {
        // Показываем индикатор загрузки
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );

        try {
          await _playerService.deletePlayer(player.id);
          
          // Закрываем индикатор загрузки
          if (mounted) Navigator.of(context).pop();
          
          if (mounted) {
            setState(() {
              _players.removeWhere((p) => p.id == player.id);
            });

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Игрок ${player.playerFullName} удален'),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          // Закрываем индикатор загрузки
          if (mounted) Navigator.of(context).pop();
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Ошибка при удалении игрока: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Показать статистику игрока
  Future<void> _showPlayerStatistics(Player player) async {
    showDialog(
      context: context,
      builder: (context) => PlayerStatisticsDialog(
        player: player,
        statisticsService: _statisticsService,
      ),
    );
  }

  // Вспомогательный метод для определения мужского пола
  bool _isMaleGender(String gender) {
    final normalized = gender.toLowerCase().trim();
    return normalized == 'мужской' || normalized == 'м' || normalized == 'male';
  }
}

// Диалог статистики игрока
class PlayerStatisticsDialog extends StatefulWidget {
  final Player player;
  final StatisticsService statisticsService;

  const PlayerStatisticsDialog({
    super.key,
    required this.player,
    required this.statisticsService,
  });

  @override
  State<PlayerStatisticsDialog> createState() => _PlayerStatisticsDialogState();
}

class _PlayerStatisticsDialogState extends State<PlayerStatisticsDialog> {
  List<Statistics> _statistics = [];
  Map<String, dynamic>? _averages;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final stats = await widget.statisticsService.getStatisticsByPlayer(widget.player.id);
      final averages = await widget.statisticsService.getPlayerAverages(widget.player.id);
      
      // Если нет статистики, это не ошибка - просто игрок еще не играл
      setState(() {
        _statistics = stats;
        _averages = averages;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('⚠️ Ошибка загрузки статистики игрока ${widget.player.id}: $e');
      setState(() {
        // Не показываем ошибку, если просто нет данных
        _statistics = [];
        _averages = null;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Заголовок
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(28),
                  topRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Статистика игрока',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.player.playerFullName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${widget.player.playerAge} лет, ${widget.player.playerHeight} см, ${widget.player.playerWeight} кг',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            
            // Контент
            Expanded(
              child: _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Colors.red[300],
              ),
              const SizedBox(height: 16),
              const Text(
                'Ошибка загрузки статистики',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadStatistics,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    if (_statistics.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 80,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 24),
              const Text(
                'Статистика отсутствует',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'У этого игрока пока нет статистики в системе.\n\nВозможные причины:',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Игрок еще не участвовал в играх',
                            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Таблица statistics на сервере пустая',
                            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.info_outline, size: 16, color: Colors.grey[700]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'API эндпоинт не настроен',
                            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Средние показатели
          if (_averages != null) ...[
            Text(
              'Средние показатели',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      'Игр сыграно: ${_averages!['gamesPlayed']}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildAvgStatColumn('Очки', _averages!['avgPoints'], Colors.orange),
                        _buildAvgStatColumn('Подборы', _averages!['avgRebounds'], Colors.blue),
                        _buildAvgStatColumn('Передачи', _averages!['avgAssists'], Colors.green),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildAvgStatColumn('Блоки', _averages!['avgBlocks'], Colors.purple),
                        _buildAvgStatColumn('Перехваты', _averages!['avgSteals'], Colors.red),
                        _buildAvgStatColumn('Фолы', _averages!['avgFouls'], Colors.grey),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
          
          // История игр
          Text(
            'История выступлений',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          
          // Список игр
          ..._statistics.map((stat) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Информация об игре
                  Text(
                    stat.gameInfo ?? 'Игра #${stat.gameId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Статистика
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('Очки', stat.statisticsPoints, Colors.orange),
                      _buildStatColumn('Подборы', stat.statisticsRebounds, Colors.blue),
                      _buildStatColumn('Передачи', stat.statisticsAssists, Colors.green),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('Блоки', stat.statisticsBlocks, Colors.purple),
                      _buildStatColumn('Перехваты', stat.statisticsSteals, Colors.red),
                      _buildStatColumn('Фолы', stat.statisticsFouls, Colors.grey),
                    ],
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildAvgStatColumn(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildStatColumn(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          '$value',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}
