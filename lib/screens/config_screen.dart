import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/word_repository.dart';
import '../game/game_controller.dart';
import '../models/game_models.dart';
import '../storage/app_storage.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'game_screen.dart';

/// "Spelconfiguratie" — set player count, role distribution, category, custom
/// words and the Mister White hint. Names are entered later, per-player.
class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key});

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  int _count = 3;
  late GameSettings _settings;
  final _burgerWord = TextEditingController();
  final _underWord = TextEditingController();

  int get _burgers => _count - _settings.undercoverCount - _settings.mrWhiteCount;

  @override
  void initState() {
    super.initState();
    _settings = context.read<AppState>().loadSettings();
    final cats = WordRepository.instance.categories;
    if (!cats.contains(_settings.category)) {
      _settings.category = cats.isNotEmpty ? cats.first : 'Algemeen';
    }
    // Make sure the loaded settings fit the default player count.
    _clampRoles();
  }

  @override
  void dispose() {
    _burgerWord.dispose();
    _underWord.dispose();
    super.dispose();
  }

  void _clampRoles() {
    final maxInfiltrators = _count - 2;
    if (_settings.undercoverCount + _settings.mrWhiteCount > maxInfiltrators) {
      _settings.mrWhiteCount =
          (maxInfiltrators - _settings.undercoverCount).clamp(0, maxInfiltrators);
      if (_settings.undercoverCount > maxInfiltrators) {
        _settings.undercoverCount = maxInfiltrators.clamp(0, maxInfiltrators);
        _settings.mrWhiteCount = 0;
      }
    }
  }

  void _setCount(int v) {
    setState(() {
      _count = v.clamp(3, 10);
      _clampRoles();
    });
  }

  Future<void> _start() async {
    final useCustom =
        _burgerWord.text.trim().isNotEmpty && _underWord.text.trim().isNotEmpty;
    _settings.useCustomWords = useCustom;
    final custom = useCustom
        ? [WordPair(_burgerWord.text.trim(), _underWord.text.trim())]
        : <WordPair>[];

    final error = _settings.validate(_count);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    final appState = context.read<AppState>();
    if (appState.leaderboardConsent == null) {
      final ok = await askLeaderboardConsent(context);
      appState.setLeaderboardConsent(ok);
      if (!mounted) return;
    }
    appState.saveSettings(_settings);
    context.read<GameController>().configureGame(
          count: _count,
          gameSettings: _settings,
          custom: custom,
        );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cats = WordRepository.instance.categories;
    final maxInfiltrators = _count - 2;

    return Scaffold(
      body: MwBackground(
        // `flex flex-col h-full p-4`
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MwHeader(
              title: 'Spelconfiguratie',
              onBack: () => Navigator.of(context).pop(),
              actions: const [ThemeToggleCircle()],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  // ----- Player count -----
                  const SectionLabel('Aantal spelers'),
                  const SizedBox(height: 4),
                  Text.rich(
                    TextSpan(children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: MwGradientText('$_count',
                            brand: true,
                            style: MwText.t(30, weight: MwText.black)),
                      ),
                      const TextSpan(text: ' spelers'),
                    ]),
                    style: MwText.t(30, weight: MwText.bold),
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 14,
                      activeTrackColor: p.primary,
                      inactiveTrackColor: Colors.transparent,
                      activeTickMarkColor:
                          Colors.white.withValues(alpha: 0.85),
                      inactiveTickMarkColor:
                          p.mutedForeground.withValues(alpha: 0.5),
                      tickMarkShape:
                          const RoundSliderTickMarkShape(tickMarkRadius: 2.5),
                      thumbColor: Colors.white,
                      thumbShape: const _RingThumb(),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 15),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // White track behind the slider so it stands out.
                        Container(
                          height: 14,
                          margin: const EdgeInsets.symmetric(horizontal: 15),
                          decoration: BoxDecoration(
                            color: p.isDark ? p.secondary : Colors.white,
                            borderRadius: BorderRadius.circular(MwRadius.full),
                            border: Border.all(
                              color: p.isDark
                                  ? p.border
                                  : Colors.black.withValues(alpha: 0.18),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.10),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                        Slider(
                          value: _count.toDouble(),
                          min: 3,
                          max: 10,
                          divisions: 7,
                          onChanged: (v) => _setCount(v.round()),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Text('3',
                          style: MwText.t(12,
                              weight: MwText.bold,
                              color: p.mutedForeground)),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.swipe_rounded,
                                size: 16, color: p.mutedForeground),
                            const SizedBox(width: 6),
                            Text('Sleep om te kiezen',
                                style: MwText.t(12,
                                    weight: MwText.medium,
                                    color: p.mutedForeground)),
                          ],
                        ),
                      ),
                      Text('10',
                          style: MwText.t(12,
                              weight: MwText.bold,
                              color: p.mutedForeground)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // ----- Roles -----
                  const SectionLabel('Rolverdeling'),
                  const SizedBox(height: 8),
                  _RoleRow(
                    label: 'Burgers',
                    color: MwPalette.burgerColor,
                    sub: 'Hebben het woord',
                    value: _burgers,
                    onMinus: _burgers > 2 ? () => _setCount(_count - 1) : null,
                    onPlus: _count < 10 ? () => _setCount(_count + 1) : null,
                  ),
                  const SizedBox(height: 8),
                  _RoleRow(
                    label: 'Undercovers',
                    color: MwPalette.undercoverColor,
                    sub: 'Hebben een ander woord',
                    value: _settings.undercoverCount,
                    onMinus: _settings.undercoverCount > 0
                        ? () => setState(() => _settings.undercoverCount--)
                        : null,
                    onPlus: _settings.undercoverCount + _settings.mrWhiteCount <
                            maxInfiltrators
                        ? () => setState(() => _settings.undercoverCount++)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  _RoleRow(
                    label: 'Mister White',
                    color: MwPalette.misterWhiteColor,
                    sub: 'Heeft geen woord',
                    value: _settings.mrWhiteCount,
                    onMinus: _settings.mrWhiteCount > 0
                        ? () => setState(() => _settings.mrWhiteCount--)
                        : null,
                    onPlus: _settings.undercoverCount + _settings.mrWhiteCount <
                            maxInfiltrators
                        ? () => setState(() => _settings.mrWhiteCount++)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  // ----- Category -----
                  const SectionLabel('Woord categorie'),
                  const SizedBox(height: 8),
                  MwSelect<String>(
                    value: _settings.category,
                    items: cats,
                    labelOf: (c) => c,
                    onChanged: (v) => setState(
                      () => _settings.category = v ?? 'Algemeen',
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ----- Custom words -----
                  const SectionLabel('Eigen woorden (optioneel)'),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _burgerWord,
                          onChanged: (_) => setState(() {}),
                          style: MwText.t(14,
                              weight: MwText.bold, color: p.foreground),
                          decoration: const InputDecoration(hintText: 'Burger'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _underWord,
                          onChanged: (_) => setState(() {}),
                          style: MwText.t(14,
                              weight: MwText.bold, color: p.foreground),
                          decoration:
                              const InputDecoration(hintText: 'Undercover'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // ----- Mister White hint -----
                  const SectionLabel('Mister White hint'),
                  const SizedBox(height: 6),
                  MwToggleRow(
                    title: 'Hint voor Mister White',
                    subtitle: _settings.misterWhiteHintEnabled
                        ? 'Aan: Mister White ziet de categorie van het woord'
                        : 'Uit: standaard gameplay zonder hint',
                    value: _settings.misterWhiteHintEnabled,
                    onChanged: (v) =>
                        setState(() => _settings.misterWhiteHintEnabled = v),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // `mt-2 w-full py-3 bg-primary rounded-xl font-bold text-lg`
            MwButton(
              label: 'Start spel',
              icon: Icons.chevron_right,
              height: 52,
              radius: MwRadius.xl,
              onTap: _start,
            ),
          ],
        ),
      ),
    );
  }
}

/// `flex items-center justify-between p-2 bg-secondary rounded-xl`
class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.label,
    required this.sub,
    required this.value,
    required this.onMinus,
    required this.onPlus,
    required this.color,
  });

  final Color color;
  final String label;
  final String sub;
  final int value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: p.secondary,
        borderRadius: BorderRadius.circular(MwRadius.xl),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 28,
            margin: const EdgeInsets.only(left: 2, right: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(MwRadius.full),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: MwText.t(12,
                      weight: MwText.bold, color: p.secondaryForeground),
                ),
                Text(sub, style: MwText.t(10, color: p.mutedForeground)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          MwStepperButton(icon: Icons.remove, onTap: onMinus),
          const SizedBox(width: 8),
          SizedBox(
            width: 20,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: MwText.t(16,
                  weight: MwText.bold, color: p.secondaryForeground),
            ),
          ),
          const SizedBox(width: 8),
          MwStepperButton(icon: Icons.add, onTap: onPlus),
        ],
      ),
    );
  }
}

/// Slider thumb: white knob with a primary ring and a grip, so it reads as
/// something to drag.
class _RingThumb extends SliderComponentShape {
  const _RingThumb();

  static const _r = 15.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(_r);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final c = context.canvas;
    final ring = sliderTheme.activeTrackColor ?? Colors.indigo;
    c.drawCircle(
      center + const Offset(0, 2),
      _r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.drawCircle(center, _r, Paint()..color = Colors.white);
    c.drawCircle(
      center,
      _r - 1.5,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final grip = Paint()
      ..color = ring
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (final dx in [-3.5, 0.0, 3.5]) {
      c.drawLine(center + Offset(dx, -4), center + Offset(dx, 4), grip);
    }
  }
}
