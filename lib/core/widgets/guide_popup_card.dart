import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Widget animasi teks berkesan "typewriter / typing" dengan durasi yang ideal (cepat & responsif).
class TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration duration;
  final VoidCallback? onComplete;

  const TypewriterText({
    super.key,
    required this.text,
    this.style,
    this.duration = const Duration(milliseconds: 380),
    this.onComplete,
  });

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.forward().then((_) {
      if (mounted) widget.onComplete?.call();
    });
  }

  @override
  void didUpdateWidget(covariant TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller.reset();
      _controller.forward().then((_) {
        if (mounted) widget.onComplete?.call();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        final count = (_animation.value * widget.text.length).round().clamp(0, widget.text.length);
        final displayedText = widget.text.substring(0, count);

        return Text(
          displayedText,
          style: widget.style,
        );
      },
    );
  }
}

/// Kotakan info kartu panduan beranimasi popup (scale + fade) dengan teks typing.
class GuidePopupCard extends StatefulWidget {
  final String? stepLabel;
  final String title;
  final String body;
  final Widget? trailingButton;
  final Widget? footer;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double titleFontSize;
  final double bodyFontSize;

  const GuidePopupCard({
    super.key,
    this.stepLabel,
    required this.title,
    required this.body,
    this.trailingButton,
    this.footer,
    this.padding = const EdgeInsets.all(18),
    this.borderRadius = 22,
    this.titleFontSize = 15,
    this.bodyFontSize = 12.5,
  });

  @override
  State<GuidePopupCard> createState() => _GuidePopupCardState();
}

class _GuidePopupCardState extends State<GuidePopupCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _popController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _popController, curve: Curves.easeOutBack),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _popController, curve: Curves.easeOut),
    );
    _popController.forward();
  }

  @override
  void didUpdateWidget(covariant GuidePopupCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.title != widget.title || oldWidget.body != widget.body) {
      _popController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.20),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.stepLabel != null) ...[
                Text(
                  widget.stepLabel!,
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF16A34A),
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                widget.title,
                style: GoogleFonts.poppins(
                  fontSize: widget.titleFontSize,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              TypewriterText(
                key: ValueKey(widget.body),
                text: widget.body,
                duration: const Duration(milliseconds: 380),
                style: GoogleFonts.poppins(
                  fontSize: widget.bodyFontSize,
                  fontWeight: FontWeight.w400,
                  color: const Color(0xFF334155),
                  height: 1.45,
                ),
              ),
              if (widget.trailingButton != null) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: widget.trailingButton!,
                ),
              ],
              if (widget.footer != null) ...[
                const SizedBox(height: 14),
                widget.footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
