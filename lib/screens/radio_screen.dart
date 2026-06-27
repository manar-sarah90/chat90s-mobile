import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';

class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> {
  final ApiService _apiService = ApiService();
  List<dynamic> _stations = [];
  bool _isLoading = true;
  String? _currentlyPlayingId;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    try {
      final stations = await _apiService.getRadioStations();
      setState(() {
        _stations = stations;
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
        title: Text('RADIO', style: GoogleFonts.orbitron(color: Colors.cyanAccent)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
          : ListView.builder(
              itemCount: _stations.length,
              itemBuilder: (context, index) {
                final station = _stations[index];
                final isPlaying = _currentlyPlayingId == station['id'];
                return ListTile(
                  leading: Icon(
                    Icons.radio,
                    color: isPlaying ? Colors.cyanAccent : Colors.white54,
                  ),
                  title: Text(
                    station['name'],
                    style: TextStyle(
                      color: isPlaying ? Colors.cyanAccent : Colors.white,
                      fontWeight: isPlaying ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: const Text('Live Stream', style: TextStyle(color: Colors.white38)),
                  trailing: IconButton(
                    icon: Icon(
                      isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                      color: Colors.cyanAccent,
                      size: 32,
                    ),
                    onPressed: () {
                      setState(() {
                        if (isPlaying) {
                          _currentlyPlayingId = null;
                        } else {
                          _currentlyPlayingId = station['id'];
                        }
                      });
                    },
                  ),
                );
              },
            ),
    );
  }
}
