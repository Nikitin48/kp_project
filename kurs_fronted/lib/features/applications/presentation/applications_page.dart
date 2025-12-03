import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/application.dart';
import 'package:basketmanager/core/models/coach.dart';
import 'package:basketmanager/core/models/competition.dart';
import 'package:basketmanager/core/services/application_service.dart';
import 'package:basketmanager/core/services/coach_service.dart';
import 'package:basketmanager/core/services/competition_service.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:basketmanager/core/models/user.dart';

@RoutePage()
class ApplicationsPage extends StatefulWidget {
  const ApplicationsPage({super.key});

  @override
  State<ApplicationsPage> createState() => _ApplicationsPageState();
}

class _ApplicationsPageState extends State<ApplicationsPage> {
  final _applicationService = getIt<ApplicationService>();
  final _competitionService = getIt<CompetitionService>();
  final _coachService = getIt<CoachService>();

  List<Application> _applications = [];
  List<Application> _filteredApplications = [];
  bool _isLoading = false;
  String _selectedStatus = 'all';

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    setState(() => _isLoading = true);
    try {
      final applications = await _applicationService.getApplications();
      setState(() {
        _applications = applications;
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
      _filteredApplications = _applications;
    } else {
      _filteredApplications = _applications
          .where((app) => app.applicationStatus == _selectedStatus)
          .toList();
    }
  }

  Future<void> _approveApplication(Application application) async {
    try {
      await _applicationService.approveApplication(application.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заявка одобрена')),
      );
      _loadApplications();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e')),
      );
    }
  }

  Future<void> _rejectApplication(Application application) async {
    try {
      await _applicationService.rejectApplication(application.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заявка отклонена')),
      );
      _loadApplications();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e')),
      );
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Заявка удалена')),
        );
        _loadApplications();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  void _showCreateApplicationDialog() {
    showDialog(
      context: context,
      builder: (context) => BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final user = state is AuthAuthenticated ? state.user : null;
          return _CreateApplicationDialog(
            onCreated: _loadApplications,
            currentUser: user,
          );
        },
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
        title: const Text('Заявки на соревнования'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadApplications,
          ),
        ],
      ),
      body: Column(
        children: [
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
                    ? const Center(child: Text('Нет заявок'))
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
                                  FutureBuilder<Coach>(
                                    future: _coachService.getCoach(
                                      application.coachId,
                                    ),
                                    builder: (context, snapshot) {
                                      if (snapshot.hasData) {
                                        return Text(
                                          'Тренер: ${snapshot.data!.coachFullName}',
                                        );
                                      }
                                      return const Text('Загрузка...');
                                    },
                                  ),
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
                                ],
                              ),
                              trailing: BlocBuilder<AuthBloc, AuthState>(
                                builder: (context, state) {
                                  if (state is! AuthAuthenticated) {
                                    return const SizedBox.shrink();
                                  }
                                  
                                  final user = state.user;
                                  final isAdmin = user.isAdmin;
                                  
                                  return PopupMenuButton(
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
                                      // Удалить - только для админов
                                      if (isAdmin)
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
                                        case 'delete':
                                          _deleteApplication(application);
                                          break;
                                      }
                                    },
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: CoachOrAdminWidget(
        child: FloatingActionButton.extended(
          onPressed: _showCreateApplicationDialog,
          icon: const Icon(Icons.add),
          label: const Text('Создать заявку'),
        ),
      ),
    );
  }
}

class _CreateApplicationDialog extends StatefulWidget {
  final VoidCallback onCreated;
  final User? currentUser;

  const _CreateApplicationDialog({
    required this.onCreated,
    this.currentUser,
  });

  @override
  State<_CreateApplicationDialog> createState() =>
      _CreateApplicationDialogState();
}

class _CreateApplicationDialogState extends State<_CreateApplicationDialog> {
  final _applicationService = getIt<ApplicationService>();
  final _competitionService = getIt<CompetitionService>();
  final _coachService = getIt<CoachService>();

  Competition? _selectedCompetition;
  Coach? _selectedCoach;
  List<Competition> _competitions = [];
  List<Coach> _coaches = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final competitions = await _competitionService.getCompetitions();
      List<Coach> coaches;
      
      // Если пользователь - тренер, показываем только его команду
      if (widget.currentUser?.isCoach == true) {
        // Находим тренера по userId
        final allCoaches = await _coachService.getCoaches();
        coaches = allCoaches.where((coach) => coach.userId == widget.currentUser?.id).toList();
      } else {
        // Для админов показываем всех тренеров
        coaches = await _coachService.getCoaches();
      }
      
      setState(() {
        _competitions = competitions;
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
    if (_selectedCompetition == null || _selectedCoach == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Выберите соревнование и тренера')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final application = Application(
        id: 0,
        competitionId: _selectedCompetition!.id,
        coachId: _selectedCoach!.id,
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
                  const SizedBox(height: 16),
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
                    onChanged: (value) {
                      setState(() => _selectedCoach = value);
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

