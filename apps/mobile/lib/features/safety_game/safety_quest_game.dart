// =============================================================================
//  SAFETY QUEST  -  hazard-awareness mini game (Flutter + Flame)
//
//  1) pubspec.yaml  ->  dependencies:
//        flame: ^1.18.0
//
//  2) Copy this file into your project (e.g. lib/game/safety_quest_game.dart)
//
//  3) Open it from anywhere in your existing app:
//        Navigator.push(context,
//          MaterialPageRoute(builder: (_) => const SafetyQuestScreen()));
//
//  No images / audio / 3D models are used. Everything is drawn with the
//  Canvas in a low-poly style, so storage ~0 MB and RAM stays very small.
//  Missions: Flood, Fire, Earthquake (+ quiz + safety points).
// =============================================================================
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ----------------------------------------------------------------- helpers ---
Color _c(int rgb, [double a = 1]) =>
    Color(0xFF000000 | rgb).withAlpha((a * 255).round());

enum Phase { menu, playing, quiz, result }

// -------------------------------------------------------------------- data ---
class QuizQ {
  const QuizQ(this.q, this.options, this.answer, this.tip);
  final String q;
  final List<String> options;
  final int answer;
  final String tip;
}

class Mission {
  const Mission({
    required this.id,
    required this.title,
    required this.icon,
    required this.steps,
    required this.reward,
    required this.quiz,
  });
  final int id;
  final String title;
  final IconData icon;
  final List<String> steps;
  final int reward;
  final QuizQ quiz;
}

const List<Mission> missions = [
  Mission(
    id: 0,
    title: 'FLOOD SURVIVAL',
    icon: Icons.water,
    reward: 100,
    steps: [
      'Move to higher ground.',
      'Never walk or drive through floodwater.',
      'Stay away from rivers & flooded roads.',
      'Follow official evacuation instructions.',
      'Never enter a flooded building.',
    ],
    quiz: QuizQ(
      'Flood water is rising on your road. What is the safest action?',
      ['Drive through it quickly', 'Move to higher ground', 'Wade across to check'],
      1,
      'Even shallow moving water can knock you over. Turn around, don\'t drown!',
    ),
  ),
  Mission(
    id: 1,
    title: 'FIRE ESCAPE',
    icon: Icons.local_fire_department,
    reward: 150,
    steps: [
      'Stay calm and alert an adult.',
      'Stay low under smoke.',
      'Never hide in rooms or cupboards.',
      'Leave the building immediately.',
      'Call emergency services safely with an adult.',
    ],
    quiz: QuizQ(
      'You discover smoke in your house. Safest action?',
      ['Hide in a cupboard', 'Stay low under smoke & exit fast', 'Take the lift'],
      1,
      'Never hide in rooms or cupboards and never use lifts during a fire.',
    ),
  ),
  Mission(
    id: 2,
    title: 'EARTHQUAKE SAFETY',
    icon: Icons.vibration,
    reward: 200,
    steps: [
      'DROP to the ground.',
      'COVER your head & neck under a sturdy desk.',
      'HOLD ON until shaking stops.',
      'Stay away from windows & falling objects.',
      'Evacuate carefully after shaking stops.',
    ],
    quiz: QuizQ(
      'The ground starts shaking while you are indoors. What do you do?',
      ['Run outside right away', 'Stand next to a window', 'Drop, Cover and Hold On'],
      2,
      'Drop, Cover and Hold On protects you from falling objects.',
    ),
  ),
];

// -------------------------------------------------------------------- game ---
class SafetyQuestGame extends FlameGame {
  SafetyQuestGame() {
    for (var i = 0; i < _n; i++) {
      _rx[i] = rnd.nextDouble() * W;
      _ry[i] = rnd.nextDouble() * H;
    }
  }

  // virtual world size (scaled to fit any phone screen)
  static const double W = 800, H = 450;
  static const int _n = 70;

  // UI state (listened to by Flutter widgets)
  final points = ValueNotifier<int>(0);
  final phase = ValueNotifier<Phase>(Phase.menu);
  final done = ValueNotifier<int>(0);
  final message = ValueNotifier<String>('');
  final crouch = ValueNotifier<bool>(false);
  final atExit = ValueNotifier<bool>(false);
  final quakeStage = ValueNotifier<int>(0);

  // joystick input (-1..1)
  double inX = 0, inY = 0;

  Mission? mission;
  bool lastQuizOk = false;

  // player + level state
  double px = 0, py = 0, walkT = 0, t = 0, water = 430, smokeM = 0;
  double holdT = 0, msgT = 0;
  int face = 1;
  bool moving = false, shaking = false, completed = false, crouchedOnce = false;

  final rnd = math.Random(7);
  final _p = Paint();
  final _tp = <String, TextPainter>{};

  // rain (raw points = very cheap to draw)
  final _rx = Float32List(_n), _ry = Float32List(_n);
  final _rain = Float32List(_n * 4);

  late final Paint _skyFlood = Paint()
    ..shader = ui.Gradient.linear(const Offset(0, 0), const Offset(0, H),
        [_c(0x7F9BB3), _c(0x2F4C66)]);
  late final Paint _fireWall = Paint()
    ..shader = ui.Gradient.linear(const Offset(0, 0), const Offset(0, 300),
        [_c(0x9A3B2C), _c(0x6B2519)]);
  late final Path _hill = Path()
    ..moveTo(-20, 330)
    ..lineTo(400, 330)
    ..lineTo(650, 190)
    ..lineTo(W + 20, 190)
    ..lineTo(W + 20, H + 20)
    ..lineTo(-20, H + 20)
    ..close();

  // ---------------------------------------------------------------- paints ---
  Paint _f(int rgb, [double a = 1]) {
    _p.shader = null;
    _p.style = PaintingStyle.fill;
    _p.color = _c(rgb, a);
    return _p;
  }

  Paint _s(int rgb, double w, [double a = 1]) {
    _p.shader = null;
    _p.style = PaintingStyle.stroke;
    _p.strokeWidth = w;
    _p.strokeCap = StrokeCap.round;
    _p.color = _c(rgb, a);
    return _p;
  }

  void _text(Canvas c, String s, double x, double y,
      {double size = 14, int color = 0xFFFFFF}) {
    final key = '$s|$size|$color';
    final tp = _tp.putIfAbsent(key, () {
      return TextPainter(
        text: TextSpan(
          text: s,
          style: TextStyle(
              color: _c(color), fontSize: size, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
    });
    tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
  }

  // ------------------------------------------------------------ game flow ---
  void flash(String m, [double secs = 2.5]) {
    message.value = m;
    msgT = secs;
  }

  void startMission(Mission m) {
    mission = m;
    done.value = 0;
    crouch.value = false;
    atExit.value = false;
    quakeStage.value = 0;
    water = 430;
    smokeM = 0;
    shaking = false;
    holdT = 0;
    t = 0;
    walkT = 0;
    completed = false;
    crouchedOnce = false;
    inX = 0;
    inY = 0;
    message.value = '';
    switch (m.id) {
      case 0:
        px = 70;
        py = 330;
        flash('Heavy rain! Water is rising. Move to higher ground!', 4);
        break;
      case 1:
        px = 70;
        py = 360;
        flash('Smoke fills the hallway! Stay low and reach the EXIT.', 4);
        break;
      default:
        px = 170;
        py = 372;
        shaking = true;
        flash('EARTHQUAKE! Tap DROP, then COVER, then HOLD ON.', 4);
    }
    phase.value = Phase.playing;
  }

  void toMenu() {
    inX = 0;
    inY = 0;
    shaking = false;
    phase.value = Phase.menu;
  }

  void _complete() {
    if (completed || mission == null) return;
    completed = true;
    shaking = false;
    final m = mission!;
    done.value = m.steps.length;
    points.value += m.reward;
    flash('MISSION COMPLETED!  +${m.reward} SAFETY POINTS', 3);
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(milliseconds: 1300), () {
      if (phase.value == Phase.playing && mission == m) phase.value = Phase.quiz;
    });
  }

  void answerQuiz(int i) {
    final ok = i == mission!.quiz.answer;
    lastQuizOk = ok;
    if (ok) points.value += 50;
    phase.value = Phase.result;
  }

  void callForHelp() {
    if (mission?.id != 1 || completed) return;
    _complete();
  }

  void quakeAction(int i) {
    if (phase.value != Phase.playing || completed) return;
    final s = quakeStage.value;
    if (i == s) {
      quakeStage.value = s + 1;
      done.value = s + 1;
      if (i == 0) {
        crouch.value = true;
        flash('Good! Now COVER your head and neck under the desk.');
      } else if (i == 1) {
        flash('Now HOLD ON to the desk leg until the shaking stops.');
      } else {
        holdT = 0;
        flash('Hold on... stay put until the shaking stops.', 3);
      }
    } else {
      flash('Follow the order:  DROP  >  COVER  >  HOLD ON');
    }
  }

  // --------------------------------------------------------------- update ---
  @override
  void update(double dt) {
    super.update(dt);
    if (dt > 0.05) dt = 0.05;
    if (msgT > 0) {
      msgT -= dt;
      if (msgT <= 0) message.value = '';
    }
    if (phase.value != Phase.playing || mission == null || completed) return;
    t += dt;
    switch (mission!.id) {
      case 0:
        _updFlood(dt);
        break;
      case 1:
        _updFire(dt);
        break;
      default:
        _updQuake(dt);
    }
  }

  double _terrain(double x) {
    if (x <= 400) return 330;
    if (x >= 650) return 190;
    return 330 - (x - 400) / 250 * 140;
  }

  void _walk(double dx, double dt) {
    moving = dx.abs() > 0.1;
    if (moving) {
      face = dx > 0 ? 1 : -1;
      walkT += dt;
    }
  }

  void _updFlood(double dt) {
    for (var i = 0; i < _n; i++) {
      _ry[i] += 520 * dt;
      _rx[i] -= 60 * dt;
      if (_ry[i] > H) {
        _ry[i] = -10;
        _rx[i] = rnd.nextDouble() * (W + 80);
      }
      _rain[i * 4] = _rx[i];
      _rain[i * 4 + 1] = _ry[i];
      _rain[i * 4 + 2] = _rx[i] - 3;
      _rain[i * 4 + 3] = _ry[i] + 12;
    }
    water = math.max(300, 430 - t * 5.2);
    final inWater = py > water + 4;
    px = (px + inX * (inWater ? 60 : 150) * dt).clamp(30.0, 760.0);
    py = _terrain(px);
    _walk(inX, dt);
    if (inWater) flash("Don't walk through flood water! Move higher!", 1.5);
    final prog = ((px - 70) / 620).clamp(0.0, 1.0);
    final d = (prog * 4).floor();
    if (d > done.value) done.value = d;
    if (px >= 690) _complete();
  }

  void _updFire(double dt) {
    if (crouch.value) crouchedOnce = true;
    if (atExit.value) {
      moving = false;
      return;
    }
    final sp = crouch.value ? 85.0 : 150.0;
    px = (px + inX * sp * dt).clamp(30.0, 760.0);
    py = (py + inY * sp * dt * 0.7).clamp(315.0, 405.0);
    _walk(inX, dt);

    if (!crouch.value && px > 200) {
      smokeM += dt * 0.22;
    } else {
      smokeM = math.max(0, smokeM - dt * 0.3);
    }
    if (smokeM >= 1) {
      smokeM = 0;
      px = 70;
      py = 360;
      flash('Too much smoke! Stay LOW under the smoke.', 3);
    } else if (!crouch.value && smokeM > 0.3) {
      flash('Smoke is dangerous - tap STAY LOW!', 1.5);
    }

    var d = 0;
    if (t > 1.5) d = 1;
    if (crouchedOnce) d = 2;
    if (px > 400 && d >= 2) d = 3;
    if (px >= 690) {
      d = 4;
      atExit.value = true;
      flash('You are outside! Call emergency services with an adult.', 4);
    }
    if (d > done.value) done.value = d;
  }

  void _updQuake(double dt) {
    moving = false;
    if (quakeStage.value >= 2) {
      final dx = 400 - px;
      px += dx.sign * math.min(dx.abs(), 140 * dt);
    }
    if (quakeStage.value == 3) {
      holdT += dt;
      if (holdT >= 3) {
        shaking = false;
        _complete();
      }
    }
  }

  // --------------------------------------------------------------- render ---
  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final s = math.min(size.x / W, size.y / H);
    canvas.save();
    canvas.translate((size.x - W * s) / 2, (size.y - H * s) / 2);
    canvas.scale(s);
    canvas.clipRect(const Rect.fromLTWH(0, 0, W, H));
    final m = mission;
    if (m == null || phase.value == Phase.menu) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, W, H), _f(0x0B1F33));
    } else {
      if (shaking) {
        canvas.translate(
            (rnd.nextDouble() - .5) * 10, (rnd.nextDouble() - .5) * 10);
      }
      switch (m.id) {
        case 0:
          _drawFlood(canvas);
          break;
        case 1:
          _drawFire(canvas);
          break;
        default:
          _drawQuake(canvas);
      }
    }
    canvas.restore();
  }

  void _house(Canvas c, double x, double ground, int wall, int roof) {
    c.drawRect(Rect.fromLTWH(x, ground - 60, 70, 60), _f(wall));
    final r = Path()
      ..moveTo(x - 7, ground - 60)
      ..lineTo(x + 35, ground - 98)
      ..lineTo(x + 77, ground - 60)
      ..close();
    c.drawPath(r, _f(roof));
    c.drawRect(Rect.fromLTWH(x + 8, ground - 42, 18, 18), _f(0xBFE3F5));
    c.drawRect(Rect.fromLTWH(x + 40, ground - 36, 20, 36), _f(0x8B5A2B));
  }

  void _drawFlood(Canvas c) {
    c.drawRect(const Rect.fromLTWH(-20, -20, W + 40, H + 40), _skyFlood);
    c.drawPath(_hill, _f(0x34C46A));
    c.drawPath(_hill, _s(0x1F8F4A, 3));
    _house(c, 110, 330, 0xF7DE9B, 0xE53935);
    _house(c, 235, 330, 0xF3C9A0, 0x3B6FD6);
    // safe shelter
    c.drawRect(const Rect.fromLTWH(690, 130, 80, 60), _f(0xFFFFFF));
    final roof = Path()
      ..moveTo(682, 130)
      ..lineTo(730, 98)
      ..lineTo(778, 130)
      ..close();
    c.drawPath(roof, _f(0x2FA84F));
    c.drawRect(const Rect.fromLTWH(720, 154, 20, 36), _f(0x1D3F8F));
    _text(c, 'SAFE SHELTER', 730, 82, size: 12, color: 0x7CFFB0);

    _kid(c);

    // water drawn over the player so wading looks real
    c.drawRect(Rect.fromLTWH(-20, water, W + 40, H - water + 20),
        _f(0x1E90C8, .62));
    c.drawRect(Rect.fromLTWH(-20, water, W + 40, 5), _f(0x9BE0FF, .7));
    // rain
    c.drawRawPoints(ui.PointMode.lines, _rain, _s(0xDDEEFF, 1.5, .55));
  }

  void _drawFire(Canvas c) {
    c.drawRect(const Rect.fromLTWH(-20, -20, W + 40, 320), _fireWall);
    c.drawRect(const Rect.fromLTWH(-20, 300, W + 40, H), _f(0x7A4A28));
    c.drawRect(const Rect.fromLTWH(-20, 296, W + 40, 8), _f(0x4B2A14));
    // alarm light
    final pulse = .35 + .25 * math.sin(t * 6);
    c.drawCircle(const Offset(190, 60), 26, _f(0xFF3B3B, pulse));
    c.drawCircle(const Offset(190, 60), 12, _f(0xFF6B6B));
    // exit
    c.drawRect(const Rect.fromLTWH(700, 190, 70, 150), _f(0x12202B));
    c.drawRect(const Rect.fromLTWH(700, 190, 70, 150), _s(0x33FF99, 3));
    c.drawRect(const Rect.fromLTWH(715, 160, 40, 20), _f(0x1E8F5A));
    _text(c, 'EXIT', 735, 170, size: 12, color: 0xFFFFFF);
    // guide arrows
    for (final ax in const [200.0, 300.0, 400.0, 500.0]) {
      final a = Path()
        ..moveTo(ax - 14, 386)
        ..lineTo(ax + 10, 386)
        ..lineTo(ax + 10, 378)
        ..lineTo(ax + 26, 392)
        ..lineTo(ax + 10, 406)
        ..lineTo(ax + 10, 398)
        ..lineTo(ax - 14, 398)
        ..close();
      c.drawPath(a, _f(0x2BFF7A, .9));
    }

    _kid(c);

    // smoke layer + puffs
    c.drawRect(const Rect.fromLTWH(-20, -20, W + 40, 290), _f(0x555555, .38));
    for (var i = 0; i < 6; i++) {
      final x = ((i * 170 + t * 14) % (W + 200)) - 100;
      final y = 70 + (i % 3) * 45 + math.sin(t * .6 + i) * 10;
      c.drawCircle(Offset(x, y), 70, _f(0x6A6A6A, .28));
    }
    if (smokeM > 0) {
      c.drawRect(const Rect.fromLTWH(-20, -20, W + 40, H + 40),
          _f(0x000000, smokeM * .5));
    }
  }

  void _drawQuake(Canvas c) {
    c.drawRect(const Rect.fromLTWH(-20, -20, W + 40, H + 40), _f(0xFFE9A8));
    c.drawRect(const Rect.fromLTWH(-20, 342, W + 40, H), _f(0xC8772E));
    // chalkboard
    c.drawRRect(
        RRect.fromRectXY(const Rect.fromLTWH(250, 40, 300, 120), 6, 6),
        _f(0x8B5A2B));
    c.drawRect(const Rect.fromLTWH(260, 50, 280, 100), _f(0x2F6B3A));
    _text(c, 'DROP · COVER · HOLD ON', 400, 100, size: 20, color: 0xFFFFFF);
    // window
    c.drawRect(const Rect.fromLTWH(630, 50, 120, 130), _f(0x8B5A2B));
    c.drawRect(const Rect.fromLTWH(638, 58, 104, 114), _f(0xBFE3F5));
    c.drawRect(const Rect.fromLTWH(688, 58, 4, 114), _f(0x8B5A2B));
    c.drawRect(const Rect.fromLTWH(638, 112, 104, 4), _f(0x8B5A2B));

    _kid(c);

    // desk drawn in front so the kid is "under" it
    c.drawRect(const Rect.fromLTWH(338, 314, 8, 60), _f(0x6B4220));
    c.drawRect(const Rect.fromLTWH(454, 314, 8, 60), _f(0x6B4220));
    c.drawRRect(
        RRect.fromRectXY(const Rect.fromLTWH(325, 300, 150, 14), 4, 4),
        _f(0x9A6A38));
  }

  /// low-poly kid, flat colours only
  void _kid(Canvas c) {
    final crouching = crouch.value;
    final x = px, y = py;
    final b = moving ? math.sin(walkT * 14).abs() * 2 : 0.0;
    final swing = moving && !crouching ? math.sin(walkT * 14) * 4 : 0.0;
    final legH = crouching ? 10.0 : 22.0;
    final torsoH = crouching ? 18.0 : 24.0;

    c.drawOval(Rect.fromCenter(center: Offset(x, y + 1), width: 38, height: 10),
        _f(0x000000, .25));
    c.drawRect(Rect.fromLTWH(x - 11 + swing, y - legH, 9, legH), _f(0x2B4C9B));
    c.drawRect(Rect.fromLTWH(x + 2 - swing, y - legH, 9, legH), _f(0x2B4C9B));
    c.drawRRect(
        RRect.fromRectXY(
            Rect.fromLTWH(x - 13, y - legH - torsoH - b, 26, torsoH), 5, 5),
        _f(0xE53935));
    c.drawCircle(Offset(x - 15, y - legH - torsoH / 2 - b), 4, _f(0xF2B48D));
    c.drawCircle(Offset(x + 15, y - legH - torsoH / 2 - b), 4, _f(0xF2B48D));
    final hx = x + face * (crouching ? 4 : 0);
    final hy = y - legH - torsoH - 10 - b;
    c.drawCircle(Offset(hx, hy), 11, _f(0xF2B48D));
    c.drawArc(Rect.fromCircle(center: Offset(hx, hy), radius: 11.5), math.pi,
        math.pi, true, _f(0x5A3A22));
    c.drawCircle(Offset(hx + face * 3 - 3, hy + 1), 1.5, _f(0x222222));
    c.drawCircle(Offset(hx + face * 3 + 3, hy + 1), 1.5, _f(0x222222));
  }
}

// ============================================================ FLUTTER SCREEN ==
class SafetyQuestScreen extends StatefulWidget {
  const SafetyQuestScreen({super.key, this.onExit});

  /// optional: called when the user taps Exit on the menu
  final VoidCallback? onExit;

  @override
  State<SafetyQuestScreen> createState() => _SafetyQuestScreenState();
}

class _SafetyQuestScreenState extends State<SafetyQuestScreen> {
  late final SafetyQuestGame game;

  @override
  void initState() {
    super.initState();
    game = SafetyQuestGame();
    SystemChrome.setPreferredOrientations(
        [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _exit() {
    if (widget.onExit != null) {
      widget.onExit!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(child: GameWidget(game: game)),
          Positioned.fill(
            child: ValueListenableBuilder<Phase>(
              valueListenable: game.phase,
              builder: (_, p, __) {
                switch (p) {
                  case Phase.menu:
                    return _Menu(game: game, onExit: _exit);
                  case Phase.playing:
                    return _PlayingUi(game: game);
                  case Phase.quiz:
                    return _Quiz(game: game);
                  case Phase.result:
                    return _Result(game: game);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- UI pieces ---
class _Panel extends StatelessWidget {
  const _Panel({required this.child, this.pad = 10});
  final Widget child;
  final double pad;
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: _c(0x0B1F33, .88),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _c(0x3AD6FF, .35)),
        ),
        child: child,
      );
}

class _Btn extends StatelessWidget {
  const _Btn(this.label, this.onTap,
      {this.icon, this.color = 0x1E8F5A, this.enabled = true});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final int color;
  final bool enabled;
  @override
  Widget build(BuildContext context) => ElevatedButton.icon(
        onPressed: enabled ? onTap : null,
        icon: Icon(icon ?? Icons.play_arrow, size: 18),
        label: Text(label,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        style: ElevatedButton.styleFrom(
          backgroundColor: _c(color),
          foregroundColor: Colors.white,
          disabledBackgroundColor: _c(0x2A3A4A),
          disabledForegroundColor: Colors.white38,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
}

class _Menu extends StatelessWidget {
  const _Menu({required this.game, required this.onExit});
  final SafetyQuestGame game;
  final VoidCallback onExit;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_c(0x0B1F33), _c(0x143A5C)],
        ),
      ),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('SAFETY QUEST',
                    style: TextStyle(
                        color: _c(0xFFC93C),
                        fontSize: 34,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                const Text('PLAY. LEARN. SURVIVE.',
                    style: TextStyle(color: Colors.white70, letterSpacing: 2)),
                const SizedBox(height: 8),
                ValueListenableBuilder<int>(
                  valueListenable: game.points,
                  builder: (_, v, __) => Text('SAFETY POINTS: $v',
                      style: TextStyle(
                          color: _c(0x3AD6FF), fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final m in missions)
                      InkWell(
                        onTap: () => game.startMission(m),
                        borderRadius: BorderRadius.circular(12),
                        child: _Panel(
                          pad: 14,
                          child: SizedBox(
                            width: 120,
                            child: Column(
                              children: [
                                Icon(m.icon, size: 34, color: _c(0xFFC93C)),
                                const SizedBox(height: 6),
                                Text('MISSION 0${m.id + 1}',
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 10)),
                                Text(m.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: onExit,
                  child: const Text('EXIT',
                      style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayingUi extends StatelessWidget {
  const _PlayingUi({required this.game});
  final SafetyQuestGame game;

  @override
  Widget build(BuildContext context) {
    final m = game.mission!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Stack(
          children: [
            // checklist
            Positioned(
              left: 0,
              top: 0,
              child: ValueListenableBuilder<int>(
                valueListenable: game.done,
                builder: (_, d, __) => _Panel(
                  child: SizedBox(
                    width: 200,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MISSION 0${m.id + 1}: ${m.title}',
                            style: TextStyle(
                                color: _c(0xFFC93C),
                                fontSize: 11,
                                fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        for (var i = 0; i < m.steps.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  i < d
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 12,
                                  color: i < d ? _c(0x2BFF7A) : Colors.white38,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(m.steps[i],
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: i < d
                                              ? Colors.white54
                                              : Colors.white)),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // points + close
            Positioned(
              right: 0,
              top: 0,
              child: Row(
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: game.points,
                    builder: (_, v, __) => _Panel(
                      pad: 8,
                      child: Text('SAFETY POINTS: $v',
                          style: TextStyle(
                              color: _c(0x3AD6FF),
                              fontWeight: FontWeight.w800,
                              fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: game.toMenu,
                    child: const _Panel(
                      pad: 6,
                      child: Icon(Icons.close, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            // message banner
            Positioned(
              left: 0,
              right: 0,
              bottom: 4,
              child: Center(
                child: ValueListenableBuilder<String>(
                  valueListenable: game.message,
                  builder: (_, s, __) => s.isEmpty
                      ? const SizedBox.shrink()
                      : _Panel(
                          child: Text(s,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                        ),
                ),
              ),
            ),
            // joystick (flood + fire)
            if (m.id != 2)
              Positioned(
                left: 8,
                bottom: 44,
                child: _Joystick(onChanged: (x, y) {
                  game.inX = x;
                  game.inY = y;
                }),
              ),
            // actions
            Positioned(right: 0, bottom: 44, child: _actions(m)),
          ],
        ),
      ),
    );
  }

  Widget _actions(Mission m) {
    if (m.id == 1) {
      return ValueListenableBuilder<bool>(
        valueListenable: game.atExit,
        builder: (_, ex, __) {
          if (ex) {
            return _Btn('CALL FOR HELP', game.callForHelp,
                icon: Icons.phone_in_talk);
          }
          return ValueListenableBuilder<bool>(
            valueListenable: game.crouch,
            builder: (_, c, __) => _Btn(
              c ? 'STAY LOW: ON' : 'STAY LOW: OFF',
              () => game.crouch.value = !game.crouch.value,
              icon: Icons.arrow_downward,
              color: c ? 0x1E8F5A : 0xB23A3A,
            ),
          );
        },
      );
    }
    if (m.id == 2) {
      return ValueListenableBuilder<int>(
        valueListenable: game.quakeStage,
        builder: (_, s, __) => Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              _Btn(
                const ['DROP', 'COVER', 'HOLD ON'][i],
                () => game.quakeAction(i),
                icon: const [
                  Icons.south,
                  Icons.shield,
                  Icons.pan_tool
                ][i],
                enabled: i >= s,
                color: i == s ? 0x1E8F5A : 0x2B5C8F,
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class _Joystick extends StatefulWidget {
  const _Joystick({required this.onChanged});
  final void Function(double x, double y) onChanged;
  @override
  State<_Joystick> createState() => _JoystickState();
}

class _JoystickState extends State<_Joystick> {
  static const double r = 55;
  Offset knob = Offset.zero;

  void _move(Offset local) {
    var v = local - const Offset(60, 60);
    final d = v.distance;
    if (d > r) v = v / d * r;
    setState(() => knob = v);
    widget.onChanged(v.dx / r, v.dy / r);
  }

  void _end() {
    setState(() => knob = Offset.zero);
    widget.onChanged(0, 0);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (d) => _move(d.localPosition),
        onPanUpdate: (d) => _move(d.localPosition),
        onPanEnd: (_) => _end(),
        onPanCancel: _end,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _c(0xFFFFFF, .12),
                border: Border.all(color: _c(0xFFFFFF, .35), width: 2),
              ),
            ),
            Positioned(
              left: 60 + knob.dx - 24,
              top: 60 + knob.dy - 24,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _c(0x3AD6FF, .75),
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Quiz extends StatelessWidget {
  const _Quiz({required this.game});
  final SafetyQuestGame game;
  @override
  Widget build(BuildContext context) {
    final m = game.mission!;
    return Container(
      color: _c(0x0B1F33, .94),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('THINK SMART. MAKE SAFE DECISIONS.',
                      style: TextStyle(
                          color: _c(0xFFC93C),
                          fontWeight: FontWeight.w900,
                          fontSize: 15)),
                  const SizedBox(height: 10),
                  _Panel(
                    pad: 14,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.quiz.q,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14)),
                        const SizedBox(height: 10),
                        for (var i = 0; i < m.quiz.options.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () => game.answerQuiz(i),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(color: _c(0x3AD6FF, .6)),
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.all(12),
                                ),
                                child: Text(m.quiz.options[i]),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.game});
  final SafetyQuestGame game;
  @override
  Widget build(BuildContext context) {
    final m = game.mission!;
    final ok = game.lastQuizOk;
    final hasNext = m.id < missions.length - 1;
    return Container(
      color: _c(0x0B1F33, .94),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: _Panel(
                pad: 18,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(ok ? Icons.stars : Icons.lightbulb,
                        size: 40, color: _c(ok ? 0xFFC93C : 0x3AD6FF)),
                    const SizedBox(height: 6),
                    Text(ok ? 'SMART CHOICE!  +50 BONUS POINTS' : 'GOOD TRY!',
                        style: TextStyle(
                            color: _c(ok ? 0x2BFF7A : 0xFFC93C),
                            fontWeight: FontWeight.w900,
                            fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(m.quiz.tip,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white)),
                    const SizedBox(height: 10),
                    ValueListenableBuilder<int>(
                      valueListenable: game.points,
                      builder: (_, v, __) => Text('TOTAL SAFETY POINTS: $v',
                          style: TextStyle(
                              color: _c(0x3AD6FF),
                              fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        if (hasNext)
                          _Btn('NEXT MISSION',
                              () => game.startMission(missions[m.id + 1]),
                              icon: Icons.skip_next),
                        _Btn('REPLAY', () => game.startMission(m),
                            icon: Icons.replay, color: 0x2B5C8F),
                        _Btn('MENU', game.toMenu,
                            icon: Icons.home, color: 0x2A3A4A),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
