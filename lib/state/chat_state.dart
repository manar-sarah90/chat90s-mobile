import 'package:flutter/foundation.dart';

class ChatState extends ChangeNotifier {
  // Tracks whether chat is enabled for a given target (user or room)
  final Map<String, bool> _chatEnabled = {};

  // Tracks blocked user ids globally
  final Set<String> _blockedUserIds = {};

  bool isChatEnabled(String targetId) {
    // If the target is blocked, chat is disabled
    if (_blockedUserIds.contains(targetId)) return false;
    return _chatEnabled[targetId] ?? true; // default enabled
  }

  void blockUser(String userId) {
    _blockedUserIds.add(userId);
    // Disable chat for this user if currently active
    _chatEnabled[userId] = false;
    notifyListeners();
  }

  void unblockUser(String userId) {
    _blockedUserIds.remove(userId);
    _chatEnabled[userId] = true;
    notifyListeners();
  }

  void setChatEnabled(String targetId, bool enabled) {
    _chatEnabled[targetId] = enabled;
    notifyListeners();
  }
}
