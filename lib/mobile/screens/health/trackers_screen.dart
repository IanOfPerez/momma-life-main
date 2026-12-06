import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';

/// Offline-first tracking widgets: kick counter and contraction timer.
/// Sessions are kept in memory (device-local) so they work without a signal.
class TrackersScreen extends StatefulWidget {
  const TrackersScreen({super.key});

  @override
  State<TrackersScreen> createState() => _TrackersScreenState();
}

class _TrackersScreenState extends State<TrackersScreen> {
  // Kick counter session state.
  int _kickCount = 0;
  DateTime? _kickSessionStarted;
  Timer? _kickTicker;

  // Contraction timer state.
  bool _capturing = false;
  DateTime? _capStart;
  final List<({int seconds, DateTime at})> _contractions = [];
  Timer? _capTicker;
  Duration _elapsed = Duration.zero;

  @override
  void dispose() {
    _kickTicker?.cancel();
    _capTicker?.cancel();
    super.dispose();
  }

  void _startKickSession() {
    setState(() {
      _kickCount = 0;
      _kickSessionStarted = DateTime.now();
    });
    _kickTicker?.cancel();
    _kickTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _endKickSession() {
    setState(() => _kickSessionStarted = null);
    _kickTicker?.cancel();
  }

  void _toggleCapture() {
    if (_capturing) {
      // Stop the current contraction and record it.
      final duration = _elapsed.inSeconds;
      setState(() {
        _capturing = false;
        _capStart = null;
        _elapsed = Duration.zero;
        if (duration > 0) {
          _contractions.insert(0, (seconds: duration, at: DateTime.now()));
        }
      });
      _capTicker?.cancel();
    } else {
      setState(() {
        _capturing = true;
        _capStart = DateTime.now();
        _elapsed = Duration.zero;
      });
      _capTicker?.cancel();
      _capTicker = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return;
        setState(() => _elapsed = DateTime.now().difference(_capStart!));
      });
    }
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${d.inHours.toString().padLeft(2, '0')}:$m:$s';
  }

  String _sessionTime() {
    final start = _kickSessionStarted;
    if (start == null) return '00:00';
    return _fmt(DateTime.now().difference(start));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Trackers',
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.warmBrown,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildKickCounter(),
            const SizedBox(height: 16),
            _buildContractionTimer(),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _buildKickCounter() {
    final active = _kickSessionStarted != null;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kick Counter',
            style: AppTextStyles.body(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            active
                ? 'Session time: ${_sessionTime()}'
                : 'Count your baby’s movements using the button below.',
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                Text(
                  '$_kickCount',
                  style: GoogleFonts.inter(
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    color: AppColors.warmBrown,
                  ),
                ),
                Text(
                  'kicks',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: active ? _endKickSession : _startKickSession,
                  icon: Icon(active
                      ? Icons.stop_circle_outlined
                      : Icons.play_circle_outline),
                  label: Text(active ? 'End Session' : 'New Session'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: active
                      ? () => setState(() => _kickCount++)
                      : _startKickSession,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Count Kick'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Most pregnancies: 10 kicks within 2 hours. Talk to your care team if you notice fewer movements.',
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildContractionTimer() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Contraction Timer',
            style: AppTextStyles.body(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            'Tap start when a contraction begins and stop when it ends.',
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              _capturing ? _fmt(_elapsed) : _fmt(Duration.zero),
              style: GoogleFonts.inter(
                fontSize: 48,
                fontWeight: FontWeight.w800,
                color: _capturing ? AppColors.coral : AppColors.warmBrown,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              _capturing ? 'Capturing…' : 'Ready',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: _capturing ? AppColors.coral : AppColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _toggleCapture,
              icon: Icon(
                  _capturing ? Icons.stop_circle_outlined : Icons.play_circle_outline),
              label: Text(_capturing ? 'Stop' : 'Start'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _capturing ? AppColors.warmBrown : AppColors.coral,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (_contractions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Recorded (${_contractions.length})',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            ..._contractions.take(8).map((c) {
              final d = Duration(seconds: c.seconds);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${c.at.month}/${c.at.day} ${_clock(c.at)}',
                      style: GoogleFonts.inter(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    Text(
                      _fmt(d),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.warmBrown,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  String _clock(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}