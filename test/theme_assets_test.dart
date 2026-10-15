import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ioternak_app/core/constants/app_colors.dart';

void main() {
  test('AppColors contains warmCream and forestGreen design tokens', () {
    expect(AppColors.warmCream, const Color(0xFFFBF9F4));
    expect(AppColors.forestGreen, const Color(0xFF1C4E3D));
    expect(AppColors.cardBorder, const Color(0xFFE2E8F0));
  });
}
