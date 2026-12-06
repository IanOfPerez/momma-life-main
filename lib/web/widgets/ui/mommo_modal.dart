import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/admin_colors.dart';

/// A general-purpose modal sheet for the web admin that sizes to its content.
///
/// Use [MommoModal.show] to display it. The modal wraps its content
/// responsively — growing with content up to 85% of screen height,
/// then scrolling if needed.
class MommoModal extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget>? actions;
  final bool readOnly;

  const MommoModal({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.readOnly = false,
  });

  /// Shows the modal as a bottom sheet that sizes to content.
  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    List<Widget>? actions,
    bool readOnly = false,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: Colors.transparent,
      builder: (_) => MommoModal(
        title: title,
        actions: actions,
        readOnly: readOnly,
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Align(
      alignment: Alignment.center,
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(context),
                const Divider(height: 1, color: AdminColors.divider),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: child,
                  ),
                ),
                if (actions != null && actions!.isNotEmpty) ...[
                  const Divider(height: 1, color: AdminColors.divider),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(children: actions!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.fredoka(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AdminColors.textPrimary,
              ),
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AdminColors.pageBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.close, size: 18, color: AdminColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
