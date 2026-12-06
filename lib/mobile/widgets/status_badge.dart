import 'package:flutter/material.dart';
import 'package:mommolife/core/theme/app_colors.dart';

enum StatusType { confirmed, pending, completed }

class StatusBadge extends StatelessWidget {
  final StatusType status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bgColor) = switch (status) {
      StatusType.confirmed => ('Confirmed', AppColors.warmBrown),
      StatusType.pending => ('Pending', Colors.grey[400]!),
      StatusType.completed => ('Completed', const Color(0xFF059669)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    );
  }
}
