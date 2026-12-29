import 'dart:async';
import 'dart:convert';
// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

const red = Color(0xFFFF3B30);
const bulan = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
const hari = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
const hijri = ['Muharam', 'Safar', 'Rabiulawal', 'Rabiulakhir', 'Jumadilawal', 'Jumadilakhir', 'Rajab', 'Syakban', 'Ramadan', 'Syawal', 'Zulkaidah', 'Zulhijah'];
const cals = <(String, Color)>[('Pribadi', red), ('Kerja', Color(0xFF007AFF)), ('Keluarga', Color(0xFF34C759)), ('Liburan', Color(0xFFAF52DE))];
const alerts = {-1: 'Tidak Ada', 0: 'Saat acara', 5: '5 menit', 15: '15 menit', 60: '1 jam', 1440: '1 hari'};
final themeMode = ValueNotifier(ThemeMode.system);

DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime plus(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);
int utcDay(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;
bool same(DateTime a, DateTime b) => day(a) == day(b);
String two(int n) => n.toString().padLeft(2, '0');
String jam(DateTime d) => '${two(d.hour)}.${two(d.minute)}';
String tanggal(DateTime d) => '${d.day} ${bulan[d.month - 1]} ${d.year}';
Color card(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? const Color(0xFF1C1C1E) : const Color(0xFFF2F2F7);

/// Kalender Hijriah tabular (perkiraan, bisa selisih 1-2 hari dari rukyat).
(int, int) toHijri(DateTime x) {
  final jd = DateTime.utc(x.year, x.month, x.day).millisecondsSinceEpoch ~/ 86400000 + 2440588;
  var l = jd - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) + (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
  final m = (24 * l) ~/ 709;
  return (l - (709 * m) ~/ 24, m);
}

class Ev {
  Ev(this.data);
  final Map<String, dynamic> data;
  String s(String k) {
    final value = data[k];
    return value is String ? value : '';
  }
  int n(String k, [int d = 0]) {
    final value = data[k];
    return value is int ? value : d;
  }
  bool b(String k) {
    final value = data[k];
    return value is bool ? value : false;
  }
  String get title => s('title').isEmpty ? '(Tanpa judul)' : s('title');
  DateTime get start {
    try {
      return DateTime.parse(s('start'));
    } catch (_) {
      return DateTime.now();
    }
  }
  DateTime get end {
    try {
      return DateTime.parse(s('end'));
    } catch (_) {
      return start;
    }
  }
  Color get color {
    final index = n('cal');
    return index >= 0 && index < cals.length ? cals[index].$2 : red;
  }
  List<String> get done {
    final value = data['done'];
    if (value is! List) return <String>[];
    return value.whereType<String>().toList();
  }

  bool on(DateTime d) {
    final x = day(d), a = day(start);
    if (x.isBefore(a)) return false;
    return switch (n('repeat')) {
      1 => true,
      2 => x.weekday == a.weekday && (utcDay(x) - utcDay(a)) % 7 == 0,
      3 => x.day == a.day,
      4 => x.day == a.day && x.month == a.month,
      _ => !x.isAfter(day(end)),
    };
  }

  bool isDone(DateTime d) => done.contains(day(d).toIso8601String());
  void toggle(DateTime d) {
    final list = done, key = day(d).toIso8601String();
    list.contains(key) ? list.remove(key) : list.add(key);
    data['done'] = list;
  }
}

Ev make(String title, DateTime start, {int cal = 0, bool task = false, int inv = 0, String loc = '', int travel = 0}) => Ev({
      'title': title, 'loc': loc, 'start': start.toIso8601String(),
      'end': start.add(const Duration(hours: 1)).toIso8601String(),
      'cal': cal, 'task': task, 'inv': inv, 'travel': travel, 'alert': 15, 'alert2': -1,
    });

void main() => runApp(ValueListenableBuilder(
      valueListenable: themeMode,
      builder: (context, mode, child) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Kalender',
        themeMode: mode,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        locale: const Locale('id'),
        supportedLocales: const [Locale('id')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: child!),
        home: const Home(),
      ),
    ));

ThemeData theme(Brightness b) {
  final bg = b == Brightness.dark ? Colors.black : Colors.white;
  return ThemeData(
    brightness: b,
    scaffoldBackgroundColor: bg,
    colorScheme: ColorScheme.fromSeed(seedColor: red, brightness: b).copyWith(primary: red, surface: bg),
    cupertinoOverrideTheme: CupertinoThemeData(brightness: b, primaryColor: red),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const int _basePage = 10000;
  final DateTime _anchor = day(DateTime.now());

  int view = 1; // 0 tahun, 1 bulan, 2 minggu, 3 hari
  DateTime sel = day(DateTime.now());
  List<Ev> events = [];
  Set<int> hidden = {};
  bool showHijri = true;
  SharedPreferences? prefs;
  Timer? timer;

  final scroll = ScrollController(initialScrollOffset: 7 * 60);
  late final PageController _yearCtrl = PageController(initialPage: _basePage);
  late final PageController _monthCtrl = PageController(initialPage: _basePage);
  late final PageController _timeCtrl = PageController(initialPage: _basePage);

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 30), (t) => setState(() {}));
    load();
  }

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    _yearCtrl.dispose();
    _monthCtrl.dispose();
    _timeCtrl.dispose();
    super.dispose();
  }

  int _monthDiff(DateTime d) => (d.year - _anchor.year) * 12 + (d.month - _anchor.month);
  int _weekDiff(DateTime d) {
    final target = plus(d, -(d.weekday % 7));
    final anchor = plus(_anchor, -(_anchor.weekday % 7));
    return (utcDay(target) - utcDay(anchor)) ~/ 7;
  }
  int _dayDiff(DateTime d) => day(d).difference(_anchor).inDays;

  void _syncControllers({bool animate = false}) {
    final dur = const Duration(milliseconds: 350);
    const curve = Curves.easeOutCubic;
    void move(PageController c, int target) {
      if (!c.hasClients) return;
      if (animate) {
        c.animateToPage(target, duration: dur, curve: curve);
      } else {
        c.jumpToPage(target);
      }
    }

    if (view == 0) move(_yearCtrl, _basePage + (sel.year - _anchor.year));
    if (view == 1) move(_monthCtrl, _basePage + _monthDiff(sel));
    if (view == 2) move(_timeCtrl, _basePage + _weekDiff(sel));
    if (view == 3) move(_timeCtrl, _basePage + _dayDiff(sel));
  }

  void _switchView(int v, [DateTime? date]) {
    setState(() {
      if (date != null) sel = day(date);
      view = v;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncControllers(animate: false));
  }

  void _jumpToday() {
    final now = day(DateTime.now());
    setState(() {
      sel = now;
      if (view == 0) view = 1;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncControllers(animate: true));
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    final raw = p.getString('events');
    final t = day(DateTime.now());
    var loaded = <Ev>[];
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          loaded = decoded.whereType<Map>().map((e) {
            final data = Map<String, dynamic>.from(e);
            try {
              DateTime.parse(data['start'] as String? ?? '');
              DateTime.parse(data['end'] as String? ?? '');
            } catch (_) {
              data['start'] = t.toIso8601String();
              data['end'] = t.add(const Duration(hours: 1)).toIso8601String();
            }
            return Ev(data);
          }).toList();
        }
      } catch (_) {
        loaded = [];
      }
    }
    setState(() {
      prefs = p;
      showHijri = p.getBool('hijri') ?? true;
      final savedTheme = p.getInt('theme') ?? ThemeMode.system.index;
      themeMode.value = savedTheme >= 0 && savedTheme < ThemeMode.values.length
          ? ThemeMode.values[savedTheme]
          : ThemeMode.system;
      hidden = (p.getStringList('hidden_calendars') ?? []).map(int.tryParse).whereType<int>().toSet();
      events = raw == null
          ? [
              make('Rapat Tim', t.add(const Duration(hours: 9)), cal: 1, loc: 'Ruang Rapat', travel: 30),
              make('Makan Siang Keluarga', t.add(const Duration(hours: 12)), cal: 2),
              make('Bayar tagihan listrik', t.add(const Duration(hours: 15)), task: true),
              make('Undangan Syukuran', plus(t, 2).add(const Duration(hours: 18)), cal: 2, inv: 1),
              make('Undangan Presentasi', plus(t, 3).add(const Duration(hours: 10)), cal: 1, inv: 1),
            ]
          : loaded;
    });
    _updateWidgets();
  }

  void save() {
    prefs?.setString('events', jsonEncode(events.map((e) => e.data).toList()));
    prefs?.setBool('hijri', showHijri);
    prefs?.setInt('theme', themeMode.value.index);
    prefs?.setStringList('hidden_calendars', hidden.map((e) => '$e').toList());
    _updateWidgets();
  }

  Future<void> _updateWidgets() async {
    final today = day(DateTime.now());
    final todayEvents = on(today);
    await HomeWidget.saveWidgetData<String>(
      'events_dark',
      todayEvents.isEmpty
          ? 'Tidak ada acara hari ini'
          : todayEvents.map((e) => '${jam(e.start)}  ${e.title}').join('\n'),
    );
    for (var i = 0; i < 3; i++) {
      await HomeWidget.saveWidgetData<String>(
        'event_${i + 1}',
        i < todayEvents.length
            ? '${jam(todayEvents[i].start)}  ${todayEvents[i].title}'
            : '',
      );
    }
    await HomeWidget.updateWidget(
      androidName: 'AgendaDarkWidget',
    );
    await HomeWidget.updateWidget(
      androidName: 'AgendaLightWidget',
    );
    await HomeWidget.updateWidget(androidName: 'DateRedWidget');
    await HomeWidget.updateWidget(androidName: 'MonthWideWidget');
  }

  void change(VoidCallback f) {
    setState(f);
    save();
  }

  /// inv: 0 acara sendiri, 1 baru, 2 diterima, 3 mungkin, 4 ditolak
  bool visible(Ev e) => !hidden.contains(e.n('cal')) && e.n('inv') != 1 && e.n('inv') != 4;
  List<Ev> on(DateTime d) => events.where((e) => visible(e) && e.on(d)).toList()
    ..sort((a, b) => (a.start.hour * 60 + a.start.minute).compareTo(b.start.hour * 60 + b.start.minute));

  Future<void> sheet(Widget child) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (c) => FractionallySizedBox(heightFactor: .92, child: child),
      );

  Future<void> edit([Ev? e]) async {
    final now = DateTime.now();
    await sheet(EventForm(
      event: e,
      initial: DateTime(sel.year, sel.month, sel.day, (now.hour + 1).clamp(0, 23)),
      onSave: (v) {
        change(() {
          e == null ? events.add(v) : events[events.indexOf(e)] = v;
          sel = day(v.start);
        });
        WidgetsBinding.instance.addPostFrameCallback((_) => _syncControllers(animate: true));
      },
      onDelete: () => change(() => events.remove(e)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final unread = events.where((e) => e.n('inv') == 1).length;
    final back = view == 0 ? '' : view == 1 ? '${sel.year}' : bulan[sel.month - 1];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 140,
        scrolledUnderElevation: 0,
        leading: view == 0
            ? null
            : TextButton.icon(
                onPressed: () => _switchView(view == 1 ? 0 : 1),
                icon: const Icon(CupertinoIcons.chevron_back),
                label: Text(back, maxLines: 1, softWrap: false, overflow: TextOverflow.fade),
              ),
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(CupertinoIcons.list_bullet, color: red),
            tooltip: 'Ganti tampilan',
            onSelected: (v) => _switchView(v),
            itemBuilder: (c) => [
              for (final (i, t) in ['Tahun', 'Bulan', 'Minggu', 'Hari'].indexed) CheckedPopupMenuItem(value: i, checked: view == i, child: Text(t)),
            ],
          ),
          IconButton(onPressed: search, icon: const Icon(CupertinoIcons.search, color: red)),
          IconButton(onPressed: () => edit(), icon: const Icon(CupertinoIcons.add, color: red)),
        ],
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(view),
            child: view == 0
                ? yearPager()
                : view == 1
                    ? monthPager()
                    : timelinePager(),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton(onPressed: _jumpToday, child: const Text('Hari Ini')),
          TextButton(onPressed: calendars, child: const Text('Kalender')),
          TextButton(
            onPressed: inbox,
            child: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: red,
              label: Text('$unread'),
              child: const Text('Kotak Masuk  '),
            ),
          ),
        ]),
      ),
    );
  }

  Widget yearPager() => PageView.builder(
        controller: _yearCtrl,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (p) => setState(() {
          final targetYear = _anchor.year + (p - _basePage);
          sel = DateTime(targetYear, sel.month, 1);
        }),
        itemBuilder: (c, p) => year(_anchor.year + (p - _basePage)),
      );

  Widget year(int y) => LayoutBuilder(
        builder: (context, box) => ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            Text('$y', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: red)),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: box.maxWidth > 600 ? 1.2 : .82,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (var m = 1; m <= 12; m++)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _switchView(1, DateTime(y, m, 1)),
                    child: FittedBox(alignment: Alignment.topCenter, child: mini(y, m)),
                  ),
              ],
            ),
          ],
        ),
      );

  Widget mini(int y, int m) {
    final offset = DateTime(y, m).weekday % 7;
    final count = DateTime(y, m + 1, 0).day;
    return SizedBox(
      width: 140,
      height: 150,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(bulan[m - 1], style: const TextStyle(fontSize: 17, color: red, fontWeight: FontWeight.w600)),
        Wrap(children: [
          for (var i = 0; i < offset + count; i++)
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: i >= offset && same(DateTime(y, m, i - offset + 1), DateTime.now()) ? const BoxDecoration(color: red, shape: BoxShape.circle) : null,
              child: i < offset
                  ? null
                  : Text('${i - offset + 1}', style: TextStyle(fontSize: 10, color: same(DateTime(y, m, i - offset + 1), DateTime.now()) ? Colors.white : null)),
            ),
        ]),
      ]),
    );
  }

  Widget cell(DateTime d, {bool dots = true}) {
    final selected = same(d, sel), today = same(d, DateTime.now());
    final h = toHijri(d);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => sel = d),
      child: SizedBox(
        height: 58,
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? (today ? red : Theme.of(context).colorScheme.onSurface) : Colors.transparent,
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontSize: 17,
                fontWeight: selected || today ? FontWeight.w600 : FontWeight.normal,
                color: selected
                    ? Theme.of(context).colorScheme.surface
                    : today
                        ? red
                        : Theme.of(context).colorScheme.onSurface,
              ),
              child: Text('${d.day}'),
            ),
          ),
          if (showHijri) Text(h.$1 == 1 ? hijri[h.$2 - 1] : '${h.$1}', maxLines: 1, overflow: TextOverflow.clip, style: const TextStyle(fontSize: 9, color: Colors.grey)),
          if (dots)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final e in on(d).take(3)) Container(width: 5, height: 5, margin: const EdgeInsets.all(1), decoration: BoxDecoration(color: e.color, shape: BoxShape.circle)),
            ]),
        ]),
      ),
    );
  }

  Widget monthPager() => PageView.builder(
        controller: _monthCtrl,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (p) => setState(() {
          final target = DateTime(_anchor.year, _anchor.month + (p - _basePage), 1);
          final maxDay = DateTime(target.year, target.month + 1, 0).day;
          sel = DateTime(target.year, target.month, sel.day.clamp(1, maxDay));
        }),
        itemBuilder: (c, p) {
          final m = DateTime(_anchor.year, _anchor.month + (p - _basePage), 1);
          return month(m);
        },
      );

  Widget month(DateTime m) {
    final offset = DateTime(m.year, m.month).weekday % 7;
    final count = DateTime(m.year, m.month + 1, 0).day;
    final total = ((offset + count) / 7).ceil() * 7;
    final activeDate = m.year == sel.year && m.month == sel.month ? sel : m;
    final list = on(activeDate);
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(bulan[m.month - 1], style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold))),
        Row(children: [for (final h in hari) Expanded(child: Text(h, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.grey)))]),
        for (var r = 0; r < total; r += 7)
          Row(children: [
            for (var i = r; i < r + 7; i++) Expanded(child: i < offset || i >= offset + count ? const SizedBox() : cell(DateTime(m.year, m.month, i - offset + 1))),
          ]),
        const Divider(),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(tanggal(activeDate), style: const TextStyle(fontWeight: FontWeight.w600))),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: Column(
            key: ValueKey('${activeDate.toIso8601String()}_${list.length}'),
            children: [
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Tidak Ada Acara'))),
              for (final e in list) tile(e, activeDate),
            ],
          ),
        ),
      ],
    );
  }

  Widget check(Ev e, DateTime d) => InkWell(
        onTap: () => change(() => e.toggle(d)),
        child: Icon(e.isDone(d) ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, color: e.color, size: 20),
      );

  Widget tile(Ev e, DateTime d, [VoidCallback? tap]) => ListTile(
        leading: e.b('task') ? check(e, d) : Container(width: 4, height: 36, color: e.color),
        title: Text(e.title),
        subtitle: e.s('loc').isEmpty ? null : Text(e.s('loc')),
        trailing: Text(e.b('allDay') ? 'Seharian' : jam(e.start)),
        onTap: tap ?? () => edit(e),
      );

  Widget timelinePager() => PageView.builder(
        controller: _timeCtrl,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (p) => setState(() {
          final delta = p - _basePage;
          sel = view == 2
              ? plus(_anchor, -(_anchor.weekday % 7) + delta * 7)
              : plus(_anchor, delta);
        }),
        itemBuilder: (c, p) {
          final delta = p - _basePage;
          final target = view == 2
              ? plus(_anchor, -(_anchor.weekday % 7) + delta * 7)
              : plus(_anchor, delta);
          return timeline(target);
        },
      );

  Widget timeline(DateTime focus) {
    final first = view == 2 ? plus(focus, -(focus.weekday % 7)) : focus;
    final days = List.generate(view == 2 ? 7 : 1, (i) => plus(first, i));
    final week = plus(focus, -(focus.weekday % 7));
    final now = DateTime.now();
    final top = now.hour * 60.0 + now.minute;
    return Column(children: [
      Row(children: [
        for (var i = 0; i < 7; i++) Expanded(child: Column(children: [Text(hari[i], style: const TextStyle(fontSize: 11)), cell(plus(week, i), dots: false)])),
      ]),
      if (days.any((d) => on(d).any((e) => e.b('allDay'))))
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 90),
          child: ListView(shrinkWrap: true, children: [for (final d in days) for (final e in on(d).where((e) => e.b('allDay'))) tile(e, d)]),
        ),
      const Divider(height: 1),
      Expanded(
        child: SingleChildScrollView(
          controller: scroll,
          physics: const BouncingScrollPhysics(),
          child: LayoutBuilder(builder: (context, box) {
            final width = (box.maxWidth - 50) / days.length;
            return SizedBox(
              height: 1500,
              child: Stack(children: [
                for (var h = 0; h < 24; h++) ...[
                  Positioned(top: h * 60.0, left: 4, child: Text('${two(h)}.00', style: const TextStyle(fontSize: 11, color: Colors.grey))),
                  Positioned(top: h * 60.0 + 7, left: 50, right: 0, child: Container(height: .5, color: Colors.grey.withValues(alpha: .4))),
                ],
                const Positioned(top: 1433, left: 4, child: Text('23.59', style: TextStyle(fontSize: 11, color: Colors.grey))),
                for (final (i, d) in days.indexed) ...blocks(d, 50 + i * width, width),
                if (days.any((d) => same(d, now))) ...[
                  Positioned(top: top + 7, left: 50, right: 0, child: Container(height: 1, color: red)),
                  Positioned(top: top + 3.5, left: 46, child: const CircleAvatar(radius: 4, backgroundColor: red)),
                ],
              ]),
            );
          }),
        ),
      ),
    ]);
  }

  /// Susun acara yang bertumpuk ke beberapa lajur.
  List<Widget> blocks(DateTime d, double left, double width) {
    final list = on(d).where((e) => !e.b('allDay')).toList();
    final ends = <int>[];
    final lanes = <(Ev, int, int, int)>[];
    for (final e in list) {
      final a = same(e.start, d) || e.n('repeat') > 0 ? e.start.hour * 60 + e.start.minute : 0;
      final raw = same(e.end, d) || e.n('repeat') > 0 ? e.end.hour * 60 + e.end.minute : 1440;
      final z = raw < a + 30 ? a + 30 : raw;
      var lane = ends.indexWhere((x) => x <= a - e.n('travel'));
      if (lane < 0) {
        lane = ends.length;
        ends.add(z);
      } else {
        ends[lane] = z;
      }
      lanes.add((e, a, z, lane));
    }
    final w = width / (ends.isEmpty ? 1 : ends.length);
    return [
      for (final (e, a, z, lane) in lanes) ...[
        if (e.n('travel') > 0)
          Positioned(top: a - e.n('travel') + 7, left: left + lane * w, width: w - 2, height: e.n('travel').toDouble(), child: ClipRect(child: CustomPaint(painter: Hatch(e.color)))),
        Positioned(
          top: a + 7,
          left: left + lane * w,
          width: w - 2,
          height: (z - a).toDouble(),
          child: GestureDetector(
            onTap: () => edit(e),
            child: Container(
              clipBehavior: Clip.hardEdge,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(color: e.color.withValues(alpha: .18), border: Border(left: BorderSide(color: e.color, width: 3))),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (e.b('task') && w > 36) check(e, d),
                Expanded(
                  child: Text('${e.title}\n${e.s('loc')}', maxLines: z - a < 45 ? 1 : 3, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, decoration: e.isDone(d) ? TextDecoration.lineThrough : null)),
                ),
              ]),
            ),
          ),
        ),
      ],
    ];
  }

  void search() {
    var q = '';
    sheet(StatefulBuilder(builder: (c, set) {
      final found = events.where((e) => visible(e) && '${e.title} ${e.s('loc')}'.toLowerCase().contains(q.toLowerCase())).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return Column(children: [
        Padding(padding: const EdgeInsets.all(16), child: CupertinoSearchTextField(placeholder: 'Cari judul atau lokasi', autofocus: true, style: TextStyle(color: Theme.of(c).colorScheme.onSurface), onChanged: (v) => set(() => q = v))),
        Expanded(
          child: ListView(children: [
            for (final e in found) ...[
              Padding(padding: const EdgeInsets.only(left: 16, top: 8), child: Text(tanggal(e.start))),
              tile(e, e.start, () {
                Navigator.pop(c);
                _switchView(3, e.start);
              }),
            ],
          ]),
        ),
      ]);
    }));
  }

  void calendars() => sheet(StatefulBuilder(builder: (c, set) {
        void update(VoidCallback f) {
          change(f);
          set(() {});
        }

        return Material(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Kalender', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Padding(padding: EdgeInsets.only(top: 12), child: Text('Akun: Di iPhone Saya')),
            for (final (i, cal) in cals.indexed)
              ListTile(
                leading: Icon(hidden.contains(i) ? CupertinoIcons.circle : CupertinoIcons.checkmark_circle_fill, color: cal.$2),
                title: Text(cal.$1),
                onTap: () => update(() => hidden.contains(i) ? hidden.remove(i) : hidden.add(i)),
                trailing: IconButton(
                  icon: const Icon(CupertinoIcons.info, color: red),
                  onPressed: () => showCupertinoDialog<void>(
                    context: c,
                    builder: (x) => CupertinoAlertDialog(
                      title: Text(cal.$1),
                      content: Text('${events.where((e) => e.n('cal') == i).length} item tersimpan'),
                      actions: [CupertinoDialogAction(onPressed: () => Navigator.pop(x), child: const Text('OK'))],
                    ),
                  ),
                ),
              ),
            SwitchListTile(title: const Text('Kalender Hijriah'), value: showHijri, activeThumbColor: Colors.white, activeTrackColor: red, onChanged: (v) => update(() => showHijri = v)),
            ListTile(
              title: const Text('Tema'),
              trailing: DropdownButton<ThemeMode>(
                value: themeMode.value,
                items: const [
                  DropdownMenuItem(value: ThemeMode.system, child: Text('Sistem')),
                  DropdownMenuItem(value: ThemeMode.light, child: Text('Terang')),
                  DropdownMenuItem(value: ThemeMode.dark, child: Text('Gelap')),
                ],
                onChanged: (v) => update(() => themeMode.value = v!),
              ),
            ),
            ListTile(
              title: const Text('Pratinjau Widget & StandBy'),
              trailing: const Icon(CupertinoIcons.chevron_forward),
              onTap: () => Navigator.push(c, CupertinoPageRoute<void>(builder: (x) => Widgets(events: on(DateTime.now())))),
            ),
          ]),
        );
      }));

  void inbox() {
    var tab = 0;
    sheet(StatefulBuilder(builder: (c, set) {
      final list = events.where((e) => tab == 0 ? e.n('inv') == 1 : e.n('inv') > 1).toList();
      return Material(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: CupertinoSlidingSegmentedControl<int>(groupValue: tab, children: const {0: Text('Baru'), 1: Text('Dibalas')}, onValueChanged: (v) => set(() => tab = v!)),
          ),
          Expanded(
            child: ListView(children: [
              if (list.isEmpty) const Center(child: Text('Tidak ada undangan')),
              for (final e in list)
                ListTile(
                  title: Text(e.title),
                  subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${tanggal(e.start)}, ${jam(e.start)}'),
                    Wrap(children: [
                      for (final (i, t) in ['Terima', 'Mungkin', 'Tolak'].indexed)
                        TextButton(
                          onPressed: () {
                            change(() => e.data['inv'] = i + 2);
                            set(() {});
                          },
                          child: Text(e.n('inv') == i + 2 ? '✓ $t' : t),
                        ),
                    ]),
                  ]),
                ),
            ]),
          ),
        ]),
      );
    }));
  }
}

class Hatch extends CustomPainter {
  Hatch(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withValues(alpha: .5);
    for (var x = -size.height; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(Hatch old) => old.color != color;
}

class EventForm extends StatefulWidget {
  const EventForm({super.key, this.event, required this.initial, required this.onSave, required this.onDelete});
  final Ev? event;
  final DateTime initial;
  final ValueChanged<Ev> onSave;
  final VoidCallback onDelete;
  @override
  State<EventForm> createState() => _FormState();
}

class _FormState extends State<EventForm> {
  late final Map<String, dynamic> d = Map.of(widget.event?.data ?? make('', widget.initial).data);

  Widget group(List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Material(color: card(context), borderRadius: BorderRadius.circular(12), clipBehavior: Clip.antiAlias, child: Column(children: children)),
      );

  Widget field(String key, String hint, {int lines = 1}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextFormField(initialValue: d[key] as String? ?? '', maxLines: lines, decoration: InputDecoration(hintText: hint, border: InputBorder.none), onChanged: (v) => d[key] = v),
      );

  Widget pick(String key, String label, Map<int, String> options, [int fallback = 0]) => ListTile(
        title: Text(label),
        trailing: DropdownButton<int>(
          value: d[key] as int? ?? fallback,
          underline: const SizedBox(),
          items: [for (final o in options.entries) DropdownMenuItem(value: o.key, child: Text(o.value))],
          onChanged: (v) => setState(() => d[key] = v),
        ),
      );

  Widget toggle(String key, String label) => SwitchListTile(
      title: Text(label), value: d[key] as bool? ?? false, activeThumbColor: Colors.white, activeTrackColor: red, onChanged: (v) => setState(() => d[key] = v));

  Widget date(String key, String label) {
    final value = DateTime.parse(d[key] as String);
    final allDay = d['allDay'] == true;
    return ListTile(
      title: Text(label),
      trailing: Text(allDay ? tanggal(value) : '${tanggal(value)}  ${jam(value)}'),
      onTap: () => showCupertinoModalPopup<void>(
        context: context,
        builder: (c) => Container(
          height: 280,
          color: card(context),
          child: CupertinoDatePicker(
            mode: allDay ? CupertinoDatePickerMode.date : CupertinoDatePickerMode.dateAndTime,
            initialDateTime: value,
            use24hFormat: true,
            onDateTimeChanged: (v) => setState(() {
              if (key == 'start') {
                final length = DateTime.parse(d['end'] as String).difference(DateTime.parse(d['start'] as String));
                d['end'] = v.add(length).toIso8601String();
              }
              d[key] = v.toIso8601String();
            }),
          ),
        ),
      ),
    );
  }

  void submit() {
    final start = DateTime.parse(d['start'] as String);
    if (d['allDay'] == true) {
      d['start'] = day(start).toIso8601String();
      d['end'] = day(start).add(const Duration(days: 1)).subtract(const Duration(seconds: 1)).toIso8601String();
    } else if (DateTime.parse(d['end'] as String).isBefore(start)) {
      d['end'] = start.toIso8601String();
    }
    widget.onSave(Ev(d));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final task = d['task'] == true;
    return Scaffold(
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8),
          child: Row(children: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            Expanded(
              child: CupertinoSlidingSegmentedControl<bool>(groupValue: task, children: const {false: Text('Acara'), true: Text('Pengingat')}, onValueChanged: (v) => setState(() => d['task'] = v)),
            ),
            TextButton(onPressed: submit, child: Text(widget.event == null ? 'Tambah' : 'Simpan')),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            group([field('title', 'Judul'), if (!task) field('loc', 'Lokasi atau Panggilan Video')]),
            group([
              toggle('allDay', 'Seharian'),
              date('start', task ? 'Waktu' : 'Mulai'),
              if (!task) date('end', 'Selesai'),
              if (!task) pick('tz', 'Zona Waktu', const {0: 'WIB', 1: 'WITA', 2: 'WIT'}),
              pick('repeat', 'Ulangi', const {0: 'Tidak', 1: 'Harian', 2: 'Mingguan', 3: 'Bulanan', 4: 'Tahunan'}),
              if (!task) pick('travel', 'Waktu Tempuh', const {0: 'Tidak Ada', 15: '15 menit', 30: '30 menit', 60: '1 jam'}),
            ]),
            group([
              pick('cal', 'Kalender', {for (final (i, c) in cals.indexed) i: '● ${c.$1}'}),
              Container(height: 3, color: cals[d['cal'] as int? ?? 0].$2),
              if (!task) field('guests', 'Undang peserta (email)'),
            ]),
            group([
              pick('alert', 'Peringatan', alerts, -1),
              pick('alert2', 'Peringatan Kedua', alerts, -1),
              if (!task) pick('busy', 'Tampilkan Sebagai', const {0: 'Sibuk', 1: 'Tersedia'}),
            ]),
            group([field('url', 'URL'), field('note', 'Catatan', lines: 4)]),
            if (widget.event != null)
              group([
                ListTile(
                  title: const Text('Hapus', textAlign: TextAlign.center, style: TextStyle(color: red)),
                  onTap: () {
                    widget.onDelete();
                    Navigator.pop(context);
                  },
                ),
              ]),
          ]),
        ),
      ]),
    );
  }
}

class Widgets extends StatelessWidget {
  const Widgets({super.key, required this.events});
  final List<Ev> events;

  Widget list(int max) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (events.isEmpty) const Text('Tidak ada acara'),
        for (final e in events.take(max))
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.only(left: 6),
            decoration: BoxDecoration(border: Border(left: BorderSide(color: e.color, width: 3))),
            child: Text('${e.title}\n${e.b('allDay') ? 'Seharian' : jam(e.start)}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
          ),
      ]);

  Widget date() {
    final now = DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(hari[now.weekday % 7].toUpperCase(), style: const TextStyle(color: red, fontWeight: FontWeight.bold)),
      Text('${now.day}', style: const TextStyle(fontSize: 34)),
    ]);
  }

  Widget box(BuildContext context, double width, Widget child) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: width,
          height: 160,
          padding: const EdgeInsets.all(14),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(color: card(context), borderRadius: BorderRadius.circular(24)),
          child: child,
        ),
      );

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
      child: Scaffold(
        appBar: AppBar(title: const Text('Widget & StandBy')),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            const Text('Kecil'),
            box(context, 160, Column(crossAxisAlignment: CrossAxisAlignment.start, children: [date(), list(1)])),
            const SizedBox(height: 16),
            const Text('Sedang'),
            box(context, 340, Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: date()), Expanded(flex: 2, child: list(3))])),
            const SizedBox(height: 16),
            const Text('StandBy (horizontal)'),
            FittedBox(
              child: Container(
                width: 640,
                height: 300,
                padding: const EdgeInsets.all(24),
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(36), border: Border.all(color: Colors.grey)),
                child: DefaultTextStyle(
                  style: const TextStyle(color: Colors.white),
                  child: Row(children: [
                    Expanded(
                      child: Center(
                        child: StreamBuilder(
                          stream: Stream.periodic(const Duration(seconds: 1)),
                          builder: (context, snapshot) => FittedBox(child: Text(jam(DateTime.now()), style: const TextStyle(color: red, fontSize: 100, fontWeight: FontWeight.bold))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(child: list(5)),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ));
}
