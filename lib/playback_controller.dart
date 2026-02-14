import 'dart:async';

import 'package:demo/services/music_library_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

class PlaybackController with ChangeNotifier {
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final bool enableAudio;
  AudioPlayer? _player;
  List<ScannedSong> _playlist = const [];
  int _currentIndex = -1;
  bool _isPlaying = false;
  bool _audioAvailable = true;

  PlaybackController({this.enableAudio = true});

  List<ScannedSong> get playlist => List.unmodifiable(_playlist);

  bool get isPlaying => _isPlaying;

  ScannedSong? get currentSong {
    if (_currentIndex < 0 || _currentIndex >= _playlist.length) {
      return null;
    }
    return _playlist[_currentIndex];
  }

  // 初始化或替换播放列表，并立即播放指定索引的歌曲
  Future<void> setPlaylist(List<ScannedSong> songs, {int startIndex = 0}) async {
    if (songs.isEmpty) {
      _playlist = const [];
      _currentIndex = -1;
      _isPlaying = false;
      await _stopPlayer();
      notifyListeners();
      return;
    }
    _playlist = List<ScannedSong>.from(songs);
    _currentIndex = startIndex.clamp(0, _playlist.length - 1);
    if (_canPlayAudio) {
      final started = await _setAudioSource(_playlist, _currentIndex);
      _isPlaying = started;
    } else {
      _isPlaying = true;
    }
    notifyListeners();
  }

  Future<void> play() async {
    if (currentSong == null) {
      return;
    }
    if (_canPlayAudio) {
      await _ensurePlayerReady();
      await _player?.play();
      _isPlaying = true;
    } else {
      _isPlaying = true;
    }
    notifyListeners();
  }

  Future<void> pause() async {
    if (_canPlayAudio) {
      await _player?.pause();
    }
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> next() async {
    if (_playlist.isEmpty) {
      return;
    }
    if (_canPlayAudio) {
      await _player?.seekToNext();
    } else if (_currentIndex < _playlist.length - 1) {
      _currentIndex += 1;
      notifyListeners();
    }
  }

  Future<void> previous() async {
    if (_playlist.isEmpty) {
      return;
    }
    if (_canPlayAudio) {
      await _player?.seekToPrevious();
    } else if (_currentIndex > 0) {
      _currentIndex -= 1;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _ensurePlayerReady() async {
    if (_player != null || !_canPlayAudio) {
      return;
    }
    try {
      _player = AudioPlayer();
    } on MissingPluginException {
      _audioAvailable = false;
      _player = null;
      notifyListeners();
      return;
    }
    _subscriptions.add(
      _player!.currentIndexStream.listen((index) {
        if (index == null) {
          return;
        }
        _currentIndex = index;
        notifyListeners();
      }),
    );
    _subscriptions.add(
      _player!.playerStateStream.listen((state) {
        final playing = state.playing;
        if (_isPlaying != playing) {
          _isPlaying = playing;
          notifyListeners();
        }
      }),
    );
  }

  Future<bool> _setAudioSource(List<ScannedSong> songs, int index) async {
    if (!_canPlayAudio) {
      return false;
    }
    await _ensurePlayerReady();
    if (_player == null) {
      return false;
    }
    final sources = songs.map((song) => AudioSource.uri(_buildUri(song.path))).toList();
    final playlist = ConcatenatingAudioSource(children: sources);
    try {
      await _player!.setAudioSource(
        playlist,
        initialIndex: index,
        initialPosition: Duration.zero,
      );
      await _player!.play();
      return true;
    } on MissingPluginException {
      _audioAvailable = false;
      await _stopPlayer();
      notifyListeners();
      return false;
    }
  }

  Uri _buildUri(String path) {
    if (path.startsWith('http://') || path.startsWith('https://') || path.startsWith('file://')) {
      return Uri.parse(path);
    }
    return Uri.file(path);
  }

  Future<void> _stopPlayer() async {
    await _player?.stop();
  }

  bool get _canPlayAudio => enableAudio && _audioAvailable;
}
