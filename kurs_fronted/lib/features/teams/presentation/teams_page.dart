import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/features/teams/bloc/teams_bloc.dart';
import 'package:basketmanager/core/models/team.dart';
import 'package:basketmanager/core/router/app_router.dart';
import 'package:basketmanager/core/widgets/role_based_widget.dart';
import 'package:basketmanager/core/auth/auth_bloc.dart';
import 'package:basketmanager/core/auth/auth_state.dart';

@RoutePage()
class TeamsPage extends StatelessWidget {
  const TeamsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => getIt<TeamsBloc>()..add(const LoadTeams()),
      child: const TeamsView(),
    );
  }
}

class TeamsView extends StatefulWidget {
  const TeamsView({super.key});

  @override
  State<TeamsView> createState() => _TeamsViewState();
}

class _TeamsViewState extends State<TeamsView> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _playerController = TextEditingController();
  final TextEditingController _coachController = TextEditingController();
  
  String _selectedSort = 'team_name';
  String _selectedOrder = 'asc';
  int? _minPlayers;
  int? _maxPlayers;

  @override
  void dispose() {
    _searchController.dispose();
    _cityController.dispose();
    _playerController.dispose();
    _coachController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Основной поиск
          Flexible(
            flex: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Поиск команд...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_searchController.text.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _clearAllFilters();
                              context.read<TeamsBloc>().add(const LoadTeams());
                            },
                          ),
                        IconButton(
                          icon: const Icon(Icons.tune),
                          onPressed: () {
                            _showAdvancedSearchBottomSheet(context);
                          },
                        ),
                      ],
                    ),
                  ),
                  onChanged: (value) {
                    _performSearch();
                  },
                ),
                
                // Индикатор активных фильтров
                if (_hasActiveFilters())
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _buildActiveFilterChips(),
                    ),
                  ),
              ],
            ),
          ),
          ),
          Expanded(
            child: BlocBuilder<TeamsBloc, TeamsState>(
              builder: (context, state) {
                if (state is TeamsLoading) {
                  return const Center(child: CircularProgressIndicator());
                } else if (state is TeamsError) {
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
                            context.read<TeamsBloc>().add(const LoadTeams());
                          },
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  );
                } else if (state is TeamsLoaded) {
                  if (state.teams.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.group_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Команды не найдены',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    children: [
                      // Информация о пагинации
                      if (state.totalCount != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text(
                            'Найдено команд: ${state.totalCount}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      
                      // Список команд
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: state.teams.length,
                          itemBuilder: (context, index) {
                            final team = state.teams[index];
                            return TeamCard(
                              team: team,
                              teamsBloc: context.read<TeamsBloc>(),
                            );
                          },
                        ),
                      ),
                      
                      // Пагинация
                      if (state.totalPages != null && state.totalPages! > 1)
                        _buildPagination(state),
                    ],
                  );
                }

                return const Center(
                  child: Text('Загрузите команды'),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          if (state is! AuthAuthenticated) {
            return const SizedBox.shrink();
          }
          
          final user = state.user;
          final isAdmin = user.isAdmin;
          final isCoach = user.isCoach;
          
          // Разрешаем админам и тренерам добавлять команды
          if (!isAdmin && !isCoach) {
            return const SizedBox.shrink();
          }
          
          return FloatingActionButton(
            heroTag: "teams_fab",
            onPressed: () => _showCreateTeamDialog(context, context.read<TeamsBloc>()),
            child: const Icon(Icons.add),
          );
        },
      ),
    );
  }

  void _showCreateTeamDialog(BuildContext context, TeamsBloc teamsBloc) {
    final nameController = TextEditingController();
    final cityController = TextEditingController();
    final logoController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Создать команду'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Название команды',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: cityController,
              decoration: const InputDecoration(
                labelText: 'Город',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: logoController,
              decoration: const InputDecoration(
                labelText: 'URL логотипа (опционально)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && cityController.text.isNotEmpty) {
                final team = Team(
                  id: -1, // Временный ID, будет заменен сервером
                  teamName: nameController.text,
                  teamCity: cityController.text,
                  teamLogo: logoController.text.isNotEmpty ? logoController.text : null,
                );
                teamsBloc.add(CreateTeam(team));
                Navigator.of(dialogContext).pop();
              }
            },
            child: const Text('Создать'),
          ),
        ],
      ),
    );
  }


  Widget _buildPagination(TeamsLoaded state) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (state.hasPrevious == true)
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () {
                final currentPage = state.currentPage ?? 1;
                _performSearch(page: currentPage - 1);
              },
            ),
          
          Text(
            '${state.currentPage ?? 1} из ${state.totalPages ?? 1}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          
          if (state.hasNext == true)
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () {
                final currentPage = state.currentPage ?? 1;
                _performSearch(page: currentPage + 1);
              },
            ),
        ],
      ),
    );
  }

  void _performSearch({int? page}) {
    final query = _searchController.text.trim();
    final city = _cityController.text.trim();
    final playerName = _playerController.text.trim();
    final coachName = _coachController.text.trim();

    // Если есть поиск по игроку или тренеру, используем специальные методы
    if (playerName.isNotEmpty) {
      context.read<TeamsBloc>().add(SearchTeamsByPlayer(playerName));
      return;
    }
    
    if (coachName.isNotEmpty) {
      context.read<TeamsBloc>().add(SearchTeamsByCoach(coachName));
      return;
    }

    // Если есть расширенные фильтры, используем advanced search
    if (_minPlayers != null || _maxPlayers != null) {
      context.read<TeamsBloc>().add(AdvancedSearchTeams(
        query: query.isNotEmpty ? query : null,
        city: city.isNotEmpty ? city : null,
        hasPlayers: null,
        hasCoaches: null,
        minPlayers: _minPlayers,
        maxPlayers: _maxPlayers,
      ));
      return;
    }

    // Если есть параметры сортировки или пагинации, используем advanced search
    if (query.isNotEmpty || city.isNotEmpty || page != null) {
      context.read<TeamsBloc>().add(SearchTeamsAdvanced(
        query: query.isNotEmpty ? query : null,
        city: city.isNotEmpty ? city : null,
        sort: _selectedSort,
        order: _selectedOrder,
        page: page ?? 1,
        pageSize: 20,
      ));
      return;
    }

    // Обычный поиск или загрузка всех команд
    if (query.isNotEmpty) {
      context.read<TeamsBloc>().add(SearchTeams(query));
    } else {
      context.read<TeamsBloc>().add(const LoadTeams());
    }
  }

  void _clearAllFilters() {
    _cityController.clear();
    _playerController.clear();
    _coachController.clear();
    setState(() {
      _selectedSort = 'team_name';
      _selectedOrder = 'asc';
      _minPlayers = null;
      _maxPlayers = null;
    });
  }

  void _showAdvancedSearchBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Title
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Расширенный поиск',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildAdvancedSearchContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdvancedSearchContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Поиск по городу
        TextField(
          controller: _cityController,
          decoration: const InputDecoration(
            labelText: 'Город',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.location_city),
          ),
          onChanged: (value) => _performSearch(),
        ),
        const SizedBox(height: 20),
        
        // Поиск по игроку
        TextField(
          controller: _playerController,
          decoration: const InputDecoration(
            labelText: 'Имя игрока',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.person),
          ),
          onChanged: (value) => _performSearch(),
        ),
        const SizedBox(height: 20),
        
        // Поиск по тренеру
        TextField(
          controller: _coachController,
          decoration: const InputDecoration(
            labelText: 'Имя тренера',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.sports),
          ),
          onChanged: (value) => _performSearch(),
        ),
        const SizedBox(height: 20),
        
        // Сортировка
        Column(
          children: [
            DropdownButtonFormField<String>(
              value: _selectedSort,
              decoration: const InputDecoration(
                labelText: 'Сортировка',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'team_name', child: Text('По названию')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedSort = value!;
                });
                _performSearch();
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedOrder,
              decoration: const InputDecoration(
                labelText: 'Порядок',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'asc', child: Text('По возрастанию')),
                DropdownMenuItem(value: 'desc', child: Text('По убыванию')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedOrder = value!;
                });
                _performSearch();
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        
        // Кнопки действий
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  _clearAllFilters();
                  Navigator.pop(context);
                },
                child: const Text('Сбросить'),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Применить'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  bool _hasActiveFilters() {
    return _cityController.text.isNotEmpty ||
           _playerController.text.isNotEmpty ||
           _coachController.text.isNotEmpty ||
           _selectedSort != 'team_name' ||
           _selectedOrder != 'asc';
  }

  List<Widget> _buildActiveFilterChips() {
    final chips = <Widget>[];
    
    if (_cityController.text.isNotEmpty) {
      chips.add(_buildFilterChip('Город: ${_cityController.text}', () {
        _cityController.clear();
        _performSearch();
      }));
    }
    
    if (_playerController.text.isNotEmpty) {
      chips.add(_buildFilterChip('Игрок: ${_playerController.text}', () {
        _playerController.clear();
        _performSearch();
      }));
    }
    
    if (_coachController.text.isNotEmpty) {
      chips.add(_buildFilterChip('Тренер: ${_coachController.text}', () {
        _coachController.clear();
        _performSearch();
      }));
    }
    
    
    
    if (_selectedOrder != 'asc') {
      final orderText = _selectedOrder == 'desc' ? 'По убыванию' : 'По возрастанию';
      chips.add(_buildFilterChip('Порядок: $orderText', () {
        setState(() {
          _selectedOrder = 'asc';
        });
        _performSearch();
      }));
    }
    
    return chips;
  }

  Widget _buildFilterChip(String label, VoidCallback onDeleted) {
    return Chip(
      label: Text(label),
      deleteIcon: const Icon(Icons.close, size: 18),
      onDeleted: onDeleted,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.onPrimaryContainer,
        fontSize: 12,
      ),
    );
  }
}

class TeamCard extends StatelessWidget {
  final Team team;
  final TeamsBloc teamsBloc;

  const TeamCard({super.key, required this.team, required this.teamsBloc});

  @override
  Widget build(BuildContext context) {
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
        subtitle: Text(team.teamCity),
        trailing: team.id > 0 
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
          context.router.push(TeamDetailsRoute(teamId: team.id.toString()));
        },
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить команду'),
        content: Text('Вы уверены, что хотите удалить команду "${team.teamName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () {
              teamsBloc.add(DeleteTeam(team.id));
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