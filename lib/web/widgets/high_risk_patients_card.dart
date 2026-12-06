import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/admin_colors.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/domain/repositories/vitals_repository.dart';

/// Shared Moderate/High-risk list for the admin and midwife dashboards.
///
/// Reads the current pregnancy's mirrored [riskLevel] through
/// [highRiskPatientsProvider], then shows the patient's name and latest BP.
class HighRiskPatientsCard extends ConsumerWidget {
  final int maxItems;

  const HighRiskPatientsCard({super.key, this.maxItems = 4});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientsAsync = ref.watch(highRiskPatientsProvider);
    final patients = patientsAsync.valueOrNull ?? const <HighRiskPatient>[];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AdminColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'High-Risk Patients',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A2D2D),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE4E6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${patients.length} flagged',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFBE123C),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Patients whose latest assessment is Moderate or High.',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          if (patientsAsync.isLoading && patients.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else if (patientsAsync.hasError && patients.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: const Text(
                'Could not load the high-risk list. Check the Firestore rule and index.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            )
          else if (patients.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminColors.cardBorder),
              ),
              child: const Text(
                'No flagged patients at the moment.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            )
          else
            ...patients.take(maxItems).map((p) => _row(context, p)),
          if (patients.length > maxItems)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.go('/admin/patients'),
                child: Text('View all ${patients.length}'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, HighRiskPatient p) {
    final hasBp = p.latestLog.bpSystolic != 0 || p.latestLog.bpDiastolic != 0;
    final reading = hasBp
        ? 'BP ${p.latestLog.bpSystolic}/${p.latestLog.bpDiastolic}'
        : 'No reading yet';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => context.go('/admin/patients/${p.patientId}'),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AdminColors.pageBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AdminColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: p.riskLevel == RiskLevel.high
                      ? const Color(0xFFFFE4E6)
                      : const Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: p.riskLevel == RiskLevel.high
                      ? const Color(0xFFBE123C)
                      : const Color(0xFFB45309),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4A3333),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$reading · ${_relativeDate(p.latestLog.loggedAt)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _riskPill(p.riskLevel),
            ],
          ),
        ),
      ),
    );
  }

  String _relativeDate(DateTime date) {
    final days = DateTime.now().difference(date).inDays;
    if (days <= 0) return 'today';
    if (days == 1) return '1 day ago';
    return '$days days ago';
  }

  Widget _riskPill(RiskLevel level) {
    final (bg, fg, text) = switch (level) {
      RiskLevel.low => (const Color(0xFFD1FAE5), const Color(0xFF047857), 'Low'),
      RiskLevel.medium =>
        (const Color(0xFFFEF3C7), const Color(0xFFB45309), 'Moderate'),
      RiskLevel.high =>
        (const Color(0xFFFFE4E6), const Color(0xFFBE123C), 'High'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
