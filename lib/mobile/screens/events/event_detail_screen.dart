import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/app_colors.dart';

class EventDetailScreen extends StatefulWidget {
  final String title;
  final String date;
  final String time;
  final String location;
  final String type;
  final String description;
  final int spotsLeft;
  final int capacity;

  const EventDetailScreen({
    super.key,
    required this.title,
    required this.date,
    required this.time,
    required this.location,
    required this.type,
    required this.description,
    required this.spotsLeft,
    required this.capacity,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  bool _isRegistered = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F7),
      appBar: AppBar(
        backgroundColor: AppColors.warmBrown,
        title: Text(
          'Seminar Details',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover icon
            Container(
              width: double.infinity,
              height: 160,
              decoration: BoxDecoration(
                color: widget.type == 'online'
                    ? const Color(0xFFC5D5E4)
                    : const Color(0xFFE8B4B4),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Icon(
                  widget.type == 'online'
                      ? Icons.laptop_mac
                      : Icons.groups_outlined,
                  size: 48,
                  color: AppColors.warmBrown,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Text(
              widget.title,
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),

            // Info rows
            _infoRow(Icons.access_time, '${widget.date}  •  ${widget.time}'),
            const SizedBox(height: 10),
            _infoRow(
              widget.type == 'online' ? Icons.wifi : Icons.location_on_outlined,
              '${widget.location}  •  ${widget.type == 'online' ? 'Virtual' : 'In-person'}',
            ),
            const SizedBox(height: 10),
            _infoRow(
              Icons.people_outline,
              '${widget.spotsLeft} of ${widget.capacity} spots left',
            ),
            const SizedBox(height: 24),

            // Description
            Text(
              'About this seminar',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.description,
              style: GoogleFonts.inter(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            // Register button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: widget.spotsLeft <= 0 && !_isRegistered
                    ? null
                    : () => setState(() => _isRegistered = !_isRegistered),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isRegistered ? Colors.grey[300] : AppColors.primary,
                  foregroundColor:
                      _isRegistered ? AppColors.textPrimary : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _isRegistered ? 'Cancel Registration' : 'Register Now',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
