import 'package:air_desk/constants.dart';
import 'package:flutter/material.dart';

/// "How it works" section — mirrors the web landing page's HowItWorks.
class About extends StatelessWidget {
  const About({super.key});

  static const _steps = [
    (title: 'Paste or type', desc: 'Drop in a URL, type a message, or attach a file in the box above.'),
    (title: 'Hit send', desc: 'Tap the send button. Airdesk generates a unique 6-character desk code instantly.'),
    (title: 'Share the code or QR', desc: 'Read out the code, text it, or display the QR for others to scan with any camera app.'),
    (title: 'Receive instantly', desc: 'The receiver enters the code on airdesk.me or scans the QR. Done — content appears.'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    final mutedColor = isDark ? Colors.grey[400] : const Color(0xFF475569);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HOW IT WORKS',
            style: textTheme.labelMedium?.copyWith(
              color: mutedColor,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'From your screen to theirs in four steps',
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              height: 1.2,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'No accounts. Just paste your content, hit send, and share the code or QR.',
            style: textTheme.bodyLarge?.copyWith(color: mutedColor, height: 1.5),
          ),
          const SizedBox(height: 24),
          for (var i = 0; i < _steps.length; i++) ...[
            _StepCard(number: i + 1, title: _steps[i].title, description: _steps[i].desc),
            if (i < _steps.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.title, required this.description});

  final int number;
  final String title, description;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: primaryBlue, shape: BoxShape.circle),
            child: Text(
              '$number',
              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: textTheme.bodyMedium?.copyWith(
              height: 1.5,
              color: isDark ? Colors.grey[300] : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
