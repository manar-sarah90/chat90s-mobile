import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'blocked_users_screen.dart';
import 'nearby_users_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _api = ApiService();
  String _username = 'Loading...';
  String _status = 'Active';
  String? _profilePictureUrl;
  String? _aim;
  bool _aimLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _username = prefs.getString('username') ?? 'User';
      _status = prefs.getString('accountStatus') ?? 'Active';
      _profilePictureUrl = prefs.getString('profilePictureUrl');
      if (_profilePictureUrl == '') _profilePictureUrl = null;
    });
    // Load aim from server
    final aim = await _api.getMyAim();
    if (mounted) setState(() => _aim = aim);
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _editAim() async {
    final controller = TextEditingController(text: _aim ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFF1A1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.track_changes, color: Colors.cyanAccent),
                  const SizedBox(width: 10),
                  Text(
                    'MY AIM',
                    style: GoogleFonts.orbitron(
                      color: Colors.cyanAccent,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Tell others what you\'re looking for',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                maxLength: 300,
                maxLines: 4,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'e.g. Looking to make new friends and share 90s nostalgia...',
                  hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.cyanAccent.withOpacity(0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.cyanAccent.withOpacity(0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.cyanAccent),
                  ),
                  counterStyle: const TextStyle(color: Colors.white38),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, null),
                    child: const Text('CANCEL', style: TextStyle(color: Colors.white38)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, controller.text.trim()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text('SAVE', style: GoogleFonts.orbitron(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (result == null) return; // Cancelled
    setState(() => _aimLoading = true);
    try {
      await _api.updateMyAim(result.isEmpty ? null : result);
      setState(() => _aim = result.isEmpty ? null : result);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Aim updated!'),
            backgroundColor: Colors.cyanAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _aimLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        title: Text(
          'PROFILE',
          style: GoogleFonts.orbitron(color: Colors.cyanAccent, letterSpacing: 2),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.pinkAccent),
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Avatar with glow
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withOpacity(0.25),
                        blurRadius: 30,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
                CircleAvatar(
                  radius: 52,
                  backgroundColor: Colors.cyanAccent.withOpacity(0.1),
                  backgroundImage: _profilePictureUrl != null
                      ? NetworkImage(
                          _profilePictureUrl!.startsWith('/')
                              ? 'http://app90s.runasp.net$_profilePictureUrl'
                              : _profilePictureUrl!,
                        )
                      : null,
                  child: _profilePictureUrl == null
                      ? const Icon(Icons.person, size: 50, color: Colors.cyanAccent)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 16),

            Text(
              _username,
              style: GoogleFonts.orbitron(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: _status == 'Active'
                    ? Colors.greenAccent.withOpacity(0.15)
                    : Colors.redAccent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _status == 'Active' ? Colors.greenAccent : Colors.redAccent,
                ),
              ),
              child: Text(
                _status.toUpperCase(),
                style: TextStyle(
                  color: _status == 'Active' ? Colors.greenAccent : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── AIM CARD ─────────────────────────────────────────────────────
            GestureDetector(
              onTap: _editAim,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.cyanAccent.withOpacity(0.08),
                      Colors.purpleAccent.withOpacity(0.04),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.track_changes, color: Colors.cyanAccent, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MY AIM',
                            style: GoogleFonts.orbitron(
                              color: Colors.cyanAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _aimLoading
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.cyanAccent,
                                  ),
                                )
                              : Text(
                                  _aim?.isNotEmpty == true
                                      ? _aim!
                                      : 'Tap to set what you\'re looking for...',
                                  style: TextStyle(
                                    color: _aim?.isNotEmpty == true
                                        ? Colors.white
                                        : Colors.white38,
                                    fontSize: 13,
                                    height: 1.4,
                                  ),
                                ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.edit, color: Colors.white24, size: 16),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 28),

            // ── MENU ITEMS ────────────────────────────────────────────────────
            _buildProfileItem(
              Icons.radar,
              'Nearby Users',
              subtitle: 'Find people around you',
              color: Colors.cyanAccent,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NearbyUsersScreen()),
              ),
            ),
            _buildProfileItem(Icons.subscriptions, 'My Subscription'),
            _buildProfileItem(
              Icons.block,
              'Blocked Users',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BlockedUsersScreen()),
              ),
            ),
            _buildProfileItem(Icons.settings, 'Settings'),
            _buildProfileItem(Icons.help_outline, 'Support'),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(
    IconData icon,
    String title, {
    String? subtitle,
    Color color = Colors.cyanAccent,
    VoidCallback? onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 14)),
        subtitle: subtitle != null
            ? Text(subtitle, style: const TextStyle(color: Colors.white38, fontSize: 11))
            : null,
        trailing: const Icon(Icons.chevron_right, color: Colors.white24),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
