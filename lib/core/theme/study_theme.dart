import 'package:flutter/material.dart';

/// One "look" of the app. Every skin keeps the same layout and typography so
/// the whole product feels like one app — only the paper, art and accent move.
@immutable
class StudySkin {
  const StudySkin({
    required this.id,
    required this.name,
    required this.paper,
    required this.paperDeep,
    required this.blossom,
    required this.mist,
    required this.accent,
    required this.accentSoft,
    required this.thumbnail,
    this.description = '',
  });

  final String id;
  final String name;
  final String description;

  /// Main page colour and the deeper wash used at the bottom of the page.
  final Color paper;
  final Color paperDeep;

  /// Soft art colours floating behind the content.
  final Color blossom;
  final Color mist;

  /// Accent used for the active state, small highlights and progress.
  final Color accent;
  final Color accentSoft;

  /// Two colours used to draw the little thumbnail in the Appearance strip.
  final List<Color> thumbnail;

  static const StudySkin classic = StudySkin(
    id: 'classic',
    name: 'Classic',
    description: 'Paper white with a green pencil line',
    paper: Color(0xFFFBFAF6),
    paperDeep: Color(0xFFF3EFE6),
    blossom: Color(0xFFFBE3DC),
    mist: Color(0xFFE4F0E6),
    accent: Color(0xFF3E9C63),
    accentSoft: Color(0xFFE7F3E9),
    thumbnail: [Color(0xFFF1EEE6), Color(0xFFDCE8DE)],
  );

  static const StudySkin sunrise = StudySkin(
    id: 'sunrise',
    name: 'Sunrise',
    description: 'Warm dawn over the hills',
    paper: Color(0xFFFDF8F1),
    paperDeep: Color(0xFFF7ECDD),
    blossom: Color(0xFFFAD9C2),
    mist: Color(0xFFF7E7C8),
    accent: Color(0xFFC97A33),
    accentSoft: Color(0xFFF8E9D6),
    thumbnail: [Color(0xFFF7C9A3), Color(0xFF6E8F6B)],
  );

  static const StudySkin sage = StudySkin(
    id: 'sage',
    name: 'Sage',
    description: 'Quiet green, easy on the eyes',
    paper: Color(0xFFF7FAF5),
    paperDeep: Color(0xFFE9F0E4),
    blossom: Color(0xFFD8EBC9),
    mist: Color(0xFFCFE3D6),
    accent: Color(0xFF4C8A57),
    accentSoft: Color(0xFFE2F0DF),
    thumbnail: [Color(0xFFBFE0B0), Color(0xFF5F9166)],
  );

  static const StudySkin enchanted = StudySkin(
    id: 'enchanted',
    name: 'Enchanted',
    description: 'A dusky violet library',
    paper: Color(0xFFF8F5FC),
    paperDeep: Color(0xFFEDE5F6),
    blossom: Color(0xFFE3D3F2),
    mist: Color(0xFFD6D8F7),
    accent: Color(0xFF6C55A8),
    accentSoft: Color(0xFFEDE6F8),
    thumbnail: [Color(0xFF4A3C6B), Color(0xFFB9A7E6)],
  );

  static const StudySkin jungle = StudySkin(
    id: 'jungle',
    name: 'Jungle',
    description: 'Deep leaves and fresh air',
    paper: Color(0xFFF6FAF7),
    paperDeep: Color(0xFFE4EFE5),
    blossom: Color(0xFFCFE9D3),
    mist: Color(0xFFDCEFD8),
    accent: Color(0xFF2F7A50),
    accentSoft: Color(0xFFE1F0E6),
    thumbnail: [Color(0xFF3E7A50), Color(0xFFA8D9A6)],
  );

  static const StudySkin space = StudySkin(
    id: 'space',
    name: 'Space',
    description: 'Cool night sky, calm focus',
    paper: Color(0xFFF5F7FC),
    paperDeep: Color(0xFFE7EBF6),
    blossom: Color(0xFFD6E1F7),
    mist: Color(0xFFE0DCF6),
    accent: Color(0xFF3F6FB8),
    accentSoft: Color(0xFFE5EDFB),
    thumbnail: [Color(0xFF2C3A63), Color(0xFF8FB4E8)],
  );

  static const List<StudySkin> all = [
    classic,
    sunrise,
    sage,
    enchanted,
    jungle,
    space,
  ];

  static StudySkin byId(String? id) {
    for (final skin in all) {
      if (skin.id == id) return skin;
    }
    return classic;
  }
}

/// Resolved colours for the current skin. Screens read this through
/// `StudyTheme.of(context)` so a skin change repaints everything at once.
@immutable
class Palette {
  const Palette(this.skin);

  final StudySkin skin;

  Color get paper => skin.paper;
  Color get paperDeep => skin.paperDeep;
  Color get blossom => skin.blossom;
  Color get mist => skin.mist;
  Color get accent => skin.accent;
  Color get accentSoft => skin.accentSoft;

  Color get surface => const Color(0xFFFFFFFF);
  Color get surfaceAlt => const Color(0xFFF8F6F0);
  Color get hairline => const Color(0xFFEDE9E0);

  Color get ink => const Color(0xFF1D1C22);
  Color get inkPanel => const Color(0xFF27262E);
  Color get inkPanelSoft => const Color(0xFF3A3944);
  Color get onInk => const Color(0xFFF7F5F1);
  Color get onInkMuted => const Color(0xFFABA8B4);

  Color get body => const Color(0xFF6F6C79);
  Color get muted => const Color(0xFFA6A2AE);

  Color get green => const Color(0xFF3E9C63);
  Color get greenSoft => const Color(0xFFE7F3E9);
  Color get amber => const Color(0xFFEFA23A);
  Color get amberSoft => const Color(0xFFFCF0DE);
  Color get blue => const Color(0xFF3F7FE0);
  Color get blueSoft => const Color(0xFFE8EFFB);
  Color get danger => const Color(0xFFD5625C);
  Color get dangerSoft => const Color(0xFFFBEAE8);

  static const Palette fallback = Palette(StudySkin.classic);
}

class StudyTheme extends InheritedWidget {
  const StudyTheme({
    super.key,
    required this.palette,
    required super.child,
  });

  final Palette palette;

  static Palette of(BuildContext context) {
    final theme = context.dependOnInheritedWidgetOfExactType<StudyTheme>();
    return theme?.palette ?? Palette.fallback;
  }

  @override
  bool updateShouldNotify(StudyTheme oldWidget) =>
      oldWidget.palette.skin.id != palette.skin.id;
}
