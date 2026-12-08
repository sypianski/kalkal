// Settings page: language + per-calendar variants, persisted under the same
// keys as the web localStorage. Layout from the UX series kalkal-ustawienia-ux
// (2026-11-29): Archivo throughout, page title on the phone, language by name,
// one-line variant rows with a group heading and a reset link, sheet with
// handle, highlighted current row, date on the right and a "default" tag.
// E-ink is detected by default; a discreet "E-ink?" entry at the very bottom
// unfolds Automatic / Standard / E-ink for readers the detection misses.

import 'package:flutter/material.dart';

import '../engine/cal.dart';
import '../engine/registry.dart';
import '../i18n/i18n.dart';
import '../i18n/pages_i18n.dart';
import '../state/display.dart';
import '../logic/convert.dart' show kContextualDefault;
import '../state/prefs.dart';
import 'tokens.dart';

class SettingsScreen extends StatefulWidget {
  final String lang;
  final ValueChanged<String> onLangChanged;
  const SettingsScreen({
    super.key,
    required this.lang,
    required this.onLangChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

/// Light signal tint behind the current variant row (white in e-ink).
const _kRowActive = Color(0xFFEEF1FF);

class _SettingsScreenState extends State<SettingsScreen> {
  String get _lang => widget.lang;

  // A forced mode keeps the "E-ink?" entry open, so it is clear why. Static:
  // switching e-ink wraps the app in a new frame, which rebuilds this state.
  static bool? _einkOpenMemo;
  bool get _einkOpen => _einkOpenMemo ?? Prefs.instance.displayChoice != null;

  static const _langOptions = [
    ('en', 'English'),
    ('pl', 'Polski'),
    ('eo', 'Esperanto'),
  ];

  // (calId, heading key, description key, short name key)
  static const _variantGroups = [
    ('hijri', 'settingsHijriHeading', 'settingsHijriDesc', 'settingsHijriShort'),
    ('byzantine', 'settingsByzantineHeading', 'settingsByzantineDesc',
        'settingsByzantineShort'),
    ('seleucid', 'settingsSeleucidHeading', 'settingsSeleucidDesc',
        'settingsSeleucidShort'),
    ('yazdgerdi', 'settingsYazdgerdiHeading', 'settingsYazdgerdiDesc',
        'settingsYazdgerdiShort'),
  ];

  // The registry lists each calendar's factory default first; `defaultVariant`
  // itself follows the user's pick, so it cannot tell "changed" apart.
  static String _factoryVariant(String calId) =>
      kWebCalendars[calId]!.variants!.first;

  static String _currentVariant(String calId) {
    final cal = kWebCalendars[calId]!;
    return Prefs.instance.variantFor(calId) ?? cal.defaultVariant;
  }

  bool get _anyChanged => _variantGroups
      .any((g) => _currentVariant(g.$1) != _factoryVariant(g.$1));

  void _pick(String calId, String v) {
    final cal = kWebCalendars[calId]!;
    Prefs.instance.setVariant(calId, v);
    cal.variant = v;
    cal.defaultVariant = v;
  }

  void _resetVariants() {
    for (final g in _variantGroups) {
      _pick(g.$1, _factoryVariant(g.$1));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: ListView(
          padding: wide
              ? const EdgeInsets.fromLTRB(40, 40, 40, 40)
              : const EdgeInsets.fromLTRB(10, 16, 10, 20),
          children: [
            if (!wide) _pageTitle(),
            _group(
              wide: wide,
              heading: I18n.t(_lang, 'language'),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (code, label) in _langOptions)
                    _pill(label, code == _lang, wide, () {
                      Prefs.instance.lang = code;
                      widget.onLangChanged(code);
                    }),
                ],
              ),
            ),
            if (Prefs.instance.defaultPair case final pair?)
              _pairGroup(wide, pair),
            if (wide) ...[
              for (final (calId, headingKey, descKey, _) in _variantGroups)
                _group(
                  wide: wide,
                  heading: I18n.t(_lang, headingKey),
                  desc: I18n.t(_lang, descKey),
                  child: _variantList(calId),
                ),
              if (_anyChanged) _resetLink(),
              const SizedBox(height: 28),
              ..._extraSections(wide),
              _einkSection(wide),
            ] else ...[
              _groupHeading(I18n.t(_lang, 'settingsVariantsHeading'), wide),
              _groupDesc(I18n.t(_lang, 'settingsVariantsDesc'), wide),
              _variantRowsCard(),
              if (_anyChanged)
                Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _resetLink()),
              const SizedBox(height: 28),
              ..._extraSections(wide),
              _einkSection(wide),
            ],
          ],
        ),
      ),
    );
  }

  // Saved default pair (set from the converter). Listed only when there is one,
  // so the variant rows stay at the top of the screen otherwise.
  Widget _pairGroup(bool wide, ({String from, String to}) pair) {
    return _group(
      wide: wide,
      heading: I18n.t(_lang, 'settingsPairHeading'),
      desc: '${I18n.calendarName(_lang, pair.from)} → '
          '${I18n.calendarName(_lang, pair.to)}',
      child: _pill(I18n.t(_lang, 'settingsPairRemove'), false, wide,
          () => setState(() => Prefs.instance.defaultPair = null)),
    );
  }

  // Favourites, the "other calendars" list and the copy format.
  final _unfolded = <String>{};

  List<Widget> _extraSections(bool wide) => [
        _group(
          wide: wide,
          heading: I18n.t(_lang, 'settingsCopyHeading'),
          desc: I18n.t(_lang, 'settingsCopyDesc'),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (mode, key) in const [
                ('default', 'copyModeDate'),
                ('era', 'copyModeEra'),
                ('dual', 'copyModeDual'),
              ])
                _pill(I18n.t(_lang, key), Prefs.instance.copyMode == mode, wide,
                    () => setState(() => Prefs.instance.copyMode = mode)),
            ],
          ),
        ),
        _unfold('fav', I18n.t(_lang, 'settingsFavHeading'),
            I18n.t(_lang, 'settingsFavDesc'), _favRows),
        _unfold('ctx', I18n.t(_lang, 'contextualLabel'),
            I18n.t(_lang, 'settingsCtxDesc'), _contextRows),
        const SizedBox(height: 16),
      ];

  Widget _unfold(
      String id, String title, String desc, List<Widget> Function() rows) {
    final open = _unfolded.contains(id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(
              () => open ? _unfolded.remove(id) : _unfolded.add(id)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                Flexible(
                  child: Text(title,
                      style: sans(kTsMeta,
                          weight: FontWeight.w700, color: kInk700)),
                ),
                const SizedBox(width: 6),
                Text(open ? '▴' : '▾',
                    style: mono(kTsMeta,
                        weight: FontWeight.w700, color: kInk600)),
              ],
            ),
          ),
        ),
        if (open) ...[
          Text(desc, style: sans(kTsMeta, color: kInk600, height: 1.45)),
          const SizedBox(height: 6),
          ...rows(),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _checkRow(String id, bool on, ValueChanged<bool> onChanged,
      {List<Widget> trailing = const []}) {
    return Row(
      key: ValueKey('cal-$id'),
      children: [
        Expanded(
          child: InkWell(
            onTap: () => onChanged(!on),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Checkbox(
                    value: on,
                    activeColor: kSignal,
                    onChanged: (v) => onChanged(v ?? false),
                  ),
                  Expanded(
                    child: Text(I18n.calendarName(_lang, id),
                        style: sans(kTsBody)),
                  ),
                ],
              ),
            ),
          ),
        ),
        ...trailing,
      ],
    );
  }

  List<Widget> _favRows() {
    final favs = Prefs.instance.favCals;
    final ids = kWebCalendars.keys.toList()
      ..sort((a, b) => I18n.calendarName(_lang, a)
          .toLowerCase()
          .compareTo(I18n.calendarName(_lang, b).toLowerCase()));
    return [
      for (final id in ids)
        _checkRow(
            id,
            favs.contains(id),
            (on) => setState(() => Prefs.instance.favCals = [
                  ...favs.where((x) => x != id),
                  if (on) id,
                ])),
    ];
  }

  List<Widget> _contextRows() {
    final chosen = Prefs.instance.contextCals ?? kContextualDefault;
    void save(List<String>? next) =>
        setState(() => Prefs.instance.contextCals = next);

    Widget move(int i, int step, IconData icon, String key) => IconButton(
          icon: Icon(icon, size: 20),
          tooltip: I18n.t(_lang, key),
          onPressed: i + step < 0 || i + step >= chosen.length
              ? null
              : () {
                  final next = [...chosen];
                  next[i] = next[i + step];
                  next[i + step] = chosen[i];
                  save(next);
                },
        );

    return [
      for (var i = 0; i < chosen.length; i++)
        _checkRow(
          chosen[i],
          true,
          (_) => save([...chosen]..removeAt(i)),
          trailing: [
            move(i, -1, Icons.arrow_upward, 'moveUp'),
            move(i, 1, Icons.arrow_downward, 'moveDown'),
          ],
        ),
      for (final id in kContextualDefault)
        if (!chosen.contains(id))
          _checkRow(id, false, (_) => save([...chosen, id])),
      if (chosen.join() != kContextualDefault.join())
        Align(
          alignment: Alignment.centerLeft,
          child: _pill(I18n.t(_lang, 'settingsCtxReset'), false,
              isWide(context), () => save(null)),
        ),
    ];
  }

  // Phone: underlined page title, like the headings on the sub-pages.
  Widget _pageTitle() => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(top: 4, bottom: 22),
          padding: const EdgeInsets.only(bottom: 4),
          decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: kInk, width: 3))),
          child: Text(I18n.t(_lang, 'settings').toUpperCase(),
              style: mono(20,
                  weight: FontWeight.w900, letterSpacing: 2, height: 1.25)),
        ),
      );

  // Bottom entry "E-ink?" that unfolds the three display modes.
  Widget _einkSection(bool wide) {
    final choice = Prefs.instance.displayChoice;
    void pick(String? c) => setState(() => DisplayMode.choose(c));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _einkOpenMemo = !_einkOpen),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(I18n.t(_lang, 'settingsEinkToggle'),
                    style: sans(kTsMeta,
                        weight: FontWeight.w600, color: kInk600)),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _einkOpen ? 0.5 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Text('▾',
                      style: mono(kTsMeta,
                          weight: FontWeight.w700, color: kInk600)),
                ),
              ],
            ),
          ),
        ),
        if (_einkOpen) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _pill(I18n.t(_lang, 'displayAuto'), choice == null, wide,
                  () => pick(null)),
              _pill(I18n.t(_lang, 'displayStandard'), choice == 'normal', wide,
                  () => pick('normal')),
              _pill(I18n.t(_lang, 'displayEink'), choice == 'eink', wide,
                  () => pick('eink')),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
                I18n.t(
                    _lang,
                    DisplayMode.detected
                        ? 'settingsEinkDetectedYes'
                        : 'settingsEinkDetectedNo'),
                style: sans(wide ? 12.8 : 13, color: kInk600, height: 1.4)),
          ),
        ],
      ],
    );
  }

  Widget _resetLink() => Align(
        alignment: Alignment.centerLeft,
        child: InkWell(
          onTap: _resetVariants,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: Text(
                I18n.t(_lang, 'settingsResetVariants'),
                style: sans(kTsMeta, weight: FontWeight.w600, color: kSignal)
                    .copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: kSignal,
                ),
              ),
            ),
          ),
        ),
      );

  // Radio rows of one variant group (name, description, optional example).
  // [afterPick] runs after the choice is stored — the phone sheet closes.
  Widget _variantList(String calId, {VoidCallback? afterPick}) {
    final cal = kWebCalendars[calId]!;
    final current = _currentVariant(calId);
    final items = PagesI18n.calendarVariantItems[_lang]?[calId] ??
        PagesI18n.calendarVariantItems['en']?[calId] ??
        const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (calId == 'hijri') _hijriExample(),
        Container(height: 2, color: kInk),
        for (var i = 0; i < cal.variants!.length; i++)
          _variantRow(
            name: _variantName(cal.variants![i]),
            desc: i < items.length ? items[i] : '',
            example: calId == 'hijri'
                ? _hijriVariantExample(cal.variants![i])
                : null,
            active: cal.variants![i] == current,
            isDefault: cal.variants![i] == _factoryVariant(calId),
            onTap: () {
              _pick(calId, cal.variants![i]);
              setState(() {});
              afterPick?.call();
            },
          ),
      ],
    );
  }

  // Phone: one card, one line per variant group (calendar left, current
  // variant right); a tap opens a sheet with the full list (TASK-1).
  Widget _variantRowsCard() {
    return Container(
      decoration: slabDecoration(shadow: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < _variantGroups.length; i++) ...[
            if (i > 0) Container(height: 2, color: kSurface2),
            Builder(builder: (context) {
              final (calId, _, _, shortKey) = _variantGroups[i];
              return InkWell(
                onTap: () => _openVariantSheet(_variantGroups[i]),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      Text(I18n.t(_lang, shortKey),
                          style: sans(kTsBody, weight: FontWeight.w700)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(_variantName(_currentVariant(calId)),
                            textAlign: TextAlign.end,
                            style: sans(kTsMeta, color: kSignal)),
                      ),
                      const SizedBox(width: 10),
                      Text('›', style: mono(20, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Future<void> _openVariantSheet((String, String, String, String) g) async {
    final (calId, headingKey, descKey, _) = g;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag handle: the sheet can be swiped down.
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  color: kInk,
                ),
              ),
              Text(I18n.t(_lang, headingKey),
                  style: sans(18, weight: FontWeight.w700, height: 1.3)),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Text(I18n.t(_lang, descKey),
                    style: sans(kTsBody, color: kInk700, height: 1.45)),
              ),
              _variantList(calId, afterPick: () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
    if (mounted) setState(() {}); // the reset link may appear or go
  }

  static const _variantNameKeys = {
    'IIa': 'variantEastCivil',
    'IIIa': 'variantWestCivil',
    'IVa': 'variantHabash',
    'Constantinople': 'variantConstantinople',
    'Alexandrian': 'variantAlexandrian',
    'Macedonian': 'variantMacedonian',
    'Babylonian': 'variantBabylonian',
    'Shahenshahi': 'variantShahenshahi',
    'Qadimi': 'variantQadimi',
    'Fasli': 'variantFasli',
  };

  String _variantName(String v) {
    if (v == 'IIc') return 'Wüstenfeld (IIc)';
    if (v == 'ChronPasch') return 'Chron. Paschale';
    final key = _variantNameKeys[v];
    return key == null ? (kVariantLabels[v] ?? v) : I18n.t(_lang, key);
  }

  // 1 Muharram 8 AH by each tabular variant, as a Julian date — makes the
  // one-day differences visible (settings.html fillHijriExample).
  String _hijriVariantExample(String variant) {
    final d = Cal.jdToJulian(Cal.hijriToJD(8, 1, 1, variant));
    final months = I18n.monthList(_lang, 'gregorianMonthsGen') ??
        I18n.monthNames(_lang, 'gregorian');
    final name = d.month - 1 < months.length ? months[d.month - 1] : '${d.month}';
    return '${d.day} $name ${d.year}';
  }

  Widget _hijriExample() {
    final m = I18n.monthNames(_lang, 'hijri').first;
    final tpl = PagesI18n.t(_lang, 'settingsExample');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(tpl.replaceAll('{m}', m),
          style: sans(kTsMeta, weight: FontWeight.w700, color: kSignal, height: 1.4)),
    );
  }

  // Small outlined caps tag ("default") after a variant name.
  Widget _defaultTag() => Container(
        margin: const EdgeInsets.only(left: 8, top: 3),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: BoxDecoration(border: Border.all(color: kInk400)),
        child: Text(I18n.t(_lang, 'variantDefaultTag').toUpperCase(),
            style: sans(11,
                weight: FontWeight.w700, color: kInk600, letterSpacing: 0.5)),
      );

  // Radio row: round marker, name (+ default tag) with the example date on
  // the right, description below; the current row is tinted with a signal
  // rule on the left.
  Widget _variantRow({
    required String name,
    required String desc,
    required bool active,
    required bool isDefault,
    required VoidCallback onTap,
    String? example,
  }) {
    final wide = isWide(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(active ? 12 : 0, 11.2, active ? 8 : 0, 11.2),
        decoration: BoxDecoration(
          color: active ? _kRowActive : null,
          border: const Border(bottom: BorderSide(color: Color(0xFFA8A8A2))),
        ),
        foregroundDecoration: active
            ? const BoxDecoration(
                border: Border(left: BorderSide(color: kSignal, width: 4)))
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 16,
              height: 16,
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kWhite,
                border: Border.all(color: active ? kSignal : kInk, width: 2),
              ),
              child: active
                  ? const DecoratedBox(
                      decoration:
                          BoxDecoration(shape: BoxShape.circle, color: kSignal))
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(name,
                                style: sans(kTsBody,
                                    weight: FontWeight.w700, height: 1.5)),
                            if (isDefault) _defaultTag(),
                          ],
                        ),
                      ),
                      if (example != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 3),
                          child: Text(example,
                              style: sans(kTsMeta,
                                  weight: FontWeight.w700, color: kSignal)),
                        ),
                    ],
                  ),
                  if (desc.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(desc,
                          style: sans(wide ? 12.8 : kTsMeta,
                              color: kInk700, height: 1.5)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupHeading(String text, bool wide) => Padding(
        padding: const EdgeInsets.only(bottom: 9.6),
        child: Text(text,
            style: sans(wide ? 13 : kTsMeta,
                weight: FontWeight.w700, color: kInk700)),
      );

  Widget _groupDesc(String text, bool wide) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text,
            style: sans(wide ? 12.8 : kTsMeta, color: kInk600, height: 1.5)),
      );

  // Flat group: heading, optional description, content, heavy rule below.
  Widget _group({
    required bool wide,
    required String heading,
    String? desc,
    required Widget child,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: wide ? 40 : 24),
      padding: EdgeInsets.only(bottom: wide ? 40 : 24),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: kInk, width: 2))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _groupHeading(heading, wide),
          if (desc != null && desc.isNotEmpty) _groupDesc(desc, wide),
          child,
        ],
      ),
    );
  }

  Widget _pill(String label, bool active, bool wide, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: wide
            ? const EdgeInsets.symmetric(horizontal: 9.5, vertical: 4.5)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: active ? kSignal : kSurface2,
          border: Border.all(color: active ? kSignal : kInk400),
        ),
        child: Text(
          label,
          style: sans(wide ? 12 : kTsMeta,
              weight: FontWeight.w600, color: active ? kWhite : kInk600),
        ),
      ),
    );
  }
}
