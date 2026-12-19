import 'package:flutter/material.dart';

/// The six study buddies a student picks during onboarding. They give the AI
/// tutor a friendly face and a voice.
class Buddy {
  const Buddy({
    required this.id,
    required this.name,
    required this.role,
    required this.tagline,
    required this.color,
    required this.icon,
  });

  final String id;
  final String name;
  final String role;
  final String tagline;
  final Color color;
  final IconData icon;
}

const List<Buddy> buddies = [
  Buddy(
    id: 'arjun',
    name: 'Arjun',
    role: 'The Coach',
    tagline: 'Let us find the tenth term of this sequence.',
    color: Color(0xFF3F6FB8),
    icon: Icons.sports_esports_rounded,
  ),
  Buddy(
    id: 'tara',
    name: 'Tara',
    role: 'Topper Didi',
    tagline: 'I have already solved this one. Want the trick?',
    color: Color(0xFF9B4D8F),
    icon: Icons.auto_awesome_rounded,
  ),
  Buddy(
    id: 'veer',
    name: 'Veer',
    role: 'Chill Senior',
    tagline: 'Take it easy, one chapter at a time.',
    color: Color(0xFF4C7A63),
    icon: Icons.self_improvement_rounded,
  ),
  Buddy(
    id: 'mira',
    name: 'Mira',
    role: 'Study Partner',
    tagline: 'We do this together, right?',
    color: Color(0xFF3F7FA8),
    icon: Icons.favorite_rounded,
  ),
  Buddy(
    id: 'avi',
    name: 'Avi',
    role: 'The Thinker',
    tagline: 'Why does this formula actually work?',
    color: Color(0xFF6C55A8),
    icon: Icons.psychology_alt_rounded,
  ),
  Buddy(
    id: 'jiya',
    name: 'Jiya',
    role: 'The Curious One',
    tagline: 'Wait, but what happens if we change this?',
    color: Color(0xFFC2617F),
    icon: Icons.lightbulb_rounded,
  ),
];

Buddy buddyById(String? id) {
  for (final buddy in buddies) {
    if (buddy.id == id) return buddy;
  }
  return buddies.first;
}
