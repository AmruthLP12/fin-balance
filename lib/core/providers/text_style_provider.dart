import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database_provider.dart';

/// Font choices built into the phone (nothing is downloaded or bundled).
/// The value is what the theme uses; null is the phone's own font.
const fontChoices = <String, String?>{
  'System default': null,
  'Sans': 'sans-serif',
  'Serif': 'serif',
  'Monospace': 'monospace',
};

/// Text size choices, multiplied with the phone's own text size setting.
const sizeChoices = <String, double>{
  'Small': 0.9,
  'Normal': 1.0,
  'Large': 1.15,
};

class TextStyleSettings {
  const TextStyleSettings({this.font = 'System default', this.size = 'Normal'});
  final String font;
  final String size;

  String? get family => fontChoices[font];
  double get scale => sizeChoices[size] ?? 1.0;
  bool get isDefault => font == 'System default' && size == 'Normal';
}

/// The chosen font and text size, saved in the app settings.
class TextStyleNotifier extends StateNotifier<TextStyleSettings> {
  TextStyleNotifier(this._ref) : super(const TextStyleSettings()) {
    _load();
  }
  final Ref _ref;
  bool _changed = false; // a choice made before the saved one has loaded wins

  Future<void> _load() async {
    try {
      final dao = _ref.read(databaseProvider).appSettingsDao;
      final font = await dao.getSetting('text_font');
      final size = await dao.getSetting('text_size');
      if (_changed) return;
      state = TextStyleSettings(
        font: fontChoices.containsKey(font) ? font! : 'System default',
        size: sizeChoices.containsKey(size) ? size! : 'Normal',
      );
    } catch (_) {
      // keep defaults when the database is not ready (widget tests)
    }
  }

  Future<void> set({String? font, String? size}) async {
    _changed = true;
    state =
        TextStyleSettings(font: font ?? state.font, size: size ?? state.size);
    try {
      final dao = _ref.read(databaseProvider).appSettingsDao;
      await dao.setSetting('text_font', state.font);
      await dao.setSetting('text_size', state.size);
    } catch (_) {}
  }

  Future<void> reset() => set(font: 'System default', size: 'Normal');
}

final textStyleProvider =
    StateNotifierProvider<TextStyleNotifier, TextStyleSettings>(
        (ref) => TextStyleNotifier(ref));

/// The theme with the chosen font applied.
ThemeData withFont(ThemeData t, String? family) => family == null
    ? t
    : t.copyWith(
        textTheme: t.textTheme.apply(fontFamily: family),
        primaryTextTheme: t.primaryTextTheme.apply(fontFamily: family));
