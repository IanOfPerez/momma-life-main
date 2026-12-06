import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mommolife/core/theme/admin_colors.dart';

class AdminTextStyles {
  AdminTextStyles._();

  static TextStyle fredoka({double size = 20, FontWeight weight = FontWeight.w600, Color color = AdminColors.textPrimary}) {
    return GoogleFonts.fredoka(fontSize: size, fontWeight: weight, color: color);
  }

  static TextStyle nunito({double size = 14, FontWeight weight = FontWeight.normal, Color color = AdminColors.textSecondary}) {
    return GoogleFonts.nunito(fontSize: size, fontWeight: weight, color: color);
  }

  static TextStyle heading1 = fredoka(size: 24, weight: FontWeight.w600);
  static TextStyle heading2 = fredoka(size: 20, weight: FontWeight.w600);
  static TextStyle heading3 = fredoka(size: 16, weight: FontWeight.w600);
  static TextStyle body = nunito(size: 14);
  static TextStyle bodySmall = nunito(size: 12);
  static TextStyle label = nunito(size: 12, weight: FontWeight.w600);
  static TextStyle stat = fredoka(size: 28, weight: FontWeight.w700);
}
