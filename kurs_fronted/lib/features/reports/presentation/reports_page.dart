import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/models/player.dart';
import 'package:basketmanager/core/models/statistics.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/services/pdf_report_service.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/core/services/game_service.dart';
import 'package:basketmanager/core/services/player_service.dart';
import 'package:basketmanager/core/services/statistics_service.dart';
import 'package:basketmanager/core/services/team_service.dart';

@RoutePage()
class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final _pdfReportService = getIt<PdfReportService>();
  final _competitionService = getIt<CompetitionService>();
  final _gameService = getIt<GameService>();
  final _playerService = getIt<PlayerService>();
  final _statisticsService = getIt<StatisticsService>();
  final _teamService = getIt<TeamService>();

  List<Competition> _competitions = [];
  List<Game> _games = [];
  List<Player> _players = [];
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
      print('🔄 Начинаем загрузку данных для PDF отчетов...');
      
      // Загружаем данные по одному для лучшей отладки
      print('📊 Загружаем соревнования...');
      final competitions = await _competitionService.getCompetitions();
      print('✅ Соревнования загружены: ${competitions.length}');
      
      print('🎮 Загружаем игры...');
      final games = await _gameService.getGames();
      print('✅ Игры загружены: ${games.length}');
      
      print('👥 Загружаем игроков...');
      final players = await _playerService.getPlayers();
      print('✅ Игроки загружены: ${players.length}');
      
      print('🏀 Загружаем команды...');
      final teams = await _teamService.getTeams();
      print('✅ Команды загружены: ${teams.length}');

      setState(() {
        _competitions = competitions;
        _games = games;
        _players = players;
        _teams = teams;
        _isLoading = false;
      });
      
      print('✅ Все данные для PDF отчетов успешно загружены');
    } catch (e, stackTrace) {
      print('❌ Ошибка загрузки данных для PDF отчетов: $e');
      print('📍 Stack trace: $stackTrace');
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
        title: const Text('Отчеты'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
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
                        color: Colors.red[300],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ошибка загрузки данных',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        style: Theme.of(context).textTheme.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadData,
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              : _buildReportsList(),
    );
  }

  Widget _buildReportsList() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок
          Text(
            'Генерация PDF отчетов',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Выберите тип отчета для генерации',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),

          // Турнирная таблица
          _buildReportCard(
            icon: Icons.table_chart,
            title: 'Турнирная таблица',
            description: 'Отчет с результатами команд и их позициями в турнире',
            onTap: _showTournamentTableDialog,
          ),

          const SizedBox(height: 16),

          // Протокол матча
          _buildReportCard(
            icon: Icons.sports_basketball,
            title: 'Протокол матча',
            description: 'Подробная статистика игроков в конкретном матче',
            onTap: _showMatchProtocolDialog,
          ),

          const SizedBox(height: 16),

          // Статистика игрока
          _buildReportCard(
            icon: Icons.person,
            title: 'Статистика игрока',
            description: 'Детальная статистика игрока по всем играм турнира',
            onTap: _showPlayerStatisticsDialog,
          ),

          const SizedBox(height: 16),

          // Лучшие игроки турнира
          _buildReportCard(
            icon: Icons.emoji_events,
            title: 'Лучшие игроки турнира',
            description: 'Отчет о лучших игроках по различным показателям',
            onTap: _showTopPlayersDialog,
          ),

          const SizedBox(height: 32),

          
        ],
      ),
    );
  }

  Widget _buildReportCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Диалоги для выбора параметров отчетов

  void _showTournamentTableDialog() {
    showDialog(
      context: context,
      builder: (context) => _TournamentTableDialog(
        competitions: _competitions,
        teams: _teams,
        games: _games,
        onGenerate: _generateTournamentTableReport,
      ),
    );
  }

  void _showMatchProtocolDialog() {
    showDialog(
      context: context,
      builder: (context) => _MatchProtocolDialog(
        games: _games,
        competitions: _competitions,
        competitionService: _competitionService,
        onGenerate: _generateMatchProtocolReport,
      ),
    );
  }

  void _showPlayerStatisticsDialog() {
    showDialog(
      context: context,
      builder: (context) => _PlayerStatisticsDialog(
        players: _players,
        onGenerate: _generatePlayerStatisticsReport,
      ),
    );
  }

  void _showTopPlayersDialog() {
    showDialog(
      context: context,
      builder: (context) => _TopPlayersDialog(
        competitions: _competitions,
        onGenerate: _generateTopPlayersReport,
      ),
    );
  }

  // Методы генерации отчетов

  Future<void> _generateTournamentTableReport({
    required Competition competition,
  }) async {
    try {
      print('📊 Начинаем генерацию турнирной таблицы для соревнования: ${competition.competitionName} (ID: ${competition.id})');
      
      // Используем правильные методы сервиса для получения игр и команд соревнования
      print('📥 Загружаем игры соревнования...');
      final competitionGames = await _competitionService.getCompetitionGames(competition.id);
      print('✅ Игр загружено: ${competitionGames.length}');

      print('📥 Загружаем команды соревнования...');
      final competitionTeams = await _competitionService.getCompetitionTeams(competition.id);
      print('✅ Команд загружено: ${competitionTeams.length}');

      if (competitionGames.isEmpty && competitionTeams.isEmpty) {
        _showError('Нет данных для генерации турнирной таблицы. Убедитесь, что в соревновании есть игры и команды.');
        return;
      }

      print('📄 Генерируем PDF отчет...');
      final pdfBytes = await _pdfReportService.generateTournamentTableReport(
        competition: competition,
        teams: competitionTeams,
        games: competitionGames,
      );

      print('✅ PDF отчет сгенерирован, размер: ${pdfBytes.length} байт');

      await _showPdfOptions(
        pdfBytes: pdfBytes,
        title: 'Турнирная таблица - ${competition.competitionName}',
      );
    } catch (e, stackTrace) {
      print('❌ Ошибка генерации отчета турнирной таблицы: $e');
      print('📍 Stack trace: $stackTrace');
      _showError('Ошибка генерации отчета: $e');
    }
  }

  Future<void> _generateMatchProtocolReport({
    required Game game,
  }) async {
    try {
      // Используем правильный endpoint для получения статистики с информацией об игроках и командах
      final statistics = await _gameService.getGameStatistics(game.id);
      
      if (statistics.isEmpty) {
        _showError('Нет статистики для выбранного матча');
        return;
      }
      
      // Получаем информацию о соревновании
      String? competitionName;
      String? stageName = game.stageName;
      
      if (game.competitionId != null) {
        try {
          final competition = await _competitionService.getCompetition(game.competitionId!);
          competitionName = competition.competitionName;
        } catch (e) {
          print('⚠️ Не удалось загрузить соревнование: $e');
        }
      }
      
      // Разделяем статистику по командам используя teamName из статистики
      // или определяем по teamId игроков
      final List<Statistics> homeTeamStats = [];
      final List<Statistics> awayTeamStats = [];
      
      print('📊 Разделяем статистику по командам');
      print('   - Домашняя команда: ${game.homeTeamName} (ID: ${game.homeTeamId})');
      print('   - Гостевая команда: ${game.awayTeamName} (ID: ${game.awayTeamId})');
      
      // Загружаем информацию об игроках для определения их команд
      final Map<int, int> playerTeamMap = {}; // playerId -> teamId
      final Map<int, String> teamNameMap = {}; // teamId -> teamName
      
      for (final stat in statistics) {
        // Если teamName уже есть в статистике, используем его
        if (stat.teamName != null) {
          final statTeamName = stat.teamName!.toLowerCase().trim();
          final homeTeamName = game.homeTeamName?.toLowerCase().trim() ?? '';
          final awayTeamName = game.awayTeamName?.toLowerCase().trim() ?? '';
          
          if (statTeamName == homeTeamName || 
              (homeTeamName.isNotEmpty && statTeamName.contains(homeTeamName))) {
            homeTeamStats.add(stat);
            continue;
          } else if (statTeamName == awayTeamName || 
                     (awayTeamName.isNotEmpty && statTeamName.contains(awayTeamName))) {
            awayTeamStats.add(stat);
            continue;
          }
        }
        
        // Если teamName нет, загружаем информацию об игроке
        if (!playerTeamMap.containsKey(stat.playerId)) {
          try {
            final player = await _playerService.getPlayer(stat.playerId);
            playerTeamMap[stat.playerId] = player.teamId;
            
            // Загружаем название команды
            if (!teamNameMap.containsKey(player.teamId)) {
              try {
                final team = await _teamService.getTeam(player.teamId);
                teamNameMap[player.teamId] = team.teamName;
              } catch (e) {
                print('⚠️ Не удалось загрузить команду ${player.teamId}: $e');
              }
            }
          } catch (e) {
            print('⚠️ Не удалось загрузить информацию об игроке ${stat.playerId}: $e');
          }
        }
        
        // Разделяем по teamId
        final playerTeamId = playerTeamMap[stat.playerId];
        if (playerTeamId == game.homeTeamId) {
          homeTeamStats.add(stat);
        } else if (playerTeamId == game.awayTeamId) {
          awayTeamStats.add(stat);
        }
      }
      
      print('✅ Разделение завершено:');
      print('   - Домашняя команда: ${homeTeamStats.length} игроков');
      print('   - Гостевая команда: ${awayTeamStats.length} игроков');
      
      final pdfBytes = await _pdfReportService.generateMatchProtocolReport(
        game: game,
        homeTeamStats: homeTeamStats,
        awayTeamStats: awayTeamStats,
        competitionName: competitionName,
        stageName: stageName,
        teamNameMap: teamNameMap,
      );

      await _showPdfOptions(
        pdfBytes: pdfBytes,
        title: 'Протокол матча - ${game.homeTeamName} vs ${game.awayTeamName}',
      );
    } catch (e) {
      _showError('Ошибка генерации отчета: $e');
    }
  }

  Future<void> _generatePlayerStatisticsReport({
    required Player player,
  }) async {
    try {
      final statistics = await _statisticsService.getStatisticsByPlayer(player.id);
      
      if (statistics.isEmpty) {
        _showError('Нет статистики для выбранного игрока');
        return;
      }
      
      final pdfBytes = await _pdfReportService.generatePlayerStatisticsReport(
        player: player,
        statistics: statistics,
      );

      await _showPdfOptions(
        pdfBytes: pdfBytes,
        title: 'Статистика игрока - ${player.playerFullName}',
      );
    } catch (e) {
      _showError('Ошибка генерации отчета: $e');
    }
  }

  Future<void> _generateTopPlayersReport({
    required Competition competition,
  }) async {
    try {
      print('🏆 Начинаем генерацию отчета о лучших игроках для ${competition.competitionName}');
      
      print('📊 Загружаем статистику соревнования...');
      final allStatistics = await _competitionService.getCompetitionStatistics(competition.id);
      
      if (allStatistics.isEmpty) {
        _showError('Нет статистики для генерации отчета о лучших игроках');
        return;
      }
      
      print('✅ Статистика загружена: ${allStatistics.length} записей');
      
      // Агрегируем статистику по игрокам
      final Map<int, Map<String, dynamic>> playerStats = {};
      
      for (final stat in allStatistics) {
        if (!playerStats.containsKey(stat.playerId)) {
          playerStats[stat.playerId] = {
            'playerId': stat.playerId,
            'playerName': stat.playerName ?? 'Игрок ${stat.playerId}',
            'points': 0,
            'rebounds': 0,
            'assists': 0,
            'steals': 0,
            'blocks': 0,
          };
        }
        
        final stats = playerStats[stat.playerId]!;
        stats['points'] = (stats['points'] as int) + stat.statisticsPoints;
        stats['rebounds'] = (stats['rebounds'] as int) + stat.statisticsRebounds;
        stats['assists'] = (stats['assists'] as int) + stat.statisticsAssists;
        stats['steals'] = (stats['steals'] as int) + stat.statisticsSteals;
        stats['blocks'] = (stats['blocks'] as int) + stat.statisticsBlocks;
      }
      
      print('📈 Агрегировано статистики для ${playerStats.length} игроков');
      
      // Вычисляем топ-5 по каждой категории
      final topScorersList = playerStats.values.toList()
        ..sort((a, b) => (b['points'] as int).compareTo(a['points'] as int));
      final topReboundersList = playerStats.values.toList()
        ..sort((a, b) => (b['rebounds'] as int).compareTo(a['rebounds'] as int));
      final topAssistersList = playerStats.values.toList()
        ..sort((a, b) => (b['assists'] as int).compareTo(a['assists'] as int));
      final topStealersList = playerStats.values.toList()
        ..sort((a, b) => (b['steals'] as int).compareTo(a['steals'] as int));
      final topBlockersList = playerStats.values.toList()
        ..sort((a, b) => (b['blocks'] as int).compareTo(a['blocks'] as int));
      
      // Берем топ-5 и создаем объекты Statistics для отображения (только игроки с показателями > 0)
      final topScorers = topScorersList
          .where((stats) => (stats['points'] as int) > 0)
          .take(5)
          .map((stats) {
        return Statistics(
          playerId: stats['playerId'] as int,
          gameId: 0, // Не используется для отчета
          statisticsPoints: stats['points'] as int,
          statisticsRebounds: 0,
          statisticsAssists: 0,
          statisticsBlocks: 0,
          statisticsSteals: 0,
          statisticsFouls: 0,
          playerName: stats['playerName'] as String?,
        );
      }).toList();
      
      final topRebounders = topReboundersList
          .where((stats) => (stats['rebounds'] as int) > 0)
          .take(5)
          .map((stats) {
        return Statistics(
          playerId: stats['playerId'] as int,
          gameId: 0,
          statisticsPoints: 0,
          statisticsRebounds: stats['rebounds'] as int,
          statisticsAssists: 0,
          statisticsBlocks: 0,
          statisticsSteals: 0,
          statisticsFouls: 0,
          playerName: stats['playerName'] as String?,
        );
      }).toList();
      
      final topAssisters = topAssistersList
          .where((stats) => (stats['assists'] as int) > 0)
          .take(5)
          .map((stats) {
        return Statistics(
          playerId: stats['playerId'] as int,
          gameId: 0,
          statisticsPoints: 0,
          statisticsRebounds: 0,
          statisticsAssists: stats['assists'] as int,
          statisticsBlocks: 0,
          statisticsSteals: 0,
          statisticsFouls: 0,
          playerName: stats['playerName'] as String?,
        );
      }).toList();
      
      final topStealers = topStealersList
          .where((stats) => (stats['steals'] as int) > 0)
          .take(5)
          .map((stats) {
        return Statistics(
          playerId: stats['playerId'] as int,
          gameId: 0,
          statisticsPoints: 0,
          statisticsRebounds: 0,
          statisticsAssists: 0,
          statisticsBlocks: 0,
          statisticsSteals: stats['steals'] as int,
          statisticsFouls: 0,
          playerName: stats['playerName'] as String?,
        );
      }).toList();
      
      final topBlockers = topBlockersList
          .where((stats) => (stats['blocks'] as int) > 0)
          .take(5)
          .map((stats) {
        return Statistics(
          playerId: stats['playerId'] as int,
          gameId: 0,
          statisticsPoints: 0,
          statisticsRebounds: 0,
          statisticsAssists: 0,
          statisticsBlocks: stats['blocks'] as int,
          statisticsSteals: 0,
          statisticsFouls: 0,
          playerName: stats['playerName'] as String?,
        );
      }).toList();

      print('✅ Топ игроки вычислены:');
      print('   - Бомбардиры: ${topScorers.length}');
      print('   - Подборы: ${topRebounders.length}');
      print('   - Передачи: ${topAssisters.length}');
      print('   - Перехваты: ${topStealers.length}');
      print('   - Блокшоты: ${topBlockers.length}');

      if (topScorers.isEmpty && topRebounders.isEmpty && 
          topAssisters.isEmpty && topStealers.isEmpty && topBlockers.isEmpty) {
        _showError('Нет данных для генерации отчета о лучших игроках');
        return;
      }

      print('📄 Генерируем PDF отчет...');
      final pdfBytes = await _pdfReportService.generateTopPlayersReport(
        competition: competition,
        topScorers: topScorers,
        topRebounders: topRebounders,
        topAssisters: topAssisters,
        topStealers: topStealers,
        topBlockers: topBlockers,
      );

      print('✅ PDF отчет сгенерирован, размер: ${pdfBytes.length} байт');

      await _showPdfOptions(
        pdfBytes: pdfBytes,
        title: 'Лучшие игроки - ${competition.competitionName}',
      );
    } catch (e, stackTrace) {
      print('❌ Ошибка генерации отчета о лучших игроках: $e');
      print('📍 Stack trace: $stackTrace');
      _showError('Ошибка генерации отчета: $e');
    }
  }

  // Вспомогательные методы

  Future<void> _showPdfOptions({
    required Uint8List pdfBytes,
    required String title,
  }) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Отчет готов'),
        content: const Text('Выберите действие с PDF отчетом:'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                await _pdfReportService.printPdf(pdfBytes, title);
              } catch (e) {
                _showError('Ошибка печати: $e');
              }
            },
            child: const Text('Печать'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final filePath = await _pdfReportService.savePdfToFile(
                  pdfBytes,
                  title.replaceAll(' ', '_'),
                );
                _showSuccess('Отчет сохранен: $filePath');
              } catch (e) {
                _showError('Ошибка сохранения: $e');
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }
}

// Диалог выбора турнира для турнирной таблицы
class _TournamentTableDialog extends StatefulWidget {
  final List<Competition> competitions;
  final List<Team> teams;
  final List<Game> games;
  final Function({required Competition competition}) onGenerate;

  const _TournamentTableDialog({
    required this.competitions,
    required this.teams,
    required this.games,
    required this.onGenerate,
  });

  @override
  State<_TournamentTableDialog> createState() => _TournamentTableDialogState();
}

class _TournamentTableDialogState extends State<_TournamentTableDialog> {
  Competition? _selectedCompetition;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Турнирная таблица'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Выберите турнир для генерации отчета:'),
          const SizedBox(height: 16),
          DropdownButtonFormField<Competition>(
            value: _selectedCompetition,
            decoration: const InputDecoration(
              labelText: 'Турнир',
              border: OutlineInputBorder(),
            ),
            items: widget.competitions.map((competition) {
              return DropdownMenuItem(
                value: competition,
                child: Text(competition.competitionName),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedCompetition = value;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _selectedCompetition != null
              ? () {
                  Navigator.of(context).pop();
                  widget.onGenerate(competition: _selectedCompetition!);
                }
              : null,
          child: const Text('Сгенерировать'),
        ),
      ],
    );
  }
}

// Диалог выбора матча для протокола
class _MatchProtocolDialog extends StatefulWidget {
  final List<Game> games;
  final List<Competition> competitions;
  final CompetitionService competitionService;
  final Function({required Game game}) onGenerate;

  const _MatchProtocolDialog({
    required this.games,
    required this.competitions,
    required this.competitionService,
    required this.onGenerate,
  });

  @override
  State<_MatchProtocolDialog> createState() => _MatchProtocolDialogState();
}

class _MatchProtocolDialogState extends State<_MatchProtocolDialog> {
  Game? _selectedGame;
  Map<int, String> _competitionNamesCache = {};

  @override
  void initState() {
    super.initState();
    _loadMissingCompetitions();
  }

  Future<void> _loadMissingCompetitions() async {
    // Создаем карту существующих соревнований
    final existingCompetitions = <int, Competition>{};
    for (final comp in widget.competitions) {
      existingCompetitions[comp.id] = comp;
    }

    // Находим уникальные competitionId из игр, которых нет в списке
    final missingIds = <int>{};
    for (final game in widget.games) {
      if (game.competitionId != null && !existingCompetitions.containsKey(game.competitionId)) {
        missingIds.add(game.competitionId!);
      }
    }

    if (missingIds.isEmpty) return;

    // Загружаем недостающие соревнования
    for (final competitionId in missingIds) {
      try {
        final competition = await widget.competitionService.getCompetition(competitionId);
        setState(() {
          _competitionNamesCache[competitionId] = competition.competitionName;
        });
      } catch (e) {
        print('⚠️ Не удалось загрузить соревнование $competitionId: $e');
      }
    }
  }

  String? _getCompetitionName(int? competitionId) {
    if (competitionId == null) {
      print('⚠️ competitionId is null');
      return null;
    }
    
    print('🔍 Ищем соревнование с ID: $competitionId');
    print('📋 Всего соревнований в списке: ${widget.competitions.length}');
    print('📋 ID соревнований: ${widget.competitions.map((c) => c.id).toList()}');
    print('📋 Кеш загруженных: $_competitionNamesCache');
    
    // Сначала ищем в переданном списке
    try {
      final competition = widget.competitions.firstWhere(
        (c) => c.id == competitionId,
      );
      print('✅ Найдено в списке: ${competition.competitionName}');
      return competition.competitionName.isNotEmpty ? competition.competitionName : null;
    } catch (e) {
      print('❌ Не найдено в списке, ошибка: $e');
      // Если не найдено, ищем в кеше загруженных
      final cachedName = _competitionNamesCache[competitionId];
      if (cachedName != null) {
        print('✅ Найдено в кеше: $cachedName');
      } else {
        print('❌ Не найдено в кеше');
      }
      return cachedName;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Протокол матча'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Выберите матч для генерации протокола:'),
          const SizedBox(height: 16),
          DropdownButtonFormField<Game>(
            value: _selectedGame,
            decoration: const InputDecoration(
              labelText: 'Матч',
              border: OutlineInputBorder(),
            ),
            items: widget.games.map((game) {
              // Формируем текст с информацией о соревновании и стадии
              final parts = <String>[];
              parts.add('${game.homeTeamName} vs ${game.awayTeamName}');
              
              // Добавляем информацию о соревновании и стадии, если есть
              final competitionInfo = <String>[];
              
              // Получаем название соревнования
              // Сначала проверяем, есть ли оно прямо в объекте игры
              String? competitionName = game.competitionName;
              
              // Если нет, ищем через competitionId
              if ((competitionName == null || competitionName.isEmpty) && game.competitionId != null) {
                competitionName = _getCompetitionName(game.competitionId);
              }
              
              // Отладочная информация
              if (game.competitionId != null) {
                print('🔍 Игра ${game.id}: competitionId=${game.competitionId}, game.competitionName=${game.competitionName}, foundName=$competitionName, stageName=${game.stageName}');
              }
              
              if (competitionName != null && competitionName.isNotEmpty) {
                competitionInfo.add(competitionName);
              }
              
              // Добавляем стадию, если она есть и отличается от названия соревнования
              if (game.stageName != null && game.stageName!.isNotEmpty) {
                // Проверяем, что стадия не совпадает с названием соревнования
                final isStageDifferent = competitionInfo.isEmpty || 
                    !competitionInfo.any((name) => name.toLowerCase() == game.stageName!.toLowerCase());
                if (isStageDifferent) {
                  competitionInfo.add(game.stageName!);
                }
              }
              
              if (competitionInfo.isNotEmpty) {
                parts.add('(${competitionInfo.join(' - ')})');
              }
              
              return DropdownMenuItem(
                value: game,
                child: Text(
                  parts.join(' '),
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedGame = value;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _selectedGame != null
              ? () {
                  Navigator.of(context).pop();
                  widget.onGenerate(game: _selectedGame!);
                }
              : null,
          child: const Text('Сгенерировать'),
        ),
      ],
    );
  }
}

// Диалог выбора игрока для статистики
class _PlayerStatisticsDialog extends StatefulWidget {
  final List<Player> players;
  final Function({required Player player}) onGenerate;

  const _PlayerStatisticsDialog({
    required this.players,
    required this.onGenerate,
  });

  @override
  State<_PlayerStatisticsDialog> createState() => _PlayerStatisticsDialogState();
}

class _PlayerStatisticsDialogState extends State<_PlayerStatisticsDialog> {
  Player? _selectedPlayer;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Статистика игрока'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Выберите игрока для генерации отчета:'),
          const SizedBox(height: 16),
          DropdownButtonFormField<Player>(
            value: _selectedPlayer,
            decoration: const InputDecoration(
              labelText: 'Игрок',
              border: OutlineInputBorder(),
            ),
            items: widget.players.map((player) {
              return DropdownMenuItem(
                value: player,
                child: Text(player.playerFullName),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedPlayer = value;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _selectedPlayer != null
              ? () {
                  Navigator.of(context).pop();
                  widget.onGenerate(player: _selectedPlayer!);
                }
              : null,
          child: const Text('Сгенерировать'),
        ),
      ],
    );
  }
}

// Диалог выбора турнира для лучших игроков
class _TopPlayersDialog extends StatefulWidget {
  final List<Competition> competitions;
  final Function({required Competition competition}) onGenerate;

  const _TopPlayersDialog({
    required this.competitions,
    required this.onGenerate,
  });

  @override
  State<_TopPlayersDialog> createState() => _TopPlayersDialogState();
}

class _TopPlayersDialogState extends State<_TopPlayersDialog> {
  Competition? _selectedCompetition;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Лучшие игроки турнира'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Выберите турнир для генерации отчета:'),
          const SizedBox(height: 16),
          DropdownButtonFormField<Competition>(
            value: _selectedCompetition,
            decoration: const InputDecoration(
              labelText: 'Турнир',
              border: OutlineInputBorder(),
            ),
            items: widget.competitions.map((competition) {
              return DropdownMenuItem(
                value: competition,
                child: Text(competition.competitionName),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedCompetition = value;
              });
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _selectedCompetition != null
              ? () {
                  Navigator.of(context).pop();
                  widget.onGenerate(competition: _selectedCompetition!);
                }
              : null,
          child: const Text('Сгенерировать'),
        ),
      ],
    );
  }
}
