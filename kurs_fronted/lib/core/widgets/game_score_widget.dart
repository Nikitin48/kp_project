import 'package:flutter/material.dart';
import 'package:basketmanager/core/models/game.dart';
import 'package:basketmanager/core/services/game_service.dart';
import 'package:basketmanager/core/di/injection.dart';

/// Виджет для отображения счета игры с автоматическим расчетом из статистики
class GameScoreWidget extends StatefulWidget {
  final Game game;
  final bool showStatisticsScore; // Показывать ли счет из статистики
  final bool showManualScore; // Показывать ли ручной счет
  final TextStyle? scoreStyle;

  const GameScoreWidget({
    super.key,
    required this.game,
    this.showStatisticsScore = true,
    this.showManualScore = true,
    this.scoreStyle,
  });

  @override
  State<GameScoreWidget> createState() => _GameScoreWidgetState();
}

class _GameScoreWidgetState extends State<GameScoreWidget> {
  final GameService _gameService = getIt<GameService>();
  GameScore? _calculatedScore;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.showStatisticsScore) {
      _loadStatisticsScore();
    }
  }

  @override
  void didUpdateWidget(GameScoreWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.game.id != oldWidget.game.id && widget.showStatisticsScore) {
      _loadStatisticsScore();
    }
  }

  Future<void> _loadStatisticsScore() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final score = await _gameService.calculateGameScore(widget.game);
      if (mounted) {
        setState(() {
          _calculatedScore = score;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('⚠️ Ошибка загрузки счета из статистики: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Есть ли ручной счет (включая 0)
    final bool hasManualScore = widget.game.homeTeamScore != null || 
                                 widget.game.awayTeamScore != null;
    
    // Есть ли расчетный счет
    final bool hasCalculatedScore = _calculatedScore != null && 
                                     _calculatedScore!.isComplete;

    // Если показываем только ручной счет
    if (widget.showManualScore && !widget.showStatisticsScore) {
      return _buildManualScore();
    }

    // Если показываем только расчетный счет
    if (widget.showStatisticsScore && !widget.showManualScore) {
      return _buildCalculatedScore();
    }

    // Приоритет: ручной счет всегда показываем, если есть
    if (hasManualScore) {
      if (hasCalculatedScore) {
        return _buildBothScores();
      } else {
        return _buildManualScore();
      }
    } else if (hasCalculatedScore) {
      return _buildCalculatedScore();
    } else if (_isLoading) {
      return _buildLoading();
    } else {
      // Если нет ни ручного, ни расчетного счета - показываем ручной с нулями
      return _buildManualScore();
    }
  }

  Widget _buildManualScore() {
    final homeScore = widget.game.homeTeamScore ?? 0;
    final awayScore = widget.game.awayTeamScore ?? 0;

    return Text(
      '$homeScore:$awayScore',
      style: widget.scoreStyle ?? const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    );
  }

  Widget _buildCalculatedScore() {
    if (_isLoading) {
      return _buildLoading();
    }

    if (_calculatedScore == null) {
      return _buildNoScore();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _calculatedScore!.scoreDisplay,
          style: widget.scoreStyle ?? const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Colors.blue,
          ),
        ),
       
        
      ],
    );
  }

  Widget _buildBothScores() {
    final manualHomeScore = widget.game.homeTeamScore ?? 0;
    final manualAwayScore = widget.game.awayTeamScore ?? 0;
    final calculatedHomeScore = _calculatedScore!.homeScore;
    final calculatedAwayScore = _calculatedScore!.awayScore;

    // Проверяем, совпадают ли счета
    final bool scoresMatch = manualHomeScore == calculatedHomeScore && 
                             manualAwayScore == calculatedAwayScore;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Ручной счет
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Ручной: ',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            Text(
              '$manualHomeScore:$manualAwayScore',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: scoresMatch ? Colors.green : Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        // Расчетный счет
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.analytics,
              size: 12,
              color: Colors.blue[700],
            ),
            const SizedBox(width: 4),
            Text(
              'Статистика: ',
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue[600],
              ),
            ),
            Text(
              '$calculatedHomeScore:$calculatedAwayScore',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.blue[700],
              ),
            ),
          ],
        ),
        if (!scoresMatch) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.warning_amber,
                size: 12,
                color: Colors.orange[700],
              ),
              const SizedBox(width: 4),
              Text(
                'Счета не совпадают!',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.orange[700],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                size: 12,
                color: Colors.green[700],
              ),
              const SizedBox(width: 4),
              Text(
                'Совпадает',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.green[700],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildLoading() {
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }

  Widget _buildNoScore() {
    // Показываем ручной счет, если есть, иначе "-:-"
    final homeScore = widget.game.homeTeamScore ?? 0;
    final awayScore = widget.game.awayTeamScore ?? 0;
    
    if (homeScore > 0 || awayScore > 0) {
      return Text(
        '$homeScore:$awayScore',
        style: widget.scoreStyle ?? const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      );
    }
    
    return Text(
      '-:-',
      style: widget.scoreStyle ?? TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 20,
        color: Colors.grey[400],
      ),
    );
  }
}

/// Упрощенная версия виджета для списков
class CompactGameScoreWidget extends StatelessWidget {
  final Game game;
  final bool preferStatistics; // Предпочитать расчетный счет

  const CompactGameScoreWidget({
    super.key,
    required this.game,
    this.preferStatistics = true,
  });

  @override
  Widget build(BuildContext context) {
    return GameScoreWidget(
      game: game,
      showStatisticsScore: preferStatistics,
      showManualScore: !preferStatistics || game.homeTeamScore != null,
      scoreStyle: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
    );
  }
}

/// Простой виджет для отображения счета без автоматического расчета
class SimpleScoreWidget extends StatelessWidget {
  final Game game;
  final TextStyle? style;

  const SimpleScoreWidget({
    super.key,
    required this.game,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final homeScore = game.homeTeamScore ?? 0;
    final awayScore = game.awayTeamScore ?? 0;
    
    return Text(
      '$homeScore:$awayScore',
      style: style ?? const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 20,
        color: Colors.black87,
      ),
    );
  }
}
