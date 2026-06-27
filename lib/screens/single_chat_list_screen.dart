import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'chat_room_screen.dart';

class SingleChatListScreen extends StatefulWidget {
  const SingleChatListScreen({super.key});

  @override
  State<SingleChatListScreen> createState() => _SingleChatListScreenState();
}

class _SingleChatListScreenState extends State<SingleChatListScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _chats = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  Future<void> _loadChats() async {
    try {
      final chats = await _apiService.getMySingleChats();
      setState(() {
        _chats = chats;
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
      body: RefreshIndicator(
        onRefresh: _loadChats,
        color: Colors.cyanAccent,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
            : _chats.isEmpty
                ? const Center(child: Text('No active single chats', style: TextStyle(color: Colors.white54)))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _chats.length,
                    itemBuilder: (context, index) {
                      final chat = _chats[index];
                      final lastMsgAt = chat['lastMessageAt'] != null 
                          ? DateTime.parse(chat['lastMessageAt'].toString()).toLocal() 
                          : null;
                      final formattedTime = lastMsgAt != null 
                          ? '${lastMsgAt.hour.toString().padLeft(2, '0')}:${lastMsgAt.minute.toString().padLeft(2, '0')}' 
                          : '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 15),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.cyanAccent.withOpacity(0.2)),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                            backgroundImage: chat['otherProfileImage'] != null 
                                ? NetworkImage(chat['otherProfileImage'].toString().startsWith('/') 
                                    ? 'http://app90s.runasp.net' + chat['otherProfileImage'] 
                                    : chat['otherProfileImage']) 
                                : null,
                            child: chat['otherProfileImage'] == null 
                                ? const Icon(Icons.person, color: Colors.cyanAccent) 
                                : null,
                          ),
                          title: Text(
                            chat['otherUserName'] ?? 'Unknown',
                            style: GoogleFonts.orbitron(color: Colors.white, fontSize: 16),
                          ),
                          subtitle: Text(
                            chat['messageCount'] > 0 
                                ? '${chat['messageCount']} messages' 
                                : 'No messages yet',
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (formattedTime.isNotEmpty)
                                Text(
                                  formattedTime,
                                  style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              const SizedBox(height: 4),
                              const Icon(Icons.chat_bubble_outline, color: Colors.cyanAccent, size: 18),
                            ],
                          ),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChatRoomScreen(
                                  targetId: chat['chatId'],
                                  name: 'Chat with ${chat['otherUserName']}',
                                  isRoom: false,
                                ),
                              ),
                            );
                            _loadChats();
                          },
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
