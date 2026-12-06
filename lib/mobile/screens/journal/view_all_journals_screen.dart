import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/di/providers.dart';
import 'package:mommolife/core/theme/app_colors.dart';
import 'package:mommolife/mobile/models/journal_entry.dart';
import 'package:mommolife/mobile/widgets/journal_entry_card.dart';
import 'package:mommolife/mobile/screens/journal/add_journal_sheet.dart';

class ViewAllJournalsScreen extends ConsumerStatefulWidget {
  const ViewAllJournalsScreen({super.key});

  @override
  ConsumerState<ViewAllJournalsScreen> createState() =>
      _ViewAllJournalsScreenState();
}

class _ViewAllJournalsScreenState extends ConsumerState<ViewAllJournalsScreen> {
  String _filterMood = 'All';

  @override
  Widget build(BuildContext context) {
    final patientId = ref.watch(mobilePatientIdProvider);
    final journalsAsync = ref.watch(journalsForPatientProvider(patientId));
    final allEntries = journalsAsync.valueOrNull ?? const <JournalEntry>[];
    final filtered = _filterMood == 'All'
        ? allEntries
        : allEntries.where((e) => e.mood == _filterMood).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F7),
      appBar: AppBar(
        backgroundColor: AppColors.warmBrown,
        title: Row(
          children: [
            const Icon(Icons.auto_stories, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              "Momma's Feeling Journal Log",
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          _buildFilterPills(),
          Expanded(
            child: filtered.isEmpty
                ? _buildEmpty()
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (_, i) => JournalEntryCard(
                      entry: filtered[i],
                      compact: false,
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _addEntry,
            icon: const Icon(Icons.add, size: 16),
            label: Text(
              'Add New Journal Entry',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPills() {
    final filters = ['All', ...JournalData.allMoods];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((mood) {
            final isActive = _filterMood == mood;
            final label = mood == 'All'
                ? 'All Entries'
                : '${JournalData.emojiFor(mood)} $mood';
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _filterMood = mood),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: isActive
                        ? AppColors.primary
                        : const Color(0xFFF5F5F5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isActive
                          ? AppColors.primary
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isActive ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                color: Color(0xFFF5F5F5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.folder_open,
                  color: AppColors.textMuted, size: 24),
            ),
            const SizedBox(height: 12),
            Text(
              'No journal entries found for "$_filterMood".',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addEntry() {
    AddJournalSheet.show(context, onSaved: (_) {});
  }
}
