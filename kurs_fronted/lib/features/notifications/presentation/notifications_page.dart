import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:basketmanager/core/di/injection.dart';
import 'package:basketmanager/core/models/notification.dart' as app_notification;
import 'package:basketmanager/core/services/notification_service.dart';

@RoutePage()
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _notificationService = getIt<NotificationService>();

  List<app_notification.Notification> _notifications = [];
  List<app_notification.Notification> _filteredNotifications = [];
  bool _isLoading = false;
  String _selectedFilter = 'all'; // 'all', 'unread', 'application_status', 'game_reminder', 'result', 'system'

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final notifications = await _notificationService.getNotifications();
      setState(() {
        _notifications = notifications;
        _filterNotifications();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки уведомлений: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterNotifications() {
    switch (_selectedFilter) {
      case 'unread':
        _filteredNotifications = _notifications.where((n) => !n.isRead).toList();
        break;
      case 'application_status':
        _filteredNotifications = _notifications.where((n) => n.type == 'application_status').toList();
        break;
      case 'game_reminder':
        _filteredNotifications = _notifications.where((n) => n.type == 'game_reminder').toList();
        break;
      case 'result':
        _filteredNotifications = _notifications.where((n) => n.type == 'result').toList();
        break;
      case 'system':
        _filteredNotifications = _notifications.where((n) => n.type == 'system').toList();
        break;
      default:
        _filteredNotifications = _notifications;
    }
  }

  Future<void> _markAsRead(app_notification.Notification notification) async {
    if (notification.isRead) return;

    try {
      await _notificationService.markAsRead(notification.id);
      setState(() {
        final index = _notifications.indexWhere((n) => n.id == notification.id);
        if (index != -1) {
          _notifications[index] = notification.copyWith(isRead: true);
          _filterNotifications();
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await _notificationService.markAllAsRead();
      setState(() {
        _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
        _filterNotifications();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Все уведомления отмечены как прочитанные')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e')),
        );
      }
    }
  }

  Future<void> _deleteNotification(app_notification.Notification notification) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить уведомление?'),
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
        await _notificationService.deleteNotification(notification.id);
        setState(() {
          _notifications.removeWhere((n) => n.id == notification.id);
          _filterNotifications();
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Уведомление удалено')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ошибка: $e')),
          );
        }
      }
    }
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'application_status':
        return Icons.description;
      case 'game_reminder':
        return Icons.schedule;
      case 'result':
        return Icons.emoji_events;
      case 'system':
        return Icons.info;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotificationColor(String type) {
    switch (type) {
      case 'application_status':
        return Colors.blue;
      case 'game_reminder':
        return Colors.orange;
      case 'result':
        return Colors.green;
      case 'system':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _getFilterText(String filter) {
    switch (filter) {
      case 'all':
        return 'Все';
      case 'unread':
        return 'Непрочитанные';
      case 'application_status':
        return 'Заявки';
      case 'game_reminder':
        return 'Напоминания';
      case 'result':
        return 'Результаты';
      case 'system':
        return 'Системные';
      default:
        return 'Все';
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays} дн. назад';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ч. назад';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} мин. назад';
    } else {
      return 'Только что';
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Уведомления${unreadCount > 0 ? ' ($unreadCount)' : ''}'),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text('Отметить все'),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadNotifications,
          ),
        ],
      ),
      body: Column(
        children: [
          // Фильтр уведомлений
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  const Text('Фильтр: '),
                  const SizedBox(width: 8),
                  ...['all', 'unread', 'application_status', 'game_reminder', 'result', 'system']
                      .map((filter) => Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: FilterChip(
                              label: Text(_getFilterText(filter)),
                              selected: _selectedFilter == filter,
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    _selectedFilter = filter;
                                    _filterNotifications();
                                  });
                                }
                              },
                            ),
                          ))
                      .toList(),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          // Список уведомлений
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredNotifications.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.notifications_none,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _selectedFilter == 'unread' 
                                  ? 'Нет непрочитанных уведомлений'
                                  : 'Нет уведомлений',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredNotifications.length,
                        itemBuilder: (context, index) {
                          final notification = _filteredNotifications[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 4,
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: _getNotificationColor(notification.type),
                                child: Icon(
                                  _getNotificationIcon(notification.type),
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                notification.title,
                                style: TextStyle(
                                  fontWeight: notification.isRead 
                                      ? FontWeight.normal 
                                      : FontWeight.bold,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(notification.message),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        _formatDateTime(notification.createdAt),
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                      if (!notification.isRead) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: Colors.blue,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                              isThreeLine: true,
                              onTap: () => _markAsRead(notification),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  if (!notification.isRead)
                                    const PopupMenuItem(
                                      value: 'mark_read',
                                      child: Row(
                                        children: [
                                          Icon(Icons.mark_email_read),
                                          SizedBox(width: 8),
                                          Text('Отметить как прочитанное'),
                                        ],
                                      ),
                                    ),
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
                                    case 'mark_read':
                                      _markAsRead(notification);
                                      break;
                                    case 'delete':
                                      _deleteNotification(notification);
                                      break;
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
