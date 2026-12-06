import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/domain/entities/vital_log.dart';

/// Mobile dashboard with vitals trends (BP, weight) powered by fl_chart plus
/// the patient-reported symptom log — mirrors the admin Health Logs tab.
class HealthDashboardScreen extends ConsumerStatefulWidget {
  const HealthDashboardScreen({super.key});

  @override
  ConsumerState<HealthDashboardScreen> createState() =>
      _HealthDashboardScreenState();
}

class _HealthDashboardScreenState extends ConsumerState<HealthDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final patientId = ref.watch(mobilePatientIdProvider);
    final logsAsync = ref.watch(vitalsForPatientProvider(patientId));
    final symptomsAsync = ref.watch(symptomsForPatientProvider(patientId));
    final logs = logsAsync.valueOrNull ?? const <VitalLog>[];

    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Health Dashboard',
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
            if (logs.isEmpty)
              _emptyCard('No vitals logged yet. Head to the Mother tab to add your first log.')
            else ...[
              _buildBloodPressureCard(logs),
              const SizedBox(height: 12),
              _buildWeightCard(logs),
              const SizedBox(height: 12),
              _buildLatestReadings(logs.first),
            ],
            const SizedBox(height: 20),
            _buildSymptomLog(symptomsAsync),
          ],
        ),
      ),
    );
  }

  Widget _emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(fontSize: 13, color: AppColors.textMuted),
      ),
    );
  }

  Widget _chartCard(String title, Widget chart, String footnote) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(height: 160, child: chart),
          const SizedBox(height: 8),
          Text(
            footnote,
            style: GoogleFonts.inter(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // Latest-first collector — fl_chart plots oldest → newest left → right.
  List<VitalLog> _chronological(List<VitalLog> logs) =>
      logs.reversed.toList(growable: false);

  Widget _buildBloodPressureCard(List<VitalLog> logs) {
    final chron = _chronological(logs);
    final sys = <FlSpot>[];
    final dia = <FlSpot>[];
    for (var i = 0; i < chron.length; i++) {
      sys.add(FlSpot(i.toDouble(), chron[i].bpSystolic.toDouble()));
      dia.add(FlSpot(i.toDouble(), chron[i].bpDiastolic.toDouble()));
    }

    LineChartBarData lineOf(List<FlSpot> spots, Color color) => LineChartBarData(
          spots: spots,
          isCurved: true,
          color: color,
          barWidth: 3,
          dotData: const FlDotData(show: true),
        );

    return _chartCard(
      'Blood Pressure Trend (mmHg)',
      LineChart(
        LineChartData(
          minY: 60,
          maxY: 180,
          lineBarsData: [lineOf(sys, AppColors.primary), lineOf(dia, AppColors.dustyRose)],
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      chron.isEmpty ||
                              value.toInt() < 0 ||
                              value.toInt() >= chron.length
                          ? ''
                          : _shortDate(chron[value.toInt()].loggedAt),
                      style: const TextStyle(fontSize: 9, color: Colors.grey),
                    ),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
        ),
      ),
      'Systolic (top) / Diastolic (bottom)',
    );
  }

  Widget _buildWeightCard(List<VitalLog> logs) {
    final chron = _chronological(logs).where((l) => l.weightKg != null).toList();
    if (chron.isEmpty) {
      return _chartCard(
        'Weight Trend (kg)',
        const Center(
          child: Text('No weight logged yet', style: TextStyle(color: Colors.grey)),
        ),
        'Start recording your weight to see the trend.',
      );
    }
    final spots = <FlSpot>[
      for (var i = 0; i < chron.length; i++)
        FlSpot(i.toDouble(), chron[i].weightKg!.toDouble()),
    ];

    return _chartCard(
      'Weight Trend (kg)',
      LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: adminWarmGreen,
              barWidth: 3,
              dotData: const FlDotData(show: true),
            ),
          ],
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 30),
            ),
            bottomTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: const FlGridData(show: true, drawVerticalLine: false),
          borderData: FlBorderData(show: false),
        ),
      ),
      'Current: ${chron.last.weightKg!.toStringAsFixed(1)} kg',
    );
  }

  Widget _buildLatestReadings(VitalLog latest) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1C5C5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _reading('BP', '${latest.bpSystolic}/${latest.bpDiastolic}'),
          _reading('Glucose', '${latest.bloodSugar}'),
          _reading('Temp', '${latest.bodyTemp}°F'),
        ],
      ),
    );
  }

  Widget _reading(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: const Color(0xFFA05252)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF8C3D3D),
          ),
        ),
      ],
    );
  }

  Widget _buildSymptomLog(AsyncValue<List<SymptomEntry>> symptomsAsync) {
    final symptoms = symptomsAsync.valueOrNull ?? const <SymptomEntry>[];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Symptom Log (${symptoms.length})',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              TextButton.icon(
                onPressed: () => _showAddSymptomSheet(),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
              ),
            ],
          ),
          if (symptoms.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Nothing logged yet. Track symptoms so your care team sees the full picture.',
                style: GoogleFonts.inter(fontSize: 12, color: AppColors.textMuted),
              ),
            )
          else
            ...symptoms.take(6).map(
                  (s) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.medical_information_outlined,
                        color: AppColors.warmBrown),
                    title: Text(
                      s.symptom,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      '${_shortDate(s.loggedAt)} · ${s.severity.name}${s.note == null ? '' : ' — ${s.note}'}',
                      style: GoogleFonts.inter(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  void _showAddSymptomSheet() {
    final textCtrl = TextEditingController();
    var severity = SymptomSeverity.mild;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: StatefulBuilder(
          builder: (sheetContext, setSheetState) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log a symptom',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textCtrl,
                maxLines: null,
                decoration: InputDecoration(
                  hintText: 'e.g. Nausea, dizziness, swelling…',
                  hintStyle: GoogleFonts.inter(
                      fontSize: 13, color: AppColors.textHint),
                  filled: true,
                  fillColor: AppColors.inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: SymptomSeverity.values.map((s) {
                  final selected = severity == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.name,
                          style: GoogleFonts.inter(fontSize: 12)),
                      selected: selected,
                      onSelected: (_) => setSheetState(() => severity = s),
                      selectedColor: AppColors.warmBrown,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppColors.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final text = textCtrl.text.trim();
                    if (text.isEmpty) return;
                    Navigator.of(sheetContext).pop();
                    await ref.read(vitalsRepositoryProvider).saveSymptom(
                          ref.read(mobilePatientIdProvider),
                          SymptomEntry(
                            id: 's-${DateTime.now().millisecondsSinceEpoch}',
                            symptom: text,
                            severity: severity,
                            loggedAt: DateTime.now(),
                          ),
                        );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortDate(DateTime dt) =>
      '${dt.month}/${dt.day} ${_timeOf(dt)}';

  String _timeOf(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }

  static const adminWarmGreen = Color(0xFF4CAF50);
}