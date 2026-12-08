// Converter screen — 1:1 port of the mobile index.html flow (§1.1–§2 of
// the UI spec): slab order, refine-after-convert state machine, history,
// variant toggles, astro card.

import 'package:flutter/material.dart';

import '../engine/registry.dart';
import '../i18n/i18n.dart';
import '../i18n/mobile_i18n.dart';
import '../logic/convert.dart';
import '../state/prefs.dart';
import 'calendar_picker.dart';
import 'result_widgets.dart';
import 'tokens.dart';
import 'widgets.dart';

class ConverterScreen extends StatefulWidget {
  final String lang;
  final void Function(String calId)? onOpenCalendarPage;
  const ConverterScreen({
    super.key,
    required this.lang,
    this.onOpenCalendarPage,
  });

  @override
  State<ConverterScreen> createState() => ConverterScreenState();
}

class ConverterScreenState extends State<ConverterScreen> {
  late String _fromId;
  String? _toId; // null = implicit Gregorian (empty TO input on the web)
  final _yearCtl = TextEditingController();
  final _dayCtl = TextEditingController();
  int? _month;

  ConvertOutput? _out;
  String _ctxSrc = '', _ctxTgt = '';
  // Built on demand, so a changed list in Settings shows without reconverting.
  List<ContextRow> get _ctx => _out == null
      ? const []
      : contextualRows(_out!.jd, _out!.jdEnd, _ctxSrc, _ctxTgt, _lang,
          order: Prefs.instance.contextCals);
  String? _tab; // active tab of the wide tile box: ctx | astro | bd | hist
  String? _fold; // open row of the phone result box: bd | astro | hist
  String? _error;
  bool _historyExpanded = false;
  // Phone only: after a convert the form folds into a one-line summary strip
  // so the result starts at the top of the screen; "Change" unfolds it.
  bool _formCollapsed = false;
  final _scroll = ScrollController();

  String get _lang => widget.lang;

  @override
  void initState() {
    super.initState();
    Prefs.instance.applyVariants();
    final pair = Prefs.instance.defaultPair;
    _fromId = pair?.from ?? Prefs.instance.fromCal;
    _toId = pair?.to;
    _historyExpanded = Prefs.instance.history.isNotEmpty;
  }

  @override
  void dispose() {
    _yearCtl.dispose();
    _dayCtl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  WebCalendar get _src => kWebCalendars[_fromId]!;
  WebCalendar get _tgt => kWebCalendars[_toId ?? 'gregorian']!;
  bool get _hasResult => _out != null;

  void _setOut(ConvertOutput out) {
    _out = out;
    _ctxSrc = _src.id;
    _ctxTgt = _tgt.id;
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  int? get _day {
    final d = int.tryParse(_dayCtl.text.trim());
    return (d == null || d == 0) ? null : d;
  }

  void _convert() {
    final year = int.tryParse(_yearCtl.text.trim());
    try {
      if (year == null || year < 1) {
        throw ConvertException(I18n.t(_lang, 'errNoYear'), 'year');
      }
      final out = convert(
        src: _src,
        tgt: _tgt,
        year: year,
        month: _month,
        day: _day,
        lang: _lang,
      );
      setState(() {
        _setOut(out);
        _error = null;
        // History auto-collapses when a result is on screen (§5).
        _historyExpanded = false;
        _formCollapsed = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      });
      Prefs.instance.saveHistory(HistoryEntry(
        fromCal: _src.id,
        toCal: _tgt.id,
        year: year,
        month: _month,
        day: _day,
        ts: DateTime.now().millisecondsSinceEpoch,
      ));
    } on ConvertException catch (e) {
      setState(() {
        _error = e.message;
      });
    }
  }

  void _onVariantTap(WebCalendar cal, String v) {
    final year = int.tryParse(_yearCtl.text.trim());
    if (year == null || _month == null || _day == null) return;
    cal.variant = v;
    setState(() {
      _setOut(convertDate(_src, _tgt, year, _month!, _day!, _lang));
    });
  }

  void _restoreHistory(HistoryEntry e) {
    if (!kWebCalendars.containsKey(e.fromCal)) return;
    setState(() {
      _fromId = e.fromCal;
      // `human` target restored as empty on the web (§5).
      _toId = e.toCal == 'human' ? null : e.toCal;
      _yearCtl.text = '${e.year}';
      _month = e.month;
      _dayCtl.text = e.day?.toString() ?? '';
    });
    Prefs.instance.fromCal = e.fromCal;
    _convert();
  }

  // ---- build ----

  @override
  Widget build(BuildContext context) {
    if (isWide(context)) return _wideBuild();
    return _phoneBuild();
  }

  // Phone layout (< 601 px): one form card with labels above the fields, the
  // signal Convert button, and — once there is a result — the form folded into
  // a summary strip so the result and its tabs start at the top (TASK-1).
  Widget _phoneBuild() {
    final history = Prefs.instance.history;
    final showIntro = history.isEmpty;
    final folded = _hasResult && _formCollapsed;
    const gap = SizedBox(height: 14);

    final list = ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
      children: [
        if (showIntro) ...[_titleBox(), gap, _introCard(withDesc: false), gap],
        if (!folded) ...[
          _phoneForm(),
          if (_error != null) ...[gap, _errorStrip()],
        ],
        if (_out != null) ...[
          gap,
          ResultPanel(
            lang: _lang,
            out: _out!,
            onVariantTap: _onVariantTap,
            srcLabel: I18n.calendarName(_lang, _fromId),
            tgtLabel: shortCalName(_toId ?? 'gregorian'),
            onChange: folded
                ? () => setState(() => _formCollapsed = false)
                : null,
          ),
          gap,
          _foldBox(history),
        ] else if (history.isNotEmpty) ...[
          gap,
          HistoryPanel(
            lang: _lang,
            entries: history,
            expanded: _historyExpanded,
            onToggle: () =>
                setState(() => _historyExpanded = !_historyExpanded),
            onRestore: _restoreHistory,
            onClear: () {
              Prefs.instance.clearHistory();
              setState(() => _historyExpanded = false);
            },
          ),
        ],
      ],
    );
    if (folded) return list;
    // CONVERT is pinned above the nav bar: with the larger type scale (or a
    // large system font) the form no longer fits above the fold on first run.
    return Column(
      children: [
        Expanded(child: list),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
          child: ConvertButton(label: I18n.t(_lang, 'convert'), onPressed: _convert),
        ),
      ],
    );
  }

  // Black slab with the app title — #mobile-title-box.
  Widget _titleBox() {
    return Container(
      color: kInk,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Text(
        I18n.t(_lang, 'appTitle').toUpperCase(),
        style:
            mono(15, weight: FontWeight.w800, color: kWhite, letterSpacing: 2),
      ),
    );
  }

  // Intro card — #history-empty-instruction: optional description + three
  // numbered steps. The phone drops the description (it is in Methodology).
  Widget _introCard({bool withDesc = true}) {
    final wide = isWide(context);
    return Container(
      decoration: slabDecoration(shadow: 4),
      padding: EdgeInsets.all(wide ? 16 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (withDesc) ...[
            Text(I18n.t(_lang, 'introDesc'), style: sans(kTsBody, height: 1.5)),
            const SizedBox(height: 12),
          ],
          Container(
            decoration: withDesc
                ? const BoxDecoration(
                    border: Border(top: BorderSide(color: kSurface2, width: 2)),
                  )
                : null,
            padding: EdgeInsets.only(top: withDesc ? 12 : 0),
            child: Column(
              children: [
                for (var i = 1; i <= 3; i++)
                  Padding(
                    padding: EdgeInsets.only(bottom: i < 3 ? (wide ? 10 : 8) : 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          color: wide ? kSignal : kInk,
                          child: Text('$i',
                              style: mono(kTsMeta,
                                  weight: FontWeight.w700, color: kWhite)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(I18n.t(_lang, 'introStep$i'),
                              style: sans(kTsMeta, height: 1.45, color: kInk700)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Small caps label above a phone form field.
  Widget _phoneLabel(String key) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(
          I18n.t(_lang, key),
          style: sans(kTsMeta, weight: FontWeight.w700, color: kInk700),
        ),
      );

  Widget _phoneForm() {
    const gap = SizedBox(height: 14);
    return Container(
      decoration: slabDecoration(),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _phoneLabel('labelFrom'),
          _fromField(),
          gap,
          _phoneLabel('year'),
          _yearField(),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _phoneLabel('month'),
                    _monthField(vPad: 8, size: 18),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _phoneLabel('day'),
                    _dayField(size: 18),
                  ],
                ),
              ),
            ],
          ),
          gap,
          Row(
            children: [
              _phoneLabel('toLabel'),
              const Spacer(),
              _swapButton(),
            ],
          ),
          _toField(),
          _pairToggle(),
        ],
      ),
    );
  }

  Widget _fromField() {
    return _calField(
      calId: _fromId,
      onPick: () async {
        final id =
            await showCalendarPicker(context, _lang,
                selectedId: _fromId, onAbout: widget.onOpenCalendarPage);
        if (id == null) return;
        setState(() {
          _fromId = id;
          _month = null;
          _dayCtl.clear();
        });
        Prefs.instance.fromCal = id;
        _clearError();
      },
    );
  }

  Widget _toField() {
    return _calField(
      calId: _toId ?? 'gregorian',
      onPick: () async {
        final id = await showCalendarPicker(context, _lang,
            selectedId: _toId ?? 'gregorian',
            onAbout: widget.onOpenCalendarPage);
        if (id == null) return;
        setState(() => _toId = id);
        _clearError();
        // Selecting TO re-converts immediately when a result shows (§B).
        if (_hasResult) _convert();
      },
    );
  }

  // "Save as default" / "Default calendars" toggle under the To field (web:
  // #pair-default). Hidden while both sides are the same calendar.
  Widget _pairToggle() {
    final pair = (from: _fromId, to: _toId ?? 'gregorian');
    if (pair.from == pair.to) return const SizedBox.shrink();
    final saved = Prefs.instance.defaultPair == pair;
    final color = saved ? kInk700 : kSignal;
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: () => setState(
            () => Prefs.instance.defaultPair = saved ? null : pair),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(saved ? Icons.star : Icons.star_border,
                  size: 18, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  I18n.t(_lang, saved ? 'defaultPairSaved' : 'saveDefaultPair'),
                  style: sans(kTsMeta, weight: FontWeight.w700, color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Calendar picker field: filled, underlined, name in Noto Sans, ▾ at the end.
  // The calendar's description link lives in the picker sheet (ⓘ on each row).
  Widget _calField({required String calId, required VoidCallback onPick}) {
    return InkWell(
      onTap: onPick,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        decoration: const BoxDecoration(
          color: kField,
          border: Border(bottom: BorderSide(color: kInk, width: 2)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                I18n.calendarName(_lang, calId),
                style: sans(kTsBody, weight: FontWeight.w700),
              ),
            ),
            Text('▾', style: mono(kTsBody, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  // ⇄ swap From and To (web: swapCalendars). Without a fresh result the date
  // fields are cleared too, as on the web; the year means nothing in the other
  // calendar.
  Widget _swapButton() {
    return Semantics(
      button: true,
      label: I18n.t(_lang, 'swapCalendars'),
      child: InkWell(
        onTap: _swapCalendars,
        child: SizedBox(
          width: 48,
          height: 40,
          child: Center(
            child: Container(
              width: 36,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: kSurface,
                border: Border.all(color: kInk, width: 2),
              ),
              child: const Icon(Icons.swap_horiz, size: 22, color: kInk),
            ),
          ),
        ),
      ),
    );
  }

  void _swapCalendars() {
    final from = _fromId;
    setState(() {
      _fromId = _toId ?? 'gregorian';
      _toId = from;
      _yearCtl.clear();
      _month = null;
      _dayCtl.clear();
    });
    Prefs.instance.fromCal = _fromId;
    _clearError();
  }

  Widget _yearField() {
    return TextField(
      controller: _yearCtl,
      keyboardType: TextInputType.number,
      style: sans(20, weight: FontWeight.w700),
      decoration: slabInputDecoration().copyWith(
        hintText: I18n.t(_lang, 'yearPlaceholder'),
        hintStyle: sans(20, weight: FontWeight.w700, color: kHint),
      ),
      onTap: () => _yearCtl.selection =
          TextSelection(baseOffset: 0, extentOffset: _yearCtl.text.length),
      onChanged: (_) {
        // Year edit clears month + day (§C).
        setState(() {
          _month = null;
          _dayCtl.clear();
        });
        _clearError();
      },
      onSubmitted: (_) => _convert(),
    );
  }

  // Month picker field (underlined, ▾) — shared by the phone form and the
  // wide card.
  Widget _monthField({double vPad = 10, double size = 15}) {
    final monthNames = _src.monthNames(_lang);
    final hasMonth = _month != null && _month! - 1 < monthNames.length;
    return InkWell(
      onTap: () async {
        final m = await showMonthPicker(context, _lang, _src, _month);
        if (m == null) return; // dismissed
        setState(() {
          _month = m == 0 ? null : m;
          if (_month == null) _dayCtl.clear();
        });
        _clearError();
        if (_hasResult) _convert();
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        decoration: const BoxDecoration(
          color: kField,
          border: Border(bottom: BorderSide(color: kInk, width: 2)),
        ),
        padding: EdgeInsets.symmetric(vertical: vPad, horizontal: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasMonth
                    ? monthNames[_month! - 1]
                    : I18n.t(_lang, 'monthPlaceholder'),
                style: sans(size,
                    weight: FontWeight.w700, color: hasMonth ? kInk : kHint),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text('▾', style: mono(kTsBody, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _dayField({double size = 24}) {
    return TextField(
      controller: _dayCtl,
      keyboardType: TextInputType.number,
      style: sans(size, weight: FontWeight.w700),
      decoration: slabInputDecoration().copyWith(
        hintText: '—',
        hintStyle: sans(size, weight: FontWeight.w700, color: kHint),
      ),
      onTap: () => _dayCtl.selection =
          TextSelection(baseOffset: 0, extentOffset: _dayCtl.text.length),
      onChanged: (_) => _clearError(),
      onSubmitted: (_) {
        if (_hasResult) _convert();
      },
      onEditingComplete: () {
        FocusScope.of(context).unfocus();
        if (_hasResult) _convert();
      },
    );
  }

  // Form error — white-on-black mono uppercase strip.
  Widget _errorStrip() {
    return Container(
      color: kInk,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Text(
        _error!.toUpperCase(),
        style: mono(kTsMeta,
            weight: FontWeight.w700, color: kWhite, letterSpacing: 1.2),
      ),
    );
  }

  // ====================== wide layout (>= 601 px) ======================
  // Mirrors the desktop web: form card on the left (From / Year / Convert,
  // Month / Day after the first convert), on the right the "To" cell, the
  // result card and one tabbed tile box.

  static const _gapW = SizedBox(height: 24);

  BoxDecoration get _wideCard =>
      slabDecoration(border: kBorderResult, shadow: 8);

  Widget _wideLabel(String text) =>
      Text(text, style: sans(kTsMeta, color: kInk700, weight: FontWeight.w700));

  Widget _wideBuild() {
    final history = Prefs.instance.history;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 48, 32, 56),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 300,
              child: Column(
                children: [
                  _wideFormCard(),
                  if (_hasResult) ...[_gapW, _wideRefineCard()],
                ],
              ),
            ),
            const SizedBox(width: 24),
            Expanded(child: _wideRight(history)),
          ],
        ),
      ],
    );
  }

  Widget _wideFormCard() {
    return Container(
      decoration: _wideCard,
      padding: const EdgeInsets.fromLTRB(40, 40, 40, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _wideLabel(I18n.t(_lang, 'fromCalendar')),
          const SizedBox(height: 6),
          _wideCalField(
            calId: _fromId,
            onPick: () async {
              final id =
                  await showCalendarPicker(context, _lang,
                selectedId: _fromId, onAbout: widget.onOpenCalendarPage);
              if (id == null) return;
              setState(() {
                _fromId = id;
                _month = null;
                _dayCtl.clear();
              });
              Prefs.instance.fromCal = id;
              _clearError();
            },
          ),
          const SizedBox(height: 22),
          _wideLabel(I18n.t(_lang, 'year')),
          TextField(
            controller: _yearCtl,
            keyboardType: TextInputType.number,
            style: sans(24, weight: FontWeight.w700),
            decoration: slabInputDecoration().copyWith(
              hintText: I18n.t(_lang, 'yearPlaceholder'),
              hintStyle: sans(24, weight: FontWeight.w700, color: kHint),
            ),
            onTap: () => _yearCtl.selection = TextSelection(
                baseOffset: 0, extentOffset: _yearCtl.text.length),
            onChanged: (_) {
              setState(() {
                _month = null;
                _dayCtl.clear();
              });
              _clearError();
            },
            onSubmitted: (_) => _convert(),
          ),
          const SizedBox(height: 28),
          Align(
            alignment: Alignment.centerRight,
            child: _WideConvertButton(
                label: I18n.t(_lang, 'convert'), onPressed: _convert),
          ),
        ],
      ),
    );
  }

  Widget _wideRefineCard() {
    return Container(
      decoration: _wideCard,
      padding: const EdgeInsets.fromLTRB(40, 32, 40, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _wideLabel(I18n.t(_lang, 'month')),
          _monthField(vPad: 8),
          const SizedBox(height: 22),
          _wideLabel(I18n.t(_lang, 'day')),
          _dayField(),
        ],
      ),
    );
  }

  // Wide calendar field: same filled field as the phone's, a little larger.
  Widget _wideCalField({required String calId, required VoidCallback onPick}) {
    return InkWell(
      onTap: onPick,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        decoration: const BoxDecoration(
          color: kField,
          border: Border(bottom: BorderSide(color: kInk, width: 2)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                I18n.calendarName(_lang, calId),
                style: sans(kTsBody, weight: FontWeight.w700),
              ),
            ),
            Text('▾', style: mono(kTsMeta, weight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _wideRight(List<HistoryEntry> history) {
    if (!_hasResult) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[_errorStrip(), _gapW],
          if (history.isEmpty) _introCard() else _tabBox(history),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[_errorStrip(), _gapW],
        _wideToCell(),
        _gapW,
        ResultPanel(lang: _lang, out: _out!, onVariantTap: _onVariantTap),
        _gapW,
        _tabBox(history),
      ],
    );
  }

  // "To" cell: signal-coloured label on the left, calendar field on the right.
  Widget _wideToCell() {
    return Container(
      decoration: _wideCard,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 72,
              color: kSignal,
              alignment: Alignment.center,
              child: Text(
                I18n.t(_lang, 'toLabel').toUpperCase(),
                style: mono(kTsMeta,
                    weight: FontWeight.w700,
                    color: kWhite,
                    letterSpacing: 3.2),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _wideCalField(
                  calId: _toId ?? 'gregorian',
                  onPick: () async {
                    final id = await showCalendarPicker(context, _lang,
                        selectedId: _toId ?? 'gregorian',
                        onAbout: widget.onOpenCalendarPage);
                    if (id == null) return;
                    setState(() => _toId = id);
                    _clearError();
                    if (_hasResult) _convert();
                  },
                ),
                    _pairToggle(),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: _swapButton()),
            ),
          ],
        ),
      ),
    );
  }

  // Phone result box (TASK-16): "Other calendars" always open under a heading,
  // then Months (year results), Astro and History as collapsed rows — one
  // open at a time. All text in Noto Sans, mono only for numerals.
  Widget _foldBox(List<HistoryEntry> history) {
    String t(String k) => I18n.t(_lang, k);
    void toggle(String id) => setState(() => _fold = _fold == id ? null : id);
    final glyphs = _out!.astro
        .where((it) => it.icon != null)
        .map((it) => it.icon!)
        .take(3)
        .join(' ');
    final rows = <Widget>[
      if (_out!.breakdown.isNotEmpty)
        PhoneFoldRow(
          title: MobileI18n.t(_lang, 'tabMonths'),
          hint: '${_out!.breakdown.length}',
          open: _fold == 'bd',
          onTap: () => toggle('bd'),
          body: BreakdownGroups(rows: _out!.breakdown),
        ),
      PhoneFoldRow(
        title: t('astroLabel'),
        hint: glyphs,
        open: _fold == 'astro',
        onTap: () => toggle('astro'),
        body: AstroCard(lang: _lang, items: _out!.astro, bare: true, phone: true),
      ),
      if (history.isNotEmpty)
        PhoneFoldRow(
          title: t('history'),
          hint: '${history.length}',
          open: _fold == 'hist',
          onTap: () => toggle('hist'),
          body: HistoryPanel(
            lang: _lang,
            entries: history,
            expanded: true,
            onToggle: () {},
            onRestore: _restoreHistory,
            onClear: () {
              Prefs.instance.clearHistory();
              setState(() => _fold = null);
            },
            bare: true,
            phone: true,
          ),
        ),
    ];
    return Container(
      decoration: slabDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_ctx.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PhoneSectionHeading(
                      title: t('contextualLabel'), hint: '${_ctx.length}'),
                  ContextualPlain(
                      rows: _ctx, onOpenCalendarPage: widget.onOpenCalendarPage),
                ],
              ),
            ),
          ...rows,
        ],
      ),
    );
  }

  // Wide layout: one tabbed box for contextual / astro / month breakdown /
  // history. The phone has its own box, [_foldBox].
  Widget _tabBox(List<HistoryEntry> history) {
    String t(String k) => I18n.t(_lang, k);
    final ctx = ('ctx', t('contextualLabel'));
    final astro = ('astro', t('astroLabel'));
    final bd = ('bd', t('monthBreakdown'));
    // Other calendars first, then Astro.
    final defs = <(String, String)>[
      if (_hasResult && _ctx.isNotEmpty) ctx,
      if (_hasResult) astro,
      if (_hasResult && _out!.breakdown.isNotEmpty) bd,
      if (history.isNotEmpty) ('hist', t('history')),
    ];
    if (defs.isEmpty) return const SizedBox.shrink();
    final active = defs.any((d) => d.$1 == _tab) ? _tab! : defs.first.$1;

    Widget content;
    switch (active) {
      case 'ctx':
        content = ContextualList(
            rows: _ctx, onOpenCalendarPage: widget.onOpenCalendarPage);
      case 'astro':
        content = AstroCard(lang: _lang, items: _out!.astro, bare: true);
      case 'bd':
        content = BreakdownTable(
            lang: _lang,
            srcId: _src.id,
            tgtId: _tgt.id,
            rows: _out!.breakdown);
      default:
        content = HistoryPanel(
          lang: _lang,
          entries: history,
          expanded: true,
          onToggle: () {},
          onRestore: _restoreHistory,
          onClear: () {
            Prefs.instance.clearHistory();
            setState(() => _tab = null);
          },
          bare: true,
        );
    }

    return Container(
      decoration: _wideCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(color: kInk, width: 3)),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < defs.length; i++)
                    Expanded(
                      flex: defs[i].$2.length + 6,
                      child: InkWell(
                        onTap: () => setState(() => _tab = defs[i].$1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: defs[i].$1 == active ? kSignal : kSurface,
                            border: i < defs.length - 1
                                ? const Border(
                                    right: BorderSide(color: kInk, width: 2))
                                : null,
                          ),
                          child: Text(
                            defs[i].$2.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: mono(kTsMeta,
                                weight: FontWeight.w700,
                                letterSpacing: 1.4,
                                color: defs[i].$1 == active
                                    ? kWhite
                                    : kInk600),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(36, 24, 36, 28),
            child: content,
          ),
        ],
      ),
    );
  }
}

class _WideConvertButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  const _WideConvertButton({required this.label, required this.onPressed});

  @override
  State<_WideConvertButton> createState() => _WideConvertButtonState();
}

class _WideConvertButtonState extends State<_WideConvertButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _hover ? kSignalDark : kSignal,
      child: InkWell(
        onTap: widget.onPressed,
        onHover: (v) => setState(() => _hover = v),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label.toUpperCase(),
                style: mono(kTsBody,
                    weight: FontWeight.w800, letterSpacing: 2.6, color: kWhite),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward, color: kWhite, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
