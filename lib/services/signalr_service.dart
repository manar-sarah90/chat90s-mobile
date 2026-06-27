import 'package:flutter/foundation.dart';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SignalRService {
  HubConnection? _hubConnection;

  static final SignalRService _instance = SignalRService._internal();

  factory SignalRService() {
    return _instance;
  }

  SignalRService._internal();

  Future<void> init() async {
    if (_hubConnection != null) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) return;
    // final serverUrl = "http://10.0.2.2:5070/hubs/app?access_token=$token";

     final serverUrl = "http://app90s.runasp.net/hubs/app?access_token=$token";
    //final serverUrl = "https://localhost:44309/hubs/app?access_token=$token";

    _hubConnection = HubConnectionBuilder()
        .withUrl(serverUrl)
        .withAutomaticReconnect()
        .build();

    _hubConnection?.onclose(({Exception? error}) {
      debugPrint("Connection closed: $error");
    });

    try {
      await _hubConnection?.start();
      debugPrint("SignalR connection started successfully!");
    } catch (e) {
      debugPrint("Error starting SignalR connection: $e");
    }
  }

  void onNotificationReceived(Function(List<Object?>?) handler) {
    _hubConnection?.off("ReceiveNotification");
    _hubConnection?.on("ReceiveNotification", handler);
  }

  void onMessageReceived(Function(List<Object?>?) handler) {
    _hubConnection?.on("ReceiveMessage", handler);
  }

  void onRoomMessageReceived(Function(List<Object?>?) handler) {
    _hubConnection?.off("ReceiveRoomMessage");
    _hubConnection?.on("ReceiveRoomMessage", handler);
  }

  void onSingleMessageReceived(Function(List<Object?>?) handler) {
    _hubConnection?.off("ReceiveSingleMessage");
    _hubConnection?.on("ReceiveSingleMessage", handler);
  }

  void offRoomMessageReceived() {
    _hubConnection?.off("ReceiveRoomMessage");
  }

  void offSingleMessageReceived() {
    _hubConnection?.off("ReceiveSingleMessage");
  }

  void onErrorReceived(Function(List<Object?>?) handler) {
    _hubConnection?.off("ReceiveError");
    _hubConnection?.on("ReceiveError", handler);
  }

  void offErrorReceived() {
    _hubConnection?.off("ReceiveError");
  }

  Future<void> sendMessage(
    String targetId,
    Map<String, dynamic> message,
    bool isRoom,
  ) async {
    await _hubConnection?.invoke(
      "SendMessage",
      args: [targetId, message, isRoom],
    );
  }

  Future<void> joinRoom(String roomId) async {
    await _hubConnection?.invoke("JoinRoom", args: [roomId]);
  }

  Future<void> leaveRoom(String roomId) async {
    await _hubConnection?.invoke("LeaveRoom", args: [roomId]);
  }

  Future<void> stop() async {
    await _hubConnection?.stop();
    _hubConnection = null;
  }
}
