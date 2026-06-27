import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
       baseUrl: 'http://app90s.runasp.net/api',
     // baseUrl: 'https://localhost:44309/api',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  ApiService() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('token');
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
      ),
    );
  }

  Future<Map<String, dynamic>> login(String username, String password) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'username': username, 'password': password},
      );

      final data = response.data;
      if (data['token'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', data['token']);
        await prefs.setString('userId', data['userId'].toString());
        await prefs.setString('role', data['role'].toString());
        await prefs.setString('accountStatus', data['accountStatus'].toString());
      }
      return data;
    } catch (e) {
      if (e is DioException) {
        throw Exception(e.response?.data['message'] ?? 'Login failed');
      }
      throw Exception('Login failed');
    }
  }

  Future<void> register({
    required String username,
    required String password,
    required String fullName,
    required String phoneNumber,
    required String email,
    required String subscriptionPlan,
    required List<String> interestIds,
    String? idImagePath,
    String? profileImagePath,
  }) async {
    try {
      final Map<String, dynamic> data = {
        'username': username,
        'password': password,
        'fullName': fullName,
        'email': email,
        'phoneNumber': phoneNumber,
        'subscriptionPlan': subscriptionPlan,
      };

      final formData = FormData.fromMap(data);

      for (var id in interestIds) {
        formData.fields.add(MapEntry('interestIds', id));
      }

      if (idImagePath != null) {
        formData.files.add(MapEntry(
          'idImage',
          await MultipartFile.fromFile(idImagePath),
        ));
      }

      if (profileImagePath != null) {
        formData.files.add(MapEntry(
          'profileImage',
          await MultipartFile.fromFile(profileImagePath),
        ));
      }

      await _dio.post(
        '/auth/register',
        data: formData,
      );
    } catch (e) {
      if (e is DioException) {
        throw Exception(e.response?.data['message'] ?? 'Registration failed');
      }
      throw Exception('Registration failed');
    }
  }

  Future<List<dynamic>> getInterests() async {
    try {
      final response = await _dio.get('/interests');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load interests');
    }
  }

  Future<Map<String, dynamic>> getPublicProfile(String userId) async {
    try {
      final response = await _dio.get('/users/$userId/public');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load public profile');
    }
  }

  Future<void> blockUser(String userId) async {
    try {
      await _dio.post('/users/$userId/block');
    } catch (e) {
      throw Exception('Failed to block user');
    }
  }

  Future<void> unblockUser(String userId) async {
    try {
      await _dio.post('/users/$userId/unblock');
    } catch (e) {
      throw Exception('Failed to unblock user');
    }
  }

  Future<List<dynamic>> getSubscriptionPackages() async {
    try {
      final response = await _dio.get('/subscriptions/packages');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load subscription packages');
    }
  }

  Future<List<dynamic>> getRooms() async {
    try {
      final response = await _dio.get('/chatrooms?active=true');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load rooms');
    }
  }

  Future<Map<String, dynamic>> getRoomDetails(String roomId) async {
    try {
      final response = await _dio.get('/chatrooms/$roomId');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load room details');
    }
  }

  Future<void> joinRoom(String roomId) async {
    try {
      await _dio.post('/chatrooms/$roomId/join');
    } catch (e) {
      throw Exception('Failed to join room');
    }
  }

  Future<Map<String, dynamic>> startSingleChat(String recipientId) async {
    try {
      final response = await _dio.post('/chatrooms/single-chats', data: {'recipientId': recipientId});
      return response.data;
    } catch (e) {
      throw Exception('Failed to start single chat');
    }
  }

  Future<List<dynamic>> getNotifications() async {
    try {
      final response = await _dio.get('/notifications');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load notifications');
    }
  }

  Future<int> getUnreadNotificationsCount() async {
    try {
      final response = await _dio.get('/notifications/unread-count');
      return response.data['count'];
    } catch (e) {
      return 0;
    }
  }

  Future<List<dynamic>> getRadioStations() async {
    try {
      final response = await _dio.get('/media/radio');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load radio stations');
    }
  }

  Future<List<dynamic>> getMemes() async {
    try {
      final response = await _dio.get('/media/memes');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load memes');
    }
  }

  Future<List<dynamic>> getRoomHistory(String roomId) async {
    try {
      final response = await _dio.get('/chatrooms/$roomId/messages');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load room history');
    }
  }

  Future<List<dynamic>> getSingleChatHistory(String chatId) async {
    try {
      final response = await _dio.get('/chatrooms/single-chats/$chatId/messages');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load chat history');
    }
  }

  Future<List<dynamic>> getMySingleChats() async {
    try {
      final response = await _dio.get('/chatrooms/my-single-chats');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load active single chats');
    }
  }

  Future<List<dynamic>> getBlockedUsers() async {
    try {
      final response = await _dio.get('/users/blocked');
      return response.data;
    } catch (e) {
      throw Exception('Failed to load blocked users');
    }
  }

  // ── Location ──────────────────────────────────────────────────────────────
  Future<void> updateMyLocation(double lat, double lon) async {
    try {
      await _dio.put('/users/me/location', data: {'latitude': lat, 'longitude': lon});
    } catch (e) {
      // fail silently — location is best-effort
    }
  }

  // ── Aim ───────────────────────────────────────────────────────────────────
  Future<String?> getMyAim() async {
    try {
      final response = await _dio.get('/users/me/aim');
      return response.data['aim'] as String?;
    } catch (e) {
      return null;
    }
  }

  Future<void> updateMyAim(String? aim) async {
    try {
      await _dio.put('/users/me/aim', data: {'aim': aim});
    } catch (e) {
      throw Exception('Failed to update aim');
    }
  }

  // ── Nearby Users ──────────────────────────────────────────────────────────
  Future<List<dynamic>> getNearbyUsers({
    required double lat,
    required double lon,
    double radiusKm = 50,
    int page = 1,
  }) async {
    try {
      final response = await _dio.get('/users/nearby', queryParameters: {
        'lat': lat,
        'lon': lon,
        'radiusKm': radiusKm,
        'page': page,
      });
      return response.data;
    } catch (e) {
      throw Exception('Failed to load nearby users');
    }
  }

  // ── Swiping & Matches ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> swipeUser(String likedUserId, bool isLike) async {
    try {
      final response = await _dio.post(
        '/users/swipe',
        data: {
          'likedUserId': likedUserId,
          'isLike': isLike,
        },
      );
      return response.data as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to submit swipe');
    }
  }

  Future<List<dynamic>> getMatches() async {
    try {
      final response = await _dio.get('/users/matches');
      return response.data as List<dynamic>;
    } catch (e) {
      throw Exception('Failed to load matches');
    }
  }
}

