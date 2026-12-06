import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';

class AddJournalSheet extends ConsumerStatefulWidget {
  final ValueChanged<JournalEntry>? onSaved;

  const AddJournalSheet({super.key, this.onSaved});

  static void show(BuildContext context, {ValueChanged<JournalEntry>? onSaved}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddJournalSheet(onSaved: onSaved),
    );
  }

  @override
  ConsumerState<AddJournalSheet> createState() => _AddJournalSheetState();
}

class _AddJournalSheetState extends ConsumerState<AddJournalSheet> {
  String _selectedMood = 'Happy';
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.dustyRose,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Daily Check-in',
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'How are you feeling today, Momma?',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: JournalData.allMoods.map((mood) {
              final isSelected = _selectedMood == mood;
              return GestureDetector(
                onTap: () => setState(() => _selectedMood = mood),
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.blush : Colors.grey[50],
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : Colors.grey[200]!,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          JournalData.emojiFor(mood),
                          style: const TextStyle(fontSize: 22),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mood,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Your Thoughts & Reflections',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _noteController,
            maxLines: 3,
            style: GoogleFonts.inter(fontSize: 12, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Write a few words about how you or baby are feeling...',
              hintStyle: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: const Color(0xFFFFF9F7),
              contentPadding: const EdgeInsets.all(12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.blush),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.blush),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: Text(
                'Log Mood & Save Journal',
                style: GoogleFonts.inter(
                  fontSize: 13,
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

  Future<void> _save() async {
    final note = _noteController.text.trim();
    if (note.isEmpty) return;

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
      mood: _selectedMood,
      term: term,
      note: note,
    );

    final patientId = ref.read(mobilePatientIdProvider);
    await ref.read(vitalsRepositoryProvider).saveJournal(patientId, entry);
    widget.onSaved?.call(entry);
    if (mounted) Navigator.of(context).pop();
  }
}
