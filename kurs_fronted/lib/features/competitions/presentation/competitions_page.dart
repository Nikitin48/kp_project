import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/features/competitions/bloc/competitions_bloc.dart';
import 'package:basketmanager/features/competitions/bloc/competitions_event.dart';
import 'package:basketmanager/features/competitions/bloc/competitions_state.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/router/app_router.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';

@RoutePage()
class CompetitionsPage extends StatelessWidget {
  const CompetitionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<CompetitionsBloc>()..add(const LoadCompetitions()),
      child: const CompetitionsView(),
    );
  }
}

class CompetitionsView extends StatefulWidget {
  const CompetitionsView({super.key});

  @override
  State<CompetitionsView> createState() => _CompetitionsViewState();
}

class _CompetitionsViewState extends State<CompetitionsView> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch() {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      context.read<CompetitionsBloc>().add(const LoadCompetitions());
    } else {
      context.read<CompetitionsBloc>().add(SearchCompetitions(query));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Поле поиска
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск соревнований...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          context.read<CompetitionsBloc>().add(const LoadCompetitions());
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {}); // Обновляем состояние для отображения кнопки очистки
                _performSearch();
              },
            ),
          ),
          // Список соревнований
          Expanded(
            child: BlocBuilder<CompetitionsBloc, CompetitionsState>(
              builder: (context, state) {
                if (state is CompetitionsLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is CompetitionsError) {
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
                          state.message,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            context.read<CompetitionsBloc>().add(const LoadCompetitions());
                          },
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  );
                } else if (state is CompetitionsLoaded) {
                  if (state.competitions.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Соревнования не найдены',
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
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    itemCount: state.competitions.length,
                    itemBuilder: (context, index) {
                      final competition = state.competitions[index];
                      return CompetitionCard(
                        competition: competition,
                        competitionsBloc: context.read<CompetitionsBloc>(),
                      );
                    },
                  );
                }

                return const Center(
                  child: Text('Загрузите соревнования'),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: AdminOnlyWidget(
        child: FloatingActionButton(
          heroTag: "competitions_fab",
          onPressed: () => _showCreateCompetitionDialog(context.read<CompetitionsBloc>()),
          child: const Icon(Icons.add),
        ),
      ),
    );
  }

  void _showCreateCompetitionDialog(CompetitionsBloc competitionsBloc) {
    final nameController = TextEditingController();
    final placeController = TextEditingController();
    DateTime? startDate;
    DateTime? endDate;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Создать соревнование'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Название соревнования',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: placeController,
                  decoration: const InputDecoration(
                    labelText: 'Место проведения',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(startDate != null 
                    ? 'Начало: ${startDate!.day}.${startDate!.month}.${startDate!.year}'
                    : 'Выберите дату начала'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() {
                        startDate = date;
                      });
                    }
                  },
                ),
                ListTile(
                  title: Text(endDate != null 
                    ? 'Конец: ${endDate!.day}.${endDate!.month}.${endDate!.year}'
                    : 'Выберите дату окончания'),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: startDate ?? DateTime.now(),
                      firstDate: startDate ?? DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setState(() {
                        endDate = date;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty && 
                    placeController.text.isNotEmpty &&
                    startDate != null && 
                    endDate != null) {
                  final competition = Competition(
                    id: -1, // Временный ID, будет заменен сервером
                    competitionName: nameController.text,
                    competitionPlace: placeController.text,
                    competitionDateBegin: startDate!,
                    competitionDateEnd: endDate!,
                  );
                  competitionsBloc.add(CreateCompetition(competition));
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Создать'),
            ),
          ],
        ),
      ),
    );
  }
}

class CompetitionCard extends StatelessWidget {
  final Competition competition;
  final CompetitionsBloc competitionsBloc;

  const CompetitionCard({super.key, required this.competition, required this.competitionsBloc});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isActive = now.isAfter(competition.competitionDateBegin) && 
                     now.isBefore(competition.competitionDateEnd);
    final isUpcoming = now.isBefore(competition.competitionDateBegin);
    final isFinished = now.isAfter(competition.competitionDateEnd);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getStatusColor(isActive, isUpcoming, isFinished),
          child: Icon(
            _getStatusIcon(isActive, isUpcoming, isFinished),
            color: Colors.white,
          ),
        ),
        title: Text(
          competition.competitionName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(competition.competitionPlace),
            const SizedBox(height: 4),
            Text(
              '${competition.competitionDateBegin.day}.${competition.competitionDateBegin.month}.${competition.competitionDateBegin.year} - '
              '${competition.competitionDateEnd.day}.${competition.competitionDateEnd.month}.${competition.competitionDateEnd.year}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: competition.id > 0 
          ? AdminOnlyWidget(
              child: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'delete') {
                    _showDeleteConfirmation(context);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Удалить'),
                  ),
                ],
              ),
            )
          : null,
        onTap: () {
          if (competition.id > 0) {
            context.router.push(CompetitionDetailsRoute(competitionId: competition.id.toString()));
          }
        },
      ),
    );
  }

  Color _getStatusColor(bool isActive, bool isUpcoming, bool isFinished) {
    if (isActive) return Colors.green;
    if (isUpcoming) return Colors.blue;
    if (isFinished) return Colors.grey;
    return Colors.orange;
  }

  IconData _getStatusIcon(bool isActive, bool isUpcoming, bool isFinished) {
    if (isActive) return Icons.play_circle;
    if (isUpcoming) return Icons.schedule;
    if (isFinished) return Icons.check_circle;
    return Icons.help;
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить соревнование'),
        content: Text('Вы уверены, что хотите удалить соревнование "${competition.competitionName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              competitionsBloc.add(DeleteCompetition(competition.id));
              Navigator.of(dialogContext).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }
}
