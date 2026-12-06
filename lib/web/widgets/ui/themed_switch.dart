import 'package:flutter/material.dart';
import 'package:mommolife/core/theme/admin_colors.dart';

/// A small themed on/off toggle that replaces Material's [Switch].
///
/// Material's [Switch] is a known trigger of a Flutter framework assertion on
/// web/desktop: `mouse_tracker.dart: _debugDuringDeviceUpdate` fails when the
/// switch's internal mouse tracking races with the widget tree being rebuilt
/// while a pointer event is in flight. This [GestureDetector]-based toggle
/// registers no mouse annotations, so it sidesteps that framework bug while
/// keeping the same interaction and the app's color theme.
class ThemedSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final double trackWidth;
  final double trackHeight;
  final String? semanticsLabel;

  const ThemedSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AdminColors.primary,
    this.trackWidth = 40,
    this.trackHeight = 22,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final knobSize = trackHeight - 4;
    return Semantics(
      label: semanticsLabel,
      toggled: value,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: trackWidth,
          height: trackHeight,
          padding: EdgeInsets.all((trackHeight - knobSize) / 2),
          decoration: BoxDecoration(
            color: value ? activeColor : AdminColors.border,
            borderRadius: BorderRadius.circular(trackHeight / 2),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: knobSize,
              height: knobSize,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x33000000), blurRadius: 2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}