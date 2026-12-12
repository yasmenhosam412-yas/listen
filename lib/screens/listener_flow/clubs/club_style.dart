import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/clubs/listening_club_models.dart';

class ClubMark extends StatelessWidget {
  const ClubMark({
    super.key,
    required this.name,
    required this.imageUrl,
    this.size = 52,
    this.radius = 16,
  });

  final String name;
  final String imageUrl;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final accent = clubAccent(name);
    final url = imageUrl.trim();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: url.isEmpty
            ? _markFallback(accent)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _markFallback(accent),
              ),
      ),
    );
  }

  Widget _markFallback(Color accent) {
    return ColoredBox(
      color: accent.withValues(alpha: 0.16),
      child: Center(
        child: Text(
          clubMonogram(name),
          style: TextStyle(
            color: accent,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.32,
          ),
        ),
      ),
    );
  }
}

String clubMonogram(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final word = parts.first;
    return word.length >= 2
        ? word.substring(0, 2).toUpperCase()
        : word.substring(0, 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

Color clubAccent(String name) {
  const colors = [
    Color(0xFF7B2CBF),
    Color(0xFF0D9488),
    Color(0xFFE85D04),
    Color(0xFF457B9D),
    Color(0xFFEF476F),
    Color(0xFF2A9D8F),
  ];
  return colors[name.hashCode.abs() % colors.length];
}

Widget clubPhoto({
  required String name,
  required String imageUrl,
  double monogramSize = 22,
}) {
  final accent = clubAccent(name);
  Widget fallback() {
    return ColoredBox(
      color: accent,
      child: Center(
        child: Text(
          clubMonogram(name),
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: monogramSize,
          ),
        ),
      ),
    );
  }

  final url = imageUrl.trim();
  if (url.isEmpty) return fallback();
  return Image.network(
    url,
    fit: BoxFit.cover,
    width: double.infinity,
    height: double.infinity,
    errorBuilder: (_, _, _) => fallback(),
  );
}

DateTime? nextClubListen(List<ClubListenTime> times, DateTime now) {
  DateTime? best;
  for (final time in times) {
    final today = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    var delta = time.weekday - today.weekday;
    if (delta < 0) delta += 7;
    var candidate = today.add(Duration(days: delta));
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    if (best == null || candidate.isBefore(best)) best = candidate;
  }
  return best;
}
