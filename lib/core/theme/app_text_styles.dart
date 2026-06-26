import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  // Playfair Display - for titles and headings
  static TextStyle get playfairDisplay => GoogleFonts.playfairDisplay(
        color: AppColors.text,
      );

  static TextStyle get brandTitle => playfairDisplay.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      );

  static TextStyle get pageTitle => playfairDisplay.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.bold,
      );

  static TextStyle get sectionTitle => playfairDisplay.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
      );

  // Nunito - for body text and UI elements
  static TextStyle get nunito => GoogleFonts.nunito(
        color: AppColors.text,
      );

  static TextStyle get bodyLarge => nunito.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.normal,
      );

  static TextStyle get bodyMedium => nunito.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.normal,
      );

  static TextStyle get bodySmall => nunito.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.normal,
      );

  static TextStyle get labelLarge => nunito.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      );

  static TextStyle get labelMedium => nunito.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get labelSmall => nunito.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
      );

  static TextStyle get button => nunito.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      );

  static TextStyle get input => nunito.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.normal,
      );

  static TextStyle get inputHint => nunito.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.normal,
        color: AppColors.text.withValues(alpha: 0.5),
      );

  static TextStyle get subtitle => nunito.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.text.withValues(alpha: 0.7),
      );

  static TextStyle get link => nunito.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.accent,
      );
}
