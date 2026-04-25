// lib/widgets/priority_badge.dart

import 'package:flutter/material.dart';
import '../models/task.dart';

class PriorityBadge extends StatelessWidget {
  final Priority priority;

  const PriorityBadge({super.key, required this.priority});

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (priority) {
      Priority.high => (Colors.red.shade100, '高'),
      Priority.medium => (Colors.orange.shade100, '中'),
      Priority.low => (Colors.green.shade100, '低'),
    };

    final textColor = switch (priority) {
      Priority.high => Colors.red.shade800,
      Priority.medium => Colors.orange.shade800,
      Priority.low => Colors.green.shade800,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, color: textColor, fontWeight: FontWeight.bold),
      ),
    );
  }
}
