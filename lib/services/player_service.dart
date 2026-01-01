import 'package:just_audio/just_audio.dart';

class PlayerService {
  static final PlayerService _instance = PlayerService._internal();
  factory PlayerService() => _instance;
  PlayerService._internal();

  final _player = AudioPlayer();
  String? _currentJobId;

  String? get currentJobId => _currentJobId;
  AudioPlayer get player => _player;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get positionStream => _player.positionStream;

  Future<void> play(String jobId, String path) async {
    if (_currentJobId == jobId) {
      if (_player.playing) {
        await _player.pause();
      } else {
        await _player.play();
      }
      return;
    }

    try {
      _currentJobId = jobId;
      await _player.setFilePath(path);
      await _player.play();
    } catch (e) {
      print("Error playing audio: $e");
    }
  }

  Future<void> pause() async {
    await _player.pause();
  }

  Future<void> stop() async {
    await _player.stop();
    _currentJobId = null;
  }

  void dispose() {
    _player.dispose();
  }
}
