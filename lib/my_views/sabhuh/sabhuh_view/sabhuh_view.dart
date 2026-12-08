import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/design/strings.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/design/widgets.dart';
import 'package:risala/main.dart';
import 'package:risala/my_views/sabhuh/service/click_sound_service.dart';
import 'package:risala/translation/translation.dart';

/// One round of a tasbih.
const int _beads = 33;

typedef _Category = ({String id, String label, IconData icon});

List<_Category> _categories() => [
      (id: 'tsbyh', label: tr.tasbihAndDhikr, icon: Icons.blur_circular_rounded),
      (id: 'sbah', label: tr.morning, icon: Icons.wb_sunny_outlined),
      (id: 'msaa', label: tr.evening, icon: Icons.nights_stay_outlined),
      (id: 'slah', label: tr.prayerTime, icon: Icons.front_hand_outlined),
      (id: 'noom', label: tr.sleep, icon: Icons.bedtime_outlined),
      (id: 'estyqad', label: tr.wakingUp, icon: Icons.alarm_rounded),
      (id: 'adan', label: tr.adhan, icon: Icons.campaign_outlined),
      (id: 'msjed', label: tr.mosque, icon: Icons.mosque_outlined),
      (id: 'wdoa', label: tr.ablution, icon: Icons.water_drop_outlined),
      (id: 'mnzl', label: tr.homePlace, icon: Icons.home_outlined),
      (id: 'khla', label: tr.restroom, icon: Icons.wc_rounded),
      (id: 'taam', label: tr.food, icon: Icons.restaurant_rounded),
    ];

Future<List<Map<String, dynamic>>> _loadCategory(String category) async {
  final decoded = jsonDecode(
    await rootBundle.loadString('assets/json/adhkar/$category.json'),
  );
  if (decoded is! List) {
    throw const FormatException('Adhkar JSON must contain a list.');
  }
  return [
    for (final item in decoded)
      if (item is Map) Map<String, dynamic>.from(item),
  ];
}

String _text(Map<String, dynamic> item, String field, String fallbackField) {
  final value = item[field];
  if (value is String && value.trim().isNotEmpty) return value;
  final fallback = item[fallbackField];
  return fallback is String ? fallback : '';
}

String _dhikrTitle(Map<String, dynamic> dhikr) =>
    _text(dhikr, appLanguage == 'ar' ? 'arabic' : appLanguage, 'arabic');

String _dhikrExplanation(Map<String, dynamic> dhikr) => _text(
      dhikr,
      appLanguage == 'ar' ? 'explanationar' : 'explanation$appLanguage',
      'explanationar',
    );

/// The Tasbih tab. The whole screen is the button: tap anywhere to count,
/// and a ring of 33 beads shows how far through the round you are.
class SabhuhView extends StatefulWidget {
  const SabhuhView({super.key});

  @override
  State<SabhuhView> createState() => _SabhuhViewState();
}

class _SabhuhViewState extends State<SabhuhView>
    with SingleTickerProviderStateMixin {
  int counter = sharedPref.getInt('sabhuhConter') ?? 0;
  Map<String, dynamic>? selectedDhikr;
  bool _loading = true;
  bool _failed = false;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: RMotion.base,
  );

  @override
  void initState() {
    super.initState();
    _loadSelected();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _loadSelected() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final data = await _loadCategory(
        sharedPref.getString('myDhkar') ?? 'tsbyh',
      );
      final saved = sharedPref.getString('selectedDhikrText');
      Map<String, dynamic>? next;
      if (saved != null && saved.isNotEmpty) {
        for (final item in data) {
          if (item['arabic'] == saved) {
            next = item;
            break;
          }
        }
      }
      next ??= data.isNotEmpty ? data.first : null;
      if (!mounted) return;
      setState(() {
        selectedDhikr = next;
        _loading = false;
      });
    } catch (error) {
      debugPrint('Failed to load adhkar: $error');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _increment() {
    setState(() => counter++);
    sharedPref.setInt('sabhuhConter', counter);
    ClickSoundService().play();
    // A firmer tap marks the end of each round of 33.
    if (counter % _beads == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }
    _pulse.forward(from: 0);
  }

  void _reset() {
    if (counter == 0) return;
    HapticFeedback.mediumImpact();
    setState(() => counter = 0);
    sharedPref.setInt('sabhuhConter', 0);
  }

  Future<void> _changeDhikr() async {
    final picked = await showRisalaSheet<({String category, Map<String, dynamic> dhikr})>(
      context: context,
      title: tr.adhkar,
      expand: true,
      builder: (ctx) => _AdhkarPicker(
        selectedArabic: selectedDhikr?['arabic'] as String?,
      ),
    );
    if (picked == null || !mounted) return;

    final arabic = picked.dhikr['arabic'];
    setState(() {
      selectedDhikr = picked.dhikr;
      counter = 0;
    });
    // Saved together so the dhikr and its fresh count survive a restart.
    await sharedPref.setString('myDhkar', picked.category);
    await sharedPref.setString(
      'selectedDhikrText',
      arabic is String ? arabic : '',
    );
    await sharedPref.setInt('sabhuhConter', 0);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final dhikr = selectedDhikr;
    final inRound = counter % _beads;
    final filled = (counter > 0 && inRound == 0) ? _beads : inRound;

    return GroundScaffold(
      title: S.tabTasbih,
      sheet: false,
      actions: [
        RIconButton(
          icon: Icons.restart_alt_rounded,
          tooltip: S.reset,
          onGround: true,
          onPressed: counter == 0 ? null : _reset,
        ),
      ],
      body: Padding(
        padding: EdgeInsets.only(bottom: tabBarInset(context)),
        child: _loading
            ? const RLoader(onGround: true)
            : _failed
                ? RStateView(
                    onGround: true,
                    icon: Icons.error_outline_rounded,
                    title: S.loadFailed,
                    actionLabel: tr.retry,
                    onAction: _loadSelected,
                  )
                : Column(
                    children: [
                      Expanded(
                        child: Semantics(
                          button: true,
                          label: '${S.tapToCount}. $counter',
                          child: InkWell(
                            onTap: _increment,
                            splashColor: p.onGround.withValues(alpha: 0.06),
                            highlightColor: Colors.transparent,
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final ring = math.min(
                                  c.maxWidth * 0.66,
                                  c.maxHeight * 0.5,
                                );
                                return Column(
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: SingleChildScrollView(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: RSpace.xxxl,
                                            vertical: RSpace.sm,
                                          ),
                                          child: dhikr == null
                                              ? const SizedBox.shrink()
                                              : Column(
                                                  children: [
                                                    Text(
                                                      _dhikrTitle(dhikr),
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: t.display.copyWith(
                                                        color: p.onGround,
                                                        fontSize: _dhikrTitle(
                                                                        dhikr)
                                                                    .length >
                                                                60
                                                            ? 22
                                                            : 30,
                                                        height: 1.6,
                                                      ),
                                                    ),
                                                    if (_dhikrExplanation(dhikr)
                                                        .isNotEmpty) ...[
                                                      const SizedBox(
                                                        height: RSpace.sm,
                                                      ),
                                                      Text(
                                                        _dhikrExplanation(
                                                          dhikr,
                                                        ),
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: t.bodyMuted
                                                            .copyWith(
                                                          color:
                                                              p.onGroundMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),
                                    ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.965,
                                        end: 1,
                                      ).animate(
                                        CurvedAnimation(
                                          parent: _pulse,
                                          curve: Curves.easeOutBack,
                                        ),
                                      ),
                                      child: SizedBox.square(
                                        dimension: ring,
                                        child: CustomPaint(
                                          painter: _BeadRingPainter(
                                            filled: filled,
                                            color: p.onGround,
                                          ),
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                FittedBox(
                                                  child: Text(
                                                    '$counter',
                                                    textScaler:
                                                        TextScaler.noScaling,
                                                    style: TextStyle(
                                                      fontSize: ring * 0.3,
                                                      height: 1.1,
                                                      fontWeight:
                                                          FontWeight.w300,
                                                      color: p.onGround,
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  '$filled / $_beads',
                                                  style: t.numeral.copyWith(
                                                    color: p.onGroundMuted,
                                                  ),
                                                ),
                                                if (counter >= _beads)
                                                  Text(
                                                    S.rounds(
                                                      counter ~/ _beads,
                                                    ),
                                                    style: t.caption.copyWith(
                                                      color: p.onGroundMuted,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: RSpace.lg,
                                      ),
                                      child: Text(
                                        S.tapToCount,
                                        style: t.caption.copyWith(
                                          color: p.onGround
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          RSpace.gutter,
                          0,
                          RSpace.gutter,
                          RSpace.lg,
                        ),
                        child: RButton(
                          label: S.changeDhikr,
                          icon: Icons.menu_book_outlined,
                          kind: RButtonKind.secondary,
                          onGround: true,
                          onPressed: _changeDhikr,
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

/// 33 beads on a circle; the ones already counted are lit.
class _BeadRingPainter extends CustomPainter {
  _BeadRingPainter({required this.filled, required this.color});

  final int filled;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 8;
    final beadRadius = math.max(3.0, r * 0.045);

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.14),
    );

    for (var i = 0; i < _beads; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / _beads;
      final pt = c + Offset(math.cos(a), math.sin(a)) * r;
      final lit = i < filled;
      canvas.drawCircle(
        pt,
        lit ? beadRadius : beadRadius * 0.72,
        Paint()..color = lit ? color : color.withValues(alpha: 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(_BeadRingPainter old) =>
      old.filled != filled || old.color != color;
}

/// Two steps inside one sheet: pick a category, then a dhikr.
class _AdhkarPicker extends StatefulWidget {
  const _AdhkarPicker({required this.selectedArabic});

  final String? selectedArabic;

  @override
  State<_AdhkarPicker> createState() => _AdhkarPickerState();
}

class _AdhkarPickerState extends State<_AdhkarPicker> {
  _Category? _category;
  Future<List<Map<String, dynamic>>>? _items;

  void _open(_Category category) {
    setState(() {
      _category = category;
      _items = _loadCategory(category.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = context.type;
    final category = _category;

    if (category == null) {
      final all = _categories();
      return ListView.separated(
        padding: const EdgeInsets.only(bottom: RSpace.xxl),
        itemCount: all.length,
        separatorBuilder: (_, __) => const RDivider(indent: 60),
        itemBuilder: (_, i) => RRow(
          title: all[i].label,
          icon: all[i].icon,
          selected: all[i].id == (sharedPref.getString('myDhkar') ?? 'tsbyh'),
          trailing: const SizedBox.shrink(),
          chevron: true,
          onTap: () => _open(all[i]),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: RSpace.sm),
            child: TextButton.icon(
              onPressed: () => setState(() => _category = null),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(category.label),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _items,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const RLoader();
              }
              if (snapshot.hasError) {
                return RStateView(
                  icon: Icons.error_outline_rounded,
                  title: S.loadFailed,
                  actionLabel: tr.retry,
                  onAction: () => _open(category),
                );
              }
              final items = snapshot.data ?? const [];
              if (items.isEmpty) {
                return RStateView(
                  icon: Icons.inbox_outlined,
                  title: S.emptyCategory,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: RSpace.xxl),
                itemCount: items.length,
                separatorBuilder: (_, __) => const RDivider(),
                itemBuilder: (_, i) {
                  final dhikr = items[i];
                  final selected = dhikr['arabic'] == widget.selectedArabic;
                  return InkWell(
                    onTap: () => Navigator.of(context).pop(
                      (category: category.id, dhikr: dhikr),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: RSpace.gutter,
                        vertical: RSpace.lg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _dhikrTitle(dhikr),
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: t.prose.copyWith(
                                fontSize: 19,
                                height: 1.8,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (selected) ...[
                            const SizedBox(width: RSpace.md),
                            Icon(Icons.check_rounded, color: p.accent),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
