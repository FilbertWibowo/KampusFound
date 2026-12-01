import 'package:flutter/foundation.dart';
import '../data/kampusfound_repository.dart';
import '../data/models.dart';

class NotificationController extends ChangeNotifier {
  final KampusFoundRepository repository;
  List<NotificationModel> _items = [];
  bool _isLoading = false;

  NotificationController({required this.repository});

  List<NotificationModel> get items => _items;
  bool get isLoading => _isLoading;
  int get unreadCount => _items.where((n) => !n.isRead).length;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _items = await repository.getNotifications();
    } catch (_) {
      // ignore if offline
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAllRead() async {
    try {
      await repository.markAllNotificationsRead();
      await load();
    } catch (_) {}
  }
}
