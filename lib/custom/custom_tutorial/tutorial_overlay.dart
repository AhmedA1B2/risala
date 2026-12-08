import 'package:flutter/material.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';

class TutorialStep {
  final GlobalKey key;
  final String text;
  TutorialStep({required this.key, required this.text});
}

/// First-run coach marks. Each step spotlights one control and explains it;
/// the reader moves on with Next (or by tapping anywhere) and can leave at
/// any point with Skip.
class TutorialOverlay {
  final BuildContext context;
  final List<TutorialStep> steps;
  final VoidCallback? onFinished;

  int _currentStep = 0;
  OverlayEntry? _entry;

  TutorialOverlay({
    required this.context,
    required this.steps,
    this.onFinished,
  });

  bool get isShowing => _entry != null;

  void start() => _showStep();

  void _showStep() {
    _clearEntry();
    if (_currentStep >= steps.length) {
      _finish();
      return;
    }

    final step = _currentStep;
    _entry = OverlayEntry(
      builder: (_) => _TutorialView(
        key: ValueKey(step),
        step: steps[step],
        stepIndex: step,
        totalSteps: steps.length,
        onNext: next,
        onSkip: _finish,
      ),
    );

    Overlay.of(context).insert(_entry!);
  }

  void next() {
    if (_entry == null) return;
    _currentStep++;
    _showStep();
  }

  void _finish() {
    _clearEntry();
    _currentStep = 0;
    sharedPref.setBool('oldUser', true);
    onFinished?.call();
  }

  void dispose() => _clearEntry();

  void _clearEntry() {
    _entry?.remove();
    _entry = null;
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({required this.hole, required this.scrim});

  final RRect hole;
  final Color scrim;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(hole)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = scrim);
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.scrim != scrim;
}

class _TutorialView extends StatefulWidget {
  const _TutorialView({
    super.key,
    required this.step,
    required this.stepIndex,
    required this.totalSteps,
    required this.onNext,
    required this.onSkip,
  });

  final TutorialStep step;
  final int stepIndex;
  final int totalSteps;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  State<_TutorialView> createState() => _TutorialViewState();
}

class _TutorialViewState extends State<_TutorialView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: RMotion.slow,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box =
        widget.step.key.currentContext?.findRenderObject() as RenderBox?;
    final screen = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);

    // If the target is not on screen, still explain it in the middle.
    final Rect rect = (box != null && box.attached && box.hasSize)
        ? (box.localToGlobal(Offset.zero) & box.size)
        : Rect.fromCenter(
            center: screen.center(Offset.zero),
            width: 0,
            height: 0,
          );
    final bool hasTarget = rect.width > 0;
    final bool above = rect.center.dy > screen.height * 0.5;
    final bool last = widget.stepIndex == widget.totalSteps - 1;

    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    final p = context.palette;
    final t = context.type;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onNext,
              child: FadeTransition(
                opacity: fade,
                child: CustomPaint(
                  painter: _SpotlightPainter(
                    scrim: Colors.black.withValues(alpha: 0.72),
                    hole: hasTarget
                        ? RRect.fromRectAndRadius(
                            rect.inflate(6),
                            const Radius.circular(RRadius.md),
                          )
                        : RRect.zero,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: RSpace.gutter,
            right: RSpace.gutter,
            top: !hasTarget
                ? screen.height * 0.36
                : (above ? null : rect.bottom + RSpace.xl),
            bottom: hasTarget && above
                ? screen.height - rect.top + RSpace.xl
                : null,
            child: FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, above ? 0.06 : -0.06),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: _controller, curve: RMotion.curve),
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(
                    RSpace.xl,
                    RSpace.xl,
                    RSpace.xl,
                    RSpace.md,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceRaised,
                    borderRadius: BorderRadius.circular(RRadius.lg),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.step.text, style: t.body),
                      const SizedBox(height: RSpace.md),
                      Row(
                        children: [
                          Text(
                            S.stepOf(widget.stepIndex + 1, widget.totalSteps),
                            style: t.caption,
                          ),
                          const Spacer(),
                          RButton(
                            label: last ? S.done : S.next,
                            onPressed: widget.onNext,
                            expand: false,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!last)
            PositionedDirectional(
              top: padding.top + RSpace.xs,
              end: RSpace.md,
              child: FadeTransition(
                opacity: fade,
                child: TextButton(
                  onPressed: widget.onSkip,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: Text(S.skip),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
