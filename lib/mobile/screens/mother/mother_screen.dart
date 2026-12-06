import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/services/risk_assessment_service.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';
import 'package:mommolife/domain/entities/vital_log.dart';
import 'package:mommolife/mobile/screens/health/health_dashboard_screen.dart';

class MotherScreen extends ConsumerStatefulWidget {
  const MotherScreen({super.key});

  @override
  ConsumerState<MotherScreen> createState() => _MotherScreenState();
}

class _MotherScreenState extends ConsumerState<MotherScreen> {
  final _sysCtrl = TextEditingController(text: '120');
  final _diaCtrl = TextEditingController(text: '80');
  final _bsCtrl = TextEditingController(text: '95');
  final _tempCtrl = TextEditingController(text: '98.6');
  final _weightCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _hrCtrl = TextEditingController();
  int selectedMood = 2;
  bool _saving = false;

  static const _moods = [
    ('Happy', Icons.sentiment_very_satisfied),
    ('Calm', Icons.sentiment_satisfied),
    ('Okay', Icons.sentiment_neutral),
    ('Anxious', Icons.sentiment_dissatisfied),
    ('Sad', Icons.sentiment_dissatisfied),
  ];

  @override
  void dispose() {
    _sysCtrl.dispose();
    _diaCtrl.dispose();
    _bsCtrl.dispose();
    _tempCtrl.dispose();
    _weightCtrl.dispose();
    _ageCtrl.dispose();
    _hrCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveLog() async {
    final sys = int.tryParse(_sysCtrl.text.trim());
    final dia = int.tryParse(_diaCtrl.text.trim());
    final bs = int.tryParse(_bsCtrl.text.trim());
    final temp = double.tryParse(_tempCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim());
    final age = int.tryParse(_ageCtrl.text.trim());
    final heartRate = int.tryParse(_hrCtrl.text.trim());

    if (sys == null ||
        dia == null ||
        bs == null ||
        temp == null ||
        age == null ||
        heartRate == null) {
      _showMessage(
          'Please complete all readings, including age and heart rate.');
      return;
    }
    if (age < 10 || age > 60) {
      _showMessage('Age must be between 10 and 60.');
      return;
    }
    if (heartRate < 30 || heartRate > 220) {
      _showMessage('Heart rate must be between 30 and 220 bpm.');
      return;
    }
    if (sys < 60 || sys > 250 || dia < 30 || dia > 150) {
      _showMessage('Blood pressure is outside the accepted range.');
      return;
    }
    if (bs < 0 || bs > 600) {
      _showMessage('Blood sugar must be between 0 and 600 mg/dL.');
      return;
    }
    if (temp < 80 || temp > 125) {
      _showMessage('Body temperature must be between 80 and 125 °F.');
      return;
    }

    setState(() => _saving = true);
    final base = VitalLog(
      id: 'v-${DateTime.now().millisecondsSinceEpoch}',
      age: age,
      bpSystolic: sys,
      bpDiastolic: dia,
      bloodSugar: bs,
      bodyTemp: temp,
      heartRate: heartRate,
      weightKg: weight,
      mood: _moods[selectedMood].$1,
      loggedAt: DateTime.now(),
      loggedFrom: 'mobile',
    );
    final prediction = await ref.read(predictionServiceProvider).assess(base);
    final log = base.copyWith(prediction: prediction);

    try {
      await ref
          .read(vitalsRepositoryProvider)
          .saveVital(ref.read(mobilePatientIdProvider), log);
      if (!mounted) return;
      setState(() => _saving = false);
      final sourceNote =
          prediction.source == 'api' ? '' : ' (rules-based estimate)';
      _showMessage(
        'Saved! Predicted risk: ${RiskAssessmentService.riskLabel(log.riskLevel)} — ${prediction.recommendedAction}$sourceNote',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage(e is StateError
          ? e.message
          : 'Could not save your log. Please try again.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final patientId = ref.watch(mobilePatientIdProvider);
    final logsAsync = ref.watch(vitalsForPatientProvider(patientId));
    final logs = logsAsync.valueOrNull ?? const <VitalLog>[];
    final latest = logs.isEmpty ? null : logs.first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildHealthQuickActions(),
          const SizedBox(height: 12),
          _buildRiskBanner(latest),
          const SizedBox(height: 16),
          _buildVitalsForm(),
          const SizedBox(height: 16),
          _buildRecentLogs(logsAsync),
          const SizedBox(height: 16),
          _buildInsights(latest),
        ],
      ),
    );
  }

  Widget _buildHealthQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _quickAction(
            'Trends',
            Icons.insights,
            () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => const HealthDashboardScreen(),
            )),
          ),
        ),
      ],
    );
  }

  Widget _quickAction(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.warmBrown, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiskBanner(VitalLog? latest) {
    final risk = latest?.riskLevel ?? RiskLevel.low;
    final color = switch (risk) {
      RiskLevel.low => const Color(0xFF3E8E5A),
      RiskLevel.medium => const Color(0xFFB8860B),
      RiskLevel.high => const Color(0xFFB3261E),
    };
    final message = switch (risk) {
      RiskLevel.low => 'All indicators are within a healthy range.',
      RiskLevel.medium => 'Some readings need attention. Check again soon.',
      RiskLevel.high => 'Higher-risk readings detected. Contact your care team.',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        children: [
          Text(
            'Risk Level: ${RiskAssessmentService.riskLabel(risk)}',
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: color,
            ),
          ),
          if (latest != null && latest.prediction.probabilities.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              _probabilitySummary(latest.prediction),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
          if (latest != null && latest.prediction.labels.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _labelSummary(latest.prediction),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: color.withValues(alpha: 0.85),
              ),
            ),
          ],
          if (latest != null && latest.prediction.source == 'rules') ...[
            const SizedBox(height: 4),
            Text(
              'Rules-based estimate (model unavailable)',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 9,
                color: color.withValues(alpha: 0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _probabilitySummary(VitalPrediction prediction) {
    String pct(String key) =>
        '${((prediction.probabilities[key] ?? 0) * 100).round()}%';
    return 'Low ${pct('low')} · Moderate ${pct('medium')} · High ${pct('high')}';
  }

  String _labelSummary(VitalPrediction prediction) {
    const names = {
      'bloodPressure': 'BP',
      'bloodSugar': 'Sugar',
      'temperature': 'Temp',
      'heartRate': 'HR',
    };
    return prediction.labels.entries
        .map((e) => '${names[e.key] ?? e.key}: ${e.value}')
        .join(' · ');
  }

  Widget _buildVitalsForm() {
    return Container(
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
            'Log Your Vitals',
            style: AppTextStyles.body(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _vitalInput('Systolic', _sysCtrl),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: Text('/', textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _vitalInput('Diastolic', _diaCtrl),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _vitalInput('Blood Sugar (mg/dL)', _bsCtrl),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _vitalInput('Body Temp °F', _tempCtrl),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _vitalInput('Heart Rate (bpm)', _hrCtrl),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _vitalInput('Age (years)', _ageCtrl),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _vitalInput('Weight (kg)', _weightCtrl),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'How are you feeling?',
            style: AppTextStyles.body(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_moods.length, (i) {
              final isSelected = selectedMood == i;
              return GestureDetector(
                onTap: () => setState(() => selectedMood = i),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.warmBrown : AppColors.cream,
                        shape: BoxShape.circle,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: AppColors.warmBrown.withValues(alpha: 0.4),
                                  blurRadius: 6,
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        _moods[i].$2,
                        color: isSelected ? Colors.white : AppColors.warmBrown,
                        size: 24,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _moods[i].$1,
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        color: isSelected
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Center(
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _saveLog,
              icon: const Icon(Icons.check, size: 16),
              label: Text(
                _saving ? 'Saving…' : 'Save Log',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.coral,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
                elevation: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vitalInput(String label, TextEditingController controller) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          textAlign: TextAlign.center,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.inputBg,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.dustyRose),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.dustyRose),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.warmBrown),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentLogs(AsyncValue<List<VitalLog>> logsAsync) {
    final logs = logsAsync.valueOrNull ?? const <VitalLog>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text(
            logsAsync.isLoading ? 'Recent Logs' : 'Recent Logs (${logs.length})',
            style: AppTextStyles.body(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'No logs yet. Start logging your vitals above!',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          )
        else
          ...logs.take(4).map((log) {
            final color = switch (log.riskLevel) {
              RiskLevel.low => AppColors.textSecondary,
              RiskLevel.medium => const Color(0xFFB8860B),
              RiskLevel.high => const Color(0xFFB3261E),
            };
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _logEntry(log, color),
            );
          }),
      ],
    );
  }

  Widget _logEntry(VitalLog log, Color riskColor) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.blush,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.monitor_heart_outlined,
              color: riskColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              log.summary,
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            RiskAssessmentService.riskLabel(log.riskLevel),
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: riskColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsights(VitalLog? latest) {
    final hasInsight = latest != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1C5C5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'INSIGHTS & RECOMMENDATIONS',
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: const Color(0xFFA05252),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasInsight
                ? 'Latest prediction (${RiskAssessmentService.riskLabel(latest.riskLevel)}): ${latest.prediction.recommendedAction}'
                : 'Keep up the great work! Consistent logging helps us in tracking pregnancy health. Remember to stay hydrated and aim for 8 hours of restful sleep!',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: const Color(0xFF8C3D3D),
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}