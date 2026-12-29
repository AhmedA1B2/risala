import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/custom/custom_bg/custom_minecraft_night_bg.dart';
import 'package:risala/custom/custom_bg/custom_night_sky_bg.dart';
import 'package:risala/custom/custom_bg/custom_ocean_rain_bg.dart';
import 'package:risala/design/tokens.dart';

// ---------------------------------------------------------------------------
// Octagram — the one recurring motif.
// The eight-pointed star (rub el hizb) marks divisions in a printed mushaf.
// Here it frames every number the reader navigates by.
// ---------------------------------------------------------------------------

Path octagramPath(Offset c, double radius, {double rotation = 0}) {
  // Two squares overlapped at 45° share this outline.
  const inner = 0.7654;
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final r = i.isEven ? radius : radius * inner;
    final a = rotation - math.pi / 2 + i * math.pi / 8;
    final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    if (i == 0) {
      path.moveTo(pt.dx, pt.dy);
    } else {
      path.lineTo(pt.dx, pt.dy);
    }
  }
  return path..close();
}

class _OctagramPainter extends CustomPainter {
  _OctagramPainter({required this.stroke, this.fill, this.strokeWidth = 1.4});

  final Color stroke;
  final Color? fill;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final path = octagramPath(c, size.shortestSide / 2 - strokeWidth);
    if (fill != null) {
      canvas.drawPath(path, Paint()..color = fill!);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..color = stroke,
    );
  }

  @override
  bool shouldRepaint(_OctagramPainter old) =>
      old.stroke != stroke ||
      old.fill != fill ||
      old.strokeWidth != strokeWidth;
}

class OctagramBadge extends StatelessWidget {
  const OctagramBadge({
    super.key,
    this.label,
    this.child,
    this.size = 44,
    this.color,
    this.fill,
    this.textColor,
    this.strokeWidth = 1.4,
  });

  final String? label;
  final Widget? child;
  final double size;
  final Color? color;
  final Color? fill;
  final Color? textColor;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final stroke = color ?? p.accent;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _OctagramPainter(
          stroke: stroke,
          fill: fill,
          strokeWidth: strokeWidth,
        ),
        child: Center(
          child: child ??
              ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.all(size * 0.24),
                    child: Text(
                      label ?? '',
                      textScaler: TextScaler.noScaling,
                      style: context.type.numeral.copyWith(
                        fontSize: size * 0.32,
                        color: textColor ?? p.ink,
                      ),
                    ),
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ground + scene
// ---------------------------------------------------------------------------

/// The brand ground. Dark themes show their animated scene here; the gold
/// theme is a flat deep brown. Reading surfaces never sit on a moving scene.
class ThemeScene extends StatelessWidget {
  const ThemeScene({
    super.key,
    this.child,
    this.animate = true,
    this.showMoon = true,
  });

  final Widget? child;
  final bool animate;

  /// The night-sky moon sits where headers put their controls; screens with
  /// a busy header leave it out.
  final bool showMoon;

  @override
  Widget build(BuildContext context) {
    final rs = context.rs;
    final content = child ?? const SizedBox.expand();
    final Widget scene = switch (rs.index) {
      1 => CustomNightSkyBg(showMoon: showMoon, child: content),
      2 => CustomMinecraftNightBg(child: content),
      3 => CustomOceanRainBg(child: content),
      _ => ColoredBox(color: rs.palette.ground, child: content),
    };
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return TickerMode(enabled: animate && !reduceMotion, child: scene);
  }
}

/// A screen made of a fixed ground header and a rounded reading sheet.
class GroundScaffold extends StatelessWidget {
  const GroundScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.leading,
    this.headerBottom,
    this.sheet = true,
    this.titleKey,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? leading;

  /// Sits under the title, still on the ground (search, segmented control).
  final Widget? headerBottom;

  /// When false the body is drawn directly on the ground (tool screens).
  final bool sheet;
  final Key? titleKey;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayForGround(p),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ThemeScene(showMoon: !sheet),
          if (p.hasScene)
            // Keeps header text legible over stars, rain and moonlight.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.35],
                    colors: [
                      p.ground.withValues(alpha: 0.55),
                      p.ground.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  RSpace.gutter,
                  top + RSpace.sm,
                  RSpace.sm,
                  RSpace.md,
                ),
                child: Row(
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: RSpace.sm),
                    ],
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          key: titleKey,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.display
                              .copyWith(color: p.onGround),
                        ),
                      ),
                    ),
                    ...actions,
                  ],
                ),
              ),
              if (headerBottom != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    RSpace.gutter,
                    0,
                    RSpace.gutter,
                    RSpace.lg,
                  ),
                  child: headerBottom,
                ),
              Expanded(
                child: sheet
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(RRadius.sheet),
                        ),
                        child: ColoredBox(color: p.surface, child: body),
                      )
                    : body,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Buttons
// ---------------------------------------------------------------------------

enum RButtonKind { primary, secondary, danger }

class RButton extends StatelessWidget {
  const RButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = RButtonKind.primary,
    this.loading = false,
    this.expand = true,
    this.onGround = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final RButtonKind kind;
  final bool loading;
  final bool expand;

  /// Use the ground colours (for buttons that sit on the scene).
  final bool onGround;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    late final Color bg;
    late final Color fg;
    BorderSide side = BorderSide.none;

    switch (kind) {
      case RButtonKind.primary:
        bg = onGround ? p.onGround : p.primary;
        fg = onGround ? p.ground : p.onPrimary;
      case RButtonKind.secondary:
        bg = Colors.transparent;
        fg = onGround ? p.onGround : p.ink;
        side = BorderSide(color: onGround ? p.groundLine : p.line, width: 1.2);
      case RButtonKind.danger:
        bg = Colors.transparent;
        fg = p.dangerColor;
        side = BorderSide(color: p.dangerColor.withValues(alpha: 0.5));
    }

    final child = AnimatedSwitcher(
      duration: RMotion.fast,
      child: loading
          ? SizedBox.square(
              key: const ValueKey('loading'),
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: fg),
                  const SizedBox(width: RSpace.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );

    return SizedBox(
      width: expand ? double.infinity : null,
      child: FilledButton(
        onPressed: loading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: bg.withValues(alpha: bg.a * 0.6),
          disabledForegroundColor: fg.withValues(alpha: 0.7),
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: RSpace.xl),
          side: side,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RRadius.md),
          ),
          textStyle: context.type.label.copyWith(fontSize: 16),
        ),
        child: child,
      ),
    );
  }
}

/// A 48-point icon button with a tooltip, for both surface and ground.
class RIconButton extends StatelessWidget {
  const RIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.onGround = false,
    this.filled = false,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool onGround;
  final bool filled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = color ?? (onGround ? p.onGround : p.ink);
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 24),
      color: fg,
      disabledColor: fg.withValues(alpha: 0.35),
      style: IconButton.styleFrom(
        minimumSize: const Size(RSpace.touch, RSpace.touch),
        backgroundColor: filled
            ? (onGround ? p.groundFill : p.surfaceRaised)
            : Colors.transparent,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Segmented control
// ---------------------------------------------------------------------------

class RSegmented<T> extends StatelessWidget {
  const RSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.onGround = false,
  });

  final List<({T value, String label, IconData? icon})> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool onGround;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final track = onGround ? p.groundFill : p.surfaceRaised;
    final border = onGround ? p.groundLine : p.line;
    final selectedBg = onGround ? p.onGround : p.primary;
    final selectedFg = onGround ? p.ground : p.onPrimary;
    final idleFg = onGround ? p.onGround : p.ink;

    return Container(
      padding: const EdgeInsets.all(RSpace.xs),
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(RRadius.md),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          for (final o in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: o.value == value,
                child: InkWell(
                  borderRadius: BorderRadius.circular(RRadius.md - 4),
                  onTap: o.value == value
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onChanged(o.value);
                        },
                  child: AnimatedContainer(
                    duration: RMotion.base,
                    curve: RMotion.curve,
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: RSpace.sm,
                      vertical: RSpace.sm,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color:
                          o.value == value ? selectedBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(RRadius.md - 4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (o.icon != null) ...[
                          Icon(
                            o.icon,
                            size: 18,
                            color: o.value == value ? selectedFg : idleFg,
                          ),
                          const SizedBox(width: RSpace.xs + 2),
                        ],
                        Flexible(
                          child: Text(
                            o.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: context.type.label.copyWith(
                              color: o.value == value ? selectedFg : idleFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Rows, labels, states
// ---------------------------------------------------------------------------

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.padding});

  final String text;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ??
          const EdgeInsets.fromLTRB(
            RSpace.gutter,
            RSpace.xxl,
            RSpace.gutter,
            RSpace.sm,
          ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: context.type.label.copyWith(color: context.palette.inkMuted),
        ),
      ),
    );
  }
}

/// A settings-style row: icon, title, optional value and chevron.
class RRow extends StatelessWidget {
  const RRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.selected = false,
    this.chevron = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool selected;
  final bool chevron;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: RSpace.gutter,
            vertical: RSpace.md,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: RSpace.lg),
              ] else if (icon != null) ...[
                Icon(icon, color: selected ? p.accent : p.inkMuted),
                const SizedBox(width: RSpace.lg),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: context.type.body.copyWith(
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: RSpace.xxs),
                      Text(subtitle!, style: context.type.caption),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: RSpace.md),
                trailing!,
              ],
              if (selected && trailing == null)
                Icon(Icons.check_rounded, color: p.accent),
              if (chevron)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: RSpace.xs),
                  // Mirrors itself in right-to-left layouts.
                  child: Icon(Icons.chevron_right_rounded, color: p.inkMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class RDivider extends StatelessWidget {
  const RDivider({super.key, this.indent = RSpace.gutter});
  final double indent;

  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        thickness: 1,
        indent: indent,
        endIndent: RSpace.gutter,
        color: context.palette.line,
      );
}

/// Empty, error and permission states: say what happened and what to do.
class RStateView extends StatelessWidget {
  const RStateView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.onGround = false,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool onGround;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = onGround ? p.onGround : p.ink;
    final muted = onGround ? p.onGroundMuted : p.inkMuted;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(RSpace.xxxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OctagramBadge(
              size: 84,
              color: onGround ? p.groundLine : p.ornament,
              strokeWidth: 1.6,
              child: Icon(icon, size: 32, color: onGround ? fg : p.accent),
            ),
            const SizedBox(height: RSpace.xl),
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.type.title.copyWith(color: fg),
            ),
            if (body != null) ...[
              const SizedBox(height: RSpace.sm),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: context.type.bodyMuted.copyWith(color: muted),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: RSpace.xxl),
              RButton(
                label: actionLabel!,
                onPressed: onAction,
                expand: false,
                onGround: onGround,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RLoader extends StatelessWidget {
  const RLoader({super.key, this.onGround = false});
  final bool onGround;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: SizedBox.square(
        dimension: 26,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          color: onGround ? p.onGround : p.accent,
        ),
      ),
    );
  }
}

/// Placeholder rows shown while a list is read from disk.
class RSkeletonList extends StatefulWidget {
  const RSkeletonList({super.key, this.rows = 8});
  final int rows;

  @override
  State<RSkeletonList> createState() => _RSkeletonListState();
}

class _RSkeletonListState extends State<RSkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: p.line,
            borderRadius: BorderRadius.circular(h / 2),
          ),
        );
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.45, end: 1).animate(_c),
        child: ListView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: RSpace.md),
          itemCount: widget.rows,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: RSpace.gutter,
              vertical: RSpace.md + 2,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration:
                      BoxDecoration(color: p.line, shape: BoxShape.circle),
                ),
                const SizedBox(width: RSpace.lg),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(120.0 + (i % 3) * 30, 14),
                    const SizedBox(height: RSpace.sm),
                    bar(84, 10),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sheets, snackbars, dialogs
// ---------------------------------------------------------------------------

/// Standard bottom sheet: grabber, title row, scrollable body.
Future<T?> showRisalaSheet<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  String? subtitle,
  bool expand = false,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    enableDrag: enableDrag,
    useSafeArea: true,
    showDragHandle: false,
    builder: (ctx) {
      final p = ctx.palette;
      final maxH = MediaQuery.sizeOf(ctx).height * (expand ? 0.92 : 0.82);
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Column(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: RSpace.sm + 2),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  RSpace.gutter,
                  RSpace.md,
                  RSpace.sm,
                  RSpace.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(title, style: ctx.type.title),
                          ),
                          if (subtitle != null)
                            Text(subtitle, style: ctx.type.caption),
                        ],
                      ),
                    ),
                    RIconButton(
                      icon: Icons.close_rounded,
                      tooltip:
                          MaterialLocalizations.of(ctx).closeButtonTooltip,
                      onPressed: () => Navigator.of(ctx).maybePop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                fit: expand ? FlexFit.tight : FlexFit.loose,
                child: builder(ctx),
              ),
            ],
          ),
        ),
      );
    },
  );
}

void showRisalaSnack(
  BuildContext context,
  String message, {
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final theme = Theme.of(context).snackBarTheme;
  final fg = theme.contentTextStyle?.color;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: fg),
              const SizedBox(width: RSpace.md),
            ],
            Expanded(child: Text(message)),
          ],
        ),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
}

/// A confirmation for destructive actions. Returns true when confirmed.
Future<bool> confirmDestructive({
  required BuildContext context,
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body, style: ctx.type.bodyMuted),
      actionsPadding: const EdgeInsets.fromLTRB(
        RSpace.lg,
        0,
        RSpace.lg,
        RSpace.md,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
            foregroundColor: ctx.palette.dangerColor,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

// ---------------------------------------------------------------------------
// Tab bar
// ---------------------------------------------------------------------------

const double kTabBarHeight = 64;

/// Bottom padding a tab's scrollable needs to clear the floating tab bar.
double tabBarInset(BuildContext context) =>
    kTabBarHeight + MediaQuery.paddingOf(context).bottom;

class RisalaTab {
  const RisalaTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.key,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Key? key;
}

class RisalaTabBar extends StatelessWidget {
  const RisalaTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onChanged,
    this.translucent = false,
  });

  final List<RisalaTab> tabs;
  final int index;
  final ValueChanged<int> onChanged;
  final bool translucent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget bar = DecoratedBox(
      decoration: BoxDecoration(
        color: translucent
            ? p.surfaceRaised.withValues(alpha: p.isDark ? 0.72 : 0.8)
            : p.surfaceRaised,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: kTabBarHeight,
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: _TabItem(
                    key: tabs[i].key,
                    tab: tabs[i],
                    selected: i == index,
                    onTap: () {
                      if (i != index) HapticFeedback.selectionClick();
                      onChanged(i);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (translucent) {
      bar = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: bar,
        ),
      );
    }
    return bar;
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    super.key,
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final RisalaTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.accent : p.inkMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 40,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: RMotion.base,
              curve: RMotion.curve,
              width: 56,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? p.highlight : Colors.transparent,
                borderRadius: BorderRadius.circular(RRadius.pill),
              ),
              child: Icon(
                selected ? tab.activeIcon : tab.icon,
                size: 22,
                color: color,
              ),
            ),
            const SizedBox(height: RSpace.xs),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: 1.15),
              style: TextStyle(
                fontSize: 11.5,
                height: 1.2,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
