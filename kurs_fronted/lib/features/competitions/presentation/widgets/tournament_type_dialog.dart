import 'package:flutter/material.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/services/tournament_generator_service.dart';
import 'package:basketmanager/core/services/game_service.dart';
import 'package:basketmanager/core/services/stage_service.dart';
import 'package:basketmanager/core/models/team.dart';

/// Диалог выбора типа турнира
class TournamentTypeDialog extends StatefulWidget {
  final List<Team> teams;
  final DateTime startDate;
  final DateTime endDate;

  const TournamentTypeDialog({
    super.key,
    required this.teams,
    required this.startDate,
    required this.endDate,
  });

  @override
  State<TournamentTypeDialog> createState() => _TournamentTypeDialogState();
}

class _TournamentTypeDialogState extends State<TournamentTypeDialog> {
  TournamentType _selectedType = TournamentType.roundRobin;
  int _groupCount = 2;
  int _teamsPerGroup = 4;
  Duration _gameDuration = const Duration(hours: 1, minutes: 30);
  Duration _breakBetweenGames = const Duration(minutes: 30);
  final List<String> _venues = ['Зал А', 'Зал Б'];
  final TextEditingController _venueController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _updateRecommendedSettings();
  }

  @override
  void dispose() {
    _venueController.dispose();
    super.dispose();
  }

  void _updateRecommendedSettings() {
    final service = TournamentGeneratorService(
      getIt<GameService>(),
      getIt<StageService>(),
    );
    
    final recommended = service.getRecommendedSettings(
      teams: widget.teams,
      startDate: widget.startDate,
      endDate: widget.endDate,
    );
    
    setState(() {
      _selectedType = recommended.type;
      _groupCount = recommended.groupCount;
      _teamsPerGroup = recommended.teamsPerGroup;
    });
  }

  void _updateSettingsForType(TournamentType type) {
    // Обновляем только настройки, специфичные для выбранного типа
    switch (type) {
      case TournamentType.roundRobin:
        // Для кругового турнира группы не нужны
        break;
      case TournamentType.singleElimination:
        // Для турнира на выбывание группы не нужны
        break;
      case TournamentType.groupStagePlayoff:
        // Для смешанного турнира обновляем настройки групп
        _groupCount = 2;
        _teamsPerGroup = (widget.teams.length / _groupCount).ceil();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Настройки турнира'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Информация о командах
            _buildTeamsInfo(),
            const SizedBox(height: 16),
            
            // Выбор типа турнира
            _buildTournamentTypeSelection(),
            const SizedBox(height: 16),
            
            // Дополнительные настройки
            if (_selectedType == TournamentType.groupStagePlayoff) ...[
              _buildGroupSettings(),
              const SizedBox(height: 16),
            ],
            
            // Настройки времени
            _buildTimeSettings(),
            const SizedBox(height: 16),
            
            // Места проведения
            _buildVenuesSettings(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _canGenerate ? _generateTournament : null,
          child: const Text('Создать турнир'),
        ),
      ],
    );
  }

  Widget _buildTeamsInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.groups, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Команды (${widget.teams.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: widget.teams.take(6).map((team) => Chip(
                label: Text(team.teamName),
                backgroundColor: Colors.blue.shade50,
              )).toList(),
            ),
            if (widget.teams.length > 6)
              Text(
                'и еще ${widget.teams.length - 6} команд',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentTypeSelection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Тип турнира',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        ...TournamentType.values.map((type) => RadioListTile<TournamentType>(
          title: Text(_getTournamentTypeTitle(type)),
          subtitle: Text(_getTournamentTypeDescription(type)),
          value: type,
          groupValue: _selectedType,
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedType = value;
                // Обновляем только рекомендуемые настройки для нового типа
                _updateSettingsForType(value);
              });
            }
          },
        )),
      ],
    );
  }

  Widget _buildGroupSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Настройки групп',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Количество групп: $_groupCount'),
                      Slider(
                        value: _groupCount.toDouble(),
                        min: 2,
                        max: 8,
                        divisions: 6,
                        onChanged: (value) {
                          setState(() {
                            _groupCount = value.toInt();
                            _teamsPerGroup = (widget.teams.length / _groupCount).ceil();
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Команд в группе: $_teamsPerGroup'),
                      Text(
                        'Всего игр в группах: ${_calculateGroupGames()}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Настройки времени',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Продолжительность игры: ${_formatDuration(_gameDuration)}'),
                      Slider(
                        value: _gameDuration.inMinutes.toDouble(),
                        min: 60,
                        max: 180,
                        divisions: 12,
                        onChanged: (value) {
                          setState(() {
                            _gameDuration = Duration(minutes: value.toInt());
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Перерыв между играми: ${_formatDuration(_breakBetweenGames)}'),
                      Slider(
                        value: _breakBetweenGames.inMinutes.toDouble(),
                        min: 15,
                        max: 60,
                        divisions: 9,
                        onChanged: (value) {
                          setState(() {
                            _breakBetweenGames = Duration(minutes: value.toInt());
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVenuesSettings() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Места проведения',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addVenue,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _venues.asMap().entries.map((entry) {
                final index = entry.key;
                final venue = entry.value;
                return Chip(
                  label: Text(venue),
                  deleteIcon: const Icon(Icons.close, size: 18),
                  onDeleted: _venues.length > 1 ? () => _removeVenue(index) : null,
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  String _getTournamentTypeTitle(TournamentType type) {
    switch (type) {
      case TournamentType.roundRobin:
        return 'Круговой турнир';
      case TournamentType.singleElimination:
        return 'Турнир на выбывание';
      case TournamentType.groupStagePlayoff:
        return 'Групповой этап + плей-офф';
    }
  }

  String _getTournamentTypeDescription(TournamentType type) {
    switch (type) {
      case TournamentType.roundRobin:
        return 'Все команды играют друг с другом. ${_calculateRoundRobinGames()} игр.';
      case TournamentType.singleElimination:
        return 'Турнир на выбывание. ${_calculateEliminationGames()} игр.';
      case TournamentType.groupStagePlayoff:
        return 'Сначала групповой этап, затем плей-офф. ${_calculateGroupStagePlayoffGames()} игр.';
    }
  }

  int _calculateRoundRobinGames() {
    final n = widget.teams.length;
    return (n * (n - 1)) ~/ 2;
  }

  int _calculateEliminationGames() {
    return widget.teams.length - 1;
  }

  int _calculateGroupGames() {
    final teamsPerGroup = (widget.teams.length / _groupCount).ceil();
    return _groupCount * (teamsPerGroup * (teamsPerGroup - 1)) ~/ 2;
  }

  int _calculateGroupStagePlayoffGames() {
    final groupGames = _calculateGroupGames();
    final playoffGames = _groupCount - 1; // Команды из групп проходят в плей-офф
    return groupGames + playoffGames;
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    if (hours > 0) {
      return '${hours}ч ${minutes}м';
    } else {
      return '${minutes}м';
    }
  }

  void _addVenue() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить место'),
        content: TextField(
          controller: _venueController,
          decoration: const InputDecoration(
            labelText: 'Название места',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _venueController.clear();
              Navigator.of(context).pop();
            },
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              final venue = _venueController.text.trim();
              if (venue.isNotEmpty) {
                setState(() {
                  _venues.add(venue);
                });
                _venueController.clear();
                Navigator.of(context).pop();
              }
            },
            child: const Text('Добавить'),
          ),
        ],
      ),
    );
  }

  void _removeVenue(int index) {
    setState(() {
      _venues.removeAt(index);
    });
  }

  bool get _canGenerate {
    return widget.teams.length >= 2 && _venues.isNotEmpty;
  }

  void _generateTournament() {
    final settings = TournamentSettings(
      type: _selectedType,
      groupCount: _groupCount,
      teamsPerGroup: _teamsPerGroup,
      startDate: widget.startDate,
      endDate: widget.endDate,
      gameDuration: _gameDuration,
      breakBetweenGames: _breakBetweenGames,
      venues: _venues,
    );

    Navigator.of(context).pop(settings);
  }
}
