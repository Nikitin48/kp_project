import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/models/stage.dart';
import 'package:basketmanager/core/services/game_service.dart';
import 'package:basketmanager/core/services/stage_service.dart';

/// Типы турниров
enum TournamentType {
  roundRobin,      // Круговой турнир
  singleElimination, // Турнир на выбывание (плей-офф)
  groupStagePlayoff, // Групповой этап + плей-офф
}

/// Настройки турнира
class TournamentSettings {
  final TournamentType type;
  final int groupCount; // Количество групп (для группового этапа)
  final int teamsPerGroup; // Команд в группе
  final DateTime startDate;
  final DateTime endDate;
  final Duration gameDuration; // Продолжительность игры
  final Duration breakBetweenGames; // Перерыв между играми
  final List<String> venues; // Места проведения

  const TournamentSettings({
    required this.type,
    this.groupCount = 2,
    this.teamsPerGroup = 4,
    required this.startDate,
    required this.endDate,
    this.gameDuration = const Duration(hours: 1, minutes: 30),
    this.breakBetweenGames = const Duration(minutes: 30),
    this.venues = const ['Зал А', 'Зал Б'],
  });
}

/// Результат генерации турнира
class TournamentGenerationResult {
  final List<Stage> stages;
  final List<Game> games;
  final Map<String, List<Team>> groups;
  final String message;

  const TournamentGenerationResult({
    required this.stages,
    required this.games,
    required this.groups,
    required this.message,
  });
}

/// Сервис для генерации турнирных сеток
@injectable
class TournamentGeneratorService {
  final GameService _gameService;
  final StageService _stageService;

  TournamentGeneratorService(this._gameService, this._stageService);

  /// Генерирует турнирную сетку
  Future<TournamentGenerationResult> generateTournament({
    required List<Team> teams,
    required int competitionId,
    required TournamentSettings settings,
  }) async {
    debugPrint('🏆 Генерация турнира: ${settings.type.name}');
    debugPrint('👥 Команд: ${teams.length}');
    debugPrint('📅 Период: ${settings.startDate} - ${settings.endDate}');

    switch (settings.type) {
      case TournamentType.roundRobin:
        return await _generateRoundRobinTournament(
          teams: teams,
          competitionId: competitionId,
          settings: settings,
        );
      case TournamentType.singleElimination:
        return await _generateSingleEliminationTournament(
          teams: teams,
          competitionId: competitionId,
          settings: settings,
        );
      case TournamentType.groupStagePlayoff:
        return await _generateGroupStagePlayoffTournament(
          teams: teams,
          competitionId: competitionId,
          settings: settings,
        );
    }
  }

  /// Генерирует круговой турнир
  Future<TournamentGenerationResult> _generateRoundRobinTournament({
    required List<Team> teams,
    required int competitionId,
    required TournamentSettings settings,
  }) async {
    final stages = <Stage>[];
    final games = <Game>[];
    final groups = <String, List<Team>>{};

    // Создаем одну стадию для кругового турнира
    final stage = Stage(
      stageName: 'Круговой турнир',
      competitionId: competitionId,
      stageOrder: 1,
      stageType: 'round_robin',
    );

    final createdStage = await _stageService.createStage(stage);
    if (createdStage == null) {
      throw Exception('Не удалось создать стадию');
    }
    stages.add(createdStage);

    // Генерируем все возможные пары команд
    final gamePairs = _generateRoundRobinPairs(teams);
    final schedule = _generateSchedule(
      gamePairs: gamePairs,
      startDate: settings.startDate,
      endDate: settings.endDate,
      gameDuration: settings.gameDuration,
      breakBetweenGames: settings.breakBetweenGames,
      venues: settings.venues,
    );

    // Создаем игры
    for (int i = 0; i < schedule.length; i++) {
      final gameData = schedule[i];
      final game = Game(
        id: 0,
        stageId: createdStage.id!,
        homeTeamId: gameData['homeTeam']!.id,
        awayTeamId: gameData['awayTeam']!.id,
        homeTeamName: gameData['homeTeam']!.teamName,
        awayTeamName: gameData['awayTeam']!.teamName,
        stageName: createdStage.stageName,
        gameStatus: 'Запланирована',
        gameDate: gameData['date'] as DateTime,
        gameLocation: gameData['venue'] as String,
      );

      final createdGame = await _gameService.createGame(game);
      games.add(createdGame);
    }

    return TournamentGenerationResult(
      stages: stages,
      games: games,
      groups: groups,
      message: 'Создан круговой турнир: ${games.length} игр',
    );
  }

  /// Генерирует турнир на выбывание
  Future<TournamentGenerationResult> _generateSingleEliminationTournament({
    required List<Team> teams,
    required int competitionId,
    required TournamentSettings settings,
  }) async {
    final stages = <Stage>[];
    final games = <Game>[];
    final groups = <String, List<Team>>{};

    // Определяем количество раундов
    final rounds = _getEliminationRounds(teams.length);
    
    // Создаем стадии для каждого раунда
    for (int i = 0; i < rounds.length; i++) {
      final stage = Stage(
        stageName: rounds[i],
        competitionId: competitionId,
        stageOrder: i + 1,
        stageType: 'elimination',
      );

        final createdStage = await _stageService.createStage(stage);
        if (createdStage != null) {
          stages.add(createdStage);
        }
    }

    // Создаем игры для всех раундов
    if (stages.isNotEmpty) {
      final shuffledTeams = List<Team>.from(teams)..shuffle();
      
      // Создаем пары для первого раунда
      final gamePairs = <List<Team>>[];
      for (int i = 0; i < shuffledTeams.length; i += 2) {
        if (i + 1 < shuffledTeams.length) {
          gamePairs.add([shuffledTeams[i], shuffledTeams[i + 1]]);
        } else {
          // Команда без пары проходит в следующий раунд
          gamePairs.add([shuffledTeams[i]]);
        }
      }

      // Создаем игры для каждого раунда
      for (int roundIndex = 0; roundIndex < stages.length; roundIndex++) {
        final stage = stages[roundIndex];
        
        // Для первого раунда используем исходные пары
        // Для последующих раундов создаем пустые игры (будут заполнены по результатам)
        final currentGamePairs = roundIndex == 0 ? gamePairs : _generateEmptyPairsForRound(roundIndex, gamePairs.length);
        
        final schedule = _generateSchedule(
          gamePairs: currentGamePairs,
          startDate: settings.startDate.add(Duration(days: roundIndex)),
          endDate: settings.endDate,
          gameDuration: settings.gameDuration,
          breakBetweenGames: settings.breakBetweenGames,
          venues: settings.venues,
        );

        // Создаем игры для текущего раунда
        for (int i = 0; i < schedule.length; i++) {
          final gameData = schedule[i];
          final game = Game(
            id: 0,
            stageId: stage.id!,
            homeTeamId: gameData['homeTeam']?.id ?? 0,
            awayTeamId: gameData['awayTeam']?.id ?? 0,
            homeTeamName: gameData['homeTeam']?.teamName ?? 'TBD',
            awayTeamName: gameData['awayTeam']?.teamName ?? 'TBD',
            stageName: stage.stageName,
            gameStatus: 'Запланирована',
            gameDate: gameData['date'] as DateTime,
            gameLocation: gameData['venue'] as String,
          );

          final createdGame = await _gameService.createGame(game);
          games.add(createdGame);
        }
      }
    }

    return TournamentGenerationResult(
      stages: stages,
      games: games,
      groups: groups,
      message: 'Создан турнир на выбывание: ${stages.length} раундов, ${games.length} игр',
    );
  }

  /// Генерирует комбинированный турнир (групповой этап + плей-офф)
  Future<TournamentGenerationResult> _generateGroupStagePlayoffTournament({
    required List<Team> teams,
    required int competitionId,
    required TournamentSettings settings,
  }) async {
    final stages = <Stage>[];
    final games = <Game>[];
    final groups = <String, List<Team>>{};

    // Разделяем команды на группы
    final shuffledTeams = List<Team>.from(teams)..shuffle();
    final teamsPerGroup = (shuffledTeams.length / settings.groupCount).ceil();
    
    // Создаем группы
    for (int i = 0; i < settings.groupCount; i++) {
      final groupName = String.fromCharCode(65 + i); // A, B, C, ...
      final start = i * teamsPerGroup;
      final end = (start + teamsPerGroup).clamp(0, shuffledTeams.length);
      final groupTeams = shuffledTeams.sublist(start, end);
      
      groups['Группа $groupName'] = groupTeams;

      // Создаем стадию для группы
      final groupStage = Stage(
        stageName: 'Группа $groupName',
        competitionId: competitionId,
        stageOrder: i + 1,
        stageType: 'group',
      );

      final createdGroupStage = await _stageService.createStage(groupStage);
      if (createdGroupStage != null) {
        stages.add(createdGroupStage);

        // Генерируем игры в группе (круговой турнир)
        final groupGamePairs = _generateRoundRobinPairs(groupTeams);
        final groupSchedule = _generateSchedule(
          gamePairs: groupGamePairs,
          startDate: settings.startDate,
          endDate: settings.startDate.add(Duration(days: 3)), // Групповой этап - 3 дня
          gameDuration: settings.gameDuration,
          breakBetweenGames: settings.breakBetweenGames,
          venues: settings.venues,
        );

        // Создаем игры в группе
        for (final gameData in groupSchedule) {
          final game = Game(
            id: 0,
            stageId: createdGroupStage.id!,
            homeTeamId: gameData['homeTeam']!.id,
            awayTeamId: gameData['awayTeam']!.id,
            homeTeamName: gameData['homeTeam']!.teamName,
            awayTeamName: gameData['awayTeam']!.teamName,
            stageName: createdGroupStage.stageName,
            gameStatus: 'Запланирована',
            gameDate: gameData['date'] as DateTime,
            gameLocation: gameData['venue'] as String,
          );

          final createdGame = await _gameService.createGame(game);
          games.add(createdGame);
        }
      }
    }

    // Создаем плей-офф стадии
    final playoffRounds = ['1/4 финала', '1/2 финала', 'Финал'];
    
    for (int i = 0; i < playoffRounds.length; i++) {
      final playoffStage = Stage(
        stageName: playoffRounds[i],
        competitionId: competitionId,
        stageOrder: settings.groupCount + i + 1,
        stageType: 'playoff',
      );

      final createdPlayoffStage = await _stageService.createStage(playoffStage);
      if (createdPlayoffStage != null) {
        stages.add(createdPlayoffStage);
      }
    }

    return TournamentGenerationResult(
      stages: stages,
      games: games,
      groups: groups,
      message: 'Создан комбинированный турнир: ${groups.length} групп, ${stages.length} стадий, ${games.length} игр',
    );
  }

  /// Генерирует пары для кругового турнира
  List<List<Team>> _generateRoundRobinPairs(List<Team> teams) {
    final pairs = <List<Team>>[];
    
    for (int i = 0; i < teams.length; i++) {
      for (int j = i + 1; j < teams.length; j++) {
        pairs.add([teams[i], teams[j]]);
      }
    }
    
    return pairs;
  }

  /// Определяет раунды для турнира на выбывание
  List<String> _getEliminationRounds(int teamCount) {
    final rounds = <String>[];
    int currentCount = teamCount;
    
    while (currentCount > 1) {
      if (currentCount == 2) {
        rounds.add('Финал');
      } else if (currentCount == 4) {
        rounds.add('1/2 финала');
        rounds.add('Финал');
      } else if (currentCount == 8) {
        rounds.add('1/4 финала');
        rounds.add('1/2 финала');
        rounds.add('Финал');
      } else if (currentCount == 16) {
        rounds.add('1/8 финала');
        rounds.add('1/4 финала');
        rounds.add('1/2 финала');
        rounds.add('Финал');
      } else {
        rounds.add('Раунд ${rounds.length + 1}');
      }
      currentCount = (currentCount / 2).ceil();
    }
    
    return rounds.reversed.toList();
  }

  /// Генерирует пустые пары для раунда (TBD - To Be Determined)
  List<List<Team>> _generateEmptyPairsForRound(int roundIndex, int initialPairsCount) {
    final pairs = <List<Team>>[];
    final gamesInRound = (initialPairsCount / (1 << roundIndex)).ceil();
    
    for (int i = 0; i < gamesInRound; i++) {
      // Создаем пустые команды для будущих победителей
      final homeTeam = Team(id: 0, teamName: 'TBD', teamCity: '');
      final awayTeam = Team(id: 0, teamName: 'TBD', teamCity: '');
      pairs.add([homeTeam, awayTeam]);
    }
    
    return pairs;
  }

  /// Генерирует расписание игр
  List<Map<String, dynamic>> _generateSchedule({
    required List<List<Team>> gamePairs,
    required DateTime startDate,
    required DateTime endDate,
    required Duration gameDuration,
    required Duration breakBetweenGames,
    required List<String> venues,
  }) {
    final schedule = <Map<String, dynamic>>[];
    final totalDuration = gameDuration + breakBetweenGames;
    final maxGamesPerDay = (Duration(hours: 12).inMinutes / totalDuration.inMinutes).floor();
    
    DateTime currentDate = startDate;
    int gamesToday = 0;
    int venueIndex = 0;
    
    for (final pair in gamePairs) {
      if (pair.length == 2) {
        // Обычная игра
        final game = {
          'homeTeam': pair[0],
          'awayTeam': pair[1],
          'date': currentDate,
          'venue': venues[venueIndex % venues.length],
        };
        schedule.add(game);
        
        venueIndex++;
        gamesToday++;
        
        // Переходим к следующему дню, если достигли лимита
        if (gamesToday >= maxGamesPerDay) {
          currentDate = currentDate.add(Duration(days: 1));
          gamesToday = 0;
          venueIndex = 0;
        } else {
          currentDate = currentDate.add(totalDuration);
        }
      } else if (pair.length == 1) {
        // Команда проходит без игры (bye)
        debugPrint('Команда ${pair[0].teamName} проходит без игры');
      }
    }
    
    return schedule;
  }

  /// Валидирует настройки турнира
  bool validateTournamentSettings(List<Team> teams, TournamentSettings settings) {
    if (teams.length < 2) {
      return false;
    }

    switch (settings.type) {
      case TournamentType.roundRobin:
        return true; // Круговой турнир возможен с любым количеством команд
      case TournamentType.singleElimination:
        return _isPowerOfTwo(teams.length) || teams.length >= 2;
      case TournamentType.groupStagePlayoff:
        return teams.length >= settings.groupCount * 2;
    }
  }

  /// Проверяет, является ли число степенью двойки
  bool _isPowerOfTwo(int n) {
    return n > 0 && (n & (n - 1)) == 0;
  }

  /// Получает рекомендуемые настройки для количества команд
  TournamentSettings getRecommendedSettings({
    required List<Team> teams,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final teamCount = teams.length;
    
    if (teamCount <= 4) {
      return TournamentSettings(
        type: TournamentType.roundRobin,
        startDate: startDate,
        endDate: endDate,
      );
    } else if (teamCount <= 8) {
      return TournamentSettings(
        type: TournamentType.singleElimination,
        startDate: startDate,
        endDate: endDate,
      );
    } else {
      return TournamentSettings(
        type: TournamentType.groupStagePlayoff,
        groupCount: _getOptimalGroupCount(teamCount),
        startDate: startDate,
        endDate: endDate,
      );
    }
  }

  /// Определяет оптимальное количество групп
  int _getOptimalGroupCount(int teamCount) {
    if (teamCount <= 8) return 2;
    if (teamCount <= 12) return 3;
    if (teamCount <= 16) return 4;
    if (teamCount <= 20) return 4;
    return 6;
  }

  /// Генерирует плей-офф после группового этапа
  /// 
  /// Правила:
  /// - Если команд < 7: создается только финал между первыми командами каждой группы
  /// - Если команд >= 7: создаются полуфиналы и финал
  Future<TournamentGenerationResult> generatePlayoffFromGroups({
    required int competitionId,
    required Map<String, List<Team>> groups,
    required List<Game> groupGames,
    DateTime? startDate,
  }) async {
    debugPrint('🏀 Генерация плей-офф из групп');
    debugPrint('📊 Всего получено игр: ${groupGames.length}');
    
    // Фильтруем только игры, которые принадлежат группам из Map
    final validGroupNames = groups.keys.toSet();
    final filteredGroupGames = groupGames.where((g) {
      final stageName = g.stageName ?? '';
      return validGroupNames.contains(stageName);
    }).toList();
    
    debugPrint('📊 Игр в группах: ${filteredGroupGames.length}');
    debugPrint('📊 Группы: ${validGroupNames.join(", ")}');
    
    // Логируем детали по каждой игре
    for (final game in filteredGroupGames) {
      debugPrint('🎮 Игра ${game.id}: ${game.stageName}, '
          'победитель: ${game.gameWinnerId}, '
          'статус: ${game.gameStatus}');
    }
    
    // Проверяем, что все игры группового этапа завершены
    // Игра считается завершенной если:
    // 1. Есть определен победитель (gameWinnerId != null), ИЛИ
    // 2. Статус игры "Завершена"
    final unfinishedGames = filteredGroupGames.where((g) {
      final hasWinner = g.gameWinnerId != null;
      final isFinished = g.gameStatus?.toLowerCase() == 'завершена' || 
                        g.gameStatus?.toLowerCase() == 'finished';
      final isUnfinished = !hasWinner && !isFinished;
      
      if (isUnfinished) {
        debugPrint('⚠️ Незавершенная игра ${g.id}: '
            'победитель=${g.gameWinnerId}, статус=${g.gameStatus}');
      }
      
      return isUnfinished;
    }).toList();
    
    if (unfinishedGames.isNotEmpty) {
      debugPrint('❌ Незавершенные игры: ${unfinishedGames.map((g) => g.id).join(", ")}');
      throw Exception('Групповой этап не завершен. Не завершено игр: ${unfinishedGames.length}. '
          'Все игры должны иметь победителя или статус "Завершена".');
    }
    
    debugPrint('✅ Все игры завершены!');

    // Определяем победителей групп (первые места)
    final groupWinners = <Team>[];
    final groupSecondPlaces = <Team>[];
    
    for (final entry in groups.entries) {
      final groupName = entry.key;
      final teams = entry.value;
      // Используем отфильтрованные игры
      final groupGamesList = filteredGroupGames.where((g) => g.stageName == groupName).toList();
      
      // Считаем статистику для каждой команды
      final teamStats = <int, Map<String, dynamic>>{};
      
      for (final team in teams) {
        teamStats[team.id] = {
          'team': team,
          'wins': 0,
          'losses': 0,
          'pointsFor': 0,
          'pointsAgainst': 0,
        };
      }
      
      // Обрабатываем завершенные игры
      for (final game in groupGamesList) {
        if (game.gameWinnerId == null) continue;
        
        final isHomeWinner = game.gameWinnerId == game.homeTeamId;
        final homeStats = teamStats[game.homeTeamId]!;
        final awayStats = teamStats[game.awayTeamId]!;
        
        if (isHomeWinner) {
          homeStats['wins']++;
          awayStats['losses']++;
        } else {
          awayStats['wins']++;
          homeStats['losses']++;
        }
      }
      
      // Сортируем команды по статистике
      final sortedTeams = teamStats.values.toList()
        ..sort((a, b) {
          // Сначала по победам
          if (a['wins'] != b['wins']) {
            return b['wins']!.compareTo(a['wins']!);
          }
          // Затем по разнице очков
          final diffA = a['pointsFor'] - a['pointsAgainst'];
          final diffB = b['pointsFor'] - b['pointsAgainst'];
          return diffB.compareTo(diffA);
        });
      
      if (sortedTeams.isNotEmpty) {
        groupWinners.add(sortedTeams[0]['team'] as Team);
      }
      if (sortedTeams.length > 1) {
        groupSecondPlaces.add(sortedTeams[1]['team'] as Team);
      }
    }
    
    debugPrint('🏆 Победители групп: ${groupWinners.length}');
    debugPrint('🥈 Вторые места: ${groupSecondPlaces.length}');
    
    // Определяем структуру плей-офф
    final totalPlayoffTeams = groupWinners.length + groupSecondPlaces.length;
    
    List<String> playoffRounds;
    List<Team> playoffTeams;
    
    if (totalPlayoffTeams < 7) {
      // Только финал между победителями групп
      playoffRounds = ['Финал'];
      playoffTeams = groupWinners;
      debugPrint('🎯 Структура: только финал (${playoffTeams.length} команд)');
    } else {
      // Полуфиналы + финал
      playoffRounds = ['1/2 финала', 'Финал'];
      // Берем победителей и вторые места
      playoffTeams = [...groupWinners];
      if (groupSecondPlaces.isNotEmpty) {
        playoffTeams.addAll(groupSecondPlaces);
      }
      debugPrint('🎯 Структура: полуфиналы + финал (${playoffTeams.length} команд)');
    }
    
    // Создаем стадии плей-офф
    final stages = <Stage>[];
    final games = <Game>[];
    
    for (int i = 0; i < playoffRounds.length; i++) {
      final roundName = playoffRounds[i];
      
      final playoffStage = Stage(
        stageName: roundName,
        competitionId: competitionId,
        stageOrder: groups.length + i + 1,
        stageType: 'playoff',
      );
      
      final createdStage = await _stageService.createStage(playoffStage);
      if (createdStage == null) {
        throw Exception('Не удалось создать стадию плей-офф: $roundName');
      }
      stages.add(createdStage);
      
      // Определяем сколько игр в этом раунде
      int gamesInRound;
      if (roundName == 'Финал') {
        gamesInRound = 1;
      } else if (roundName == '1/2 финала') {
        gamesInRound = 2;
      } else {
        gamesInRound = playoffTeams.length ~/ 2;
      }
      
      // Создаем игры
      final startDateTime = startDate ?? DateTime.now();
      
      for (int j = 0; j < gamesInRound; j++) {
        final gameDate = startDateTime.add(Duration(days: i * 2 + j));
        
        // Для первого раунда (полуфиналы или финал) заполняем команды
        int? homeTeamId;
        int? awayTeamId;
        String? homeTeamName;
        String? awayTeamName;
        
        if (i == 0) {
          // Первый раунд - распределяем команды
          if (roundName == 'Финал') {
            // Для финала: только два победителя групп
            if (playoffTeams.length >= 2) {
              homeTeamId = playoffTeams[0].id;
              homeTeamName = playoffTeams[0].teamName;
              awayTeamId = playoffTeams[1].id;
              awayTeamName = playoffTeams[1].teamName;
            } else if (playoffTeams.length == 1) {
              // Если только одна команда - она проходит автоматически
              homeTeamId = playoffTeams[0].id;
              homeTeamName = playoffTeams[0].teamName;
            }
          } else {
            // Для полуфиналов: берем команды попарно
            final teamIndex1 = j * 2;
            final teamIndex2 = j * 2 + 1;
            
            if (teamIndex1 < playoffTeams.length) {
              final team1 = playoffTeams[teamIndex1];
              homeTeamId = team1.id;
              homeTeamName = team1.teamName;
            }
            
            if (teamIndex2 < playoffTeams.length) {
              final team2 = playoffTeams[teamIndex2];
              awayTeamId = team2.id;
              awayTeamName = team2.teamName;
            }
          }
          
          debugPrint('🎮 Создаем игру ${j + 1} в раунде $roundName: '
              '${homeTeamName ?? "TBD"} vs ${awayTeamName ?? "TBD"}');
        } else {
          // Для финала (если был раунд полуфиналов) - команды будут TBD
          // и заполнятся после завершения полуфиналов
          homeTeamName = 'TBD';
          awayTeamName = 'TBD';
        }
        
        final game = Game(
          id: 0,
          stageId: createdStage.id!,
          homeTeamId: homeTeamId,
          awayTeamId: awayTeamId,
          homeTeamName: homeTeamName,
          awayTeamName: awayTeamName,
          stageName: createdStage.stageName,
          gameStatus: 'Запланирована',
          gameDate: gameDate,
        );
        
        final createdGame = await _gameService.createGame(game);
        games.add(createdGame);
      }
    }
    
    return TournamentGenerationResult(
      stages: stages,
      games: games,
      groups: groups,
      message: 'Плей-офф создан: ${stages.length} стадий, ${games.length} игр',
    );
  }
}
