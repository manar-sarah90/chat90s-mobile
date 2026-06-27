
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'user_profile_screen.dart';
import 'chat_room_screen.dart';

class NearbyUsersScreen extends StatefulWidget {
  const NearbyUsersScreen({super.key});

  @override
  State<NearbyUsersScreen> createState() => _NearbyUsersScreenState();
}

class _NearbyUsersScreenState extends State<NearbyUsersScreen>
    with TickerProviderStateMixin {
  final ApiService _api = ApiService();
  List<dynamic> _users = [];
  bool _isLoading = true;
  bool _locationDenied = false;
  String? _error;
  double _radiusKm = 50;
  Position? _myPosition;

  // Radar pulse animation
  late AnimationController _radarController;
  late Animation<double> _radarAnimation;

  // Swipe Mode States
  bool _isSwipeMode = true; // Default to card swipe discovery
  int _currentCardIndex = 0;
  Offset _dragOffset = Offset.zero;

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _radarAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _radarController, curve: Curves.easeOut),
    );
    _init();
  }

  @override
  void dispose() {
    _radarController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _currentCardIndex = 0;
      _dragOffset = Offset.zero;
    });
    try {
      final pos = await _getLocation();
      if (pos == null) return;
      _myPosition = pos;
      // Update server with current location
      await _api.updateMyLocation(pos.latitude, pos.longitude);
      // Fetch nearby users
      final users = await _api.getNearbyUsers(
        lat: pos.latitude,
        lon: pos.longitude,
        radiusKm: _radiusKm,
      );
      setState(() {
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<Position?> _getLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() {
        _locationDenied = true;
        _isLoading = false;
        _error = 'Location services are disabled. Please enable GPS.';
      });
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() {
          _locationDenied = true;
          _isLoading = false;
          _error = 'Location permission denied.';
        });
        return null;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      setState(() {
        _locationDenied = true;
        _isLoading = false;
        _error = 'Location permission permanently denied. Please enable it in Settings.';
      });
      return null;
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  String _formatDistance(dynamic d) {
    if (d == null) return '';
    final km = (d as num).toDouble();
    if (km < 1) return '${(km * 1000).round()} m away';
    return '${km.toStringAsFixed(1)} km away';
  }

  // Handle Swipe logic
  void _swipeCard(bool isLike) {
    if (_currentCardIndex >= _users.length) return;
    final user = _users[_currentCardIndex];
    final userId = user['id'].toString();

    // Submit swipe action to the backend
    _api.swipeUser(userId, isLike).then((res) {
      if (res['isMatch'] == true) {
        _showMatchOverlay(user, res['chatId']?.toString());
      }
    }).catchError((err) {
      debugPrint("Swipe submission failed: $err");
    });

    setState(() {
      _currentCardIndex++;
      _dragOffset = Offset.zero;
    });
  }

  // Button Triggered Swipe Animation
  void _buttonSwipe(bool isLike) {
    if (_currentCardIndex >= _users.length) return;

    final endOffset = Offset(isLike ? 600.0 : -600.0, 50.0);
    final AnimationController animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    final animation = Tween<Offset>(begin: Offset.zero, end: endOffset).animate(
      CurvedAnimation(parent: animController, curve: Curves.easeOut),
    );

    animController.addListener(() {
      setState(() {
        _dragOffset = animation.value;
      });
    });

    animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        animController.dispose();
        _swipeCard(isLike);
      }
    });

    animController.forward();
  }

  // Re-center Card if drag is released without exceeding threshold
  void _resetPosition() {
    final AnimationController animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    final animation = Tween<Offset>(begin: _dragOffset, end: Offset.zero).animate(
      CurvedAnimation(parent: animController, curve: Curves.easeOut),
    );

    animController.addListener(() {
      setState(() {
        _dragOffset = animation.value;
      });
    });

    animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        animController.dispose();
      }
    });

    animController.forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'NEARBY USERS',
          style: GoogleFonts.orbitron(
            color: Colors.cyanAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          // View mutual matches
          IconButton(
            icon: const Icon(Icons.favorite, color: Colors.pinkAccent),
            tooltip: 'Mutual Matches',
            onPressed: _showMatchesHistory,
          ),
          // Toggle layout style: Swipe (Cards) vs Radar List
          IconButton(
            icon: Icon(
              _isSwipeMode ? Icons.format_list_bulleted : Icons.style,
              color: Colors.cyanAccent,
            ),
            tooltip: _isSwipeMode ? 'List View' : 'Card Swipe View',
            onPressed: () {
              setState(() {
                _isSwipeMode = !_isSwipeMode;
                _currentCardIndex = 0;
              });
            },
          ),
          // Radius Selector
          PopupMenuButton<double>(
            icon: const Icon(Icons.tune, color: Colors.cyanAccent),
            color: const Color(0xFF1A1A2E),
            onSelected: (val) {
              setState(() => _radiusKm = val);
              _init();
            },
            itemBuilder: (_) => [10, 25, 50, 100, 200]
                .map((r) => PopupMenuItem(
                      value: r.toDouble(),
                      child: Text(
                        '$r km radius',
                        style: TextStyle(
                          color: _radiusKm == r ? Colors.cyanAccent : Colors.white,
                        ),
                      ),
                    ))
                .toList(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.cyanAccent),
            onPressed: _init,
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoadingRadar()
          : _locationDenied
              ? _buildPermissionError()
              : _error != null
                  ? _buildError()
                  : _users.isEmpty
                      ? _buildEmpty()
                      : _isSwipeMode
                          ? _buildCardSwiper()
                          : _buildUserList(),
    );
  }

  Widget _buildLoadingRadar() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _radarAnimation,
            builder: (context, child) => Stack(
              alignment: Alignment.center,
              children: [
                // Pulse rings
                for (int i = 0; i < 3; i++)
                  Transform.scale(
                    scale: (_radarAnimation.value + i * 0.33).clamp(0, 1.0),
                    child: Opacity(
                      opacity: (1 - (_radarAnimation.value + i * 0.33)).clamp(0, 1),
                      child: Container(
                        width: 180,
                        height: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.cyanAccent, width: 1.5),
                        ),
                      ),
                    ),
                  ),
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.cyanAccent.withValues(alpha: 0.2),
                    border: Border.all(color: Colors.cyanAccent, width: 2),
                  ),
                  child: const Icon(Icons.my_location, color: Colors.cyanAccent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          Text(
            'Scanning nearby...',
            style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontSize: 14),
          ),
          const SizedBox(height: 8),
          const Text(
            'Detecting your location',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_off, size: 80, color: Colors.pinkAccent),
            const SizedBox(height: 20),
            Text(
              'Location Required',
              style: GoogleFonts.orbitron(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Please grant location permission.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () async {
                await Geolocator.openLocationSettings();
                _init();
              },
              icon: const Icon(Icons.settings),
              label: const Text('Open Settings'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.cyanAccent,
                foregroundColor: Colors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off, size: 60, color: Colors.white24),
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: Colors.white54)),
          const SizedBox(height: 20),
          TextButton.icon(
            onPressed: _init,
            icon: const Icon(Icons.refresh, color: Colors.cyanAccent),
            label: Text('Retry', style: GoogleFonts.orbitron(color: Colors.cyanAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            animation: _radarAnimation,
            builder: (context, child) => Stack(
              alignment: Alignment.center,
              children: [
                for (int i = 0; i < 3; i++)
                  Transform.scale(
                    scale: (_radarAnimation.value + i * 0.33).clamp(0, 1.0),
                    child: Opacity(
                      opacity: (1 - (_radarAnimation.value + i * 0.33)).clamp(0, 1),
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24, width: 1),
                        ),
                      ),
                    ),
                  ),
                const Icon(Icons.person_search, size: 40, color: Colors.white24),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No one nearby',
            style: GoogleFonts.orbitron(color: Colors.white54, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'No active users within ${_radiusKm.round()} km',
            style: const TextStyle(color: Colors.white24, fontSize: 12),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: _init,
            child: Text('Refresh', style: GoogleFonts.orbitron(color: Colors.cyanAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildCardSwiper() {
    if (_currentCardIndex >= _users.length) {
      return _buildNoMoreCards();
    }

    final topUser = _users[_currentCardIndex];
    final hasNext = _currentCardIndex + 1 < _users.length;
    final nextUser = hasNext ? _users[_currentCardIndex + 1] : null;

    return Column(
      children: [
        // Top swiping count indicator
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.radar, color: Colors.cyanAccent, size: 16),
              const SizedBox(width: 8),
              Text(
                'DISCOVERING ${_users.length - _currentCardIndex} PROFILES NEARBY',
                style: GoogleFonts.orbitron(
                  color: Colors.cyanAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        // Stack of Swipeable Cards
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (hasNext && nextUser != null)
                  Transform.translate(
                    offset: const Offset(0, 12),
                    child: Transform.scale(
                      scale: 0.95,
                      child: _buildCardContent(nextUser, isTop: false),
                    ),
                  ),
                // Swipe Card with GestureDetector (Top Card)
                GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      _dragOffset += details.delta;
                    });
                  },
                  onPanEnd: (details) {
                    if (_dragOffset.dx > 120) {
                      _swipeCard(true); // Like
                    } else if (_dragOffset.dx < -120) {
                      _swipeCard(false); // Nope
                    } else {
                      _resetPosition(); // Reset card to middle
                    }
                  },
                  child: Transform.translate(
                    offset: _dragOffset,
                    child: Transform.rotate(
                      angle: _dragOffset.dx / 800,
                      child: Stack(
                        children: [
                          _buildCardContent(topUser, isTop: true),
                          // "LIKE" Stamp Overlay
                          if (_dragOffset.dx > 40)
                            Positioned(
                              top: 40,
                              left: 30,
                              child: Transform.rotate(
                                angle: -0.2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.greenAccent, width: 3),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'LIKE',
                                    style: GoogleFonts.orbitron(
                                      color: Colors.greenAccent,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          // "NOPE" Stamp Overlay
                          if (_dragOffset.dx < -40)
                            Positioned(
                              top: 40,
                              right: 30,
                              child: Transform.rotate(
                                angle: 0.2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.pinkAccent, width: 3),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'NOPE',
                                    style: GoogleFonts.orbitron(
                                      color: Colors.pinkAccent,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Action Button Controls
        _buildActionButtons(topUser),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildCardContent(Map<String, dynamic> user, {required bool isTop}) {
    final profileUrl = user['profilePictureUrl'] as String?;
    final fullUrl = profileUrl != null
        ? (profileUrl.startsWith('/') ? 'http://app90s.runasp.net$profileUrl' : profileUrl)
        : null;
    final distKm = user['distanceKm'];
    final aim = user['aim'] as String?;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF16162A),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isTop ? Colors.cyanAccent.withValues(alpha: 0.8) : Colors.white12,
          width: isTop ? 2 : 1,
        ),
        boxShadow: [
          if (isTop)
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.1),
              blurRadius: 12,
              spreadRadius: 2,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Avatar Background
            Positioned.fill(
              child: fullUrl != null
                  ? Image.network(
                      fullUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => _buildImagePlaceholder(user),
                    )
                  : _buildImagePlaceholder(user),
            ),
            // Neon Gradient Overlays
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.2),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.1),
                      Colors.black.withValues(alpha: 0.9),
                    ],
                    stops: const [0.0, 0.3, 0.7, 1.0],
                  ),
                ),
              ),
            ),
            // User Meta Info Panel (Overlay)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user['userName'] ?? user['fullName'] ?? 'Unknown',
                                style: GoogleFonts.orbitron(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  shadows: [
                                    const Shadow(
                                      color: Colors.cyanAccent,
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                              ),
                              if (user['city'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    user['city'],
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // Distance Sticker
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.cyanAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.location_on, size: 12, color: Colors.cyanAccent),
                              const SizedBox(width: 4),
                              Text(
                                _formatDistance(distKm),
                                style: GoogleFonts.orbitron(
                                  color: Colors.cyanAccent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 90s cyberterminal bio/aim
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "// 90S_AIM_BIO",
                            style: GoogleFonts.shareTechMono(
                              color: Colors.pinkAccent,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            aim != null && aim.isNotEmpty ? aim : "No aim message configured.",
                            style: GoogleFonts.shareTechMono(
                              color: Colors.greenAccent,
                              fontSize: 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder(Map<String, dynamic> user) {
    return Container(
      color: const Color(0xFF1D1D30),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.3), width: 2),
              color: Colors.cyanAccent.withValues(alpha: 0.05),
            ),
            alignment: Alignment.center,
            child: Text(
              (user['userName'] as String? ?? '?')[0].toUpperCase(),
              style: GoogleFonts.orbitron(
                color: Colors.cyanAccent,
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            "NO AVATAR TRANSMITTED",
            style: GoogleFonts.orbitron(
              color: Colors.white24,
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(Map<String, dynamic> user) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Left: Nope button (Pink close icon)
          _buildCircularBtn(
            icon: Icons.close,
            color: Colors.pinkAccent,
            onTap: () => _buttonSwipe(false),
          ),
          // Middle: Info button (Yellow details icon)
          _buildCircularBtn(
            icon: Icons.info_outline,
            color: Colors.amberAccent,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UserProfileScreen(userId: user['id'].toString()),
                ),
              );
            },
            isSmall: true,
          ),
          // Right: Like button (Cyan heart icon)
          _buildCircularBtn(
            icon: Icons.favorite,
            color: Colors.cyanAccent,
            onTap: () => _buttonSwipe(true),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularBtn({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    bool isSmall = false,
  }) {
    final size = isSmall ? 50.0 : 64.0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.5),
          border: Border.all(color: color.withValues(alpha: 0.7), width: 2),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.15),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: color,
          size: isSmall ? 22 : 30,
        ),
      ),
    );
  }

  Widget _buildNoMoreCards() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _radarAnimation,
              builder: (context, child) => Stack(
                alignment: Alignment.center,
                children: [
                  for (int i = 0; i < 3; i++)
                    Transform.scale(
                      scale: (_radarAnimation.value + i * 0.33).clamp(0, 1.0),
                      child: Opacity(
                        opacity: (1 - (_radarAnimation.value + i * 0.33)).clamp(0, 1),
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.pinkAccent.withValues(alpha: 0.4), width: 1.5),
                          ),
                        ),
                      ),
                    ),
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.pinkAccent.withValues(alpha: 0.1),
                      border: Border.all(color: Colors.pinkAccent, width: 2),
                    ),
                    child: const Icon(Icons.people_outline, color: Colors.pinkAccent),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 35),
            Text(
              'OUT OF PROFILES',
              style: GoogleFonts.orbitron(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'No new profiles within your search filters.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white38, fontSize: 13),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _init,
              icon: const Icon(Icons.refresh),
              label: Text('SCAN AGAIN', style: GoogleFonts.orbitron(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.cyanAccent,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Multi-user list layout (original view)
  Widget _buildUserList() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.cyanAccent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.radar, color: Colors.cyanAccent, size: 18),
              const SizedBox(width: 10),
              Text(
                '${_users.length} users within ${_radiusKm.round()} km',
                style: GoogleFonts.orbitron(color: Colors.cyanAccent, fontSize: 12),
              ),
              const Spacer(),
              if (_myPosition != null)
                Text(
                  '${_myPosition!.latitude.toStringAsFixed(2)}°, ${_myPosition!.longitude.toStringAsFixed(2)}°',
                  style: const TextStyle(color: Colors.white24, fontSize: 10),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _users.length,
            itemBuilder: (context, index) => _buildUserCard(_users[index], index),
          ),
        ),
      ],
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user, int index) {
    final profileUrl = user['profilePictureUrl'] as String?;
    final fullUrl = profileUrl != null
        ? (profileUrl.startsWith('/') ? 'http://app90s.runasp.net$profileUrl' : profileUrl)
        : null;
    final distKm = user['distanceKm'];
    final aim = user['aim'] as String?;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => UserProfileScreen(userId: user['id'].toString()),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF1A1A2E),
              const Color(0xFF0F3460).withValues(alpha: 0.4),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.15)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.cyanAccent.withValues(alpha: 0.1),
                backgroundImage: fullUrl != null ? NetworkImage(fullUrl) : null,
                child: fullUrl == null
                    ? Text(
                        (user['userName'] as String? ?? '?')[0].toUpperCase(),
                        style: GoogleFonts.orbitron(
                          color: Colors.cyanAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _getDistanceColor(distKm),
                    border: Border.all(color: const Color(0xFF1A1A2E), width: 2),
                  ),
                ),
              ),
            ],
          ),
          title: Text(
            user['userName'] ?? user['fullName'] ?? 'Unknown',
            style: GoogleFonts.orbitron(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (aim != null && aim.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    aim,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.location_on, size: 12, color: _getDistanceColor(distKm)),
                  const SizedBox(width: 4),
                  Text(
                    _formatDistance(distKm),
                    style: TextStyle(
                      color: _getDistanceColor(distKm),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (user['city'] != null) ...[
                    const Text('  ·  ', style: TextStyle(color: Colors.white24)),
                    Text(
                      user['city'],
                      style: const TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ],
                ],
              ),
            ],
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.cyanAccent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.4)),
            ),
            child: Text(
              'VIEW',
              style: GoogleFonts.orbitron(
                color: Colors.cyanAccent,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getDistanceColor(dynamic distKm) {
    if (distKm == null) return Colors.white24;
    final d = (distKm as num).toDouble();
    if (d <= 5) return Colors.greenAccent;
    if (d <= 20) return Colors.cyanAccent;
    if (d <= 50) return Colors.amberAccent;
    return Colors.pinkAccent;
  }

  // Display fullscreen "It's a Match!" Overlay dialog
  void _showMatchOverlay(Map<String, dynamic> otherUser, String? chatId) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        final otherProfileUrl = otherUser['profilePictureUrl'] as String?;
        final otherFullUrl = otherProfileUrl != null
            ? (otherProfileUrl.startsWith('/') ? 'http://app90s.runasp.net$otherProfileUrl' : otherProfileUrl)
            : null;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "IT'S A MATCH!",
                    style: GoogleFonts.orbitron(
                      color: Colors.pinkAccent,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      shadows: [
                        const Shadow(color: Colors.pinkAccent, blurRadius: 15),
                        const Shadow(color: Colors.cyanAccent, blurRadius: 30),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "You and ${otherUser['userName']} have liked each other.",
                    style: const TextStyle(color: Color(0xBFFFFFFF), fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 50),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // My Avatar Placeholder
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.cyanAccent, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.cyanAccent.withValues(alpha: 0.3),
                              blurRadius: 15,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const ClipOval(
                          child: Icon(Icons.person, size: 45, color: Colors.cyanAccent),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Icon(Icons.favorite, color: Colors.pinkAccent, size: 36),
                      const SizedBox(width: 16),
                      // Matched User Avatar
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.pinkAccent, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.pinkAccent.withValues(alpha: 0.3),
                              blurRadius: 15,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: otherFullUrl != null
                              ? Image.network(otherFullUrl, fit: BoxFit.cover)
                              : Container(
                                  color: Colors.black26,
                                  alignment: Alignment.center,
                                  child: Text(
                                    (otherUser['userName'] as String? ?? '?')[0].toUpperCase(),
                                    style: GoogleFonts.orbitron(
                                      color: Colors.pinkAccent,
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 60),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context); // Close dialog
                      if (chatId != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatRoomScreen(
                              targetId: chatId,
                              name: 'Chat with ${otherUser['userName']}',
                              isRoom: false,
                            ),
                          ),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.cyanAccent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      elevation: 8,
                    ),
                    child: Text(
                      "SEND MESSAGE",
                      style: GoogleFonts.orbitron(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      "KEEP SWIPING",
                      style: GoogleFonts.orbitron(
                        color: Colors.pinkAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Slide-up Mutual Matches bottom sheet
  void _showMatchesHistory() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F0F26),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return FutureBuilder<List<dynamic>>(
          future: _api.getMatches(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: Colors.cyanAccent),
                ),
              );
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white54)),
                ),
              );
            }
            final matches = snapshot.data ?? [];
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(Icons.favorite, color: Colors.pinkAccent),
                      const SizedBox(width: 10),
                      Text(
                        'YOUR MUTUAL MATCHES',
                        style: GoogleFonts.orbitron(
                          color: Colors.cyanAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (matches.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(45),
                    child: Text(
                      'No mutual matches yet. Keep swiping!',
                      style: TextStyle(color: Colors.white38, fontSize: 13),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final m = matches[index];
                        final picUrl = m['profilePictureUrl'] as String?;
                        final fullPic = picUrl != null
                            ? (picUrl.startsWith('/') ? 'http://app90s.runasp.net$picUrl' : picUrl)
                            : null;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.02),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.1)),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.cyanAccent.withValues(alpha: 0.1),
                              backgroundImage: fullPic != null ? NetworkImage(fullPic) : null,
                              child: fullPic == null
                                  ? Text(
                                      (m['userName'] as String? ?? '?')[0].toUpperCase(),
                                      style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold),
                                    )
                                  : null,
                            ),
                            title: Text(
                              m['userName'] ?? 'Unknown',
                              style: GoogleFonts.orbitron(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              m['aim'] ?? 'No status details.',
                              style: const TextStyle(color: Colors.white54, fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.chat_bubble, color: Colors.cyanAccent),
                              onPressed: () async {
                                Navigator.pop(context); // Close bottom sheet
                                try {
                                  // Call API to start/find the single chat room
                                  final chatInfo = await _api.startSingleChat(m['id'].toString());
                                  if (context.mounted) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ChatRoomScreen(
                                          targetId: chatInfo['chatId'],
                                          name: 'Chat with ${m['userName']}',
                                          isRoom: false,
                                        ),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  debugPrint("Chat start error: $e");
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}


