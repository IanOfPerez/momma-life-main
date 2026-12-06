import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/core/theme/app_text_styles.dart';
import 'package:mommolife/domain/entities/app_user.dart';
import 'package:mommolife/domain/entities/appointment.dart';
import 'package:mommolife/domain/entities/patient.dart';
import 'package:mommolife/domain/entities/pregnancy.dart';
import 'package:mommolife/domain/entities/symptom_entry.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';
import 'package:mommolife/mobile/widgets/section_header.dart';
import 'package:mommolife/mobile/screens/notifications/notification_screen.dart';
import 'package:mommolife/mobile/screens/profile/profile_screen.dart';


class HomeScreen extends ConsumerStatefulWidget {
  final VoidCallback? onGoToAppointments;

  const HomeScreen({super.key, this.onGoToAppointments});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int selectedMood = 0;
  bool _showMoodCard = true;
  final _moodNoteController = TextEditingController();
  final moods = [
    ('😊', 'Happy'),
    ('😌', 'Calm'),
    ('😐', 'Okay'),
    ('😟', 'Anxious'),
    ('😫', 'Sad'),
  ];

  @override
  void dispose() {
    _moodNoteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider).valueOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(currentUser),
          const SizedBox(height: 16),
          if (_showMoodCard)
            _buildMoodTracker()
          else
            _buildMoodRestoreButton(),
          const SizedBox(height: 16),
          _buildAppointments(),
          const SizedBox(height: 16),
          _buildMyHealth(),
        ],
      ),
    );
  }

  Widget _buildHeader(AppUser? currentUser) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Center(
              child: Text(
                _getInitials(currentUser?.name ?? 'IM'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hi, Momma!',
              style: TextStyle(
                fontSize: 10,
                color: AppColors.primary,
                height: 1.2,
              ),
            ),
            Text(
              currentUser?.name.isNotEmpty == true ? currentUser!.name : 'Ianne Mae',
              style: AppTextStyles.body(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const Spacer(),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationScreen()),
            );
          },
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.notifications_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
       
      ],
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : 'IM';
  }

  Widget _buildMoodTracker() {
    final patientId = ref.watch(mobilePatientIdProvider);
    final journalsAsync = ref.watch(journalsForPatientProvider(patientId));
    final lastEntry = journalsAsync.valueOrNull?.isNotEmpty == true
        ? journalsAsync.valueOrNull!.first
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
          ),
        ],
        border: Border.all(
          color: AppColors.blush.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  lastEntry != null
                      ? 'Last check-in: ${lastEntry.mood}'
                      : 'How are you feeling today, Momma?',
                  style: AppTextStyles.body(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _showMoodCard = false),
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.blush.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(moods.length, (i) {
              final isSelected = selectedMood == i;
              return GestureDetector(
                onTap: () => setState(() => selectedMood = i),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.blush
                            : Colors.grey[50],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFE37A6A)
                              : Colors.grey[200]!,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          moods[i].$1,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      moods[i].$2,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _moodNoteController,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
            decoration: InputDecoration(
              hintText: 'Any thoughts or notes?',
              hintStyle: const TextStyle(
                fontSize: 12,
                color: Color(0xFFC49B93),
              ),
              filled: true,
              fillColor: AppColors.cardBg,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 10,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(50),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _saveMood(patientId),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE58E80),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
                elevation: 1,
              ),
              child: Text(
                'Log Mood',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveMood(String patientId) async {
    final moodName = moods[selectedMood].$1;
    final note = _moodNoteController.text.trim();

    // Compute trimester term from pregnancy data.
    final pregnancy = ref.read(currentPregnancyProvider).valueOrNull;
    String term = 'Not set';
    if (pregnancy?.startDate != null) {
      final weeks = DateTime.now().difference(pregnancy!.startDate!).inDays ~/ 7;
      final days = DateTime.now().difference(pregnancy.startDate!).inDays % 7;
      final trimester = weeks < 13 ? 1 : weeks < 27 ? 2 : 3;
      term = 'Trimester $trimester: ${weeks}w ${days}d';
    }

    final entry = JournalEntry(
      id: 'journal-${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      mood: moodName,
      term: term,
      note: note,
    );
    await ref.read(vitalsRepositoryProvider).saveJournal(patientId, entry);
    _moodNoteController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mood logged: $moodName')),
    );
  }

  Widget _buildMoodRestoreButton() {
    return GestureDetector(
      onTap: () => setState(() => _showMoodCard = true),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.blush.withValues(alpha: 0.7)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.emoji_emotions_outlined, color: AppColors.primary, size: 18),
            const SizedBox(width: 8),
            Text(
              'How are you feeling today?',
              style: AppTextStyles.body(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down, color: AppColors.primary, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointments() {
    final patientId = ref.watch(mobilePatientIdProvider);
    final apptsAsync = ref.watch(patientAppointmentsProvider(patientId));
    final appointments = apptsAsync.valueOrNull ?? const <Appointment>[];
    final upcoming = appointments.where((a) => a.isUpcoming).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final nextAppt = upcoming.isNotEmpty ? upcoming.first : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Appointments',
          actionText: 'Show all →',
          onAction: widget.onGoToAppointments,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.blush.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            children: [
              Text(
                DateFormat('MMMM yyyy').format(_homeVisibleMonth),
                style: AppTextStyles.body(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['S', 'M', 'T', 'W', 'T', 'F', 'S']
                    .map((d) => Text(
                          d,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 6),
              _buildHomeCalendar(appointments),
              const Divider(color: AppColors.blush),
              const SizedBox(height: 4),
              if (nextAppt != null) ...[
                Text(
                  'Next appointment in',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  _daysUntil(nextAppt.startAt),
                  style: AppTextStyles.body(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${DateFormat('EEE, MMM d').format(nextAppt.startAt)} • ${DateFormat('hh:mm a').format(nextAppt.startAt)}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ] else ...[
                Text(
                  appointments.isEmpty
                      ? 'No appointments yet'
                      : 'No upcoming appointments',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              GestureDetector(
                onTap: widget.onGoToAppointments,
                child: Text(
                  'View appointment details',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: AppColors.primary,
                    decoration: TextDecoration.underline,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static final _homeVisibleMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  Widget _buildHomeCalendar(List<Appointment> appointments) {
    final year = _homeVisibleMonth.year;
    final month = _homeVisibleMonth.month;
    final monthDays = DateTime(year, month + 1, 0).day;
    final firstWeekday = DateTime(year, month, 1).weekday;
    final leading = firstWeekday % 7;
    final apptDays = appointments
        .where((a) => a.startAt.year == year && a.startAt.month == month)
        .map((a) => a.startAt.day)
        .toSet();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      itemCount: leading + monthDays,
      itemBuilder: (context, index) {
        final day = index < leading ? null : index - leading + 1;
        if (day == null) return const SizedBox.shrink();
        final now = DateTime.now();
        final isToday = day == now.day && month == now.month && year == now.year;
        final hasAppt = apptDays.contains(day);
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: isToday
                    ? BoxDecoration(
                        color: const Color(0xFFFCE3DC),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.accent),
                      )
                    : null,
                child: Center(
                  child: Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          isToday ? FontWeight.bold : FontWeight.normal,
                      color: isToday
                          ? AppColors.primary
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (hasAppt)
                Container(
                  width: 4,
                  height: 4,
                  decoration: const BoxDecoration(
                    color: AppColors.coral,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  String _daysUntil(DateTime target) {
    final diff = target.difference(DateTime.now());
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    if (days > 0) return '$days Day(s)';
    if (hours > 0) return '$hours Hour(s)';
    return 'Today';
  }

  Widget _buildMyHealth() {
    final patientId = ref.watch(mobilePatientIdProvider);
    final pregnancyAsync = ref.watch(currentPregnancyProvider);
    final pregnancy = pregnancyAsync.valueOrNull;
    final symptomsAsync = ref.watch(symptomsForPatientProvider(patientId));
    final symptoms = symptomsAsync.valueOrNull ?? const <SymptomEntry>[];

    if (pregnancyAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (pregnancy == null) {
      return _buildOnboardingCard();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'My Health'),
        const SizedBox(height: 10),
        _buildPregnancyCard(pregnancy),
        const SizedBox(height: 10),
        _buildSymptomsCard(patientId, symptoms),
      ],
    );
  }

  Widget _buildOnboardingCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'My Health'),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.blush.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              Icon(
                Icons.pregnant_woman_outlined,
                size: 48,
                color: AppColors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                'Track Your Pregnancy',
                style: AppTextStyles.body(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Enter your pregnancy details to see your trimester, progress, and estimated delivery date.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _showAddPregnancySheet(),
                icon: const Icon(Icons.add, size: 16),
                label: Text(
                  'Add Pregnancy Info',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50),
                  ),
                  elevation: 2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPregnancyCard(Pregnancy pregnancy) {
    final now = DateTime.now();
    final startDate = pregnancy.startDate;
    final edd = pregnancy.edd;

    int weeks = 0;
    int days = 0;
    double progress = 0;
    int daysLeft = 0;
    String trimester = '';
    String eddText = 'Not set';

    if (edd != null) {
      daysLeft = edd.difference(now).inDays;
      if (daysLeft < 0) daysLeft = 0;
      eddText = DateFormat('MMMM d, yyyy').format(edd);
    }

    if (startDate != null) {
      final elapsed = now.difference(startDate).inDays;
      weeks = elapsed ~/ 7;
      days = elapsed % 7;
      progress = (elapsed / 280).clamp(0.0, 1.0);
      if (weeks < 13) {
        trimester = 'Trimester 1';
      } else if (weeks < 27) {
        trimester = 'Trimester 2';
      } else {
        trimester = 'Trimester 3';
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.blush.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'My Pregnancy Term:',
                style: AppTextStyles.body(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textMuted),
                onSelected: (value) {
                  if (value == 'edit') _showEditPregnancySheet(pregnancy);
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 16),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (startDate != null)
            Text(
              '$trimester: $weeks weeks, $days days',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.primary,
              ),
              textAlign: TextAlign.center,
            )
          else
            Text(
              'No start date set',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation(
                Color(0xFFA8584B),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$daysLeft Day(s) left',
            style: AppTextStyles.body(
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            'Estimated date of Delivery:',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            eddText,
            style: AppTextStyles.body(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSymptomsCard(String patientId, List<SymptomEntry> symptoms) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.blush.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Symptoms (${symptoms.length})',
                style: AppTextStyles.body(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              GestureDetector(
                onTap: () => _showAddSymptomSheet(patientId),
                child: Row(
                  children: [
                    Icon(Icons.add, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      'Add',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (symptoms.isEmpty)
            Text(
              'No symptoms logged yet. Tap "Add" to record how you\'re feeling.',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            )
          else
            ...symptoms.take(3).map((s) {
              final severityColor = switch (s.severity) {
                SymptomSeverity.mild => const Color(0xFFD1FAE5),
                SymptomSeverity.moderate => const Color(0xFFFEF3C7),
                SymptomSeverity.severe => const Color(0xFFFFE4E6),
              };
              final severityBg = switch (s.severity) {
                SymptomSeverity.mild => const Color(0xFF047857),
                SymptomSeverity.moderate => const Color(0xFFB45309),
                SymptomSeverity.severe => const Color(0xFFBE123C),
              };
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.symptom,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: severityColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        s.severity.name,
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: severityBg,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  void _showAddPregnancySheet() {
    final lmpController = TextEditingController();
    DateTime? selectedLmp;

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
                'Pregnancy Information',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter your last menstrual period (LMP) to calculate your due date.',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: sheetContext,
                    initialDate: DateTime.now().subtract(const Duration(days: 140)),
                    firstDate: DateTime.now().subtract(const Duration(days: 300)),
                    lastDate: DateTime.now(),
                    helpText: 'Select Last Menstrual Period',
                  );
                  if (picked != null) {
                    setSheetState(() {
                      selectedLmp = picked;
                      lmpController.text = DateFormat('MMM d, yyyy').format(picked);
                    });
                  }
                },
                child: AbsorbPointer(
                  child: TextField(
                    controller: lmpController,
                    decoration: InputDecoration(
                      labelText: 'Last Menstrual Period (LMP)',
                      hintText: 'Tap to select date',
                      suffixIcon: const Icon(Icons.calendar_today, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedLmp == null
                      ? null
                      : () async {
                          final patientId = ref.read(mobilePatientIdProvider);
                          final edd = selectedLmp!.add(const Duration(days: 280));
                          final pregnancy = Pregnancy(
                            id: 'preg-${DateTime.now().millisecondsSinceEpoch}',
                            patientId: patientId,
                            number: 1,
                            startDate: selectedLmp,
                            edd: edd,
                            isCurrent: true,
                          );
                          await ref.read(usersDataSourceProvider).savePregnancy(patientId, pregnancy);
                          await ref.read(usersDataSourceProvider).savePatient(
                            Patient(
                              id: patientId,
                              name: ref.read(currentUserProvider).valueOrNull?.name ?? '',
                              currentPregnancyId: pregnancy.id,
                              edd: edd,
                            ),
                          );
                          if (!sheetContext.mounted) return;
                          Navigator.pop(sheetContext);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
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

  void _showEditPregnancySheet(Pregnancy pregnancy) {
    final lmpController = TextEditingController(
      text: pregnancy.startDate != null
          ? DateFormat('MMM d, yyyy').format(pregnancy.startDate!)
          : '',
    );
    DateTime? selectedLmp = pregnancy.startDate;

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
                'Edit Pregnancy Information',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: sheetContext,
                    initialDate: selectedLmp ?? DateTime.now().subtract(const Duration(days: 140)),
                    firstDate: DateTime.now().subtract(const Duration(days: 300)),
                    lastDate: DateTime.now(),
                    helpText: 'Select Last Menstrual Period',
                  );
                  if (picked != null) {
                    setSheetState(() {
                      selectedLmp = picked;
                      lmpController.text = DateFormat('MMM d, yyyy').format(picked);
                    });
                  }
                },
                child: AbsorbPointer(
                  child: TextField(
                    controller: lmpController,
                    decoration: InputDecoration(
                      labelText: 'Last Menstrual Period (LMP)',
                      hintText: 'Tap to select date',
                      suffixIcon: const Icon(Icons.calendar_today, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedLmp == null
                      ? null
                      : () async {
                          final patientId = ref.read(mobilePatientIdProvider);
                          final edd = selectedLmp!.add(const Duration(days: 280));
                          final updated = pregnancy.copyWith(
                            startDate: selectedLmp,
                            edd: edd,
                          );
                          await ref.read(usersDataSourceProvider).updatePregnancy(patientId, updated);
                          await ref.read(usersDataSourceProvider).savePatient(
                            Patient(
                              id: patientId,
                              name: ref.read(currentUserProvider).valueOrNull?.name ?? '',
                              currentPregnancyId: pregnancy.id,
                              edd: edd,
                            ),
                          );
                          if (!sheetContext.mounted) return;
                          Navigator.pop(sheetContext);
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.coral,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  child: const Text('Update'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddSymptomSheet(String patientId) {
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
                  hintText: 'e.g. Nausea, dizziness, swelling...',
                  hintStyle: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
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
                          patientId,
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
}