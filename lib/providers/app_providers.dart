import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/audio_service.dart';
import '../services/import_service.dart';
import '../services/metadata_service.dart';
import '../services/storage_service.dart';

// Overridden in main() with real instances.
final storageProvider = Provider<StorageService>(
  (ref) => throw UnimplementedError('storageProvider must be overridden'),
);
final audioHandlerProvider = Provider<NocturneAudioHandler>(
  (ref) => throw UnimplementedError('audioHandlerProvider must be overridden'),
);
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider must be overridden'),
);

final metadataServiceProvider = Provider<MetadataService>(
  (ref) => MetadataService(),
);

final importServiceProvider = Provider<ImportService>(
  (ref) => ImportService(
    ref.watch(storageProvider),
    ref.watch(metadataServiceProvider),
  ),
);

/// One-shot messages shown as snack bars by the app shell.
class UiMessage {
  UiMessage(this.text);
  final String text;
}

final uiMessageProvider = StateProvider<UiMessage?>((ref) => null);

/// Index of the bottom navigation tab.
final navIndexProvider = StateProvider<int>((ref) => 0);

// ---------------- settings ----------------

class AppSettings {
  const AppSettings({
    this.resumeOnLaunch = true,
    this.previousRestartsTrack = true,
    this.skipSeconds = 10,
    this.sleepDefaultMinutes = 30,
    this.sleepFadeOut = true,
  });

  final bool resumeOnLaunch;
  final bool previousRestartsTrack;
  final int skipSeconds;
  final int sleepDefaultMinutes;
  final bool sleepFadeOut;

  static const _kResume = 'resumeOnLaunch';
  static const _kPrev = 'previousRestartsTrack';
  static const _kSkip = 'skipSeconds';
  static const _kSleep = 'sleepDefaultMinutes';
  static const _kFade = 'sleepFadeOut';
  static const keys = [_kResume, _kPrev, _kSkip, _kSleep, _kFade];

  factory AppSettings.fromPrefs(SharedPreferences p) => AppSettings(
    resumeOnLaunch: p.getBool(_kResume) ?? true,
    previousRestartsTrack: p.getBool(_kPrev) ?? true,
    skipSeconds: p.getInt(_kSkip) ?? 10,
    sleepDefaultMinutes: p.getInt(_kSleep) ?? 30,
    sleepFadeOut: p.getBool(_kFade) ?? true,
  );

  Future<void> save(SharedPreferences p) async {
    await p.setBool(_kResume, resumeOnLaunch);
    await p.setBool(_kPrev, previousRestartsTrack);
    await p.setInt(_kSkip, skipSeconds);
    await p.setInt(_kSleep, sleepDefaultMinutes);
    await p.setBool(_kFade, sleepFadeOut);
  }

  AppSettings copyWith({
    bool? resumeOnLaunch,
    bool? previousRestartsTrack,
    int? skipSeconds,
    int? sleepDefaultMinutes,
    bool? sleepFadeOut,
  }) => AppSettings(
    resumeOnLaunch: resumeOnLaunch ?? this.resumeOnLaunch,
    previousRestartsTrack: previousRestartsTrack ?? this.previousRestartsTrack,
    skipSeconds: skipSeconds ?? this.skipSeconds,
    sleepDefaultMinutes: sleepDefaultMinutes ?? this.sleepDefaultMinutes,
    sleepFadeOut: sleepFadeOut ?? this.sleepFadeOut,
  );
}

class SettingsNotifier extends Notifier<AppSettings> {
  late SharedPreferences _prefs;

  @override
  AppSettings build() {
    _prefs = ref.watch(sharedPrefsProvider);
    return AppSettings.fromPrefs(_prefs);
  }

  Future<void> update(AppSettings next) async {
    state = next;
    await next.save(_prefs);
  }

  Future<void> reset() async {
    for (final k in AppSettings.keys) {
      await _prefs.remove(k);
    }
    state = AppSettings.fromPrefs(_prefs);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
