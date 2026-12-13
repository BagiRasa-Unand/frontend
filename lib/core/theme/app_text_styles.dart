import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';




abstract class AppTextStyles {
  
  static TextStyle get largeTitle => GoogleFonts.nunitoSans(
    fontSize: 30,
    height: 36 / 30,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get sectionTitle => GoogleFonts.nunitoSans(
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get heroTitle => GoogleFonts.nunitoSans(
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get modalTitle => GoogleFonts.nunitoSans(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get heading => GoogleFonts.nunitoSans(
    fontSize: 18,
    height: 24 / 18,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get body => GoogleFonts.nunitoSans(
    fontSize: 14,
    height: 23 / 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get caption => GoogleFonts.nunitoSans(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  
  static TextStyle get badge => GoogleFonts.nunitoSans(
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.22,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get button => GoogleFonts.nunitoSans(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.28,
    color: AppColors.surface,
  );

  
  static TextStyle get overline =>
      GoogleFonts.nunitoSans(
        fontSize: 11,
        height: 11 / 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.55,
        color: AppColors.textSecondary,
      ).copyWith(
        
        
      );

  
  static TextStyle get chip => GoogleFonts.nunitoSans(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get cardTitle => GoogleFonts.nunitoSans(
    fontSize: 14,
    height: 18 / 14,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
  );

  
  static TextStyle get cardSubtitle => GoogleFonts.nunitoSans(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  
  static TextStyle get countdownTimer => GoogleFonts.nunitoSans(
    fontSize: 44,
    height: 55 / 44,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.1,
  );

  
  static TextStyle get voucherCode => GoogleFonts.nunitoSans(
    fontSize: 20,
    height: 28 / 20,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.0,
    color: AppColors.primaryDeep,
  );

  
  static TextStyle get timerSubtitle => GoogleFonts.nunitoSans(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.6,
    color: AppColors.textSecondary,
  );

  
  static TextStyle get stepperNumber => GoogleFonts.nunitoSans(
    fontSize: 32,
    height: 1.0,
    fontWeight: FontWeight.w800,
    color: AppColors.textPrimary,
  );
}
