import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/core/services/game_service.dart';
import 'package:basketmanager/core/services/stage_service.dart';
import 'package:basketmanager/core/services/team_service.dart';
import 'package:basketmanager/core/services/statistics_service.dart';
import 'package:basketmanager/core/services/judging_service.dart';
import 'package:basketmanager/core/services/judge_service.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/services/tournament_generator_service.dart';
import 'package:basketmanager/features/competitions/presentation/widgets/tournament_type_dialog.dart';
import 'package:basketmanager/core/models/application.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/models/stage.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:basketmanager/core/models/judging.dart';
import 'package:basketmanager/core/models/team_group_stats.dart';
import 'package:basketmanager/core/widgets/game_score_widget.dart';
import 'package:basketmanager/core/services/application_service.dart';
import 'package:basketmanager/core/services/coach_service.dart';
import 'package:basketmanager/core/services/player_service.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:basketmanager/core/models/user.dart';
import 'package:basketmanager/features/teams/presentation/widgets/player_dialogs.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class CompetitionDetailsPage extends StatefulWidget {
  final String competitionId;

  const CompetitionDetailsPage({super.key, @PathParam('competitionId') required this.competitionId});

  @override
  State<CompetitionDetailsPage> createState() => _CompetitionDetailsPageState();
}

class _CompetitionDetailsPageState extends State<CompetitionDetailsPage>
    with SingleTickerProviderStateMixin {
  final CompetitionService _competitionService = getIt<CompetitionService>();
  final GameService _gameService = getIt<GameService>();
  final TeamService _teamService = getIt<TeamService>();
  final StatisticsService _statisticsService = getIt<StatisticsService>();
  final JudgingService _judgingService = getIt<JudgingService>();
  final JudgeService _judgeService = getIt<JudgeService>();
  final ApplicationService _applicationService = getIt<ApplicationService>();
  final PlayerService _playerService = getIt<PlayerService>();
  
  TabController? _tabController;
  Competition? _competition;
  List<Game> _games = [];
  List<Team> _teams = [];
  List<Player> _players = [];
  List<Coach> _coaches = [];
  List<Application> _applications = [];
  List<Application> _filteredApplications = [];
  String _selectedApplicationStatus = 'all';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // TabController будет создан динамически в build методе
    _loadCompetitionDetails();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  Future<void> _loadCompetitionDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      final competitionId = int.parse(widget.competitionId);
      
      // Проверяем, что ID валидный
      if (competitionId <= 0) {
        setState(() {
          _error = 'Неверный ID соревнования';
          _isLoading = false;
        });
        return;
      }
      
      // Сначала загружаем основную информацию о соревновании
      final competition = await _competitionService.getCompetition(competitionId);
      
      // Если соревнование найдено, загружаем остальные данные
      if (competition.id > 0) {
        // Загружаем данные параллельно
        final results = await Future.wait([
          _competitionService.getCompetitionGames(competitionId),
          _competitionService.getCompetitionTeams(competitionId),
          _competitionService.getCompetitionPlayers(competitionId),
          _competitionService.getCompetitionCoaches(competitionId),
          _competitionService.getCompetitionApplications(competitionId),
        ]);

        setState(() {
          _competition = competition;
          _games = results[0] as List<Game>;
          _teams = results[1] as List<Team>;
          _players = results[2] as List<Player>;
          _coaches = results[3] as List<Coach>;
          _applications = results[4] as List<Application>;
          _filterApplications();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Соревнование не найдено';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
        final tabs = <Tab>[
          const Tab(
            icon: Icon(Icons.sports_basketball),
            text: 'Игры',
          ),
          const Tab(
            icon: Icon(Icons.account_tree),
            text: 'Сетка',
          ),
          const Tab(
            icon: Icon(Icons.group),
            text: 'Команды',
          ),
          const Tab(
            icon: Icon(Icons.person),
            text: 'Игроки',
          ),
        ];
        
        // Добавляем вкладку "Заявки" только если пользователь не игрок и не судья
        final isJudge = state is AuthAuthenticated && state.user.isJudge;
        if (!isPlayer && !isJudge) {
          tabs.add(
            const Tab(
              icon: Icon(Icons.assignment),
              text: 'Заявки',
            ),
          );
        }
        
        // Создаем или обновляем TabController с правильным количеством вкладок
        final tabCount = tabs.length;
        if (_tabController == null) {
          _tabController = TabController(length: tabCount, vsync: this);
        } else if (_tabController!.length != tabCount) {
          // Если количество вкладок изменилось, пересоздаем контроллер
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _tabController?.dispose();
                _tabController = TabController(length: tabCount, vsync: this);
              });
            }
          });
        }
        
        return Scaffold(
          appBar: AppBar(
            title: Text(_competition?.competitionName ?? 'Соревнование'),
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadCompetitionDetails,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabs: tabs,
            ),
          ),
          body: _buildBody(),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              'Ошибка загрузки',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCompetitionDetails,
              child: const Text('Повторить'),
            ),
          ],
        ),
      );
    }

    if (_competition == null) {
      return const Center(
        child: Text('Соревнование не найдено'),
      );
    }

    return Column(
      children: [
        // Информация о соревновании
        _buildCompetitionInfo(),
        
        // Табы с данными соревнования
        Expanded(
          child: BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
              final isJudge = state is AuthAuthenticated && state.user.isJudge;
              final children = <Widget>[
                _buildGamesTab(),
                _buildBracketTab(),
                _buildTeamsTab(),
                _buildPlayersTab(),
              ];
              
              // Добавляем вкладку "Заявки" только если пользователь не игрок и не судья
              if (!isPlayer && !isJudge) {
                children.add(_buildApplicationsTab());
              }
              
              return TabBarView(
                controller: _tabController,
                children: children,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCompetitionInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _competition!.competitionName,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.location_on, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _competition!.competitionPlace,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 16),
              const SizedBox(width: 8),
              Text(
                '${_competition!.competitionDateBegin.day}.${_competition!.competitionDateBegin.month}.${_competition!.competitionDateBegin.year} - '
                '${_competition!.competitionDateEnd.day}.${_competition!.competitionDateEnd.month}.${_competition!.competitionDateEnd.year}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sports_basketball, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Игр: ${_games.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.group, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Команд: ${_teams.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Игроков: ${_players.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sports, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Тренеров: ${_coaches.length}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGamesTab() {
    if (_games.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sports_basketball_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Игры не найдены',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _games.length,
      itemBuilder: (context, index) {
        final game = _games[index];
        return _buildGameCard(game);
      },
    );
  }

  Widget _buildBracketTab() {
    if (_teams.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_tree,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            const Text(
              'Команды не загружены',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadCompetitionDetails,
              icon: const Icon(Icons.refresh),
              label: const Text('Обновить'),
            ),
          ],
        ),
      );
    }

    return TournamentBracketView(
      teams: _teams,
      games: _games,
      competitionId: _competition?.id ?? 0,
      onRefresh: _loadCompetitionDetails,
    );
  }

  Widget _buildTeamsTab() {
    return Column(
      children: [
        // Кнопка добавления команды
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            border: Border(bottom: BorderSide(color: Colors.blue.shade200)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Команд в соревновании: ${_teams.length}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                  final isCoach = state is AuthAuthenticated && state.user.isCoach;
                  final isJudge = state is AuthAuthenticated && state.user.isJudge;
                  if (isPlayer || isCoach || isJudge) {
                    return const SizedBox.shrink();
                  }
                  return ElevatedButton.icon(
                    onPressed: _showAddTeamDialog,
                    icon: const Icon(Icons.add),
                    label: const Text('Добавить команду'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        
        // Список команд
        Expanded(
          child: _teams.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.group_outlined,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Команды не найдены',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Добавьте команды для создания турнирной сетки',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 24),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                        final isCoach = state is AuthAuthenticated && state.user.isCoach;
                        final isJudge = state is AuthAuthenticated && state.user.isJudge;
                        if (isPlayer || isCoach || isJudge) {
                          return const SizedBox.shrink();
                        }
                        return ElevatedButton.icon(
                          onPressed: _showAddTeamDialog,
                          icon: const Icon(Icons.add),
                          label: const Text('Добавить первую команду'),
                        );
                      },
                    ),
                  ],
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _teams.length,
                itemBuilder: (context, index) {
                  final team = _teams[index];
                  return _buildTeamCard(team);
                },
              ),
        ),
      ],
    );
  }

  Widget _buildGameCard(Game game) {
    final isHomeWinner = game.gameWinnerId == game.homeTeamId;
    final isAwayWinner = game.gameWinnerId == game.awayTeamId;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Заголовок с этапом и кнопкой редактирования
            Row(
              children: [
                // Этап соревнования
                if (game.stageName != null) ...[
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        game.stageName!,
                        style: TextStyle(
                          color: Colors.blue.shade900,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  const Spacer(),
                ],
                // Кнопка редактирования (скрыта для игроков, тренеров и судей)
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                    final isCoach = state is AuthAuthenticated && state.user.isCoach;
                    final isJudge = state is AuthAuthenticated && state.user.isJudge;
                    if (isPlayer || isCoach || isJudge) {
                      return const SizedBox.shrink();
                    }
                    return IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      color: Colors.grey[600],
                      onPressed: () => _showEditGameDialog(game),
                      tooltip: 'Редактировать игру',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    );
                  },
                ),
              ],
            ),
            if (game.stageName != null) const SizedBox(height: 12),
            // Команды и счет
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Названия команд
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Первая команда (кликабельная только для не-игроков, не-тренеров и не-судей)
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                          final isCoach = state is AuthAuthenticated && state.user.isCoach;
                          final isJudge = state is AuthAuthenticated && state.user.isJudge;
                          return InkWell(
                            onTap: (isPlayer || isCoach || isJudge) ? null : () => _selectWinner(game, game.homeTeamId, game.homeTeamName),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                              decoration: BoxDecoration(
                                color: isHomeWinner ? Colors.amber.shade50 : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: isHomeWinner 
                                  ? Border.all(color: Colors.amber.shade700, width: 2)
                                  : null,
                              ),
                              child: Row(
                                children: [
                                  if (isHomeWinner) ...[
                                    Icon(Icons.emoji_events, 
                                      size: 20, 
                                      color: Colors.amber.shade900,
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      game.homeTeamName ?? 'Команда ${game.homeTeamId ?? '?'}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isHomeWinner ? Colors.amber.shade900 : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      // Вторая команда (кликабельная только для не-игроков, не-тренеров и не-судей)
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                          final isCoach = state is AuthAuthenticated && state.user.isCoach;
                          final isJudge = state is AuthAuthenticated && state.user.isJudge;
                          return InkWell(
                            onTap: (isPlayer || isCoach || isJudge) ? null : () => _selectWinner(game, game.awayTeamId, game.awayTeamName),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                              decoration: BoxDecoration(
                                color: isAwayWinner ? Colors.amber.shade50 : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: isAwayWinner 
                                  ? Border.all(color: Colors.amber.shade700, width: 2)
                                  : null,
                              ),
                              child: Row(
                                children: [
                                  if (isAwayWinner) ...[
                                    Icon(Icons.emoji_events, 
                                      size: 20, 
                                      color: Colors.amber.shade900,
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      game.awayTeamName ?? 'Команда ${game.awayTeamId ?? '?'}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isAwayWinner ? Colors.amber.shade900 : null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Счет (расчетный из статистики)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: GameScoreWidget(
                    game: game,
                    showStatisticsScore: true,
                    showManualScore: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Дата и время
            if (game.gameDate != null)
              Row(
                children: [
                  const Icon(Icons.access_time, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${game.gameDate!.day}.${game.gameDate!.month}.${game.gameDate!.year} '
                    '${game.gameDate!.hour.toString().padLeft(2, '0')}:${game.gameDate!.minute.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            // Место
            if (game.gameLocation != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      game.gameLocation!,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ],
            // Статус (кликабельный только для не-игроков и не-тренеров)
            if (game.gameStatus != null) ...[
              const SizedBox(height: 8),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                  final isCoach = state is AuthAuthenticated && state.user.isCoach;
                  return InkWell(
                    onTap: (isPlayer || isCoach) ? null : () => _showChangeStatusDialog(game),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(game.gameStatus!),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _getStatusColor(game.gameStatus!).withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            game.gameStatus!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (!isPlayer && !isCoach) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.edit,
                              size: 12,
                              color: Colors.white,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
            // Подсказка для выбора победителя
            if (game.gameWinnerId == null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Нажмите на команду, чтобы выбрать победителя',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            // Информация о судьях
            const SizedBox(height: 12),
            FutureBuilder<List<Judging>>(
              future: _judgingService.getJudgingsByGame(game.id),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                  final judgings = snapshot.data!;
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.blue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.gavel,
                              size: 16,
                              color: Colors.blue[700],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Судьи матча:',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blue[700],
                                ),
                              ),
                            ),
                            // Кнопка назначения судьи (скрыта для игроков и тренеров)
                            BlocBuilder<AuthBloc, AuthState>(
                              builder: (context, state) {
                                final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                                final isCoach = state is AuthAuthenticated && state.user.isCoach;
                                if (isPlayer || isCoach) {
                                  return const SizedBox.shrink();
                                }
                                return IconButton(
                                  icon: const Icon(Icons.add_circle_outline, size: 18),
                                  color: Colors.blue[700],
                                  onPressed: () => _showAssignJudgeDialog(game),
                                  tooltip: 'Назначить судью',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...judgings.map((judging) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Row(
                              children: [
                                const SizedBox(width: 24),
                                Icon(
                                  Icons.person,
                                  size: 14,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    judging.judgeFullName ?? 'Судья #${judging.judgeId}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[800],
                                    ),
                                  ),
                                ),
                                // Кнопка удаления судьи (скрыта для игроков и тренеров)
                                BlocBuilder<AuthBloc, AuthState>(
                                  builder: (context, state) {
                                    final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                                    final isCoach = state is AuthAuthenticated && state.user.isCoach;
                                    if (isPlayer || isCoach) {
                                      return const SizedBox.shrink();
                                    }
                                    return IconButton(
                                      icon: const Icon(Icons.close, size: 16),
                                      color: Colors.red[300],
                                      onPressed: () => _removeJudgeFromGame(game, judging),
                                      tooltip: 'Удалить судью',
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  );
                } else if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Загрузка информации о судьях...',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber,
                        size: 16,
                        color: Colors.orange[700],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Судьи на матч не назначены',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange[700],
                          ),
                        ),
                      ),
                      // Кнопка назначения судьи (скрыта для игроков и тренеров)
                      BlocBuilder<AuthBloc, AuthState>(
                        builder: (context, state) {
                          final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                          final isCoach = state is AuthAuthenticated && state.user.isCoach;
                          if (isPlayer || isCoach) {
                            return const SizedBox.shrink();
                          }
                          return IconButton(
                            icon: const Icon(Icons.add_circle_outline, size: 18),
                            color: Colors.orange[700],
                            onPressed: () => _showAssignJudgeDialog(game),
                            tooltip: 'Назначить судью',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
            // Кнопка просмотра статистики
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showGameStatistics(game),
                icon: const Icon(Icons.analytics, size: 18),
                label: const Text('Статистика игры'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamCard(Team team) {
    // Считаем количество игроков в команде
    final playersCount = _players.where((p) => p.teamId == team.id).length;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: team.teamLogo != null
            ? CircleAvatar(
                backgroundImage: NetworkImage(team.teamLogo!),
                onBackgroundImageError: (exception, stackTrace) {
                  // Fallback to icon if image fails to load
                },
              )
            : const CircleAvatar(
                child: Icon(Icons.group),
              ),
        title: Text(
          team.teamName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(team.teamCity),
            const SizedBox(height: 2),
            Text(
              'Игроков: $playersCount',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        trailing: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
            final isCoach = state is AuthAuthenticated && state.user.isCoach;
            final isJudge = state is AuthAuthenticated && state.user.isJudge;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isPlayer && !isCoach && !isJudge)
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                    onPressed: () => _confirmRemoveTeam(team),
                    tooltip: 'Удалить из соревнования',
                  ),
                const Icon(Icons.arrow_forward_ios, size: 16),
              ],
            );
          },
        ),
        onTap: () {
          // Показываем игроков команды
          _showTeamPlayers(team);
        },
      ),
    );
  }

  void _showTeamPlayers(Team team) {
    final teamPlayers = _players.where((p) => p.teamId == team.id).toList();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final isCoach = state is AuthAuthenticated && state.user.isCoach;
          final isJudge = state is AuthAuthenticated && state.user.isJudge;
          final coachTeamId = state is AuthAuthenticated ? state.user.coachTeamId : null;
          // Судьи не могут редактировать игроков, только тренеры своей команды
          final isOwnTeam = isCoach && !isJudge && coachTeamId != null && coachTeamId == team.id;
          
          return Scaffold(
            body: DraggableScrollableSheet(
              initialChildSize: 0.8,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              expand: false,
              builder: (context, scrollController) => Column(
                children: [
                  // Заголовок
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Row(
                          children: [
                            if (team.teamLogo != null)
                              CircleAvatar(
                                backgroundImage: NetworkImage(team.teamLogo!),
                                radius: 24,
                              )
                            else
                              const CircleAvatar(
                                child: Icon(Icons.group),
                                radius: 24,
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    team.teamName,
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    team.teamCity,
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Список игроков
                  Expanded(
                    child: teamPlayers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.person_off, size: 64, color: Colors.grey),
                              const SizedBox(height: 16),
                              const Text(
                                'Нет игроков в команде',
                                style: TextStyle(fontSize: 16, color: Colors.grey),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: teamPlayers.length,
                          itemBuilder: (context, index) {
                            final player = teamPlayers[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Text(
                                    player.playerFullName.isNotEmpty 
                                      ? player.playerFullName[0].toUpperCase()
                                      : '?',
                                  ),
                                ),
                                title: Text(
                                  player.playerFullName,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Возраст: ${player.playerAge}'),
                                    if (player.playerHeight != null)
                                      Text('Рост: ${player.playerHeight} см'),
                                  ],
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Chip(
                                      label: Text(player.playerGender),
                                      backgroundColor: player.playerGender == 'Мужской' 
                                        ? Colors.blue[100] 
                                        : Colors.pink[100],
                                    ),
                                    // Кнопка действий (только для тренеров своей команды)
                                    if (isOwnTeam)
                                      PopupMenuButton<String>(
                                        onSelected: (value) async {
                                          switch (value) {
                                            case 'edit':
                                              await _editPlayerInCompetition(player, team);
                                              // Обновляем список игроков
                                              Navigator.pop(context);
                                              _showTeamPlayers(team);
                                              break;
                                            case 'delete':
                                              await _deletePlayerInCompetition(player, team);
                                              // Обновляем список игроков
                                              Navigator.pop(context);
                                              _showTeamPlayers(team);
                                              break;
                                          }
                                        },
                                        itemBuilder: (context) => [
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
                                        ],
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                  ),
                ],
              ),
            ),
            floatingActionButton: isOwnTeam
              ? FloatingActionButton(
                  heroTag: "add_player_${team.id}",
                  onPressed: () async {
                    await _addPlayerToCompetition(team);
                    // Обновляем список игроков
                    Navigator.pop(context);
                    _showTeamPlayers(team);
                  },
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  child: const Icon(Icons.person_add),
                )
              : null,
          );
        },
      ),
    );
  }
  
  Future<void> _addPlayerToCompetition(Team team) async {
    try {
      final newPlayer = await PlayerDialogs.showAddPlayerDialog(context, team.id);
      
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _editPlayerInCompetition(Player player, Team team) async {
    try {
      final updatedPlayer = await PlayerDialogs.showEditPlayerDialog(context, player);
      
      if (updatedPlayer != null) {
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deletePlayerInCompetition(Player player, Team team) async {
    try {
      final confirmed = await PlayerDialogs.showDeletePlayerDialog(
        context,
        player.playerFullName,
      );
      
      if (confirmed == true) {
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _selectWinner(Game game, int? winnerId, String? winnerName) async {
    if (winnerId == null || winnerName == null) return;
    
    // Если эта команда уже победитель, спрашиваем об отмене
    if (game.gameWinnerId == winnerId) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Отменить победителя?'),
          content: Text('Снять статус победителя с команды "$winnerName"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Снять'),
            ),
          ],
        ),
      );
      
      if (confirm == true) {
        await _updateGameWinner(game, null);
      }
      return;
    }
    
    // Подтверждаем выбор победителя
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(

        title: const Row(
          children: [
            SizedBox(width: 8),
            Text('Выбрать победителя'),
          ],
        ),
        content: Text('Установить команду "$winnerName" победителем этой игры?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
            ),
            child: const Text('Выбрать'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      await _updateGameWinner(game, winnerId);
    }
  }
  
  Future<void> _updateGameWinner(Game game, int? winnerId) async {
    try {
      // Показываем индикатор загрузки
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 12),
                Text('Обновление...'),
              ],
            ),
            duration: Duration(seconds: 1),
          ),
        );
      }
      
      // Обновляем игру на сервере
      await _gameService.patchGame(game.id, {'game_winner': winnerId});
      
      // Обновляем локальное состояние
      setState(() {
        final index = _games.indexWhere((g) => g.id == game.id);
        if (index != -1) {
          _games[index] = game.copyWith(gameWinnerId: winnerId);
        }
      });
      
      // Показываем успех
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  winnerId != null ? Icons.emoji_events : Icons.check_circle,
                  color: Colors.white,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    winnerId != null 
                      ? 'Победитель установлен!' 
                      : 'Победитель снят',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Показываем ошибку
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Ошибка: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _showChangeStatusDialog(Game game) async {
    final newStatus = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Изменить статус игры'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.schedule, color: Colors.blue),
              title: const Text('Запланирована'),
              selected: game.gameStatus == 'Запланирована',
              onTap: () => Navigator.pop(context, 'Запланирована'),
            ),
            ListTile(
              leading: const Icon(Icons.refresh, color: Colors.orange),
              title: const Text('В процессе'),
              selected: game.gameStatus == 'В процессе',
              onTap: () => Navigator.pop(context, 'В процессе'),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text('Завершена'),
              selected: game.gameStatus == 'Завершена',
              onTap: () => Navigator.pop(context, 'Завершена'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
        ],
      ),
    );

    if (newStatus != null && newStatus != game.gameStatus) {
      await _updateGameStatus(game, newStatus);
    }
  }

  Future<void> _updateGameStatus(Game game, String newStatus) async {
    try {
      // Показываем индикатор загрузки
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 12),
                Text('Обновление статуса...'),
              ],
            ),
            duration: Duration(seconds: 1),
          ),
        );
      }
      
      // Обновляем статус на сервере
      // Преобразуем статус в boolean для API
      final statusBool = newStatus == 'Завершена';
      
      await _gameService.patchGame(game.id, {
        'game_status': statusBool,
      });
      
      // Обновляем локальное состояние
      setState(() {
        final index = _games.indexWhere((g) => g.id == game.id);
        if (index != -1) {
          _games[index] = game.copyWith(gameStatus: newStatus);
        }
      });
      
      // Показываем успех
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Статус изменен на: $newStatus'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      // Показываем ошибку
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Ошибка: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _showEditGameDialog(Game game) async {
    final locationController = TextEditingController(text: game.gameLocation ?? '');
    DateTime? selectedDate = game.gameDate;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Редактировать игру'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Дата
                const Text(
                  'Дата проведения:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: selectedDate ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        // Сохраняем время из существующей даты, если оно есть
                        if (selectedDate != null) {
                          selectedDate = DateTime(
                            pickedDate.year,
                            pickedDate.month,
                            pickedDate.day,
                            selectedDate!.hour,
                            selectedDate!.minute,
                          );
                        } else {
                          selectedDate = pickedDate;
                        }
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          selectedDate != null
                              ? '${selectedDate!.day}.${selectedDate!.month}.${selectedDate!.year}'
                              : 'Выберите дату',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Место проведения
                const Text(
                  'Место проведения:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(
                    hintText: 'Введите место проведения',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedDate == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Выберите дату проведения'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                Navigator.pop(context, {
                  'date': selectedDate,
                  'location': locationController.text.trim(),
                });
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    ).then((result) async {
      if (result != null && mounted) {
        await _updateGameDetails(
          game,
          result['date'] as DateTime,
          result['location'] as String,
        );
      }
    });
  }

  Future<void> _updateGameDetails(
    Game game,
    DateTime newDate,
    String newLocation,
  ) async {
    try {
      // Показываем индикатор загрузки
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
                SizedBox(width: 12),
                Text('Обновление данных игры...'),
              ],
            ),
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Обновляем данные на сервере
      // Форматируем только дату: YYYY-MM-DD
      final dateString = '${newDate.year.toString().padLeft(4, '0')}-'
          '${newDate.month.toString().padLeft(2, '0')}-'
          '${newDate.day.toString().padLeft(2, '0')}';
      
      await _gameService.patchGame(game.id, {
        'game_date_time_event': dateString,
        'game_place_event': newLocation.isNotEmpty ? newLocation : 'Место проведения не указано',
      });

      // Обновляем локальное состояние
      setState(() {
        final index = _games.indexWhere((g) => g.id == game.id);
        if (index != -1) {
          _games[index] = game.copyWith(
            gameDate: newDate,
            gameLocation: newLocation.isNotEmpty ? newLocation : null,
          );
        }
      });

      // Показываем успех
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Данные игры обновлены: ${newDate.day}.${newDate.month}.${newDate.year}, $newLocation',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      // Показываем ошибку
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Ошибка обновления: $e')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _showAssignJudgeDialog(Game game) async {
    // Загружаем доступных судей для игры
    List<Judge> judges = [];
    try {
      final availableJudges = await _judgingService.getAvailableJudgesForGame(game.id);
      if (availableJudges.isEmpty) {
        // Если нет доступных судей, загружаем всех
        judges = await _judgeService.getJudges();
      } else {
        judges = availableJudges;
      }
    } catch (e) {
      // Если не удалось загрузить доступных, используем всех судей
      judges = await _judgeService.getJudges();
    }

    await showDialog(
      context: context,
      builder: (context) => _AssignJudgeToGameDialog(
        game: game,
        judges: judges,
        onAssigned: () {
          _loadCompetitionDetails();
        },
      ),
    );
  }

  Future<void> _removeJudgeFromGame(Game game, Judging judging) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить судью?'),
        content: Text(
          'Убрать ${judging.judgeFullName ?? 'судью'} с матча ${game.homeTeamName ?? 'Команда'} vs ${game.awayTeamName ?? 'Команда'}?',
        ),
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

    if (confirm == true && mounted) {
      try {
        await _judgingService.removeJudgeFromGame(
          gameId: game.id,
          judgeId: judging.judgeId,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${judging.judgeFullName ?? 'Судья'} удален с матча',
              ),
              backgroundColor: Colors.green,
            ),
          );
          // Обновляем список игр для перерисовки
          _loadCompetitionDetails();
        }
      } catch (e) {
        if (mounted) {
          String errorMessage = 'Ошибка удаления назначения';
          final errorString = e.toString();

          if (errorString.contains('404')) {
            errorMessage = 'Назначение не найдено';
          } else if (errorString.contains('403')) {
            errorMessage = 'Недостаточно прав для удаления';
          } else if (errorString.contains('500')) {
            errorMessage = 'Ошибка сервера. Попробуйте позже';
          } else {
            errorMessage = 'Ошибка: $e';
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildPlayersTab() {
    if (_players.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_outlined,
              size: 64,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'Игроки не найдены',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
              ),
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

  void _filterApplications() {
    if (_selectedApplicationStatus == 'all') {
      _filteredApplications = _applications;
    } else {
      _filteredApplications = _applications
          .where((app) => app.applicationStatus == _selectedApplicationStatus)
          .toList();
    }
  }

  Widget _buildApplicationsTab() {
    // Статистика по заявкам
    final pendingCount = _applications.where((a) => a.isPending).length;
    final approvedCount = _applications.where((a) => a.isApproved).length;
    final rejectedCount = _applications.where((a) => a.isRejected).length;
    final totalCount = _applications.length;

    return Column(
      children: [
        // Статистика по заявкам
        Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            border: Border(bottom: BorderSide(color: Colors.blue.shade200)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.assignment, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    'Заявки на соревнование',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Всего',
                      totalCount.toString(),
                      Colors.blue,
                      Icons.assignment,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Ожидают',
                      pendingCount.toString(),
                      Colors.orange,
                      Icons.schedule,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Одобрены',
                      approvedCount.toString(),
                      Colors.green,
                      Icons.check_circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      'Отклонены',
                      rejectedCount.toString(),
                      Colors.red,
                      Icons.cancel,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Фильтр по статусу
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              const Text('Статус: '),
              const SizedBox(width: 8),
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('Все')),
                    ButtonSegment(value: 'pending', label: Text('Ожидают')),
                    ButtonSegment(value: 'approved', label: Text('Одобрены')),
                    ButtonSegment(value: 'rejected', label: Text('Отклонены')),
                  ],
                  selected: {_selectedApplicationStatus},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      _selectedApplicationStatus = newSelection.first;
                      _filterApplications();
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Список заявок
        Expanded(
          child: _filteredApplications.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.assignment_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _applications.isEmpty
                                ? 'Заявки не найдены'
                                : 'Нет заявок с выбранным статусом',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadCompetitionDetails,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredApplications.length,
                    itemBuilder: (context, index) {
                      final application = _filteredApplications[index];
                      return _buildApplicationCard(application);
                    },
                  ),
                ),
        ),
        // Кнопка создания заявки
        CoachOrAdminWidget(
          child: Container(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: _showCreateApplicationDialog,
              icon: const Icon(Icons.add),
              label: const Text('Создать заявку'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(Player player) {
    // Находим название команды игрока
    final team = _teams.firstWhere(
      (t) => t.id == player.teamId,
      orElse: () => Team(
        id: player.teamId,
        teamName: 'Неизвестная команда',
        teamCity: '',
        teamLogo: null,
      ),
    );
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          child: Text(
            player.playerFullName.isNotEmpty 
              ? player.playerFullName[0].toUpperCase()
              : '?',
          ),
        ),
        title: Text(
          player.playerFullName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Название команды
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                team.teamName,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue.shade900,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
              Text('Возраст: ${player.playerAge}'),
            if (player.playerHeight != null)
              Text('Рост: ${player.playerHeight} см'),
            if (player.playerWeight != null)
              Text('Вес: ${player.playerWeight} кг'),
          ],
        ),
        trailing: Chip(
              label: Text(player.playerGender),
          backgroundColor: player.playerGender == 'Мужской' 
                ? Colors.blue[100] 
                : Colors.pink[100],
        ),
      ),
    );
  }

  Widget _buildApplicationCard(Application application) {
    // Находим тренера (обязательное поле)
    final coach = _coaches.firstWhere(
      (c) => c.id == application.coachId,
      orElse: () => Coach(
        id: application.coachId,
        teamId: 0,
        coachFullName: application.coachName ?? 'Неизвестный тренер',
        coachAge: 0,
        coachGender: '',
      ),
    );
    
    // Находим команду через тренера
    final team = _teams.firstWhere(
      (t) => t.id == coach.teamId,
      orElse: () => Team(
        id: coach.teamId,
        teamName: 'Неизвестная команда',
        teamCity: '',
      ),
    );
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: _getApplicationStatusColor(application.applicationStatus),
          child: Icon(
            _getApplicationStatusIcon(application.applicationStatus),
            color: Colors.white,
          ),
        ),
        title: Text(
          team.teamName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Тренер: ${coach.coachFullName}'),
            const SizedBox(height: 4),
            Chip(
              label: Text(
                _getApplicationStatusText(application.applicationStatus),
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: _getApplicationStatusColor(application.applicationStatus)
                  .withOpacity(0.2),
              side: BorderSide.none,
              visualDensity: VisualDensity.compact,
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
            final isCoach = user.isCoach;
            final isMyApplication = isCoach && user.coachId == application.coachId;
            
            return PopupMenuButton<String>(
              itemBuilder: (context) => [
                // Одобрить/отклонить - только для админов
                if (isAdmin && application.isPending) ...[
                  const PopupMenuItem(
                    value: 'approve',
                    child: Row(
                      children: [
                        Icon(Icons.check, color: Colors.green),
                        SizedBox(width: 8),
                        Text('Одобрить'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'reject',
                    child: Row(
                      children: [
                        Icon(Icons.close, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Отклонить'),
                      ],
                    ),
                  ),
                ],
                // Редактировать - для тренеров своих заявок и админов
                if ((isMyApplication || isAdmin) && application.isPending)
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
                // Удалить - для тренеров своих заявок и админов
                if (isMyApplication || isAdmin)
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
                switch (value) {
                  case 'approve':
                    _approveApplication(application);
                    break;
                  case 'reject':
                    _rejectApplication(application);
                    break;
                  case 'edit':
                    _showEditApplicationDialog(application);
                    break;
                  case 'delete':
                    _deleteApplication(application);
                    break;
                }
              },
            );
          },
        ),
        children: [
          if (application.applicationData != null && application.applicationData!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Дополнительная информация:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    application.applicationData!,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Color _getApplicationStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getApplicationStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check;
      case 'pending':
        return Icons.schedule;
      case 'rejected':
        return Icons.close;
      default:
        return Icons.help;
    }
  }

  String _getApplicationStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Одобрена';
      case 'pending':
        return 'Ожидает';
      case 'rejected':
        return 'Отклонена';
      default:
        return 'Неизвестно';
    }
  }

  Widget _buildStatCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  // ============= APPLICATION MANAGEMENT =============

  Future<void> _approveApplication(Application application) async {
    try {
      await _applicationService.approveApplication(application.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Заявка одобрена'),
            backgroundColor: Colors.green,
          ),
        );
        _loadCompetitionDetails();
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
    }
  }

  Future<void> _rejectApplication(Application application) async {
    try {
      await _applicationService.rejectApplication(application.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Заявка отклонена'),
            backgroundColor: Colors.orange,
          ),
        );
        _loadCompetitionDetails();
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
    }
  }

  Future<void> _deleteApplication(Application application) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить заявку?'),
        content: const Text('Это действие нельзя отменить.'),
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
        await _applicationService.deleteApplication(application.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Заявка удалена'),
              backgroundColor: Colors.green,
            ),
          );
          _loadCompetitionDetails();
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
      }
    }
  }

  Future<void> _showEditApplicationDialog(Application application) async {
    final dataController = TextEditingController(text: application.applicationData ?? '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать заявку'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Дополнительная информация:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: dataController,
                maxLines: 5,
                maxLength: 255,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Введите дополнительную информацию о заявке',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                await _applicationService.patchApplication(application.id, {
                  'application_data': dataController.text,
                });
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Заявка обновлена'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadCompetitionDetails();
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
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateApplicationDialog() async {
    await showDialog(
      context: context,
      builder: (context) => BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is! AuthAuthenticated) {
            return AlertDialog(
              title: const Text('Ошибка'),
              content: const Text('Необходима авторизация'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            );
          }

          final user = state.user;
          return _CreateApplicationDialog(
            competitionId: _competition!.id,
            currentUser: user,
            onCreated: _loadCompetitionDetails,
          );
        },
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'finished':
      case 'завершена':
        return Colors.green;
      case 'in_progress':
      case 'в процессе':
        return Colors.orange;
      case 'scheduled':
      case 'запланирована':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  // ============= TEAM MANAGEMENT =============

  Future<void> _showAddTeamDialog() async {
    // Получаем все команды
    final allTeams = await _teamService.getTeams();
    
    // Фильтруем команды, которые уже в соревновании
    final availableTeams = allTeams.where((team) => 
      !_teams.any((t) => t.id == team.id)
    ).toList();

    if (!mounted) return;

    if (availableTeams.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Нет доступных команд для добавления'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final selectedTeams = await showDialog<List<Team>>(
      context: context,
      builder: (context) => _TeamSelectionDialog(teams: availableTeams),
    );

    if (selectedTeams != null && selectedTeams.isNotEmpty) {
      await _addTeamsToCompetition(selectedTeams);
    }
  }

  Future<void> _addTeamsToCompetition(List<Team> teams) async {
    // Добавляем команды локально (не в БД)
    // Они будут привязаны к соревнованию через игры при генерации сетки
    setState(() {
      _teams.addAll(teams);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Добавлено команд: ${teams.length}. Теперь сгенерируйте сетку!'),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _confirmRemoveTeam(Team team) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить команду?'),
        content: Text(
          'Вы уверены, что хотите удалить "${team.teamName}" из соревнования?\n\n'
          'Это также удалит все игры с участием этой команды.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _removeTeamFromCompetition(team);
    }
  }

  Future<void> _removeTeamFromCompetition(Team team) async {
    // Удаляем команду локально
    setState(() {
      _teams.removeWhere((t) => t.id == team.id);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Команда "${team.teamName}" удалена'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Показать статистику игры
  Future<void> _showGameStatistics(Game game) async {
    showDialog(
      context: context,
      builder: (context) => GameStatisticsDialog(
        game: game,
        statisticsService: _statisticsService,
      ),
    );
  }
}

// ============= TOURNAMENT BRACKET VIEW =============

class TournamentBracketView extends StatefulWidget {
  final List<Team> teams;
  final List<Game> games;
  final int competitionId;
  final VoidCallback onRefresh;

  const TournamentBracketView({
    super.key,
    required this.teams,
    required this.games,
    required this.competitionId,
    required this.onRefresh,
  });

  @override
  State<TournamentBracketView> createState() => _TournamentBracketViewState();
}

class _TournamentBracketViewState extends State<TournamentBracketView> with SingleTickerProviderStateMixin {
  late TabController _formatTabController;
  late GameService _gameService;
  late StageService _stageService;
  late CompetitionService _competitionService;
  Map<String, List<TeamGroupStats>> _groups = {};
  List<List<Game?>> _playoffRounds = [];
  
  @override
  void initState() {
    super.initState();
    _formatTabController = TabController(length: 3, vsync: this);
    _gameService = getIt<GameService>();
    _stageService = getIt<StageService>();
    _competitionService = getIt<CompetitionService>();
    _initializeBracket();
  }

  @override
  void dispose() {
    _formatTabController.dispose();
    super.dispose();
  }

  void _initializeBracket() {
    // Группируем игры по раундам для плей-офф
    final stageGames = <String, List<Game>>{};
    for (final game in widget.games) {
      final stage = game.stageName ?? 'Не определен';
      stageGames.putIfAbsent(stage, () => []).add(game);
    }
    
    // Определяем структуру плей-офф на основе реальных стадий
    final playoffStages = <String>[];
    for (final stage in stageGames.keys) {
      if (stage.contains('финал') || stage.contains('Финал') || 
          stage.contains('1/') || stage.contains('раунд') || stage.contains('Раунд')) {
        playoffStages.add(stage);
      }
    }
    
    // Сортируем стадии по порядку (от ранних к поздним)
    playoffStages.sort((a, b) => _getStageOrder(a).compareTo(_getStageOrder(b)));
    
    _playoffRounds = playoffStages.map((stage) {
      return stageGames[stage]?.cast<Game?>() ?? <Game?>[];
    }).toList();
    
    // Загружаем групповые игры
    _loadGroupsFromGames(widget.games);
  }

  int _getStageOrder(String stageName) {
    // Определяем порядок стадий для правильной сортировки
    if (stageName.contains('1/8')) return 1;
    if (stageName.contains('1/4')) return 2;
    if (stageName.contains('1/2')) return 3;
    if (stageName.contains('Финал') || stageName.contains('финал')) return 4;
    if (stageName.contains('Раунд') || stageName.contains('раунд')) {
      // Извлекаем номер раунда
      final match = RegExp(r'(\d+)').firstMatch(stageName);
      if (match != null) {
        return int.parse(match.group(1)!);
      }
    }
    return 999; // Неизвестные стадии в конец
  }
  
  Future<void> _loadGroupsFromApi() async {
    try {
      // Загружаем все игры соревнования
      final gameService = getIt<CompetitionService>();
      final games = await gameService.getCompetitionGames(widget.competitionId);
      
      _loadGroupsFromGames(games);
      
    } catch (e) {
      print('Ошибка загрузки групп: $e');
    }
  }
  
  void _loadGroupsFromGames(List<Game> games) {
    // Группируем игры по названию стадии (только групповые)
    final groupGames = <String, List<Game>>{};
    for (final game in games) {
      final stageName = game.stageName ?? '';
      // Фильтруем только группы (Группа A, Группа B, и т.д.)
      if (stageName.startsWith('Группа ')) {
        groupGames.putIfAbsent(stageName, () => []).add(game);
      }
    }
    
    // Преобразуем в Map<String, List<TeamGroupStats>> для отображения
    setState(() {
      _groups.clear();
      for (final entry in groupGames.entries) {
        final groupName = entry.key;
        final groupGamesList = entry.value;
        
        // Создаем Map для хранения статистики каждой команды
        final teamStatsMap = <int, TeamGroupStats>{};
        
        // Инициализируем статистику для всех команд из игр
        for (final game in groupGamesList) {
          if (game.homeTeamId != null && game.homeTeamName != null) {
            if (!teamStatsMap.containsKey(game.homeTeamId)) {
              teamStatsMap[game.homeTeamId!] = TeamGroupStats(
                team: Team(
                  id: game.homeTeamId!,
                  teamName: game.homeTeamName!,
                  teamCity: '',
                ),
              );
            }
          }
          if (game.awayTeamId != null && game.awayTeamName != null) {
            if (!teamStatsMap.containsKey(game.awayTeamId)) {
              teamStatsMap[game.awayTeamId!] = TeamGroupStats(
                team: Team(
                  id: game.awayTeamId!,
                  teamName: game.awayTeamName!,
                  teamCity: '',
                ),
              );
            }
          }
        }
        
        // Обрабатываем каждую игру для подсчета статистики
        for (final game in groupGamesList) {
          final homeTeamId = game.homeTeamId;
          final awayTeamId = game.awayTeamId;
          
          if (homeTeamId == null || awayTeamId == null) continue;
          
          final homeStats = teamStatsMap[homeTeamId]!;
          final awayStats = teamStatsMap[awayTeamId]!;
          
          // Проверяем, завершена ли игра
          final isFinished = game.gameStatus?.toLowerCase() == 'завершена' || 
                           game.gameStatus?.toLowerCase() == 'finished' ||
                           game.gameWinnerId != null;
          
          if (!isFinished) continue; // Пропускаем незавершенные игры
          
          // Получаем очки из счета игры
          final homeScore = game.homeTeamScore ?? 0;
          final awayScore = game.awayTeamScore ?? 0;
          
          // Обновляем статистику
          final newHomeStats = homeStats.copyWith(
            gamesPlayed: homeStats.gamesPlayed + 1,
            goalsFor: homeStats.goalsFor + homeScore,
            goalsAgainst: homeStats.goalsAgainst + awayScore,
            goalDifference: (homeStats.goalsFor + homeScore) - (homeStats.goalsAgainst + awayScore),
          );
          
          final newAwayStats = awayStats.copyWith(
            gamesPlayed: awayStats.gamesPlayed + 1,
            goalsFor: awayStats.goalsFor + awayScore,
            goalsAgainst: awayStats.goalsAgainst + homeScore,
            goalDifference: (awayStats.goalsFor + awayScore) - (awayStats.goalsAgainst + homeScore),
          );
          
          // Определяем победителя
          if (game.gameWinnerId != null) {
            if (game.gameWinnerId == homeTeamId) {
              // Домашняя команда победила
              teamStatsMap[homeTeamId] = newHomeStats.copyWith(
                wins: newHomeStats.wins + 1,
                points: newHomeStats.points + 1, // 1 победа = 1 очко
              );
              teamStatsMap[awayTeamId] = newAwayStats.copyWith(
                losses: newAwayStats.losses + 1,
              );
            } else {
              // Гостевая команда победила
              teamStatsMap[awayTeamId] = newAwayStats.copyWith(
                wins: newAwayStats.wins + 1,
                points: newAwayStats.points + 1, // 1 победа = 1 очко
              );
              teamStatsMap[homeTeamId] = newHomeStats.copyWith(
                losses: newHomeStats.losses + 1,
              );
            }
          } else if (homeScore == awayScore) {
            // Ничья (если поддерживается)
            teamStatsMap[homeTeamId] = newHomeStats.copyWith(
              draws: newHomeStats.draws + 1,
            );
            teamStatsMap[awayTeamId] = newAwayStats.copyWith(
              draws: newAwayStats.draws + 1,
            );
          }
        }
        
        // Преобразуем в список и сортируем по очкам (затем по разнице очков)
        final sortedStats = teamStatsMap.values.toList()
          ..sort((a, b) {
            // Сначала по очкам (по убыванию)
            if (a.points != b.points) {
              return b.points.compareTo(a.points);
            }
            // Затем по разнице очков (по убыванию)
            if (a.goalDifference != b.goalDifference) {
              return b.goalDifference.compareTo(a.goalDifference);
            }
            // Затем по забитым голам (по убыванию)
            return b.goalsFor.compareTo(a.goalsFor);
          });
        
        _groups[groupName] = sortedStats;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Заголовок и кнопки действий
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Турнирная сетка',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                  final isCoach = state is AuthAuthenticated && state.user.isCoach;
                  final isJudge = state is AuthAuthenticated && state.user.isJudge;
                  if (isPlayer || isCoach || isJudge) {
                    return const SizedBox.shrink();
                  }
                  return PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (value) {
                      switch (value) {
                        case 'generate':
                          _showGenerateDialog();
                          break;
                        case 'clear':
                          _clearBracket();
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'generate',
                        child: Row(
                          children: [
                            Icon(Icons.shuffle, size: 20),
                            SizedBox(width: 8),
                            Text('Сгенерировать сетку'),
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'clear',
                        child: Row(
                          children: [
                            Icon(Icons.clear_all, size: 20),
                            SizedBox(width: 8),
                            Text('Очистить сетку'),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),

        // Табы форматов
        TabBar(
          controller: _formatTabController,
          tabs: const [
            Tab(icon: Icon(Icons.account_tree), text: 'Плей-офф'),
            Tab(icon: Icon(Icons.grid_view), text: 'Группы'),
            Tab(icon: Icon(Icons.merge_type), text: 'Смешанный'),
          ],
        ),

        // Контент
        Expanded(
          child: TabBarView(
            controller: _formatTabController,
            children: [
              _buildPlayoffView(),
              _buildGroupsView(),
              _buildMixedView(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayoffView() {
    if (_playoffRounds.isEmpty || _playoffRounds.every((round) => round.isEmpty)) {
      return _buildEmptyState(
        icon: Icons.account_tree,
        title: 'Турнирная сетка пуста',
        subtitle: 'Создайте турнир или добавьте игры вручную',
        actionLabel: 'Создать турнир',
        onAction: () => _showGenerateDialog(),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < _playoffRounds.length; i++)
              _buildPlayoffRound(i),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayoffRound(int roundIndex) {
    final games = _playoffRounds[roundIndex];
    
    // Получаем название раунда из первой игры
    String roundName = 'Раунд ${roundIndex + 1}';
    if (games.isNotEmpty && games.first != null) {
      roundName = games.first!.stageName ?? roundName;
    }
    
    return Container(
      margin: const EdgeInsets.only(right: 24),
      child: Column(
        children: [
          // Заголовок раунда
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              roundName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade900,
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Игры раунда
          ...games.asMap().entries.map((entry) {
            final game = entry.value;
            return _buildPlayoffGameCard(game, roundIndex, entry.key);
          }),
        ],
      ),
    );
  }

  Widget _buildPlayoffGameCard(Game? game, int roundIndex, int gameIndex) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
        final isCoach = state is AuthAuthenticated && state.user.isCoach;
        final isJudge = state is AuthAuthenticated && state.user.isJudge;
        return InkWell(
          onLongPress: (game != null && !isPlayer && !isCoach && !isJudge) ? () => _showEditGameDialog(game) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 200,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: game != null
                ? _buildGameContent(game, isPlayer)
                : _buildEmptyGameSlot(roundIndex, gameIndex),
          ),
        );
      },
    );
  }

  Widget _buildGameContent(Game game, bool isPlayer) {
    final isHomeWinner = game.gameWinnerId == game.homeTeamId;
    final isAwayWinner = game.gameWinnerId == game.awayTeamId;

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final isCoach = state is AuthAuthenticated && state.user.isCoach;
        final isJudge = state is AuthAuthenticated && state.user.isJudge;
        final isReadOnly = isPlayer || isCoach || isJudge;
        return InkWell(
          onTap: isReadOnly ? null : () => _showWinnerSelectionDialog(game),
          child: Column(
            children: [
          // Команда 1
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isHomeWinner ? Colors.amber.shade50 : Colors.transparent,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: isHomeWinner 
                ? Border.all(color: Colors.amber, width: 2)
                : null,
            ),
            child: Row(
              children: [
                if (isHomeWinner)
                  const Icon(Icons.emoji_events, size: 16, color: Colors.amber),
                if (isHomeWinner)
                  const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    game.homeTeamName ?? 'Команда ${game.homeTeamId}',
                    style: TextStyle(
                      fontWeight: isHomeWinner ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                // Счет домашней команды (из статистики)
                Expanded(
                  child: _BracketScoreDisplay(
                    game: game,
                    isHomeTeam: true,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.grey[300]),
          // Команда 2
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isAwayWinner ? Colors.amber.shade50 : Colors.transparent,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12),
              ),
              border: isAwayWinner 
                ? Border.all(color: Colors.amber, width: 2)
                : null,
            ),
            child: Row(
              children: [
                if (isAwayWinner)
                  const Icon(Icons.emoji_events, size: 16, color: Colors.amber),
                if (isAwayWinner)
                  const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    game.awayTeamName ?? 'Команда ${game.awayTeamId}',
                    style: TextStyle(
                      fontWeight: isAwayWinner ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                // Счет гостевой команды (из статистики)
                Expanded(
                  child: _BracketScoreDisplay(
                    game: game,
                    isHomeTeam: false,
                  ),
                ),
              ],
            ),
          ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyGameSlot(int roundIndex, int gameIndex) {
    return InkWell(
      onTap: () => _showAddGameDialog(roundIndex, gameIndex),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 100,
        padding: const EdgeInsets.all(12),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_circle_outline, color: Colors.grey[400]),
              const SizedBox(height: 4),
              Text(
                'Добавить игру',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsView() {
    if (_groups.isEmpty) {
      return _buildEmptyState(
        icon: Icons.grid_view,
        title: 'Группы не созданы',
        subtitle: 'Сгенерируйте групповой этап',
        actionLabel: 'Создать группы',
        onAction: () => _showGenerateGroupsDialog(),
      );
    }

    // Проверяем, есть ли уже плей-офф игры
    final hasPlayoffGames = _playoffRounds.any((round) => round.isNotEmpty);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Кнопка для создания плей-офф (если еще нет)
        if (!hasPlayoffGames)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            child: Card(
              color: Colors.amber.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.emoji_events, color: Colors.amber.shade900),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Групповой этап завершен?',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Если все игры в группах завершены, вы можете создать плей-офф.\n'
                      'Система автоматически определит структуру (финал или полуфиналы + финал).',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _generatePlayoffFromGroups,
                        icon: const Icon(Icons.tour),
                        label: const Text('Создать плей-офф'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        
        // Список групп
        ..._groups.entries.map((entry) {
          return _buildGroupCard(entry.key, entry.value);
        }),
      ],
    );
  }

  Widget _buildGroupCard(String groupName, List<TeamGroupStats> teamsStats) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    groupName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple.shade900,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '${teamsStats.length} команд',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Таблица с заголовками
            Table(
              columnWidths: const {
                0: FixedColumnWidth(40), // Место
                1: FlexColumnWidth(3),  // Команда
                2: FixedColumnWidth(50), // И
                3: FixedColumnWidth(50), // В
                4: FixedColumnWidth(50), // П
                5: FixedColumnWidth(50), // О
                6: FixedColumnWidth(50), // Разница
              },
              children: [
                // Заголовок таблицы
                TableRow(
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  children: [
                    _buildTableCell('М', isHeader: true),
                    _buildTableCell('Команда', isHeader: true),
                    _buildTableCell('И', isHeader: true),
                    _buildTableCell('В', isHeader: true),
                    _buildTableCell('П', isHeader: true),
                    _buildTableCell('О', isHeader: true, isPoints: true),
                    _buildTableCell('±', isHeader: true),
                  ],
                ),
                // Данные команд
                ...teamsStats.asMap().entries.map((entry) {
                  final index = entry.key;
                  final stats = entry.value;
                  final isTopTeam = index < 2; // Первые две команды выделяем
                  
                  return TableRow(
                    decoration: isTopTeam
                        ? BoxDecoration(color: Colors.green.shade50)
                        : null,
                    children: [
                      _buildTableCell(
                        '${index + 1}',
                        isBold: isTopTeam,
                        color: isTopTeam ? Colors.green.shade900 : null,
                      ),
                      _buildTableCell(
                        stats.team.teamName,
                        isBold: isTopTeam,
                        color: isTopTeam ? Colors.green.shade900 : null,
                      ),
                      _buildTableCell('${stats.gamesPlayed}'),
                      _buildTableCell('${stats.wins}'),
                      _buildTableCell('${stats.losses}'),
                      _buildTableCell(
                        '${stats.points}',
                        isBold: true,
                        isPoints: true,
                        color: isTopTeam ? Colors.green.shade900 : Colors.blue.shade900,
                      ),
                      _buildTableCell(
                        stats.goalDifference > 0
                            ? '+${stats.goalDifference}'
                            : '${stats.goalDifference}',
                        color: stats.goalDifference > 0
                            ? Colors.green.shade700
                            : stats.goalDifference < 0
                                ? Colors.red.shade700
                                : null,
                      ),
                    ],
                  );
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    bool isBold = false,
    bool isPoints = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: isHeader || isBold ? FontWeight.bold : FontWeight.normal,
          fontSize: isHeader ? 12 : 14,
          color: color ?? (isHeader ? Colors.grey[800] : Colors.black87),
        ),
      ),
    );
  }

  Widget _buildMixedView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Сначала группы
          if (_groups.isNotEmpty) ...[
            Text(
              'Групповой этап',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...(_groups.entries.map((entry) => _buildGroupCard(entry.key, entry.value))),
            const Divider(height: 32),
          ],
          
          // Затем плей-офф
          Text(
            'Плей-офф',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < _playoffRounds.length; i++)
                  _buildPlayoffRound(i),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          // Кнопка скрыта для игроков и тренеров
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, state) {
              final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
              final isCoach = state is AuthAuthenticated && state.user.isCoach;
              if (isPlayer || isCoach) {
                return const SizedBox.shrink();
              }
              return ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.shuffle),
                label: Text(actionLabel),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showGenerateDialog() {
    if (widget.teams.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Нет команд для создания турнира'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => TournamentTypeDialog(
        teams: widget.teams,
        startDate: DateTime.now(),
        endDate: DateTime.now().add(const Duration(days: 7)),
      ),
    ).then((settings) {
      if (settings != null) {
        _generateTournament(settings);
      }
    });
  }

  Future<void> _generateTournament(TournamentSettings settings) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              SizedBox(width: 12),
              Text('Генерация турнира...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );

      final tournamentService = TournamentGeneratorService(
        getIt<GameService>(),
        getIt<StageService>(),
      );

      final result = await tournamentService.generateTournament(
        teams: widget.teams,
        competitionId: widget.competitionId,
        settings: settings,
      );

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text(result.message)),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Обновляем данные
      widget.onRefresh();
      
    } catch (e) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Ошибка генерации турнира: $e'),
              ),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showGenerateGroupsDialog() {
    int groupCount = 2;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Создать группы'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Сколько групп создать?'),
              const SizedBox(height: 16),
              Slider(
                value: groupCount.toDouble(),
                min: 2,
                max: 8,
                divisions: 6,
                label: groupCount.toString(),
                onChanged: (value) {
                  setState(() {
                    groupCount = value.toInt();
                  });
                },
              ),
              Text('Групп: $groupCount'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(context);
                await _generateGroups(groupCount);
              },
              child: const Text('Создать'),
            ),
          ],
        ),
      ),
    );
  }



  Future<void> _generateGroups(int groupCount) async {

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              SizedBox(width: 12),
              Text('Генерация групповых игр...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );

      final teams = List<Team>.from(widget.teams)..shuffle();
      final teamsPerGroup = (teams.length / groupCount).ceil();
      
      int totalGames = 0;
      
      // Создаем группы
      setState(() {
        _groups.clear();
      });

      for (int i = 0; i < groupCount; i++) {
        final groupName = String.fromCharCode(65 + i); // A, B, C, ...
        final start = i * teamsPerGroup;
        final end = (start + teamsPerGroup).clamp(0, teams.length);
        final groupTeams = List<Team>.from(teams.sublist(start, end));
        
        // Сохраняем группы с начальной статистикой (будет обновлена после загрузки)
        setState(() {
          _groups['Группа $groupName'] = groupTeams.map((team) => TeamGroupStats(team: team)).toList();
        });

        // Создаем стадию для группы
        final stage = Stage(
          stageName: 'Группа $groupName',
          competitionId: widget.competitionId,
          stageOrder: i + 1,
          stageType: 'group',
        );
        
        final createdStage = await _stageService.createStage(stage);
        if (createdStage == null) {
          throw Exception('Не удалось создать стадию для группы $groupName');
        }

        // Создаем игры внутри группы (каждый с каждым)
        for (int j = 0; j < groupTeams.length; j++) {
          for (int k = j + 1; k < groupTeams.length; k++) {
            final team1 = groupTeams[j];
            final team2 = groupTeams[k];
            
            final game = Game(
              id: 0,
              stageId: createdStage.id!,
              homeTeamId: team1.id,
              awayTeamId: team2.id,
              homeTeamName: team1.teamName,
              awayTeamName: team2.teamName,
              stageName: createdStage.stageName,
              gameStatus: 'Запланирована',
              gameDate: DateTime.now().add(Duration(days: totalGames + 1)),
            );
            
            await _gameService.createGame(game);
            totalGames++;
          }
        }
      }

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Создано $groupCount групп и $totalGames игр'),
              ),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Обновляем данные страницы
      widget.onRefresh();
      
      // Загружаем созданные игры обратно из API для отображения
      await _loadGroupsFromApi();
      
    } catch (e) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Ошибка: $e'),
              ),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _generatePlayoffFromGroups() async {
    try {
      // Проверяем наличие групп
      if (_groups.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Нет групп для создания плей-офф'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Проверяем, что все игры завершены
      final allGames = await _competitionService.getCompetitionGames(widget.competitionId);
      final validGroupNames = _groups.keys.toSet();
      final groupGames = allGames.where((g) {
        final stageName = g.stageName ?? '';
        return validGroupNames.contains(stageName);
      }).toList();

      final unfinishedGames = groupGames.where((g) {
        final isFinished = g.gameStatus?.toLowerCase() == 'завершена' || 
                          g.gameStatus?.toLowerCase() == 'finished' ||
                          g.gameWinnerId != null;
        return !isFinished;
      }).toList();

      if (unfinishedGames.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Не все игры завершены. Незавершено: ${unfinishedGames.length}'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Показываем диалог выбора количества команд
      final selectedCount = await showDialog<int>(
        context: context,
        builder: (context) => _PlayoffTeamsCountDialog(),
      );

      if (selectedCount == null) {
        return; // Пользователь отменил
      }

      // Выбираем первые команды из каждой группы
      // selectedCount определяет сколько команд брать из каждой группы (1 или 2)
      final playoffTeams = <Team>[];
      
      for (final entry in _groups.entries) {
        final teamsStats = entry.value;
        
        if (teamsStats.isEmpty) continue;
        
        // Фильтруем игры только для этой группы
        final groupName = entry.key;
        final currentGroupGames = groupGames.where((g) => g.stageName == groupName).toList();
        
        // Берем первые N команд из группы (с учетом ничьих)
        final selectedTeams = _selectTeamsForPlayoff(teamsStats, selectedCount, currentGroupGames);
        playoffTeams.addAll(selectedTeams);
      }

      // Если команд больше чем нужно - берем первые N
      // Для 2 команд: берем 1-ю из каждой группы = группы.length команд
      // Для 4 команд: берем первые 2 из каждой группы = группы.length * 2 команд
      final totalTeamsNeeded = selectedCount == 2 ? _groups.length : _groups.length * 2;
      final finalTeams = playoffTeams.length >= totalTeamsNeeded 
          ? playoffTeams.take(totalTeamsNeeded).toList()
          : playoffTeams;

      if (finalTeams.length < 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Недостаточно команд для плей-офф. Нужно минимум 2 команды'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      // Показываем индикатор загрузки
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              SizedBox(width: 12),
              Text('Создание плей-офф...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );

      // Создаем плей-офф напрямую
      await _createPlayoffFromTeams(finalTeams, selectedCount);

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Плей-офф создан из ${playoffTeams.length} команд'),
              ),
            ],
          ),
          backgroundColor: Colors.green,
        ),
      );

      // Обновляем данные
      widget.onRefresh();

    } catch (e) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Ошибка создания плей-офф: $e'),
              ),
            ],
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Выбирает команды для плей-офф с обработкой ничьих
  /// 
  /// Варианты разрешения ничьих:
  /// 1. По разнице очков (goalDifference)
  /// 2. По забитым голам (goalsFor)
  /// 3. По пропущенным голам (goalsAgainst) - меньше лучше
  /// 4. По личной встрече (head-to-head) - больше очков лучше
  /// 5. Если все равно ничья - берем все команды с одинаковыми очками
  List<Team> _selectTeamsForPlayoff(
    List<TeamGroupStats> teamsStats,
    int count,
    List<Game> games,
  ) {
    if (teamsStats.length < count) {
      return teamsStats.map((s) => s.team).toList();
    }

    final selectedTeams = <Team>[];
    int currentIndex = 0;

    while (selectedTeams.length < count && currentIndex < teamsStats.length) {
      final currentStats = teamsStats[currentIndex];
      final teamsWithSamePoints = <TeamGroupStats>[];
      
      // Находим все команды с такими же очками
      for (int i = currentIndex; i < teamsStats.length; i++) {
        if (teamsStats[i].points == currentStats.points) {
          teamsWithSamePoints.add(teamsStats[i]);
        } else {
          break;
        }
      }

      // Если только одна команда с такими очками - берем её
      if (teamsWithSamePoints.length == 1) {
        selectedTeams.add(teamsWithSamePoints[0].team);
        currentIndex++;
      } else {
        // Несколько команд с одинаковыми очками - разрешаем ничью
        final resolvedTeams = _resolveTie(teamsWithSamePoints, games);
        
        // Берем столько, сколько нужно
        for (int i = 0; i < resolvedTeams.length && selectedTeams.length < count; i++) {
          selectedTeams.add(resolvedTeams[i]);
        }
        
        currentIndex += teamsWithSamePoints.length;
      }
    }

    return selectedTeams;
  }

  /// Вычисляет очки команды в личных встречах с другими командами
  /// 
  /// Победа = 1 очко, поражение = 0 очков
  /// Учитываются все встречи между командами (на случай если они играли несколько раз)
  int _getHeadToHeadPoints(int teamId, List<Team> opponentTeams, List<Game> games) {
    int points = 0;
    
    for (final opponent in opponentTeams) {
      if (opponent.id == teamId) continue;
      
      // Ищем все игры между этими командами
      for (final game in games) {
        if (game.gameWinnerId == null) continue; // Пропускаем незавершенные игры
        
        final isHomeGame = game.homeTeamId == teamId && game.awayTeamId == opponent.id;
        final isAwayGame = game.homeTeamId == opponent.id && game.awayTeamId == teamId;
        
        if (isHomeGame || isAwayGame) {
          // Если команда победила - добавляем очко
          if (game.gameWinnerId == teamId) {
            points += 1;
          }
          // Не делаем break - учитываем все встречи
        }
      }
    }
    
    return points;
  }

  /// Разрешает ничью между командами с одинаковыми очками
  /// 
  /// Критерии (в порядке приоритета):
  /// 1. Разница очков (goalDifference) - больше лучше
  /// 2. Забитые голы (goalsFor) - больше лучше
  /// 3. Меньше пропущенных голов (goalsAgainst) - меньше лучше
  /// 4. Очки в личных встречах (head-to-head) - больше лучше
  /// 5. Если все равно - возвращаем всех
  List<Team> _resolveTie(List<TeamGroupStats> teamsStats, List<Game> games) {
    if (teamsStats.isEmpty) return [];
    if (teamsStats.length == 1) return [teamsStats[0].team];

    // Критерий 1: Сортируем по разнице очков
    teamsStats.sort((a, b) => b.goalDifference.compareTo(a.goalDifference));
    
    // Группируем по разнице очков
    final groupedByDiff = <int, List<TeamGroupStats>>{};
    for (final team in teamsStats) {
      groupedByDiff.putIfAbsent(team.goalDifference, () => []).add(team);
    }

    // Если есть разница - берем лучших
    final bestDiff = groupedByDiff.keys.reduce((a, b) => a > b ? a : b);
    if (groupedByDiff[bestDiff]!.length == 1) {
      return [groupedByDiff[bestDiff]![0].team];
    }

    // Критерий 2: Если разница одинаковая - сортируем по забитым голам
    final teamsWithSameDiff = groupedByDiff[bestDiff]!;
    teamsWithSameDiff.sort((a, b) => b.goalsFor.compareTo(a.goalsFor));

    // Группируем по забитым голам
    final groupedByGoals = <int, List<TeamGroupStats>>{};
    for (final team in teamsWithSameDiff) {
      groupedByGoals.putIfAbsent(team.goalsFor, () => []).add(team);
    }

    // Если есть разница - берем лучших
    final bestGoals = groupedByGoals.keys.reduce((a, b) => a > b ? a : b);
    if (groupedByGoals[bestGoals]!.length == 1) {
      return [groupedByGoals[bestGoals]![0].team];
    }

    // Критерий 3: Меньше пропущенных голов (меньше лучше, поэтому reverse)
    final teamsWithSameGoals = groupedByGoals[bestGoals]!;
    teamsWithSameGoals.sort((a, b) => a.goalsAgainst.compareTo(b.goalsAgainst));

    // Группируем по пропущенным голам
    final groupedByGoalsAgainst = <int, List<TeamGroupStats>>{};
    for (final team in teamsWithSameGoals) {
      groupedByGoalsAgainst.putIfAbsent(team.goalsAgainst, () => []).add(team);
    }

    // Если есть разница - берем лучших (меньше пропущенных = лучше)
    final bestGoalsAgainst = groupedByGoalsAgainst.keys.reduce((a, b) => a < b ? a : b);
    if (groupedByGoalsAgainst[bestGoalsAgainst]!.length == 1) {
      return [groupedByGoalsAgainst[bestGoalsAgainst]![0].team];
    }

    // Критерий 4: Очки в личных встречах
    final teamsWithSameGoalsAgainst = groupedByGoalsAgainst[bestGoalsAgainst]!;
    final opponentTeams = teamsWithSameGoalsAgainst.map((s) => s.team).toList();
    
    // Вычисляем очки в личных встречах для каждой команды
    final headToHeadPoints = <int, int>{}; // teamId -> points
    for (final stats in teamsWithSameGoalsAgainst) {
      headToHeadPoints[stats.team.id] = _getHeadToHeadPoints(
        stats.team.id,
        opponentTeams,
        games,
      );
    }

    // Сортируем по очкам в личных встречах (по убыванию)
    teamsWithSameGoalsAgainst.sort((a, b) {
      final pointsA = headToHeadPoints[a.team.id] ?? 0;
      final pointsB = headToHeadPoints[b.team.id] ?? 0;
      return pointsB.compareTo(pointsA);
    });

    // Группируем по очкам в личных встречах
    final groupedByHeadToHead = <int, List<TeamGroupStats>>{};
    for (final team in teamsWithSameGoalsAgainst) {
      final points = headToHeadPoints[team.team.id] ?? 0;
      groupedByHeadToHead.putIfAbsent(points, () => []).add(team);
    }

    // Если есть разница - берем лучших
    final bestHeadToHead = groupedByHeadToHead.keys.reduce((a, b) => a > b ? a : b);
    if (groupedByHeadToHead[bestHeadToHead]!.length == 1) {
      return [groupedByHeadToHead[bestHeadToHead]![0].team];
    }

    // Если все равно ничья - возвращаем все команды
    return groupedByHeadToHead[bestHeadToHead]!.map((s) => s.team).toList();
  }

  /// Создает плей-офф из выбранных команд
  Future<void> _createPlayoffFromTeams(List<Team> teams, int teamsPerGroup) async {
    // Определяем структуру плей-офф
    List<String> playoffRounds;
    
    if (teams.length == 2) {
      playoffRounds = ['Финал'];
    } else if (teams.length == 4) {
      playoffRounds = ['1/2 финала', 'Финал'];
    } else {
      // Для других случаев - создаем несколько раундов
      playoffRounds = [];
      int currentTeams = teams.length;
      while (currentTeams > 1) {
        if (currentTeams == 2) {
          playoffRounds.add('Финал');
        } else if (currentTeams == 4) {
          playoffRounds.add('1/2 финала');
        } else {
          playoffRounds.add('Раунд ${playoffRounds.length + 1}');
        }
        currentTeams = (currentTeams / 2).ceil();
      }
    }

    // Создаем стадии
    final stages = <Stage>[];
    for (int i = 0; i < playoffRounds.length; i++) {
      final stage = Stage(
        stageName: playoffRounds[i],
        competitionId: widget.competitionId,
        stageOrder: _groups.length + i + 1,
        stageType: 'playoff',
      );
      
      final createdStage = await _stageService.createStage(stage);
      if (createdStage != null) {
        stages.add(createdStage);
      }
    }

    // Создаем игры для первого раунда
    if (stages.isNotEmpty) {
      final firstRoundStage = stages[0];
      int gamesInRound = teams.length ~/ 2;
      
      for (int i = 0; i < gamesInRound; i++) {
        final team1 = teams[i * 2];
        final team2 = i * 2 + 1 < teams.length ? teams[i * 2 + 1] : null;
        
        final game = Game(
          id: 0,
          stageId: firstRoundStage.id!,
          homeTeamId: team1.id,
          awayTeamId: team2?.id,
          homeTeamName: team1.teamName,
          awayTeamName: team2?.teamName ?? 'TBD',
          stageName: firstRoundStage.stageName,
          gameStatus: 'Запланирована',
          gameDate: DateTime.now().add(Duration(days: i + 1)),
        );
        
        await _gameService.createGame(game);
      }
    }
  }

  void _clearBracket() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Очистить сетку?'),
        content: const Text('Все группы и плей-офф структура будут удалены.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _groups.clear();
                _playoffRounds.clear();
              });
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Очистить'),
          ),
        ],
      ),
    );
  }

  void _showAddGameDialog(int roundIndex, int gameIndex) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Функция добавления игры в разработке')),
    );
  }

  void _showEditGameDialog(Game game) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать игру'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Поменять команды местами'),
              onTap: () {
                Navigator.pop(context);
                _swapTeams(game);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Изменить команды'),
              onTap: () {
                Navigator.pop(context);
                _showChangeTeamsDialog(game);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Удалить игру', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteGame(game);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }

  Future<void> _swapTeams(Game game) async {
    try {
      await _gameService.patchGame(
        game.id,
        {
          'team_one': game.awayTeamId,
          'team_two': game.homeTeamId,
        },
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Команды поменяны местами'),
          backgroundColor: Colors.green,
        ),
      );

      widget.onRefresh();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showChangeTeamsDialog(Game game) {
    Team? selectedTeam1 = widget.teams.firstWhere(
      (t) => t.id == game.homeTeamId,
      orElse: () => widget.teams.first,
    );
    Team? selectedTeam2 = widget.teams.firstWhere(
      (t) => t.id == game.awayTeamId,
      orElse: () => widget.teams.length > 1 ? widget.teams[1] : widget.teams.first,
    );

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Изменить команды'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<Team>(
                value: selectedTeam1,
                decoration: const InputDecoration(labelText: 'Первая команда'),
                items: widget.teams.map((team) {
                  return DropdownMenuItem(
                    value: team,
                    child: Text(team.teamName),
                  );
                }).toList(),
                onChanged: (team) {
                  setState(() {
                    selectedTeam1 = team;
                  });
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Team>(
                value: selectedTeam2,
                decoration: const InputDecoration(labelText: 'Вторая команда'),
                items: widget.teams.map((team) {
                  return DropdownMenuItem(
                    value: team,
                    child: Text(team.teamName),
                  );
                }).toList(),
                onChanged: (team) {
                  setState(() {
                    selectedTeam2 = team;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _updateGameTeams(game, selectedTeam1!, selectedTeam2!);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateGameTeams(Game game, Team team1, Team team2) async {
    try {
      await _gameService.patchGame(
        game.id,
        {
          'team_one': team1.id,
          'team_two': team2.id,
        },
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Команды обновлены'),
          backgroundColor: Colors.green,
        ),
      );

      widget.onRefresh();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteGame(Game game) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить игру?'),
        content: const Text('Это действие нельзя отменить.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _gameService.deleteGame(game.id);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Игра удалена'),
            backgroundColor: Colors.green,
          ),
        );

        widget.onRefresh();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ============= WINNER SELECTION & TEAM ADVANCEMENT =============

  void _showWinnerSelectionDialog(Game game) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выбрать победителя'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (game.homeTeamId != null)
              ListTile(
                leading: Icon(
                  game.gameWinnerId == game.homeTeamId 
                    ? Icons.emoji_events 
                    : Icons.sports_basketball,
                  color: game.gameWinnerId == game.homeTeamId 
                    ? Colors.amber 
                    : null,
                ),
                title: Text(
                  game.homeTeamName ?? 'Команда ${game.homeTeamId}',
                  style: TextStyle(
                    fontWeight: game.gameWinnerId == game.homeTeamId 
                      ? FontWeight.bold 
                      : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _selectWinnerAndAdvance(game, game.homeTeamId, game.homeTeamName);
                },
              ),
            if (game.awayTeamId != null)
              ListTile(
                leading: Icon(
                  game.gameWinnerId == game.awayTeamId 
                    ? Icons.emoji_events 
                    : Icons.sports_basketball,
                  color: game.gameWinnerId == game.awayTeamId 
                    ? Colors.amber 
                    : null,
                ),
                title: Text(
                  game.awayTeamName ?? 'Команда ${game.awayTeamId}',
                  style: TextStyle(
                    fontWeight: game.gameWinnerId == game.awayTeamId 
                      ? FontWeight.bold 
                      : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _selectWinnerAndAdvance(game, game.awayTeamId, game.awayTeamName);
                },
              ),
            if (game.gameWinnerId != null)
              ListTile(
                leading: const Icon(Icons.cancel, color: Colors.red),
                title: const Text('Снять победителя'),
                onTap: () {
                  Navigator.pop(context);
                  _selectWinnerAndAdvance(game, null, null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectWinnerAndAdvance(Game game, int? winnerId, String? winnerName) async {
    try {
      // Обновляем победителя игры
      await _gameService.patchGame(
        game.id,
        {'game_winner': winnerId},
      );

      // Если победитель выбран, продвигаем его в следующий раунд
      if (winnerId != null) {
        await _advanceWinnerToNextRound(game, winnerId, winnerName);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            winnerId != null 
              ? 'Победитель: $winnerName' 
              : 'Победитель снят',
          ),
          backgroundColor: Colors.green,
        ),
      );

      widget.onRefresh();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _advanceWinnerToNextRound(Game game, int winnerId, String? winnerName) async {
    // Определяем следующий раунд
    final currentStage = game.stageName;
    final nextStage = _getNextStage(currentStage);
    
    if (nextStage == null) {
      // Это был финал, турнир завершён!
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.emoji_events, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text('🏆 Поздравляем! $winnerName - победитель турнира!'),
              ),
            ],
          ),
          backgroundColor: Colors.amber.shade800,
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }

    // Ищем или создаём игру в следующем раунде
    final nextRoundGames = widget.games.where((g) => g.stageName == nextStage).toList();
    
    // Определяем номер пары в текущем раунде для определения номера игры в следующем
    final currentRoundGames = widget.games
        .where((g) => g.stageName == currentStage)
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    
    final gameIndexInRound = currentRoundGames.indexWhere((g) => g.id == game.id);
    if (gameIndexInRound == -1) return;
    
    final nextGameIndex = gameIndexInRound ~/ 2;
    final isFirstTeam = gameIndexInRound % 2 == 0;
    
    // Ищем существующую игру в следующем раунде
    if (nextGameIndex < nextRoundGames.length) {
      final nextGame = nextRoundGames[nextGameIndex];
      
      // Обновляем команду в следующей игре
      await _gameService.patchGame(
        nextGame.id,
        {
          if (isFirstTeam) 'team_one': winnerId else 'team_two': winnerId,
        },
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$winnerName продвинулась в $nextStage'),
          backgroundColor: Colors.blue,
        ),
      );
    } else {
      // Создаём новую игру если её ещё нет
      final nextStageData = await _stageService.getCompetitionStages(widget.competitionId);
      final nextStageObj = nextStageData.firstWhere(
        (s) => s.stageName == nextStage,
        orElse: () => Stage(stageName: nextStage, competitionId: widget.competitionId),
      );
      
      if (nextStageObj.id != null) {
        final newGame = Game(
          id: 0,
          stageId: nextStageObj.id!,
          homeTeamId: isFirstTeam ? winnerId : null,
          awayTeamId: isFirstTeam ? null : winnerId,
          homeTeamName: isFirstTeam ? winnerName : null,
          awayTeamName: isFirstTeam ? null : winnerName,
          stageName: nextStage,
          gameStatus: 'Запланирована',
          gameDate: DateTime.now().add(const Duration(days: 7)),
        );
        
        await _gameService.createGame(newGame);
      }
    }
  }

  String? _getNextStage(String? currentStage) {
    final stageOrder = {
      '1/8': '1/4',
      '1/4': '1/2',
      '1/2': 'Финал',
      'Финал': null, // Нет следующего этапа
    };
    
    return stageOrder[currentStage];
  }
}

// ============= PLAYOFF TEAMS COUNT DIALOG =============

class _PlayoffTeamsCountDialog extends StatefulWidget {
  const _PlayoffTeamsCountDialog();

  @override
  State<_PlayoffTeamsCountDialog> createState() => _PlayoffTeamsCountDialogState();
}

class _PlayoffTeamsCountDialogState extends State<_PlayoffTeamsCountDialog> {
  int _selectedCount = 1;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Выберите количество команд для плей-офф'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Сколько команд брать из каждой группы?',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          RadioListTile<int>(
            title: const Text('1 команда из каждой группы'),
            subtitle: const Text('Только первые места'),
            value: 1,
            groupValue: _selectedCount,
            onChanged: (value) {
              setState(() {
                _selectedCount = value!;
              });
            },
          ),
          RadioListTile<int>(
            title: const Text('2 команды из каждой группы'),
            subtitle: const Text('Первое и второе места'),
            value: 2,
            groupValue: _selectedCount,
            onChanged: (value) {
              setState(() {
                _selectedCount = value!;
              });
            },
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'При ничьих по очкам используются дополнительные критерии: разница очков, забитые голы',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _selectedCount),
          child: const Text('Выбрать'),
        ),
      ],
    );
  }
}

// ============= TEAM SELECTION DIALOG =============

class _TeamSelectionDialog extends StatefulWidget {
  final List<Team> teams;

  const _TeamSelectionDialog({required this.teams});

  @override
  State<_TeamSelectionDialog> createState() => _TeamSelectionDialogState();
}

class _TeamSelectionDialogState extends State<_TeamSelectionDialog> {
  final Set<Team> _selectedTeams = {};
  String _searchQuery = '';

  List<Team> get _filteredTeams {
    if (_searchQuery.isEmpty) return widget.teams;
    
    return widget.teams.where((team) {
      final nameLower = team.teamName.toLowerCase();
      final cityLower = team.teamCity.toLowerCase();
      final queryLower = _searchQuery.toLowerCase();
      
      return nameLower.contains(queryLower) || cityLower.contains(queryLower);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredTeams = _filteredTeams;
    
    return Dialog(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Заголовок
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Выберите команды',
                    style: TextStyle(
                      fontSize: 20,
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
            const SizedBox(height: 16),
            
            // Поиск
            TextField(
              decoration: InputDecoration(
                hintText: 'Поиск команд...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 16),
            
            // Счетчик выбранных
            if (_selectedTeams.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Выбрано: ${_selectedTeams.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _selectedTeams.clear();
                        });
                      },
                      child: const Text('Очистить'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            
            // Список команд
            Expanded(
              child: filteredTeams.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Команды не найдены',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredTeams.length,
                    itemBuilder: (context, index) {
                      final team = filteredTeams[index];
                      final isSelected = _selectedTeams.contains(team);
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        color: isSelected ? Colors.blue.shade50 : null,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isSelected ? Colors.blue : null,
                            child: isSelected 
                              ? const Icon(Icons.check, color: Colors.white)
                              : Text(
                                  team.teamName.isNotEmpty 
                                    ? team.teamName[0].toUpperCase()
                                    : '?',
                                ),
                          ),
                          title: Text(
                            team.teamName,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          subtitle: Text(team.teamCity),
                          trailing: isSelected 
                            ? const Icon(Icons.check_circle, color: Colors.blue)
                            : null,
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedTeams.remove(team);
                              } else {
                                _selectedTeams.add(team);
                              }
                            });
                          },
                        ),
                      );
                    },
                  ),
            ),
            const SizedBox(height: 16),
            
            // Кнопки действий
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Отмена'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectedTeams.isEmpty 
                      ? null 
                      : () => Navigator.pop(context, _selectedTeams.toList()),
                    child: Text('Добавить (${_selectedTeams.length})'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Диалог статистики игры
class GameStatisticsDialog extends StatefulWidget {
  final Game game;
  final StatisticsService statisticsService;

  const GameStatisticsDialog({
    super.key,
    required this.game,
    required this.statisticsService,
  });

  @override
  State<GameStatisticsDialog> createState() => _GameStatisticsDialogState();
}

class _GameStatisticsDialogState extends State<GameStatisticsDialog> {
  List<Statistics> _statistics = [];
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

      final stats = await widget.statisticsService.getStatisticsByGame(widget.game.id);
      
      setState(() {
        _statistics = stats;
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
                          'Статистика игры',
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
                    '${widget.game.homeTeamName ?? 'Команда 1'} vs ${widget.game.awayTeamName ?? 'Команда 2'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (widget.game.gameDate != null)
                    Text(
                      '${widget.game.gameDate!.day}.${widget.game.gameDate!.month}.${widget.game.gameDate!.year}',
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
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.analytics_outlined,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              const Text(
                'Статистика не найдена',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Для этой игры пока нет статистики',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _statistics.length,
      itemBuilder: (context, index) {
        final stat = _statistics[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Имя игрока и кнопка редактирования
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        stat.playerName ?? 'Игрок #${stat.playerId}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    // Кнопка редактирования статистики (скрыта для игроков и тренеров)
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        final isPlayer = state is AuthAuthenticated && state.user.isPlayer;
                        final isCoach = state is AuthAuthenticated && state.user.isCoach;
                        if (isPlayer || isCoach) {
                          return const SizedBox.shrink();
                        }
                        return IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          onPressed: () => _showEditStatisticsDialog(stat),
                          tooltip: 'Редактировать статистику',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Статистика в виде таблицы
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
        );
      },
    );
  }

  Widget _buildStatColumn(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          '$value',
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

  Future<void> _showEditStatisticsDialog(Statistics stat) async {
    final pointsController = TextEditingController(text: stat.statisticsPoints.toString());
    final reboundsController = TextEditingController(text: stat.statisticsRebounds.toString());
    final assistsController = TextEditingController(text: stat.statisticsAssists.toString());
    final blocksController = TextEditingController(text: stat.statisticsBlocks.toString());
    final stealsController = TextEditingController(text: stat.statisticsSteals.toString());
    final foulsController = TextEditingController(text: stat.statisticsFouls.toString());

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Редактировать статистику: ${stat.playerName ?? 'Игрок #${stat.playerId}'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: pointsController,
                      decoration: InputDecoration(
                        labelText: 'Очки',
                        prefixIcon: Icon(Icons.star, color: Colors.orange),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: reboundsController,
                      decoration: InputDecoration(
                        labelText: 'Подборы',
                        prefixIcon: Icon(Icons.swap_vert, color: Colors.blue),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: assistsController,
                      decoration: InputDecoration(
                        labelText: 'Передачи',
                        prefixIcon: Icon(Icons.people, color: Colors.green),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: blocksController,
                      decoration: InputDecoration(
                        labelText: 'Блоки',
                        prefixIcon: Icon(Icons.block, color: Colors.purple),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stealsController,
                      decoration: InputDecoration(
                        labelText: 'Перехваты',
                        prefixIcon: Icon(Icons.trending_up, color: Colors.red),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: foulsController,
                      decoration: InputDecoration(
                        labelText: 'Фолы',
                        prefixIcon: Icon(Icons.warning, color: Colors.grey),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              // Валидация и парсинг значений
              int? points = int.tryParse(pointsController.text);
              int? rebounds = int.tryParse(reboundsController.text);
              int? assists = int.tryParse(assistsController.text);
              int? blocks = int.tryParse(blocksController.text);
              int? steals = int.tryParse(stealsController.text);
              int? fouls = int.tryParse(foulsController.text);

              if (points == null || rebounds == null || assists == null ||
                  blocks == null || steals == null || fouls == null) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Все поля должны быть числами'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                return;
              }

              // Проверка на отрицательные значения
              if (points < 0 || rebounds < 0 || assists < 0 ||
                  blocks < 0 || steals < 0 || fouls < 0) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Значения не могут быть отрицательными'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                return;
              }

              try {
                if (stat.id == null) {
                  throw Exception('ID статистики не найден');
                }

                // Обновляем статистику
                final updatedStat = stat.copyWith(
                  statisticsPoints: points,
                  statisticsRebounds: rebounds,
                  statisticsAssists: assists,
                  statisticsBlocks: blocks,
                  statisticsSteals: steals,
                  statisticsFouls: fouls,
                );

                await widget.statisticsService.updateStatistics(stat.id!, updatedStat);

                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Статистика обновлена'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  // Перезагружаем статистику
                  _loadStatistics();
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка обновления: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}

// Виджет для компактного отображения счета в турнирной сетке
class _BracketScoreDisplay extends StatefulWidget {
  final Game game;
  final bool isHomeTeam;

  const _BracketScoreDisplay({
    required this.game,
    required this.isHomeTeam,
  });

  @override
  State<_BracketScoreDisplay> createState() => _BracketScoreDisplayState();
}

class _BracketScoreDisplayState extends State<_BracketScoreDisplay> {
  final GameService _gameService = getIt<GameService>();
  GameScore? _calculatedScore;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadScore();
  }

  Future<void> _loadScore() async {
    setState(() => _isLoading = true);

    try {
      final score = await _gameService.calculateGameScore(widget.game);
      if (mounted) {
        setState(() {
          _calculatedScore = score;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Определяем, какой счет показывать
    int? manualScore;
    int? calculatedScore;

    if (widget.isHomeTeam) {
      manualScore = widget.game.homeTeamScore;
      calculatedScore = _calculatedScore?.homeScore;
    } else {
      manualScore = widget.game.awayTeamScore;
      calculatedScore = _calculatedScore?.awayScore;
    }

    // Приоритет: расчетный счет, если есть; иначе ручной (включая 0)
    final displayScore = calculatedScore ?? manualScore ?? 0;
    final bool isFromStatistics = calculatedScore != null;
    final bool scoresMatch = manualScore != null && 
                             calculatedScore != null && 
                             manualScore == calculatedScore;

    if (_isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isFromStatistics)
          Icon(
            Icons.analytics,
            size: 10,
            color: scoresMatch ? Colors.green[700] : Colors.blue[700],
          ),
        if (isFromStatistics)
          const SizedBox(width: 4),
        Text(
          displayScore.toString(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isFromStatistics 
              ? (scoresMatch ? Colors.green[700] : Colors.blue[700])
              : (displayScore > 0 ? null : Colors.grey[400]),
          ),
        ),
      ],
    );
  }
}

class _AssignJudgeToGameDialog extends StatefulWidget {
  final Game game;
  final List<Judge> judges;
  final VoidCallback onAssigned;

  const _AssignJudgeToGameDialog({
    required this.game,
    required this.judges,
    required this.onAssigned,
  });

  @override
  State<_AssignJudgeToGameDialog> createState() => _AssignJudgeToGameDialogState();
}

class _AssignJudgeToGameDialogState extends State<_AssignJudgeToGameDialog> {
  Judge? _selectedJudge;
  bool _isLoading = false;
  String? _errorMessage;
  final JudgingService _judgingService = getIt<JudgingService>();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Назначить судью на игру'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red[700]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Судья:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<Judge>(
              value: _selectedJudge,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                hintText: 'Выберите судью',
              ),
              items: widget.judges.map((judge) {
                return DropdownMenuItem(
                  value: judge,
                  child: Text(judge.judgeFullName),
                );
              }).toList(),
              onChanged: _isLoading
                  ? null
                  : (value) {
                      setState(() {
                        _selectedJudge = value;
                        _errorMessage = null;
                      });
                    },
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Игра: ${widget.game.homeTeamName ?? 'Команда'} vs ${widget.game.awayTeamName ?? 'Команда'}\n'
                      'Доступно судей: ${widget.judges.length}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue[700],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isLoading || _selectedJudge == null
              ? null
              : () async {
                  setState(() {
                    _isLoading = true;
                    _errorMessage = null;
                  });

                  try {
                    await _judgingService.assignJudgeToGame(
                      gameId: widget.game.id,
                      judgeId: _selectedJudge!.id,
                    );

                    if (mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Судья ${_selectedJudge!.judgeFullName} назначен на игру',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                      widget.onAssigned();
                    }
                  } catch (e) {
                    if (mounted) {
                      setState(() {
                        final errorString = e.toString();
                        if (errorString.contains('404')) {
                          _errorMessage = 'Игра или судья не найдены';
                        } else if (errorString.contains('409') ||
                            errorString.contains('уже назначен') ||
                            errorString.contains('duplicate') ||
                            errorString.contains('already assigned')) {
                          _errorMessage = 'Этот судья уже назначен на данную игру';
                        } else if (errorString.contains('400')) {
                          _errorMessage = 'Некорректные данные';
                        } else if (errorString.contains('500')) {
                          _errorMessage = 'Ошибка сервера. Попробуйте позже';
                        } else {
                          _errorMessage = 'Ошибка назначения: ${e.toString()}';
                        }
                        _isLoading = false;
                      });
                    }
                  }
                },
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Назначить'),
        ),
      ],
    );
  }
}

class _CreateApplicationDialog extends StatefulWidget {
  final int competitionId;
  final User currentUser;
  final VoidCallback onCreated;

  const _CreateApplicationDialog({
    required this.competitionId,
    required this.currentUser,
    required this.onCreated,
  });

  @override
  State<_CreateApplicationDialog> createState() =>
      _CreateApplicationDialogState();
}

class _CreateApplicationDialogState extends State<_CreateApplicationDialog> {
  final _applicationService = getIt<ApplicationService>();
  final _coachService = getIt<CoachService>();

  Coach? _selectedCoach;
  List<Coach> _coaches = [];
  final _dataController = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      List<Coach> coaches;
      
      // Если пользователь - тренер, показываем только его
      if (widget.currentUser.isCoach) {
        final allCoaches = await _coachService.getCoaches();
        coaches = allCoaches.where((coach) => coach.userId == widget.currentUser.id).toList();
        // Если нашли тренера, автоматически выбираем его
        if (coaches.isNotEmpty) {
          _selectedCoach = coaches.first;
        }
      } else {
        // Для админов показываем всех тренеров
        coaches = await _coachService.getCoaches();
      }
      
      setState(() {
        _coaches = coaches;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки данных: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createApplication() async {
    if (_selectedCoach == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите тренера')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final application = Application(
        id: 0,
        competitionId: widget.competitionId,
        coachId: _selectedCoach!.id,
        applicationStatus: 'pending',
        applicationData: _dataController.text.isNotEmpty ? _dataController.text : null,
      );

      await _applicationService.createApplication(application);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Заявка создана'),
            backgroundColor: Colors.green,
          ),
        );
        widget.onCreated();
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
    return AlertDialog(
      title: const Text('Создать заявку'),
      content: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Тренер:'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Coach>(
                    value: _selectedCoach,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: _coaches.map((coach) {
                      return DropdownMenuItem(
                        value: coach,
                        child: Text(coach.coachFullName),
                      );
                    }).toList(),
                    onChanged: widget.currentUser.isAdmin
                        ? (value) {
                            setState(() => _selectedCoach = value);
                          }
                        : null, // Тренеры не могут выбирать другого тренера
                  ),
                  const SizedBox(height: 16),
                  const Text('Дополнительная информация:'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _dataController,
                    maxLines: 5,
                    maxLength: 255,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Введите дополнительную информацию о заявке (необязательно)',
                    ),
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _createApplication,
          child: const Text('Создать'),
        ),
      ],
    );
  }
}
