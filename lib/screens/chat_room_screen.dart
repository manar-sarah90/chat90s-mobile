import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/signalr_service.dart';
import '../services/api_service.dart';
import 'user_profile_screen.dart';

class ChatRoomScreen extends StatefulWidget {
  final String targetId;
  final String name;
  final bool isRoom;

  const ChatRoomScreen({
    super.key,
    required this.targetId,
    required this.name,
    this.isRoom = false,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  final SignalRService _signalRService = SignalRService();
  final ApiService _apiService = ApiService();
  List<dynamic> _members = [];
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _initChat();
  }

  Future<void> _initChat() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _currentUserId = prefs.getString('userId');
    });

    _signalRService.onErrorReceived((args) {
      if (args != null && args.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(args[0].toString()),
            backgroundColor: Colors.pinkAccent,
          ),
        );
      }
    });

    if (widget.isRoom) {
      try {
        await _apiService.joinRoom(widget.targetId);
        _signalRService.joinRoom(widget.targetId);
        _signalRService.onRoomMessageReceived(_handleIncomingMessage);
        _loadMembers();
        _loadHistory();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
          Navigator.pop(context);
        }
      }
    } else {
      _signalRService.onSingleMessageReceived(_handleIncomingMessage);
      _loadHistory();
    }
  }

  Future<void> _loadHistory() async {
    try {
      final history = widget.isRoom
          ? await _apiService.getRoomHistory(widget.targetId)
          : await _apiService.getSingleChatHistory(widget.targetId);
      
      setState(() {
        _messages.addAll(history.map((m) => m as Map<String, dynamic>));
      });
    } catch (e) {
      debugPrint("Error loading history: $e");
    }
  }

  Future<void> _loadMembers() async {
    try {
      final details = await _apiService.getRoomDetails(widget.targetId);
      setState(() => _members = details['members']);
    } catch (e) {
      debugPrint("Error loading members: $e");
    }
  }

  @override
  void dispose() {
    if (widget.isRoom) {
      _signalRService.offRoomMessageReceived();
      _signalRService.leaveRoom(widget.targetId);
    } else {
      _signalRService.offSingleMessageReceived();
    }
    _signalRService.offErrorReceived();
    _messageController.dispose();
    super.dispose();
  }

  void _handleIncomingMessage(List<Object?>? args) {
    if (args != null && args.isNotEmpty) {
      final msg = args[0] as Map<String, dynamic>;
      
      // Ensure we have the current user ID for comparison
      if (_currentUserId == null) return;

      // Skip if it's our own message (we already added it locally for responsiveness)
      if (msg['senderId']?.toString() == _currentUserId) return;

      if (mounted) {
        setState(() {
          _messages.insert(0, msg);
        });
      }
    }
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final messageText = _messageController.text;
    final message = {
      'senderId': _currentUserId,
      'senderName': 'Me',
      'text': messageText,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    };

    _signalRService.sendMessage(widget.targetId, {'text': messageText}, widget.isRoom);
    setState(() {
      _messages.insert(0, message);
    });
    _messageController.clear();
  }

  void _showMembers() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text('ROOM MEMBERS', style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontSize: 16)),
          ),
          const Divider(color: Colors.white12),
          Expanded(
            child: ListView.builder(
              itemCount: _members.length,
              itemBuilder: (context, index) {
                final member = _members[index];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text('User ${member['userId'].toString().substring(0, 8)}', style: const TextStyle(color: Colors.white)),
                  trailing: const Icon(Icons.chat_bubble_outline, color: Colors.cyanAccent),
                  onTap: () async {
                    Navigator.pop(context);
                    final chat = await _apiService.startSingleChat(member['userId']);
                    if (mounted) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatRoomScreen(
                            targetId: chat['chatId'],
                            name: 'Chat with ${member['userId'].toString().substring(0, 8)}',
                            isRoom: false,
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // @override
  // void dispose() {
  //   if (widget.isRoom) {
  //     _signalRService.leaveRoom(widget.targetId);
  //   }
  //   super.dispose();
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        title: Text(widget.name, style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontSize: 14)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (widget.isRoom)
            IconButton(
              icon: const Icon(Icons.people_outline, color: Colors.cyanAccent),
              onPressed: _showMembers,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isMe = msg['senderId']?.toString() == _currentUserId;
                return _buildMessageBubble(msg, isMe);
              },
            ),
          ),
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            GestureDetector(
              onTap: () {
                if (msg['senderId'] != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => UserProfileScreen(userId: msg['senderId'].toString()),
                    ),
                  );
                }
              },
              child: CircleAvatar(
                radius: 18,
                backgroundColor: Colors.cyanAccent.withOpacity(0.2),
                backgroundImage: msg['senderProfileImage'] != null 
                    ? NetworkImage(msg['senderProfileImage'].toString().startsWith('/') 
                        ? 'http://app90s.runasp.net' + msg['senderProfileImage'] 
                        : msg['senderProfileImage']) 
                    : null,
                child: msg['senderProfileImage'] == null ? const Icon(Icons.person, size: 20, color: Colors.cyanAccent) : null,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? Colors.cyanAccent.withOpacity(0.2) : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isMe ? Colors.cyanAccent : Colors.white24),
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    GestureDetector(
                      onTap: () {
                        if (msg['senderId'] != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserProfileScreen(userId: msg['senderId'].toString()),
                            ),
                          );
                        }
                      },
                      child: Text(
                        msg['senderName'] ?? 'Unknown',
                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                  Text(msg['text'] ?? '', style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        border: const Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Type a message...',
                hintStyle: const TextStyle(color: Colors.white38),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              ),
            ),
          ),
          const SizedBox(width: 10),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.cyanAccent),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
}
