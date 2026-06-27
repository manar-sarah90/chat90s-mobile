import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'chat_room_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;

  const UserProfileScreen({super.key, required this.userId});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _user;
  bool _isLoading = true;
  bool _isBlocked = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await _apiService.getPublicProfile(widget.userId);
      setState(() {
        _user = user;
        _isBlocked = user['isBlocked'] ?? false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleBlock() async {
    setState(() => _isLoading = true);
    try {
      if (_isBlocked) {
        await _apiService.unblockUser(widget.userId);
        _isBlocked = false;
      } else {
        await _apiService.blockUser(widget.userId);
        _isBlocked = true;
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
          : _user == null
              ? const Center(child: Text('User not found', style: TextStyle(color: Colors.white)))
              : _buildProfile(),
    );
  }

  Widget _buildProfile() {
    final profileUrl = _user!['profilePictureUrl'] as String?;
    final fullUrl = profileUrl != null
        ? (profileUrl.startsWith('/')
            ? 'http://app90s.runasp.net$profileUrl'
            : profileUrl)
        : null;
    final aim = _user!['aim'] as String?;
    final interests = _user!['interests'] as List?;
    final city = _user!['city'] as String?;
    final country = _user!['country'] as String?;
    final locationStr = [city, country].where((s) => s != null && s.isNotEmpty).join(', ');

    return CustomScrollView(
      slivers: [
        // Hero app bar
        SliverAppBar(
          expandedHeight: 200,
          pinned: true,
          backgroundColor: const Color(0xFF0D0D1A),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0F3460),
                    const Color(0xFF0D0D1A),
                  ],
                ),
              ),
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          actions: [
            IconButton(
              icon: Icon(
                _isBlocked ? Icons.check_circle : Icons.block,
                color: _isBlocked ? Colors.greenAccent : Colors.pinkAccent,
              ),
              onPressed: _toggleBlock,
              tooltip: _isBlocked ? 'Unblock' : 'Block user',
            ),
          ],
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                // Avatar (overlapping the sliver)
                Transform.translate(
                  offset: const Offset(0, -50),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Glow ring
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.cyanAccent.withOpacity(0.3),
                              blurRadius: 24,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 58,
                        backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                        backgroundImage: fullUrl != null ? NetworkImage(fullUrl) : null,
                        child: fullUrl == null
                            ? Text(
                                (_user!['userName'] as String? ?? '?')[0].toUpperCase(),
                                style: GoogleFonts.orbitron(
                                  color: Colors.cyanAccent,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),

                Transform.translate(
                  offset: const Offset(0, -35),
                  child: Column(
                    children: [
                      // Username
                      Text(
                        _user!['userName'] ?? '',
                        style: GoogleFonts.orbitron(
                          fontSize: 24,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      // Full name
                      if ((_user!['fullName'] as String?)?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Text(
                          _user!['fullName'],
                          style: const TextStyle(color: Colors.white54, fontSize: 14),
                        ),
                      ],

                      // Location
                      if (locationStr.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.location_on, color: Colors.pinkAccent, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              locationStr,
                              style: const TextStyle(color: Colors.white54, fontSize: 13),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 20),

                      // ── AIM / TARGET section ──────────────────────────────────
                      if (aim != null && aim.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.cyanAccent.withOpacity(0.08),
                                Colors.purpleAccent.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.track_changes,
                                      color: Colors.cyanAccent, size: 16),
                                  const SizedBox(width: 8),
                                  Text(
                                    'LOOKING FOR',
                                    style: GoogleFonts.orbitron(
                                      color: Colors.cyanAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                aim,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 20),

                      // ── Interests ─────────────────────────────────────────────
                      if (interests != null && interests.isNotEmpty) ...[
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'INTERESTS',
                            style: GoogleFonts.orbitron(
                              color: Colors.white38,
                              fontSize: 11,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: interests.map((interest) {
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.cyanAccent.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.cyanAccent.withOpacity(0.3)),
                              ),
                              child: Text(
                                interest.toString(),
                                style: const TextStyle(
                                    color: Colors.cyanAccent, fontSize: 12),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 28),
                      ],

                      // ── Action buttons ────────────────────────────────────────
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionButton(
                              icon: Icons.chat_bubble_rounded,
                              label: 'CHAT',
                              color: Colors.cyanAccent,
                              onPressed: () async {
                                try {
                                  final chat = await _apiService
                                      .startSingleChat(widget.userId);
                                  if (mounted) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ChatRoomScreen(
                                          targetId: chat['chatId'],
                                          name:
                                              'Chat with ${_user!['userName']}',
                                          isRoom: false,
                                        ),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString())));
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildActionButton(
                              icon: _isBlocked
                                  ? Icons.check_circle
                                  : Icons.block,
                              label: _isBlocked ? 'UNBLOCK' : 'BLOCK',
                              color: _isBlocked
                                  ? Colors.greenAccent
                                  : Colors.pinkAccent,
                              onPressed: _toggleBlock,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color color = Colors.cyanAccent,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: GoogleFonts.orbitron(fontSize: 11, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withOpacity(0.15),
        foregroundColor: color,
        side: BorderSide(color: color.withOpacity(0.6)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
