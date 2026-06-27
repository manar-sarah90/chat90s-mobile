import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    try {
      final notifications = await _apiService.getNotifications();
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        title: Text('NOTIFICATIONS', style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontSize: 18)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        color: Colors.cyanAccent,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
            : _notifications.isEmpty
                ? const Center(child: Text('No notifications', style: TextStyle(color: Colors.white54)))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _notifications.length,
                    separatorBuilder: (context, index) => const Divider(color: Colors.white12),
                    itemBuilder: (context, index) {
                      final n = _notifications[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                          child: const Icon(Icons.notifications, color: Colors.cyanAccent),
                        ),
                        title: Text(
                          n['title'],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          n['body'],
                          style: const TextStyle(color: Colors.white70),
                        ),
                        trailing: Text(
                          _formatDate(n['createdAt']),
                          style: const TextStyle(color: Colors.white24, fontSize: 10),
                        ),
                      );
                    },
                  ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return "${date.day}/${date.month} ${date.hour}:${date.minute}";
    } catch (e) {
      return '';
    }
  }
}
