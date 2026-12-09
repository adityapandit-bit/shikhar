import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Visual identity for each academic subject across SHIKHAR.
/// Keeps peaceful, harmonious academic hues with high text contrast.
class SubjectStyle {
  final String key;
  final String displayName;
  final String shortName;
  final String subtitle;
  final Color accent;
  final Color softBg;
  final Color secondary;
  final IconData icon;

  const SubjectStyle({
    required this.key,
    required this.displayName,
    required this.shortName,
    required this.subtitle,
    required this.accent,
    required this.softBg,
    required this.secondary,
    required this.icon,
  });

  LinearGradient get gradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent, secondary],
      );

  static const maths = SubjectStyle(
    key: 'maths',
    displayName: 'Mathematics',
    shortName: 'Maths',
    subtitle: 'Numbers, Algebra, Geometry & Trig',
    accent: Color(0xFF4658C7),
    softBg: Color(0xFFEEF1FC),
    secondary: Color(0xFF6B7AE3),
    icon: Icons.calculate_outlined,
  );

  static const science = SubjectStyle(
    key: 'science',
    displayName: 'Science',
    shortName: 'Science',
    subtitle: 'Chemistry, Biology & Physics',
    accent: Color(0xFF1F8A70),
    softBg: Color(0xFFEAF7F3),
    secondary: Color(0xFF39A98D),
    icon: Icons.science_outlined,
  );

  static const sst = SubjectStyle(
    key: 'sst',
    displayName: 'Social Science (SST)',
    shortName: 'SST',
    subtitle: 'History, Geography, Civics & Econ',
    accent: Color(0xFFB86B27),
    softBg: Color(0xFFFDF3E9),
    secondary: Color(0xFFD68A45),
    icon: Icons.public_outlined,
  );

  static const hindi = SubjectStyle(
    key: 'hindi',
    displayName: 'Hindi',
    shortName: 'Hindi',
    subtitle: 'Kshitij & Kritika (Course A)',
    accent: Color(0xFFB5446E),
    softBg: Color(0xFFFCEEF3),
    secondary: Color(0xFFD2668E),
    icon: Icons.translate_outlined,
  );

  static const english = SubjectStyle(
    key: 'english',
    displayName: 'English',
    shortName: 'English',
    subtitle: 'First Flight, Poems & Footprints',
    accent: Color(0xFF6D4CC9),
    softBg: Color(0xFFF2EEFC),
    secondary: Color(0xFF8C6FE0),
    icon: Icons.auto_stories_outlined,
  );

  static const gk = SubjectStyle(
    key: 'gk',
    displayName: 'General Knowledge',
    shortName: 'GK',
    subtitle: 'History, Geography, Polity & Defence',
    accent: Color(0xFF9A3412),
    softBg: Color(0xFFFDF1EA),
    secondary: Color(0xFFC2571B),
    icon: Icons.military_tech_outlined,
  );

  static const List<SubjectStyle> coreSubjects = [
    maths,
    science,
    sst,
    hindi,
    english,
  ];

  /// Theme-aware soft background: the curated pastel in light mode, a
  /// translucent accent tint in dark mode (pastels would glare there).
  Color get wash =>
      AppColors.isDark ? accent.withValues(alpha: 0.16) : softBg;

  /// Bundled subject styles for the NDA programme — Maths, English and
  /// Science map onto the same slot styles, plus General Knowledge.
  static const ndaSubjects = <SubjectStyle>[maths, english, science, gk];

  static const List<SubjectStyle> _fallbacks = [
    SubjectStyle(
      key: 'general',
      displayName: 'Subject',
      shortName: 'Subject',
      subtitle: 'Notes, resources & practice',
      accent: Color(0xFF3D6B99),
      softBg: Color(0xFFEDF3FA),
      secondary: Color(0xFF5D8BB8),
      icon: Icons.menu_book_outlined,
    ),
    SubjectStyle(
      key: 'general_teal',
      displayName: 'Subject',
      shortName: 'Subject',
      subtitle: 'Notes, resources & practice',
      accent: Color(0xFF2D7D8A),
      softBg: Color(0xFFECF6F8),
      secondary: Color(0xFF4F9DA9),
      icon: Icons.school_outlined,
    ),
    SubjectStyle(
      key: 'general_plum',
      displayName: 'Subject',
      shortName: 'Subject',
      subtitle: 'Notes, resources & practice',
      accent: Color(0xFF7D5396),
      softBg: Color(0xFFF4EFF8),
      secondary: Color(0xFF9C72B5),
      icon: Icons.bookmark_border_rounded,
    ),
  ];

  /// Normalises a subject name or key into a bundled canonical key
  /// (`maths`, `science`, `sst`, `hindi`, `english`, or `gk` for NDA),
  /// or `null` if custom.  Pass [programme] when known to disambiguate
  /// cross-discipline names such as `Political Science`.
  static String? canonicalKey(String? raw, {String? programme}) {
    if (raw == null) return null;
    final norm = raw.trim().toLowerCase();
    if (norm.isEmpty) return null;

    final prog = programme?.trim().toLowerCase();
    if (prog == 'nda') {
      // NDA General Knowledge pack covers history, geography, polity,
      // economy and defence — keep these out of the Science/SST buckets.
      if (norm == 'gk' ||
          norm.contains('general knowledge') ||
          norm.contains('general studies') ||
          norm.contains('knowledge') ||
          norm.contains('current affair') ||
          norm.contains('defence') ||
          norm.contains('defense') ||
          norm.contains('polity') ||
          norm.contains('political') ||
          norm.contains('history') ||
          norm.contains('historical') ||
          norm.contains('geography') ||
          norm.contains('econom') ||
          norm.contains('naxal')) {
        return 'gk';
      }
    } else if (prog != null && prog.startsWith('class')) {
      // In the school context Political Science is a social science.
      if (norm.contains('political') || norm.contains('polity')) {
        return 'sst';
      }
    }

    if (norm == 'maths' ||
        norm == 'math' ||
        norm.contains('mathematic') ||
        norm.contains('ganit')) {
      return 'maths';
    }
    if (norm == 'sst' ||
        norm.contains('social') ||
        norm.contains('history') ||
        norm.contains('geography') ||
        norm.contains('civics') ||
        norm.contains('econom') ||
        norm.contains('political')) {
      return 'sst';
    }
    if (norm == 'science' ||
        norm == 'sci' ||
        norm.contains('science') ||
        norm.contains('vigyan') ||
        norm.contains('physics') ||
        norm.contains('chemistry') ||
        norm.contains('biology')) {
      return 'science';
    }
    if (norm == 'gk' ||
        norm == 'generalknowledge' ||
        norm == 'general knowledge' ||
        norm == 'general studies' ||
        norm.contains('knowledge') ||
        norm.contains('current affair') ||
        norm.contains('defence') ||
        norm.contains('defense') ||
        norm.contains('polity') ||
        norm.contains('naxal')) {
      return 'gk';
    }
    if (norm == 'hindi' ||
        norm.contains('hindi') ||
        norm.contains('kshitij') ||
        norm.contains('kritika') ||
        norm.contains('हिंदी') ||
        norm.contains('हिन्दी')) {
      return 'hindi';
    }
    if (norm == 'english' ||
        norm == 'eng' ||
        norm.contains('english') ||
        norm.contains('literature')) {
      return 'english';
    }
    return null;
  }

  /// Resolves a [SubjectStyle] from any subject name or canonical key.
  static SubjectStyle resolve(String? nameOrKey) {
    final key = canonicalKey(nameOrKey);
    switch (key) {
      case 'maths':
        return maths;
      case 'science':
        return science;
      case 'sst':
        return sst;
      case 'gk':
        return gk;
      case 'hindi':
        return hindi;
      case 'english':
        return english;
      default:
        final label = (nameOrKey ?? '').trim();
        if (label.isEmpty) return _fallbacks.first;
        var hash = 0;
        for (final unit in label.codeUnits) {
          hash = (hash * 31 + unit) & 0x7fffffff;
        }
        final base = _fallbacks[hash % _fallbacks.length];
        return SubjectStyle(
          key: label.toLowerCase(),
          displayName: label,
          shortName: label.length <= 12 ? label : label.substring(0, 12),
          subtitle: base.subtitle,
          accent: base.accent,
          softBg: base.softBg,
          secondary: base.secondary,
          icon: base.icon,
        );
    }
  }
}
