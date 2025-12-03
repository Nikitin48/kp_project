import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/services/judging_service.dart';

@RoutePage()
class JudgesStatisticsPage extends StatefulWidget {
  const JudgesStatisticsPage({super.key});

  @override
  State<JudgesStatisticsPage> createState() => _JudgesStatisticsPageState();
}

class _JudgesStatisticsPageState extends State<JudgesStatisticsPage> {
  final _judgingService = getIt<JudgingService>();
  
  List<Map<String, dynamic>> _statistics = [];
  bool _isLoading = true;
  int? _selectedJudgeId;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _judgingService.getJudgingStatistics(
        judgeId: _selectedJudgeId,
      );
      setState(() => _statistics = stats);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки статистики: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Color _getColorByGames(int games) {
    if (games >= 15) return Colors.green;
    if (games >= 10) return Colors.blue;
    if (games >= 5) return Colors.orange;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Статистика судейства'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadStatistics,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _statistics.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.analytics_outlined,
                        size: 64,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Нет данных для отображения',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _statistics.length,
                  itemBuilder: (context, index) {
                    final stat = _statistics[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: _getColorByGames(stat['total_games'] ?? 0),
                          child: Text(
                            '${stat['total_games'] ?? 0}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          stat['judge_full_name'] ?? 'Неизвестный судья',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Опыт: ${stat['judge_experience'] ?? 0} лет',
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                _buildStatRow(
                                  'Всего игр:',
                                  '${stat['total_games'] ?? 0}',
                                  Colors.blue,
                                ),
                                const SizedBox(height: 8),
                                _buildStatRow(
                                  'Завершено:',
                                  '${stat['completed_games'] ?? 0}',
                                  Colors.green,
                                ),
                                const SizedBox(height: 8),
                                _buildStatRow(
                                  'Предстоящих:',
                                  '${stat['upcoming_games'] ?? 0}',
                                  Colors.orange,
                                ),
                                const SizedBox(height: 16),
                                LinearProgressIndicator(
                                  value: (stat['total_games'] ?? 0) > 0
                                      ? (stat['completed_games'] ?? 0) / (stat['total_games'] ?? 1)
                                      : 0,
                                  backgroundColor: Colors.grey[300],
                                  valueColor: const AlwaysStoppedAnimation<Color>(
                                    Colors.green,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Выполнено: ${(stat['total_games'] ?? 0) > 0 ? (((stat['completed_games'] ?? 0) / (stat['total_games'] ?? 1)) * 100).toStringAsFixed(1) : 0}%',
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
                    );
                  },
                ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
