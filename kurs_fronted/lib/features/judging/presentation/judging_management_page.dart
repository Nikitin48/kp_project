import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/judging.dart';
import 'package:basketmanager/core/models/judge.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/services/judging_service.dart';
import 'package:basketmanager/core/services/judge_service.dart';
import 'package:basketmanager/core/services/game_service.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/core/services/storage_service.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/router/app_router.dart';

@RoutePage()
class JudgingManagementPage extends StatefulWidget {
  const JudgingManagementPage({super.key});

  @override
  State<JudgingManagementPage> createState() => _JudgingManagementPageState();
}

class _JudgingManagementPageState extends State<JudgingManagementPage> {
  final _judgingService = getIt<JudgingService>();
  final _gameService = getIt<GameService>();

  List<Judging> _judgings = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadJudgings();
  }

  Future<void> _loadJudgings() async {
    setState(() => _isLoading = true);
    try {
      final judgings = await _judgingService.getJudgings();
      
      // Дополняем данные игр для каждого назначения
      final enrichedJudgings = await Future.wait(
        judgings.map((judging) async {
          // Если данные об игре уже есть в модели, оставляем как есть
          if (judging.homeTeamName != null && judging.awayTeamName != null && 
              judging.stageName != null) {
            return judging;
          }
          
          // Иначе загружаем данные игры
          try {
            final game = await _gameService.getGame(judging.gameId);
            
            // Загружаем информацию о соревновании и стадии
            String? competitionName;
            if (game.competitionId != null) {
              try {
                final competitionService = getIt<CompetitionService>();
                final competition = await competitionService.getCompetition(game.competitionId!);
                competitionName = competition.competitionName;
              } catch (e) {
                // Игнорируем ошибку загрузки соревнования
              }
            }
            
            // Возвращаем обогащенную модель
            return judging.copyWith(
              homeTeamName: game.homeTeamName,
              awayTeamName: game.awayTeamName,
              stageName: game.stageName,
              competitionName: competitionName,
            );
          } catch (e) {
            // Если не удалось загрузить данные, возвращаем исходную модель
            return judging;
          }
        }).toList(),
      );
      
      setState(() => _judgings = enrichedJudgings);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки назначений: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  String _getYearWord(int years) {
    if (years % 10 == 1 && years % 100 != 11) {
      return 'год';
    } else if ([2, 3, 4].contains(years % 10) && ![12, 13, 14].contains(years % 100)) {
      return 'года';
    } else {
      return 'лет';
    }
  }

  Future<void> _deleteJudging(Judging judging) async {
    // Сначала получим информацию о судье и игре для подтверждения
    String judgeName = judging.judgeFullName ?? 'Судья';
    String gameInfo = 'игра';
    
    try {
      final game = await _gameService.getGame(judging.gameId);
      gameInfo = '${game.homeTeamName} vs ${game.awayTeamName}';
    } catch (e) {
      // Игнорируем ошибку загрузки данных для диалога
    }
    
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить назначение?'),
        content: Text('Убрать $judgeName с матча $gameInfo?'),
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
        // Используем новый метод удаления согласно документации
        await _judgingService.removeJudgeFromGame(
          gameId: judging.gameId,
          judgeId: judging.judgeId,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$judgeName удален с матча'),
              backgroundColor: Colors.green,
            ),
          );
          _loadJudgings();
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

  void _showAssignJudgeDialog() {
    showDialog(
      context: context,
      builder: (context) => _AssignJudgeDialog(
        onAssigned: _loadJudgings,
      ),
    );
  }


  void _showReportsDialog() {
    showDialog(
      context: context,
      builder: (context) => _ReportsDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Назначение судей'),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: _showReportsDialog,
            tooltip: 'Отчеты по загруженности',
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              context.router.push(const JudgesStatisticsRoute());
            },
            tooltip: 'Статистика судейства',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadJudgings,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _judgings.isEmpty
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
                        'Нет назначений судей',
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
                  itemCount: _judgings.length,
                  itemBuilder: (context, index) {
                    final judging = _judgings[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Заголовок - Судья
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.gavel,
                                    color: Colors.blue,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Судья',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        judging.judgeFullName ?? 'Неизвестный судья',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      if (judging.judgeExperience != null && judging.judgeExperience! > 0)
                                        Text(
                                          'Опыт: ${judging.judgeExperience} ${_getYearWord(judging.judgeExperience!)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      if (judging.judgeNumberPhone != null)
                                        Text(
                                          judging.judgeNumberPhone!,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => _deleteJudging(judging),
                                  tooltip: 'Удалить назначение',
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            // Информация об игре
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Соревнование
                                if (judging.competitionName != null) ...[
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.emoji_events,
                                        size: 16,
                                        color: Colors.orange[600],
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          judging.competitionName!,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.orange[700],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                // Стадия
                                if (judging.stageName != null) ...[
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.account_tree,
                                        size: 16,
                                        color: Colors.blue[600],
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          judging.stageName!,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.blue[700],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                // Команды
                                Row(
                                  children: [
                                    Icon(
                                      Icons.sports_basketball,
                                      size: 16,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        judging.homeTeamName != null && judging.awayTeamName != null
                                          ? '${judging.homeTeamName} vs ${judging.awayTeamName}'
                                          : 'Игра #${judging.gameId}',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 16,
                                  runSpacing: 8,
                                  children: [
                                    if (judging.gameDateTimeEvent != null)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.calendar_today,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${judging.gameDateTimeEvent!.day.toString().padLeft(2, '0')}.${judging.gameDateTimeEvent!.month.toString().padLeft(2, '0')}.${judging.gameDateTimeEvent!.year}',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                    if (judging.gamePlaceEvent != null)
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.location_on,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            judging.gamePlaceEvent!,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                  ],
                                ),
                                if (judging.gameStatus != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: judging.gameStatus == true
                                            ? Colors.green.withValues(alpha: 0.1)
                                            : Colors.orange.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        judging.gameStatus == true ? 'Завершена' : 'Предстоящая',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: judging.gameStatus == true
                                              ? Colors.green
                                              : Colors.orange,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: "single_assign",
        onPressed: _showAssignJudgeDialog,
        icon: const Icon(Icons.add),
        label: const Text('Назначить судью'),
      ),
    );
  }
}

class _AssignJudgeDialog extends StatefulWidget {
  final VoidCallback onAssigned;

  const _AssignJudgeDialog({required this.onAssigned});

  @override
  State<_AssignJudgeDialog> createState() => _AssignJudgeDialogState();
}

class _AssignJudgeDialogState extends State<_AssignJudgeDialog> {
  final _judgingService = getIt<JudgingService>();
  final _judgeService = getIt<JudgeService>();
  final _gameService = getIt<GameService>();
  final _competitionService = getIt<CompetitionService>();

  Judge? _selectedJudge;
  Game? _selectedGame;
  Competition? _selectedCompetition;
  List<Judge> _judges = [];
  List<Game> _games = [];
  List<Competition> _competitions = [];
  List<Game> _filteredGames = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      print('🔄 Начинаем загрузку данных для назначения судей...');
      
      // Проверяем аутентификацию
      final storageService = getIt<StorageService>();
      if (!storageService.isAuthenticated()) {
        print('❌ Пользователь не аутентифицирован');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Необходимо войти в систему для назначения судей'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
          Navigator.pop(context); // Закрываем диалог
        }
        return;
      }
      
      print('✅ Пользователь аутентифицирован, загружаем данные...');
      
      final judges = await _judgeService.getJudges();
      print('✅ Загружено судей: ${judges.length}');
      
      final games = await _gameService.getGames();
      print('✅ Загружено игр: ${games.length}');
      if (games.isNotEmpty) {
        print('📋 Первая игра: ID=${games.first.id}, Команды: ${games.first.homeTeamName} vs ${games.first.awayTeamName}');
      }
      
      final competitions = await _competitionService.getCompetitions();
      print('✅ Загружено соревнований: ${competitions.length}');
      
      setState(() {
        _judges = judges;
        _games = games;
        _competitions = competitions;
        _filteredGames = games; // Показываем все игры по умолчанию
      });
      
      print('✅ Данные успешно загружены и установлены в состояние');
    } catch (e) {
      print('❌ Ошибка загрузки данных: $e');
      if (mounted) {
        String errorMessage = 'Ошибка загрузки данных';
        
        // Специальная обработка ошибок аутентификации
        if (e.toString().contains('401') || e.toString().contains('Unauthorized')) {
          errorMessage = 'Сессия истекла. Необходимо войти в систему заново';
          // Перенаправляем на страницу входа
          if (mounted) {
            Navigator.pop(context); // Закрываем диалог
            // TODO: Добавить перенаправление на страницу входа
          }
        } else if (e.toString().contains('403') || e.toString().contains('Forbidden')) {
          errorMessage = 'Недостаточно прав для назначения судей';
        } else if (e.toString().contains('500') || e.toString().contains('Internal Server Error')) {
          errorMessage = 'Ошибка сервера. Попробуйте позже';
        } else {
          errorMessage = 'Ошибка загрузки данных: $e';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAvailableJudgesForGame(int gameId) async {
    try {
      final availableJudges = await _judgingService.getAvailableJudgesForGame(gameId);
      setState(() {
        _judges = availableJudges;
      });
    } catch (e) {
      // Если не удалось загрузить доступных судей, используем всех судей
      print('Не удалось загрузить доступных судей: $e');
    }
  }

  void _filterGamesByCompetition(Competition? competition) {
    setState(() {
      _selectedCompetition = competition;
      _selectedGame = null; // Сбрасываем выбранную игру
      
      if (competition == null) {
        _filteredGames = _games;
      } else {
        _filteredGames = _games.where((game) => game.competitionId == competition.id).toList();
      }
    });
  }

  Future<void> _assignJudge() async {
    if (_selectedJudge == null || _selectedGame == null) {
      setState(() {
        _errorMessage = 'Выберите судью и игру';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Используем правильный endpoint для назначения судьи согласно документации
      await _judgingService.assignJudgeToGame(
        gameId: _selectedGame!.id,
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
      setState(() {
        // Обработка различных ошибок от API
        final errorString = e.toString();
        if (errorString.contains('404')) {
          _errorMessage = 'Игра или судья не найдены';
        } else if (errorString.contains('409') ||
            errorString.contains('уже назначен') ||
            errorString.contains('duplicate') ||
            errorString.contains('already assigned')) {
          _errorMessage = 'Этот судья уже назначен на данную игру';
        } else if (errorString.contains('400')) {
          if (errorString.contains('procedure')) {
            _errorMessage = 'Проблема с серверной процедурой. Попробуйте позже';
          } else {
            _errorMessage = 'Некорректные данные. Проверьте выбранную игру и судью';
          }
        } else if (errorString.contains('500')) {
          _errorMessage = 'Ошибка сервера. Обратитесь к администратору';
        } else {
          _errorMessage = 'Ошибка назначения судьи: ${e.toString()}';
        }
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Назначить судью на игру'),
      content: _isLoading && _judges.isEmpty
          ? const SizedBox(
              height: 100,
              child: Center(child: CircularProgressIndicator()),
            )
          : SingleChildScrollView(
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
                    'Соревнование (опционально):',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Competition>(
                    value: _selectedCompetition,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      hintText: 'Все соревнования',
                    ),
                    items: [
                      const DropdownMenuItem<Competition>(
                        value: null,
                        child: Text('Все соревнования'),
                      ),
                      ..._competitions.map((competition) {
                        return DropdownMenuItem(
                          value: competition,
                          child: Text(competition.competitionName),
                        );
                      }).toList(),
                    ],
                    onChanged: (value) {
                      _filterGamesByCompetition(value);
                      setState(() {
                        _errorMessage = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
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
                    items: _judges.map((judge) {
                      return DropdownMenuItem(
                        value: judge,
                        child: Text(judge.judgeFullName),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedJudge = value;
                        _errorMessage = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Игра:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (_filteredGames.isEmpty && !_isLoading)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: Colors.orange[700]),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Игры не найдены. Проверьте подключение к серверу или создайте игры.',
                              style: TextStyle(color: Colors.orange[700]),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    DropdownButtonFormField<Game>(
                      value: _selectedGame,
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        hintText: _filteredGames.isEmpty ? 'Нет доступных игр' : 'Выберите игру',
                        suffixIcon: _isLoading 
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : null,
                      ),
                      items: _filteredGames.map((game) {
                        final teamsInfo = '${game.homeTeamName ?? 'Команда'} vs ${game.awayTeamName ?? 'Команда'}';
                        final dateInfo = game.gameDate != null 
                          ? "${game.gameDate!.day}.${game.gameDate!.month}.${game.gameDate!.year}" 
                          : "Дата не указана";
                        final stageInfo = game.stageName != null ? ' (${game.stageName})' : '';
                        
                        return DropdownMenuItem(
                          value: game,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                teamsInfo,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '$dateInfo$stageInfo',
                                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: _isLoading ? null : (value) {
                        setState(() {
                          _selectedGame = value;
                          _selectedJudge = null; // Сбрасываем выбранного судью
                          _errorMessage = null;
                        });
                        
                        // Загружаем доступных судей для выбранной игры
                        if (value != null) {
                          _loadAvailableJudgesForGame(value.id);
                        } else {
                          // Если игра не выбрана, загружаем всех судей
                          _loadData();
                        }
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
                            'Используется специальный endpoint с проверками. '
                            'Доступно игр: ${_filteredGames.length}',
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
          onPressed: _isLoading ? null : _assignJudge,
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


class _ReportsDialog extends StatefulWidget {
  @override
  State<_ReportsDialog> createState() => _ReportsDialogState();
}

class _ReportsDialogState extends State<_ReportsDialog> {
  final _judgingService = getIt<JudgingService>();
  final _judgeService = getIt<JudgeService>();
  final _gameService = getIt<GameService>();
  final _competitionService = getIt<CompetitionService>();

  List<Judge> _judges = [];
  List<Game> _games = [];
  List<Competition> _competitions = [];
  List<Judging> _judgings = [];
  bool _isLoading = false;
  String _selectedReport = 'judge_workload';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final judges = await _judgeService.getJudges();
      final games = await _gameService.getGames();
      final competitions = await _competitionService.getCompetitions();
      final judgings = await _judgingService.getJudgings();
      
      setState(() {
        _judges = judges;
        _games = games;
        _competitions = competitions;
        _judgings = judgings;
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

  Map<String, int> _getJudgeWorkload() {
    Map<String, int> workload = {};
    for (final judging in _judgings) {
      final judge = _judges.firstWhere(
        (j) => j.id == judging.judgeId,
        orElse: () => Judge(id: judging.judgeId, judgeFullName: 'Неизвестный судья'),
      );
      workload[judge.judgeFullName] = (workload[judge.judgeFullName] ?? 0) + 1;
    }
    return workload;
  }

  Map<String, int> _getGamesWithoutJudges() {
    Map<String, int> gamesWithoutJudges = {};
    final gamesWithJudges = _judgings.map((j) => j.gameId).toSet();
    
    for (final game in _games) {
      if (!gamesWithJudges.contains(game.id)) {
        final competition = _competitions.firstWhere(
          (c) => c.id == game.competitionId,
          orElse: () => Competition(
            id: game.competitionId ?? 0, 
            competitionName: 'Неизвестное соревнование',
            competitionDateBegin: DateTime.now(),
            competitionDateEnd: DateTime.now(),
            competitionPlace: 'Неизвестно',
          ),
        );
        gamesWithoutJudges[competition.competitionName] = (gamesWithoutJudges[competition.competitionName] ?? 0) + 1;
      }
    }
    return gamesWithoutJudges;
  }

  Map<String, int> _getCompetitionJudges() {
    Map<String, Set<String>> competitionJudges = {};
    
    for (final judging in _judgings) {
      final game = _games.firstWhere(
        (g) => g.id == judging.gameId,
        orElse: () => Game(id: judging.gameId, competitionId: 0),
      );
      
      if (game.competitionId != null) {
        final competition = _competitions.firstWhere(
          (c) => c.id == game.competitionId,
          orElse: () => Competition(
            id: game.competitionId!, 
            competitionName: 'Неизвестное соревнование',
            competitionDateBegin: DateTime.now(),
            competitionDateEnd: DateTime.now(),
            competitionPlace: 'Неизвестно',
          ),
        );
        
        final judge = _judges.firstWhere(
          (j) => j.id == judging.judgeId,
          orElse: () => Judge(id: judging.judgeId, judgeFullName: 'Неизвестный судья'),
        );
        
        competitionJudges.putIfAbsent(competition.competitionName, () => <String>{});
        competitionJudges[competition.competitionName]!.add(judge.judgeFullName);
      }
    }
    
    return competitionJudges.map((key, value) => MapEntry(key, value.length));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Отчеты по загруженности судей'),
      content: _isLoading
          ? const SizedBox(
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            )
          : SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                children: [
                  // Выбор типа отчета
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Загруженность судей'),
                          value: 'judge_workload',
                          groupValue: _selectedReport,
                          onChanged: (value) {
                            setState(() {
                              _selectedReport = value!;
                            });
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Игры без судей'),
                          value: 'games_without_judges',
                          groupValue: _selectedReport,
                          onChanged: (value) {
                            setState(() {
                              _selectedReport = value!;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Судьи по соревнованиям'),
                          value: 'competition_judges',
                          groupValue: _selectedReport,
                          onChanged: (value) {
                            setState(() {
                              _selectedReport = value!;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  
                  const Divider(),
                  
                  // Отображение отчета
                  Expanded(
                    child: _buildReportContent(),
                  ),
                ],
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Закрыть'),
        ),
      ],
    );
  }

  Widget _buildReportContent() {
    switch (_selectedReport) {
      case 'judge_workload':
        return _buildJudgeWorkloadReport();
      case 'games_without_judges':
        return _buildGamesWithoutJudgesReport();
      case 'competition_judges':
        return _buildCompetitionJudgesReport();
      default:
        return const Center(child: Text('Выберите тип отчета'));
    }
  }

  Widget _buildJudgeWorkloadReport() {
    final workload = _getJudgeWorkload();
    final sortedWorkload = workload.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Загруженность судей (${workload.length} судей)',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: sortedWorkload.length,
            itemBuilder: (context, index) {
              final entry = sortedWorkload[index];
              final judge = _judges.firstWhere(
                (j) => j.judgeFullName == entry.key,
                orElse: () => Judge(id: 0, judgeFullName: entry.key),
              );
              
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 2),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _getWorkloadColor(entry.value),
                    child: Text(
                      entry.value.toString(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(entry.key),
                  subtitle: Text('Опыт: ${judge.judgeExperience ?? 0} лет'),
                  trailing: _getWorkloadIndicator(entry.value),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGamesWithoutJudgesReport() {
    final gamesWithoutJudges = _getGamesWithoutJudges();
    final totalGamesWithoutJudges = gamesWithoutJudges.values.fold(0, (sum, count) => sum + count);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Игры без судей (${totalGamesWithoutJudges} игр)',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: gamesWithoutJudges.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 48),
                      SizedBox(height: 8),
                      Text('Все игры имеют назначенных судей!'),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: gamesWithoutJudges.length,
                  itemBuilder: (context, index) {
                    final entry = gamesWithoutJudges.entries.elementAt(index);
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Colors.red,
                          child: Icon(Icons.warning, color: Colors.white),
                        ),
                        title: Text(entry.key),
                        subtitle: Text('${entry.value} игр без судей'),
                        trailing: Text(
                          '${entry.value}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCompetitionJudgesReport() {
    final competitionJudges = _getCompetitionJudges();
    final sortedCompetitions = competitionJudges.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Судьи по соревнованиям (${competitionJudges.length} соревнований)',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            itemCount: sortedCompetitions.length,
            itemBuilder: (context, index) {
              final entry = sortedCompetitions[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 2),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue,
                    child: Text(
                      entry.value.toString(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(entry.key),
                  subtitle: Text('${entry.value} уникальных судей'),
                  trailing: const Icon(Icons.emoji_events, color: Colors.orange),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Color _getWorkloadColor(int workload) {
    if (workload == 0) return Colors.grey;
    if (workload <= 2) return Colors.green;
    if (workload <= 5) return Colors.orange;
    return Colors.red;
  }

  Widget _getWorkloadIndicator(int workload) {
    if (workload == 0) {
      return const Icon(Icons.pause_circle, color: Colors.grey);
    } else if (workload <= 2) {
      return const Icon(Icons.check_circle, color: Colors.green);
    } else if (workload <= 5) {
      return const Icon(Icons.warning, color: Colors.orange);
    } else {
      return const Icon(Icons.error, color: Colors.red);
    }
  }
}