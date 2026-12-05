
import 'package:flutter/material.dart';

import '../auth/login_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color black = Color(0xFF080C0A);
  static const Color green = Color(0xFF35E879);
  static const Color card = Color(0xFF151D18);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,
      appBar: AppBar(
        backgroundColor: black,
        title: const Text(
          'SHIKHAR',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => openLogin(context),
            child: const Text(
              'LOGIN',
              style: TextStyle(color: green),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HERO SECTION
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF102C1B),
                    Color(0xFF080C0A),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LEARN. GROW. ACHIEVE.',
                    style: TextStyle(
                      color: green,
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Reach Your\nHighest Potential.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      height: 1.15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'A smarter learning experience built to '
                    'help students learn better, grow stronger '
                    'and achieve their goals.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 28),

                  ElevatedButton(
                    onPressed: () => openLogin(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: black,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 25,
                        vertical: 17,
                      ),
                    ),
                    child: const Text(
                      'GET STARTED  →',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  Container(
                    height: 190,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFF173321),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: green.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Icon(
                            Icons.landscape,
                            size: 190,
                            color: green.withValues(alpha: 0.15),
                          ),
                        ),
                        const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.trending_up,
                              size: 75,
                              color: green,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'EVERY STEP TAKES YOU HIGHER',
                              style: TextStyle(
                                color: Colors.white,
                                letterSpacing: 1.5,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ABOUT SECTION
            sectionTitle('About SHIKHAR'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 22),
              child: Text(
                'SHIKHAR is a learning platform designed '
                'to make education organised, engaging '
                'and accessible. It brings learning '
                'resources, academic guidance and progress '
                'tracking together in one place.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
            ),

            // PROGRAMS
            sectionTitle('Our Academic Programs'),
            programCard(
              Icons.school,
              'Classes 7, 8 & 9',
              'Build strong academic foundations.',
            ),
            programCard(
              Icons.menu_book,
              'Classes 10, 11 & 12',
              'Focused board examination preparation.',
            ),
            programCard(
              Icons.shield_outlined,
              'NDA Preparation',
              'Prepare for your defence entrance goals.',
            ),
            programCard(
              Icons.public,
              'SAT Preparation',
              'Prepare for international opportunities.',
            ),

            // FEATURES
            sectionTitle('Everything You Need to Grow'),
            featureCard(
              Icons.library_books,
              'Learning Resources',
              'Access organised notes, chapters and study material.',
            ),
            featureCard(
              Icons.assignment,
              'Tests & Assignments',
              'Practise concepts and track your progress.',
            ),
            featureCard(
              Icons.emoji_events,
              'Achievements',
              'Earn XP, build study streaks and unlock badges.',
            ),
            featureCard(
              Icons.insights,
              'Progress Tracking',
              'Understand your learning journey.',
            ),

            // AUDIENCE
            sectionTitle('One Platform. Three Experiences.'),
            featureCard(
              Icons.person,
              'For Students',
              'Learn, practise and achieve your goals.',
            ),
            featureCard(
              Icons.family_restroom,
              'For Parents',
              'Stay informed about academic progress.',
            ),
            featureCard(
              Icons.cast_for_education,
              'For Teachers',
              'Organise classes and learning resources.',
            ),

            // FOOTER
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 35),
              padding: const EdgeInsets.all(28),
              color: const Color(0xFF101812),
              child: Column(
                children: [
                  const Text(
                    'Your Journey Starts Here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Take the next step with SHIKHAR.',
                    style: TextStyle(color: Colors.white60),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: () => openLogin(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: black,
                    ),
                    child: const Text('GET STARTED'),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'SHIKHAR © 2026',
                    style: TextStyle(color: Colors.white38),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Learn • Grow • Achieve',
                    style: TextStyle(color: Colors.white38),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void openLogin(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 35, 22, 18),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 23,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget programCard(
    IconData icon,
    String title,
    String description,
  ) {
    return featureCard(icon, title, description);
  }

  Widget featureCard(
    IconData icon,
    String title,
    String description,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFF29372F),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: green, size: 30),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.white60,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
