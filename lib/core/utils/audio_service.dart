import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import '../../data/local_storage.dart';

/// Layanan audio ringan untuk SFX UI & BGM opsional di PassPlay.
/// Aman dipakai di Web, Android, dan Desktop; tidak akan crash jika file BGM
/// belum diletakkan di `assets/audio/bgm_home.mp3`.
class AudioService {
  AudioService._();

  static final AudioService instance = AudioService._();

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _bgmPlayer = AudioPlayer();

  bool _initialized = false;
  bool sfxEnabled = true;
  bool bgmEnabled = true;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    sfxEnabled = await LocalStorage.loadSfxEnabled();
    bgmEnabled = await LocalStorage.loadBgmEnabled();
    await _sfxPlayer.setReleaseMode(ReleaseMode.stop);
    await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await _bgmPlayer.setVolume(0.28);
  }

  Future<void> setSfxEnabled(bool enabled) async {
    sfxEnabled = enabled;
    await LocalStorage.saveSfxEnabled(enabled);
  }

  Future<void> setBgmEnabled(bool enabled) async {
    bgmEnabled = enabled;
    await LocalStorage.saveBgmEnabled(enabled);
    if (!enabled) {
      await stopBgm();
    }
  }

  Future<void> playTap() => _playSfx('audio/sfx_tap.wav', volume: 0.45);
  Future<void> playSlide() => _playSfx('audio/sfx_slide.wav', volume: 0.35);
  Future<void> playFlip() => _playSfx('audio/sfx_flip.wav', volume: 0.45);
  Future<void> playWin() => _playSfx('audio/sfx_win.wav', volume: 0.55);

  Future<void> _playSfx(String assetPath, {double volume = 0.45}) async {
    if (!sfxEnabled) return;
    try {
      await _sfxPlayer.stop();
      await _sfxPlayer.setVolume(volume);
      await _sfxPlayer.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('AudioService SFX skipped ($assetPath): $e');
    }
  }

  /// Putar `assets/audio/bgm_home.mp3` jika file tersedia.
  Future<void> playHomeBgm() async {
    if (!bgmEnabled) return;
    try {
      await _bgmPlayer.play(AssetSource('audio/bgm_home.mp3'));
    } catch (_) {
      // File BGM opsional — abaikan dengan tenang jika belum ditambahkan.
    }
  }

  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }
}
