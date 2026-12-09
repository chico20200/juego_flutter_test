import 'dart:math';
import 'package:flutter/widgets.dart';

/// Planta recolectable: cada especie da distintos puntos.
class Plant {
  final String name, emoji;
  final int points;
  const Plant(this.name, this.emoji, this.points);
}

const plants = [
  Plant('Brote', '🌱', 10),
  Plant('Tulipán', '🌷', 20),
  Plant('Cactus', '🌵', 30),
  Plant('Girasol', '🌻', 50),
];

/// Obstáculos de cada nivel como fracciones del tablero: [izq, arriba, der, abajo].
/// El centro queda libre porque ahí aparece el personaje.
const levels = [
  [
    [.12, .30, .45, .35],
    [.55, .60, .88, .65],
    [.20, .78, .60, .83],
  ],
  [
    [.00, .22, .60, .26],
    [.40, .38, 1.0, .42],
    [.00, .62, .60, .66],
    [.40, .78, 1.0, .82],
  ],
  [
    [.25, .08, .29, .40],
    [.70, .08, .74, .40],
    [.25, .62, .29, .95],
    [.70, .62, .74, .95],
    [.05, .45, .25, .49],
    [.75, .53, .95, .57],
  ],
];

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
  Achievement('Botánico', 'Recolecta todas las especies',
      (g) => plants.every((p) => (g.inventory[p.name] ?? 0) > 0)),
  Achievement('Coleccionista', 'Recolecta 30 plantas en total',
      (g) => g.totalPlants >= 30),
];

/// Motor independiente del sensor y de la interfaz.
class GravityGame {
  static const plantsPerLevel = 5, jumpDuration = .7, crouchDuration = 1.0;
  final Random random;
  GravityGame({Random? random}) : random = random ?? Random();
  Size size = Size.zero;
  Offset ball = Offset.zero, velocity = Offset.zero, target = Offset.zero;
  Plant targetPlant = plants.first;
  List<Rect> obstacles = [];
  int score = 0, lives = 3, level = 0, plantsInLevel = 0;
  bool running = false;

  // Animación y acciones del personaje (segundos restantes).
  double time = 0, walk = 0, jumpTime = 0, crouchTime = 0;
  bool get jumping => jumpTime > 0;
  bool get crouching => crouchTime > 0;

  // Datos que se conservan entre partidas.
  final Map<String, int> inventory = {};
  int totalPlants = 0;
  final Set<String> unlocked = {};
  final List<String> newAchievements = [];

  double get radius => crouching ? 9 : 14;
  double get targetRadius => 14;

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
      for (final o in levels[level % levels.length])
        Rect.fromLTRB(o[0] * w, o[1] * h, o[2] * w, o[3] * h)
    ];
    ball = Offset(w / 2, h / 2);
    velocity = Offset.zero;
    jumpTime = crouchTime = 0;
    plantsInLevel = 0;
    relocate();
  }

  void jump() {
    if (!jumping && !crouching) jumpTime = jumpDuration;
  }

  void crouch() {
    if (!jumping) crouchTime = crouchDuration;
  }

  bool hits(Offset p, double r, Rect rect) {
    final nearest = Offset(p.dx.clamp(rect.left, rect.right).toDouble(),
        p.dy.clamp(rect.top, rect.bottom).toDouble());
    return (p - nearest).distance <= r;
  }

  void relocate() {
    targetPlant = plants[random.nextInt(plants.length)];
    for (int i = 0; i < 300; i++) {
      final p = Offset(20 + random.nextDouble() * max(0, size.width - 40),
          20 + random.nextDouble() * max(0, size.height - 40));
      if ((p - ball).distance > radius + targetRadius + 12 &&
          !obstacles.any((r) => hits(p, targetRadius + 4, r))) {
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
    jumpTime = max(0, jumpTime - dt);
    crouchTime = max(0, crouchTime - dt);
    // Agachado se mueve más lento.
    final force = crouching ? 50 : 95;
    velocity = (velocity + tilt * (force * dt)) * pow(.97, dt * 60).toDouble();
    if (velocity.distance > 450) velocity = velocity / velocity.distance * 450;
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
    // En el aire el personaje pasa por encima de los obstáculos.
    if (!jumping && obstacles.any((r) => hits(ball, radius, r))) {
      lives--;
      if (lives == 0) {
        running = false;
      } else {
        loadLevel();
      }
      return -1;
    }
    if ((ball - target).distance <= radius + targetRadius) {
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
