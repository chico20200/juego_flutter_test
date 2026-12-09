import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'game.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const GravityApp());
}

const appTitle = 'Gravity Garden';

class GravityApp extends StatelessWidget {
  const GravityApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: const SplashPage());
}

/// Pantalla de carga: se muestra un momento y pasa al menú.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 1500), () {
      Navigator.of(context)
          .pushReplacement(MaterialPageRoute(builder: (_) => const MenuPage()));
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: Colors.green.shade700,
      body: const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('🌻', style: TextStyle(fontSize: 72)),
        SizedBox(height: 16),
        Text(appTitle,
            style: TextStyle(
                fontSize: 32,
                color: Colors.white,
                fontWeight: FontWeight.bold)),
        SizedBox(height: 24),
        CircularProgressIndicator(color: Colors.white),
        SizedBox(height: 12),
        Text('Cargando...', style: TextStyle(color: Colors.white70)),
      ])));
}

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});
  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  /// Una sola instancia para conservar inventario y logros entre partidas.
  final game = GravityGame();

  Future<void> open(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    setState(() {});
  }

  Widget button(IconData icon, String text, Widget page) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
          width: 240,
          child: FilledButton.icon(
              onPressed: () => open(page),
              icon: Icon(icon),
              label: Text(text),
              style:
                  FilledButton.styleFrom(padding: const EdgeInsets.all(16)))));

  @override
  Widget build(BuildContext context) => Scaffold(
      body: Container(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.green.shade200, Colors.lightGreen.shade50])),
          child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🧑‍🌾', style: TextStyle(fontSize: 64)),
            Text(appTitle, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text('Plantas recolectadas: ${game.totalPlants}   ·   '
                'Logros: ${game.unlocked.length}/${achievements.length}'),
            const SizedBox(height: 24),
            button(Icons.play_arrow, 'Jugar', GamePage(game: game)),
            button(Icons.inventory_2, 'Inventario', InventoryPage(game: game)),
            button(Icons.emoji_events, 'Logros', AchievementsPage(game: game)),
          ]))));
}

class InventoryPage extends StatelessWidget {
  final GravityGame game;
  const InventoryPage({super.key, required this.game});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Inventario')),
      body: ListView(children: [
        for (final p in plants)
          // Las plantas aún no encontradas se muestran ocultas.
          game.inventory.containsKey(p.name)
              ? ListTile(
                  leading: Text(p.emoji, style: const TextStyle(fontSize: 32)),
                  title: Text('${p.name} · ${p.kind}'),
                  subtitle: Text('${p.use}\n📍 ${p.place}'),
                  isThreeLine: true,
                  trailing: Text('x${game.inventory[p.name]}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)))
              : const ListTile(
                  leading: Text('❔', style: TextStyle(fontSize: 32)),
                  title: Text('???'),
                  subtitle: Text('Aún no encuentras esta planta')),
        const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
                'Información educativa: no reemplaza el consejo de un médico.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey))),
      ]));
}

class AchievementsPage extends StatelessWidget {
  final GravityGame game;
  const AchievementsPage({super.key, required this.game});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Logros')),
      body: ListView(children: [
        for (final a in achievements)
          ListTile(
              leading: Icon(
                  game.unlocked.contains(a.title)
                      ? Icons.emoji_events
                      : Icons.lock_outline,
                  color: game.unlocked.contains(a.title)
                      ? Colors.amber
                      : Colors.grey),
              title: Text(a.title),
              subtitle: Text(a.description)),
      ]));
}

class GamePage extends StatefulWidget {
  final GravityGame game;
  const GamePage({super.key, required this.game});
  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  GravityGame get game => widget.game;
  late final Ticker ticker;
  StreamSubscription<AccelerometerEvent>? subscription;
  Offset tilt = Offset.zero;
  double tiltZ = 0;
  Duration? last;
  bool manual = false, sensorError = false, foreground = true;

  /// Planta nueva cuya ficha se muestra con el juego en pausa.
  Plant? discovered;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(tick)..start();
    listen();
  }

  void listen() {
    // Acelerómetro: la inclinación mueve al personaje
    // y una sacudida fuerte lo hace saltar.
    subscription =
        accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
            .listen((e) {
      if (!manual) {
        tilt = Offset(-e.x, e.y);
        tiltZ = e.z;
        final force = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        if (game.running && force > 20) game.jump();
      }
    }, onError: (Object e) {
      if (mounted) {
        setState(() {
          sensorError = true;
          manual = true;
          tilt = Offset.zero;
          tiltZ = 0;
        });
      }
    });
  }

  void tick(Duration now) {
    final dt = last == null
        ? 0.0
        : ((now - last!).inMicroseconds / 1000000).clamp(0.0, .035).toDouble();
    last = now;
    if (!foreground || !game.running) return;
    final event = game.step(tilt, dt);
    if (event == 1) HapticFeedback.selectionClick();
    if (event == -1) HapticFeedback.heavyImpact();
    if (event == 2) message('¡Nivel ${game.level + 1}!');
    if (event == 1 || event == 2) {
      final plant = game.collected!;
      if (game.newSpecies) {
        // Primera vez: se pausa y se muestra la ficha completa.
        discovered = plant;
        game.running = false;
      } else {
        message('${plant.emoji} ${plant.name}: ${plant.use}');
      }
    }
    for (final a in game.newAchievements) {
      message('🏆 Logro desbloqueado: $a');
    }
    game.newAchievements.clear();
    if (mounted) setState(() {});
  }

  void message(String text) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 2)));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb && state == AppLifecycleState.inactive) return;

    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      subscription?.pause();
      tilt = Offset.zero;
      tiltZ = 0;
    } else {
      if (subscription?.isPaused ?? false) subscription?.resume();
      last = null;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // Al volver al menú la partida queda en pausa.
    game.running = false;
    WidgetsBinding.instance.removeObserver(this);
    subscription?.cancel();
    ticker.dispose();
    super.dispose();
  }

  void start() {
    setState(() {
      if (game.lives == 0) game.reset(game.size);
      discovered = null;
      last = null;
      game.running = true;
    });
  }

  Widget direction(IconData icon, Offset value) => Listener(
      onPointerDown: (_) => tilt = value,
      onPointerUp: (_) => tilt = Offset.zero,
      onPointerCancel: (_) => tilt = Offset.zero,
      child: Padding(
          padding: const EdgeInsets.all(10), child: Icon(icon, size: 32)));

  Widget plantCard(BuildContext context, Plant p) => Center(
      child: Card(
          margin: const EdgeInsets.all(16),
          child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('¡Nueva planta!'),
                Text(p.emoji, style: const TextStyle(fontSize: 48)),
                Text(p.name, style: Theme.of(context).textTheme.headlineSmall),
                Text(p.kind, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 12),
                Text('💊 ${p.use}', textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('📍 ${p.place}', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(onPressed: start, child: const Text('Seguir'))
              ]))));

  Widget overlay(BuildContext context) {
    if (discovered != null) return plantCard(context, discovered!);
    final over = game.lives == 0;
    return Center(
        child: Card(
            child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(over ? 'Juego terminado' : appTitle,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  Text(
                      over
                          ? 'Puntaje final: ${game.score}'
                          : 'Inclina el celular para moverte y recoge las plantas.\n'
                              'Sacude el celular para saltar los muros.\n'
                              'Los obstáculos que se mueven no se pueden saltar.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                      onPressed: start,
                      child: Text(over ? 'Reiniciar' : 'Jugar / continuar'))
                ]))));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text('Nivel ${game.level + 1}'), actions: [
        IconButton(
            tooltip: 'Control manual',
            isSelected: manual,
            onPressed: () => setState(() {
                  manual = !manual;
                  tilt = Offset.zero;
                  tiltZ = 0;
                }),
            icon: const Icon(Icons.gamepad_outlined),
            selectedIcon: const Icon(Icons.gamepad)),
        IconButton(
            tooltip: 'Reiniciar',
            onPressed: () => setState(() => game.reset(game.size)),
            icon: const Icon(Icons.refresh))
      ]),
      body: SafeArea(
          child: Column(children: [
        Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('⭐ ${game.score}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                  Text('❤️ ${game.lives}',
                      style: const TextStyle(fontSize: 20)),
                  Text('🌱 ${game.plantsInLevel}/${GravityGame.plantsPerLevel}',
                      style: const TextStyle(fontSize: 20)),
                ])),
        if (sensorError)
          const Text('Sensor no disponible · control manual activado'),
        Expanded(
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: LayoutBuilder(builder: (context, c) {
                  final s = Size(c.maxWidth, c.maxHeight);
                  if (s != game.size) game.reset(s);
                  return ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Stack(fit: StackFit.expand, children: [
                        CustomPaint(painter: GamePainter(game)),
                        if (!game.running) overlay(context),
                      ]));
                }))),
        if (manual)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            direction(Icons.arrow_back, const Offset(-6, 0)),
            direction(Icons.arrow_upward, const Offset(0, -6)),
            direction(Icons.arrow_downward, const Offset(0, 6)),
            direction(Icons.arrow_forward, const Offset(6, 0))
          ]),
        Padding(
            padding: const EdgeInsets.all(8),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FilledButton.tonalIcon(
                  onPressed: game.jump,
                  icon: const Icon(Icons.arrow_circle_up),
                  label: const Text('Saltar')),
            ])),
        Text(
            'X: ${tilt.dx.toStringAsFixed(1)}   Y: ${tilt.dy.toStringAsFixed(1)}   Z: ${tiltZ.toStringAsFixed(1)} m/s²',
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 4),
      ])));
}

class GamePainter extends CustomPainter {
  final GravityGame game;
  GamePainter(this.game);

  void drawEmoji(Canvas canvas, String emoji, Offset center, double size) {
    final tp = TextPainter(
        text: TextSpan(text: emoji, style: TextStyle(fontSize: size)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  /// Personaje dibujado con figuras: camina y salta.
  void drawPlayer(Canvas canvas) {
    final pos = game.ball;
    final lift = game.jumping
        ? sin((1 - game.jumpTime / GravityGame.jumpDuration) * pi) * 22
        : 0.0;
    final moving = game.velocity.distance > 15;
    final stepA = moving ? sin(game.walk) * 4 : 0.0;
    final look = game.velocity.distance > 1
        ? game.velocity / game.velocity.distance * 2
        : Offset.zero;

    // Sombra (se achica al saltar).
    canvas.drawOval(
        Rect.fromCenter(
            center: pos + const Offset(0, 14),
            width: 26 - lift * .4,
            height: 8 - lift * .1),
        Paint()..color = Colors.black26);

    canvas.save();
    canvas.translate(pos.dx, pos.dy - lift);
    // Pies
    final feet = Paint()..color = Colors.brown.shade700;
    canvas.drawOval(
        Rect.fromCenter(center: Offset(-6, 12 + stepA), width: 9, height: 6),
        feet);
    canvas.drawOval(
        Rect.fromCenter(center: Offset(6, 12 - stepA), width: 9, height: 6),
        feet);
    // Cuerpo
    canvas.drawCircle(Offset.zero, 14, Paint()..color = Colors.orange);
    // Sombrero de jardinero
    final hat = Paint()..color = Colors.green.shade800;
    canvas.drawRect(const Rect.fromLTRB(-16, -13, 16, -10), hat);
    canvas.drawRect(const Rect.fromLTRB(-9, -21, 9, -12), hat);
    // Ojos que miran hacia donde se mueve
    final white = Paint()..color = Colors.white;
    final black = Paint()..color = Colors.black;
    for (final x in [-5.0, 5.0]) {
      canvas.drawCircle(Offset(x, -2), 4, white);
      canvas.drawCircle(Offset(x, -2) + look, 2, black);
    }
    // Boca
    canvas.drawArc(
        const Rect.fromLTRB(-5, 2, 5, 9),
        0,
        pi,
        false,
        Paint()
          ..color = Colors.black
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Césped con cuadros alternados
    canvas.drawColor(const Color(0xffc8e6c9), BlendMode.src);
    final light = Paint()..color = const Color(0xffdcedc8);
    for (double x = 0; x < size.width; x += 32) {
      for (double y = 0; y < size.height; y += 32) {
        if (((x + y) / 32).round().isEven) {
          canvas.drawRect(Rect.fromLTWH(x, y, 32, 32), light);
        }
      }
    }
    // Obstáculos: muros de ladrillo (fijos) y troncos grises (móviles)
    for (final o in game.obstacles) {
      final shape = RRect.fromRectAndRadius(o.rect, const Radius.circular(6));
      canvas.drawRRect(
          shape,
          Paint()
            ..color =
                o.moving ? Colors.blueGrey.shade400 : Colors.brown.shade400);
      canvas.drawRRect(
          shape,
          Paint()
            ..color =
                o.moving ? Colors.blueGrey.shade800 : Colors.brown.shade800
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
    }
    // Planta objetivo (con un pequeño balanceo)
    final bob = sin(game.time * 4) * 2;
    drawEmoji(canvas, game.targetPlant.emoji, game.target + Offset(0, bob), 26);
    drawPlayer(canvas);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
