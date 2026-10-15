import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/widgets/guide_popup_card.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// SPOTLIGHT DIM PAINTER
/// Menggelapkan seluruh layar KECUALI bagian yang dikenalkan yang menjadi lubang/cutout
/// transparan bersih tanpa outline dan tanpa glow hijau.
/// ─────────────────────────────────────────────────────────────────────────────
class _SpotlightDimPainter extends CustomPainter {
  final Rect? holeRect;
  final double borderRadius;
  final Color dimColor;

  _SpotlightDimPainter({
    this.holeRect,
    this.borderRadius = 22.0,
    this.dimColor = const Color(0xB8000000), // ~72% black dim
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);

    if (holeRect != null) {
      path.addRRect(
        RRect.fromRectAndRadius(holeRect!, Radius.circular(borderRadius)),
      );
    }

    canvas.drawPath(path, Paint()..color = dimColor);
  }

  @override
  bool shouldRepaint(covariant _SpotlightDimPainter oldDelegate) =>
      oldDelegate.holeRect != holeRect ||
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.dimColor != dimColor;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// KANDANG MANAGEMENT GUIDE OVERLAY
/// Kelanjutan sesi perkenalan saat pengguna masuk ke halaman Manajemen Kandang:
/// - Fokus ke kotakan fiturnya (Siklus, Kuantitas Ternak, Agenda/Pakan).
/// - Seluruh layar redup kecuali fitur yang difokuskan (tanpa outline/glow hijau).
/// - Kotakan informasi putih tanpa outline, teks hitam.
/// - Posisi card beradaptasi (di bawah / di atas) agar BENAR-BENAR TIDAK MENUTUPI fitur.
/// ─────────────────────────────────────────────────────────────────────────────
class KandangManagementGuideOverlay extends StatefulWidget {
  final VoidCallback onFinish;
  final Rect? Function(int step)? getTargetRect;

  const KandangManagementGuideOverlay({
    super.key,
    required this.onFinish,
    this.getTargetRect,
  });

  @override
  State<KandangManagementGuideOverlay> createState() =>
      _KandangManagementGuideOverlayState();
}

class _KandangManagementGuideOverlayState
    extends State<KandangManagementGuideOverlay> {
  int _currentStep = 0;

  final List<Map<String, dynamic>> _steps = [
    {
      'icon': Icons.inventory_2_rounded,
      'title': 'Kuantitas & Stok Ternak',
      'body':
          'Pantau ringkasan populasi ayam aktif, produksi telur terkumpul, dan sisa cadangan pakan silo secara real-time.',
      'btn': 'Lanjut',
    },
    {
      'icon': Icons.calendar_month_rounded,
      'title': 'Siklus & Umur Ayam',
      'body':
          'Lacak fase pertumbuhan ayam broiler dari hari ke hari, target estimasi bobot panen, dan evaluasi performa siklus.',
      'btn': 'Lanjut',
    },
    {
      'icon': Icons.schedule_rounded,
      'title': 'Jadwal Pakan & Agenda Kandang',
      'body':
          'Lihat dan kelola jam pemberian pakan otomatis ioPakan serta checklist agenda perawatan harian kandang Anda.',
      'btn': 'Lanjut ke AI',
    },
  ];

  void _nextStep() {
    if (_currentStep < _steps.length - 1) {
      setState(() => _currentStep++);
    } else {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _steps[_currentStep];
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final topPad = MediaQuery.of(context).padding.top;
    Rect? targetRect = widget.getTargetRect?.call(_currentStep);
    if (targetRect == null) {
      if (_currentStep == 0) {
        // Kotakan 1: Kuantitas Barang (Ayam, Telur, Pakan)
        targetRect = Rect.fromLTWH(20, topPad + 68, w - 40, 118);
      } else if (_currentStep == 1) {
        // Kotakan 2: Hari Siklus & Fase Ayam (Hari 14)
        targetRect = Rect.fromLTWH(20, topPad + 200, w - 40, 148);
      } else if (_currentStep == 2) {
        // Kotakan 3: Agenda Hari Ini (Jadwal Pakan)
        targetRect = Rect.fromLTWH(20, topPad + 362, w - 40, 175);
      }
    }

    final Rect resolvedTarget = targetRect ??
        Rect.fromLTWH(20, topPad + 68, w - 40, 118);

    // Ruang fokus diperbesar 10% (khusus bagian ayam telur diperbesar lebih lebar 10%)
    final double widthFactor = _currentStep == 0 ? 1.22 : 1.10;
    final double heightFactor = _currentStep == 0 ? 1.14 : 1.10;
    final Rect enlargedTarget = Rect.fromCenter(
      center: resolvedTarget.center,
      width: math.min(w - 12.0, resolvedTarget.width * widthFactor),
      height: resolvedTarget.height * heightFactor,
    );

    // Hitung posisi adaptif tooltip agar TIDAK menutupi kartu yang difokuskan:
    final bool showAbove = enlargedTarget.top > h * 0.40;

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // ── SPOTLIGHT DIM: SELURUH LAYAR REDUP KECUALI FITUR YANG DIKENALKAN (DIPERBESAR 10%) ──
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _nextStep,
              child: CustomPaint(
                painter: _SpotlightDimPainter(
                  holeRect: enlargedTarget,
                  borderRadius: 24.0,
                  dimColor: const Color(0xB8000000), // Redup bersih
                ),
              ),
            ),
          ),

          // Tombol Lewati di pojok kanan atas
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            right: 18,
            child: SafeArea(
              child: TextButton.icon(
                onPressed: widget.onFinish,
                icon: const Icon(Icons.close_rounded, color: Colors.black87, size: 16),
                label: Text(
                  'Lewati',
                  style: GoogleFonts.poppins(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  elevation: 4,
                  shadowColor: Colors.black.withOpacity(0.25),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ),
          ),

          // Kotakan Informasi Putih Tanpa Outline, Teks Hitam (Posisi Adaptif Tidak Menutupi)
          Positioned(
            left: 20,
            right: 20,
            top: showAbove ? null : (enlargedTarget.bottom + 14),
            bottom: showAbove ? (h - enlargedTarget.top + 14) : null,
            child: GuidePopupCard(
              key: ValueKey('kandang_step_$_currentStep'),
              stepLabel: 'Langkah ${_currentStep + 1} dari ${_steps.length}',
              title: cur['title'] as String,
              body: cur['body'] as String,
              footer: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Indicator dots
                  Row(
                    children: List.generate(_steps.length, (idx) {
                      final isActive = idx == _currentStep;
                      return Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: isActive ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isActive
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),

                  // Action button
                  ElevatedButton(
                    onPressed: _nextStep,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      cur['btn'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
