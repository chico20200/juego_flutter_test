import 'dart:math';
import 'package:flutter/widgets.dart';

/// Planta recolectable con su información educativa.
class Plant {
  final String name, emoji, kind, use, place;
  final int points;
  const Plant(this.name, this.emoji, this.points,
      {required this.kind, required this.use, required this.place});
}

const plants = [
  Plant('Brote', '🌱', 10,
      kind: 'Planta joven',
      use: 'Es el inicio de toda planta; se siembra para empezar huertos.',
      place: 'En cualquier suelo húmedo con luz.'),
  Plant('Tulipán', '🌷', 20,
      kind: 'Flor ornamental de bulbo',
      use: 'Se usa para decorar jardines y hacer ramos.',
      place: 'Originario de Asia Central; famoso en los Países Bajos.'),
  Plant('Cactus', '🌵', 30,
      kind: 'Suculenta',
      use: 'Guarda agua en su tallo; algunos, como el nopal, se comen.',
      place: 'Desiertos y zonas secas de América.'),
  Plant('Girasol', '🌻', 50,
      kind: 'Flor de semilla',
      use: 'Sus semillas se comen y de ellas se obtiene aceite de cocina.',
      place: 'Originario de Norteamérica; se cultiva en campos soleados.'),
  // Plantas medicinales
  Plant('Manzanilla', '🌼', 25,
      kind: 'Hierba medicinal',
      use: 'En infusión calma el dolor de estómago y ayuda a relajarse.',
      place: 'Originaria de Europa; se cultiva en huertos de todo el mundo.'),
  Plant('Hierbabuena', '🌿', 20,
      kind: 'Hierba aromática medicinal',
      use: 'Su té alivia la indigestión y refresca el aliento.',
      place: 'Zonas templadas y húmedas; muy común en huertos caseros.'),
  Plant('Sábila', '🪴', 35,
      kind: 'Suculenta medicinal (aloe vera)',
      use: 'El gel de sus hojas calma quemaduras leves e hidrata la piel.',
      place: 'Climas cálidos y secos; originaria de la península arábiga.'),
  Plant('Valeriana', '🌸', 40,
      kind: 'Hierba medicinal',
      use: 'Su raíz se toma en infusión para dormir mejor y bajar la ansiedad.',
      place:
          'Praderas húmedas de Europa y Asia; hay especies en los páramos andinos.'),
  Plant('Eucalipto', '🍃', 30,
      kind: 'Árbol medicinal',
      use: 'El vapor de sus hojas ayuda a despejar la nariz en una gripe.',
      place: 'Originario de Australia; muy común en los Andes.'),
  Plant('Flor de Jamaica', '🌺', 30,
      kind: 'Flor medicinal (hibisco)',
      use: 'Su infusión es diurética y ayuda a controlar la presión arterial.',
      place: 'Zonas tropicales de África, Centroamérica y el Caribe.'),
  Plant('Caléndula', '🏵️', 35,
      kind: 'Flor medicinal',
      use: 'En pomada ayuda a cicatrizar heridas pequeñas y calmar la piel.',
      place: 'Originaria del Mediterráneo; común en jardines.'),
];

/// Un nivel. Cada obstáculo son fracciones del tablero:
/// [izq, arriba, der, abajo] si es fijo, o
/// [izq, arriba, der, abajo, recorrido, velocidad] si va de lado a lado
/// (recorrido como fracción del ancho; si es negativo empieza hacia la izquierda).
class Level {
  final List<List<double>> obstacles;
  final Offset start;

  /// Las plantas aparecen en la mitad del tablero contraria al personaje.
  final bool crossToCollect;
  const Level(this.obstacles,
      {this.start = const Offset(.5, .5), this.crossToCollect = false});
}

const levels = [
  Level([
    [.12, .30, .45, .35],
    [.55, .60, .88, .65],
    [.20, .78, .60, .83],
  ]),
  Level([
    [.00, .22, .60, .26],
    [.40, .38, 1.0, .42],
    [.00, .62, .60, .66],
    [.40, .78, 1.0, .82],
  ]),
  Level([
    [.25, .08, .29, .40],
    [.70, .08, .74, .40],
    [.25, .62, .29, .95],
    [.70, .62, .74, .95],
    [.05, .45, .25, .49],
    [.75, .53, .95, .57],
  ]),
  // Nivel 4: obstáculos pequeños y lentos.
  Level([
    [.44, .18, .56, .21, .38, 1.0],
    [.44, .34, .56, .37, -.38, 1.0],
    [.44, .63, .56, .66, .38, 1.0],
    [.44, .79, .56, .82, -.38, 1.0],
  ]),
  // Nivel 5: obstáculos más grandes y rápidos.
  Level([
    [.35, .17, .65, .21, .33, 1.8],
    [.35, .34, .65, .38, -.33, 1.8],
    [.35, .62, .65, .66, .33, 1.8],
    [.35, .79, .65, .83, -.33, 1.8],
  ]),
  // Nivel 6: un bloque largo que divide el tablero; hay que cruzarlo rápido.
  Level([
    [.10, .47, .90, .53, .10, 2.0],
  ], start: Offset(.5, .8), crossToCollect: true),
];

class Obstacle {
  final Rect base;
  final double range, speed;
  Rect rect;
  Obstacle(this.base, this.range, this.speed) : rect = base;
  bool get moving => range != 0;

  /// Toda la zona que recorre al moverse.
  Rect get sweep => Rect.fromLTRB(
      base.left - range.abs(), base.top, base.right + range.abs(), base.bottom);

  void update(double t) {
    if (moving) rect = base.shift(Offset(sin(t * speed) * range, 0));
  }
}

class Achievement {
  final String title, description;
  final bool Function(GravityGame g) done;
  const Achievement(this.title, this.description, this.done);
}

final achievements = [
  Achievement(
      'Primer brote', 'Recolecta tu primera planta', (g) => g.totalPlants >= 1),
  Achievement(
      'Jardinero', 'Consigue 200 puntos en una partida', (g) => g.score >= 200),
  Achievement('Explorador', 'Llega al nivel 3', (g) => g.level >= 2),
  Achievement('Maestro jardinero', 'Llega al nivel 6', (g) => g.level >= 5),
  Achievement('Botánico', 'Recolecta todas las especies',
      (g) => plants.every((p) => (g.inventory[p.name] ?? 0) > 0)),
  Achievement('Coleccionista', 'Recolecta 30 plantas en total',
      (g) => g.totalPlants >= 30),
];

/// Motor independiente del sensor y de la interfaz.
class GravityGame {
  static const plantsPerLevel = 5, jumpDuration = 1.1;
  static const walkForce = 70.0, maxSpeed = 320.0;
  final Random random;
  GravityGame({Random? random}) : random = random ?? Random();
  Size size = Size.zero;
  Offset ball = Offset.zero, velocity = Offset.zero, target = Offset.zero;
  Plant targetPlant = plants.first;
  List<Obstacle> obstacles = [];
  int score = 0, lives = 3, level = 0, plantsInLevel = 0;
  bool running = false;

  // Animación del personaje, tiempo del nivel y de salto restante (segundos).
  double time = 0, levelTime = 0, walk = 0, jumpTime = 0;
  bool get jumping => jumpTime > 0;

  // Última planta recogida y si es la primera vez que se encuentra.
  Plant? collected;
  bool newSpecies = false;

  // Datos que se conservan entre partidas.
  final Map<String, int> inventory = {};
  int totalPlants = 0;
  final Set<String> unlocked = {};
  final List<String> newAchievements = [];

  double get radius => 14;
  double get targetRadius => 14;
  Level get currentLevel => levels[level % levels.length];

  void reset(Size s) {
    size = s;
    score = 0;
    lives = 3;
    level = 0;
    running = false;
    loadLevel();
  }

  /// Coloca los obstáculos del nivel actual y reinicia al personaje.
  void loadLevel() {
    final w = size.width, h = size.height;
    obstacles = [
      for (final o in currentLevel.obstacles)
        Obstacle(Rect.fromLTRB(o[0] * w, o[1] * h, o[2] * w, o[3] * h),
            o.length > 4 ? o[4] * w : 0, o.length > 4 ? o[5] : 0)
    ];
    levelTime = 0;
    ball = Offset(currentLevel.start.dx * w, currentLevel.start.dy * h);
    velocity = Offset.zero;
    jumpTime = 0;
    plantsInLevel = 0;
    relocate();
  }

  void jump() {
    if (!jumping) jumpTime = jumpDuration;
  }

  bool hits(Offset p, double r, Rect rect) {
    final nearest = Offset(p.dx.clamp(rect.left, rect.right).toDouble(),
        p.dy.clamp(rect.top, rect.bottom).toDouble());
    return (p - nearest).distance <= r;
  }

  void relocate() {
    targetPlant = plants[random.nextInt(plants.length)];
    // En niveles de cruce la planta sale en la mitad opuesta al personaje.
    var top = 20.0, bottom = size.height - 20;
    if (currentLevel.crossToCollect) {
      if (ball.dy > size.height / 2) {
        bottom = size.height / 2;
      } else {
        top = size.height / 2;
      }
    }
    for (int i = 0; i < 300; i++) {
      final p = Offset(20 + random.nextDouble() * max(0, size.width - 40),
          top + random.nextDouble() * max(0, bottom - top));
      if ((p - ball).distance > radius + targetRadius + 12 &&
          !obstacles.any((o) => hits(p, targetRadius + 4, o.sweep))) {
        target = p;
        return;
      }
    }
    target = const Offset(20, 20);
  }

  void checkAchievements() {
    for (final a in achievements) {
      if (!unlocked.contains(a.title) && a.done(this)) {
        unlocked.add(a.title);
        newAchievements.add(a.title);
      }
    }
  }

  /// Devuelve 1 al recoger una planta, 2 al pasar de nivel,
  /// -1 al chocar y 0 en otro caso.
  int step(Offset tilt, double dt) {
    if (!running || lives <= 0 || size.width < 40 || size.height < 40) return 0;
    time += dt;
    levelTime += dt;
    for (final o in obstacles) {
      o.update(levelTime);
    }
    jumpTime = max(0, jumpTime - dt);
    velocity =
        (velocity + tilt * (walkForce * dt)) * pow(.97, dt * 60).toDouble();
    if (velocity.distance > maxSpeed) {
      velocity = velocity / velocity.distance * maxSpeed;
    }
    walk += velocity.distance * dt / 6;
    var p = ball + velocity * dt;
    if (p.dx < radius || p.dx > size.width - radius) {
      velocity = Offset(-velocity.dx * .65, velocity.dy);
    }
    if (p.dy < radius || p.dy > size.height - radius) {
      velocity = Offset(velocity.dx, -velocity.dy * .65);
    }
    ball = Offset(p.dx.clamp(radius, size.width - radius).toDouble(),
        p.dy.clamp(radius, size.height - radius).toDouble());
    // Saltando se pasa sobre los muros fijos, pero no sobre los que se mueven.
    if (obstacles
        .any((o) => (o.moving || !jumping) && hits(ball, radius, o.rect))) {
      lives--;
      if (lives == 0) {
        running = false;
      } else {
        loadLevel();
      }
      return -1;
    }
    if ((ball - target).distance <= radius + targetRadius) {
      collected = targetPlant;
      newSpecies = !inventory.containsKey(targetPlant.name);
      score += targetPlant.points;
      inventory[targetPlant.name] = (inventory[targetPlant.name] ?? 0) + 1;
      totalPlants++;
      plantsInLevel++;
      if (plantsInLevel >= plantsPerLevel) {
        level++;
        checkAchievements();
        loadLevel();
        return 2;
      }
      checkAchievements();
      relocate();
      return 1;
    }
    return 0;
  }
}
