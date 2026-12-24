import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(const CubeTick());

class CubeTick extends StatefulWidget {
  const CubeTick({super.key});
  @override
  State<CubeTick> createState() => _AppState();
}

class _AppState extends State<CubeTick> {
  ThemeMode mode = ThemeMode.system;
  bool th = true, inspection = false;
  int tab = 0;
  bool busy = false;

  ThemeData theme(Brightness b) => ThemeData(
      useMaterial3: true, colorSchemeSeed: Colors.teal, brightness: b);

  String t(String a, String b) => th ? a : b;

  @override
  Widget build(BuildContext context) {
    final names = [
      t('จับเวลา', 'Timer'),
      t('ประวัติ', 'History'),
      t('สถิติ', 'Stats'),
      t('สูตร', 'Algs'),
      t('ตั้งค่า', 'Settings')
    ];
    const icons = [
      Icons.timer_outlined,
      Icons.history,
      Icons.bar_chart,
      Icons.grid_view,
      Icons.settings_outlined
    ];
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      themeMode: mode,
      home: Scaffold(
        body: SafeArea(
          child: IndexedStack(index: tab, children: [
            TimerPage(
                th: th,
                inspection: inspection,
                onBusy: (v) => setState(() => busy = v)),
            for (var i = 1; i < 4; i++)
              Center(child: Text('${names[i]}: ${t('เร็วๆ นี้', 'coming soon')}')),
            settings(),
          ]),
        ),
        bottomNavigationBar: busy
            ? null
            : NavigationBar(
                selectedIndex: tab,
                onDestinationSelected: (i) => setState(() => tab = i),
                destinations: [
                  for (var i = 0; i < 5; i++)
                    NavigationDestination(icon: Icon(icons[i]), label: names[i])
                ],
              ),
      ),
    );
  }

  Widget settings() => ListView(padding: const EdgeInsets.all(16), children: [
        SwitchListTile(
            title: Text(t('Inspection 15 วินาที', '15s inspection')),
            value: inspection,
            onChanged: (v) => setState(() => inspection = v)),
        SwitchListTile(
            title: const Text('ภาษาไทย'),
            value: th,
            onChanged: (v) => setState(() => th = v)),
        const SizedBox(height: 16),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.system, label: Text(t('ระบบ', 'System'))),
            ButtonSegment(value: ThemeMode.light, label: Text(t('สว่าง', 'Light'))),
            ButtonSegment(value: ThemeMode.dark, label: Text(t('มืด', 'Dark'))),
          ],
          selected: {mode},
          onSelectionChanged: (s) => setState(() => mode = s.first),
        ),
      ]);
}

class TimerPage extends StatefulWidget {
  final bool th, inspection;
  final ValueChanged<bool> onBusy;
  const TimerPage(
      {super.key,
      required this.th,
      required this.inspection,
      required this.onBusy});
  @override
  State<TimerPage> createState() => _TimerState();
}

class _TimerState extends State<TimerPage> {
  final watch = Stopwatch(), inspect = Stopwatch();
  Timer? ticker, holdTimer;
  bool running = false, inspecting = false, holding = false, ready = false;
  int? result;
  bool plus2 = false, dnf = false;
  String scramble = makeScramble();

  @override
  void dispose() {
    ticker?.cancel();
    holdTimer?.cancel();
    super.dispose();
  }

  void tick() {
    ticker?.cancel();
    ticker = Timer.periodic(
        const Duration(milliseconds: 30), (_) => setState(() {}));
  }

  void down() {
    if (running || holding) return;
    setState(() => holding = true);
    if (!widget.inspection || inspecting) {
      holdTimer = Timer(const Duration(milliseconds: 300),
          () => setState(() => ready = true));
    }
  }

  void up() {
    if (!holding) return;
    holdTimer?.cancel();
    final go = ready;
    setState(() => holding = ready = false);
    if (go) {
      start();
    } else if (widget.inspection && !inspecting) {
      inspect
        ..reset()
        ..start();
      setState(() => inspecting = true);
      widget.onBusy(true);
      tick();
    }
  }

  void cancel() {
    holdTimer?.cancel();
    setState(() => holding = ready = false);
  }

  void start() {
    final used = inspecting ? inspect.elapsedMilliseconds : 0;
    plus2 = used > 15000 && used <= 17000;
    dnf = used > 17000;
    inspect.stop();
    watch
      ..reset()
      ..start();
    setState(() {
      inspecting = false;
      running = true;
    });
    widget.onBusy(true);
    tick();
  }

  void stop() {
    if (!running) return;
    watch.stop();
    ticker?.cancel();
    setState(() {
      running = false;
      result = watch.elapsedMilliseconds;
      scramble = makeScramble();
    });
    widget.onBusy(false);
  }

  String format(int ms) {
    final m = ms ~/ 60000, s = ms ~/ 1000 % 60, c = ms ~/ 10 % 100;
    final cs = c.toString().padLeft(2, '0');
    return m > 0 ? '$m:${s.toString().padLeft(2, '0')}.$cs' : '$s.$cs';
  }

  String get display {
    if (inspecting) {
      final ms = inspect.elapsedMilliseconds;
      if (ms > 17000) return 'DNF';
      if (ms > 15000) return '+2';
      return '${15 - ms ~/ 1000}';
    }
    if (running) return format(watch.elapsedMilliseconds);
    if (result == null) return '0.00';
    if (dnf) return 'DNF';
    return plus2 ? '${format(result! + 2000)}+' : format(result!);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final busy = running || inspecting;
    Widget hide(Widget child) => Visibility(
        visible: !busy,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: child);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => stop(),
      child: Column(children: [
        hide(Card(
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: [
              Text(scramble,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19, height: 1.5)),
              const SizedBox(height: 12),
              SizedBox(
                  width: 216,
                  height: 162,
                  child: CustomPaint(painter: NetPainter(scramble))),
              TextButton.icon(
                  onPressed: () => setState(() => scramble = makeScramble()),
                  icon: const Icon(Icons.refresh),
                  label: Text(widget.th ? 'สับใหม่' : 'New scramble')),
            ]),
          ),
        )),
        Expanded(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (_) => down(),
            onPointerUp: (_) => up(),
            onPointerCancel: (_) => cancel(),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(display,
                    style: TextStyle(
                        fontSize: 88,
                        fontWeight: FontWeight.w300,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: ready
                            ? Colors.green
                            : holding
                                ? Colors.red
                                : scheme.onSurface)),
              ),
            ),
          ),
        ),
        hide(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(spacing: 8, children: [
            FilterChip(
                label: const Text('+2'),
                selected: plus2,
                onSelected: result == null
                    ? null
                    : (v) => setState(() => plus2 = v)),
            FilterChip(
                label: const Text('DNF'),
                selected: dnf,
                onSelected:
                    result == null ? null : (v) => setState(() => dnf = v)),
            ActionChip(
                label: Text(widget.th ? 'ลบ' : 'Delete'),
                onPressed: result == null
                    ? null
                    : () => setState(() {
                          result = null;
                          plus2 = dnf = false;
                        })),
          ]),
        )),
      ]),
    );
  }
}

// สุ่ม 20 ท่า ไม่ซ้ำหน้าเดิม และไม่วนแกนเดิมแบบ R L R
String makeScramble() {
  const faces = 'URFDLB';
  final r = Random(), picked = <int>[], out = <String>[];
  while (out.length < 20) {
    final f = r.nextInt(6), n = picked.length;
    if (n > 0 && picked[n - 1] == f) continue;
    if (n > 1 && picked[n - 2] == f && picked[n - 1] % 3 == f % 3) continue;
    picked.add(f);
    out.add(faces[f] + ['', "'", '2'][r.nextInt(3)]);
  }
  return out.join(' ');
}

typedef V = (int, int, int);

// หน้า U R F D L B: (แนวตั้งฉาก, ทิศขวา, ทิศลง, ตำแหน่งในรูปคลี่)
const faceData = <(V, V, V, int, int)>[
  ((0, 1, 0), (1, 0, 0), (0, 0, 1), 3, 0),
  ((1, 0, 0), (0, 0, -1), (0, -1, 0), 6, 3),
  ((0, 0, 1), (1, 0, 0), (0, -1, 0), 3, 3),
  ((0, -1, 0), (1, 0, 0), (0, 0, -1), 3, 6),
  ((-1, 0, 0), (0, 0, 1), (0, -1, 0), 0, 3),
  ((0, 0, -1), (-1, 0, 0), (0, -1, 0), 9, 3),
];

int dot(V a, V b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;

// หมุน 90 องศาตามเข็มรอบแกน n
V turn(V v, V n) {
  final d = dot(n, v);
  return (
    n.$1 * d - (n.$2 * v.$3 - n.$3 * v.$2),
    n.$2 * d - (n.$3 * v.$1 - n.$1 * v.$3),
    n.$3 * d - (n.$1 * v.$2 - n.$2 * v.$1),
  );
}

V cell((V, V, V, int, int) f, int row, int col) {
  final (n, r, d, _, _) = f;
  final x = col - 1, y = row - 1;
  return (
    n.$1 + r.$1 * x + d.$1 * y,
    n.$2 + r.$2 * x + d.$2 * y,
    n.$3 + r.$3 * x + d.$3 * y,
  );
}

class NetPainter extends CustomPainter {
  final String scramble;
  NetPainter(this.scramble);

  @override
  void paint(Canvas canvas, Size size) {
    var stickers = <(V, V, int)>[
      for (var f = 0; f < 6; f++)
        for (var i = 0; i < 9; i++)
          (cell(faceData[f], i ~/ 3, i % 3), faceData[f].$1, f)
    ];
    for (final move in scramble.split(' ')) {
      final n = faceData['URFDLB'.indexOf(move[0])].$1;
      final times = move.endsWith('2') ? 2 : (move.endsWith("'") ? 3 : 1);
      for (var k = 0; k < times; k++) {
        stickers = [
          for (final (p, q, c) in stickers)
            dot(p, n) == 1 ? (turn(p, n), turn(q, n), c) : (p, q, c)
        ];
      }
    }
    final colors = {for (final (p, q, c) in stickers) (p, q): c};
    const palette = [
      Colors.white,
      Colors.red,
      Colors.green,
      Colors.yellow,
      Colors.orange,
      Colors.blue
    ];
    final s = size.width / 12;
    for (final face in faceData) {
      for (var i = 0; i < 9; i++) {
        final c = colors[(cell(face, i ~/ 3, i % 3), face.$1)]!;
        final rect = Rect.fromLTWH(
            (face.$4 + i % 3) * s, (face.$5 + i ~/ 3) * s, s - 1.5, s - 1.5);
        canvas.drawRRect(
            RRect.fromRectAndRadius(rect, const Radius.circular(3)),
            Paint()..color = palette[c]);
      }
    }
  }

  @override
  bool shouldRepaint(NetPainter old) => old.scramble != scramble;
}
