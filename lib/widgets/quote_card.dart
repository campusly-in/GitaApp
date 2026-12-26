import 'package:flutter/material.dart';

import '../data/gita_models.dart';

/// Shareable verse card, rendered off-screen by `ScreenshotController.captureFromWidget`.
class QuoteCard extends StatelessWidget {
  const QuoteCard({super.key, required this.sloke, required this.hindi});
  final GitaSloke sloke;
  final bool hindi;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: 360,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF4A1708), Color(0xFF8A3510)],
          ),
        ),
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white, decoration: TextDecoration.none),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(hindi ? 'श्रीमद् भगवद् गीता' : 'Bhagwat Gita',
                style: const TextStyle(color: Color(0xFFFFD54F), fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${sloke.chapter}.${sloke.verse}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 18),
            Text(sloke.text.trim(),
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, height: 1.6, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Container(height: 1, color: Colors.white24),
            const SizedBox(height: 14),
            Text(sloke.cleanMeaning,
                maxLines: 8,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13.5, height: 1.5, color: Colors.white70)),
            const SizedBox(height: 18),
            const Text('Bhagwat Gita app', style: TextStyle(fontSize: 11, color: Colors.white54)),
          ]),
        ),
      ),
    );
  }
}
