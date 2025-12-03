import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/application.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/services/application_service.dart';
import 'package:basketmanager/core/services/coach_service.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

@RoutePage()
class MyApplicationsPage extends StatefulWidget {
  const MyApplicationsPage({super.key});

  @override
  State<MyApplicationsPage> createState() => _MyApplicationsPageState();
}

class _MyApplicationsPageState extends State<MyApplicationsPage> {
  final _applicationService = getIt<ApplicationService>();
  final _competitionService = getIt<CompetitionService>();
  final _coachService = getIt<CoachService>();

  List<Application> _myApplications = [];
  List<Application> _filteredApplications = [];
  bool _isLoading = false;
  String _selectedStatus = 'all';
  Coach? _myCoach;

  @override
  void initState() {
    super.initState();
    _loadMyApplications();
  }

  Future<void> _loadMyApplications() async {
    setState(() => _isLoading = true);
    try {
      // Получаем текущего пользователя
      final authState = context.read<AuthBloc>().state;
      if (authState is! AuthAuthenticated) {
        throw Exception('Пользователь не аутентифицирован');
      }

      final user = authState.user;
      
      // Находим тренера по userId
      final allCoaches = await _coachService.getCoaches();
      final myCoach = allCoaches.where((coach) => coach.userId == user.id).firstOrNull;
      
      if (myCoach == null) {
        throw Exception('Тренер не найден для данного пользователя');
      }

      _myCoach = myCoach;

      // Получаем заявки тренера
      final applications = await _applicationService.getApplicationsByCoach(myCoach.id);
      setState(() {
        _myApplications = applications;
        _filterApplications();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки заявок: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterApplications() {
    if (_selectedStatus == 'all') {
      _filteredApplications = _myApplications;
    } else {
      _filteredApplications = _myApplications
          .where((app) => app.applicationStatus == _selectedStatus)
          .toList();
    }
  }

  void _showCreateApplicationDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateMyApplicationDialog(
        onCreated: _loadMyApplications,
        coachId: _myCoach?.id,
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'approved':
        return 'Одобрена';
      case 'rejected':
        return 'Отклонена';
      case 'pending':
      default:
        return 'Ожидает';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мои заявки'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadMyApplications,
          ),
        ],
      ),
      body: Column(
        children: [
          // Информация о тренере
          if (_myCoach != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Тренер: ${_myCoach!.coachFullName}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Команда ID: ${_myCoach!.teamId}',
                    style: Theme.of(context).textTheme.bodyMedium,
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
                    selected: {_selectedStatus},
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() {
                        _selectedStatus = newSelection.first;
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
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredApplications.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _selectedStatus == 'all' 
                                  ? 'У вас нет заявок'
                                  : 'Нет заявок с выбранным статусом',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            const Text('Создайте заявку на участие в соревновании'),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredApplications.length,
                        itemBuilder: (context, index) {
                          final application = _filteredApplications[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getStatusColor(
                                  application.applicationStatus,
                                ),
                                child: const Icon(
                                  Icons.description,
                                  color: Colors.white,
                                ),
                              ),
                              title: FutureBuilder<Competition>(
                                future: _competitionService.getCompetition(
                                  application.competitionId,
                                ),
                                builder: (context, snapshot) {
                                  if (snapshot.hasData) {
                                    return Text(snapshot.data!.competitionName);
                                  }
                                  return const Text('Загрузка...');
                                },
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Тренер: ${_myCoach?.coachFullName ?? 'Неизвестно'}'),
                                  const SizedBox(height: 4),
                                  Chip(
                                    label: Text(
                                      _getStatusText(
                                        application.applicationStatus,
                                      ),
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    backgroundColor: _getStatusColor(
                                      application.applicationStatus,
                                    ).withOpacity(0.2),
                                    side: BorderSide.none,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  if (application.createdAt != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Создана: ${application.createdAt!.toLocal().toString().split(' ')[0]}',
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateApplicationDialog,
        icon: const Icon(Icons.add),
        label: const Text('Создать заявку'),
      ),
    );
  }
}

class _CreateMyApplicationDialog extends StatefulWidget {
  final VoidCallback onCreated;
  final int? coachId;

  const _CreateMyApplicationDialog({
    required this.onCreated,
    this.coachId,
  });

  @override
  State<_CreateMyApplicationDialog> createState() =>
      _CreateMyApplicationDialogState();
}

class _CreateMyApplicationDialogState extends State<_CreateMyApplicationDialog> {
  final _applicationService = getIt<ApplicationService>();
  final _competitionService = getIt<CompetitionService>();

  Competition? _selectedCompetition;
  List<Competition> _competitions = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadCompetitions();
  }

  Future<void> _loadCompetitions() async {
    setState(() => _isLoading = true);
    try {
      final competitions = await _competitionService.getCompetitions();
      setState(() {
        _competitions = competitions;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки соревнований: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _createApplication() async {
    if (_selectedCompetition == null || widget.coachId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите соревнование')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final application = Application(
        id: 0,
        competitionId: _selectedCompetition!.id,
        coachId: widget.coachId!,
        applicationStatus: 'pending',
        applicationData: '{}', // Обязательное поле для сервера
      );

      await _applicationService.createApplication(application);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Заявка создана')),
        );
        widget.onCreated();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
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
                  const Text('Соревнование:'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<Competition>(
                    value: _selectedCompetition,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: _competitions.map((competition) {
                      return DropdownMenuItem(
                        value: competition,
                        child: Text(competition.competitionName),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedCompetition = value);
                    },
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
