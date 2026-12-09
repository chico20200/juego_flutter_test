import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_gravity_ball/game.dart';

GravityGame newGame() {
  final g = GravityGame()..reset(const Size(320, 500));
  g.running = true;
  return g;
}

void main() {
  test('recoger una planta suma sus puntos y la guarda en el inventario', () {
    final g = newGame();
    final plant = g.targetPlant;
    g.target = g.ball;
    expect(g.step(Offset.zero, .016), 1);
    expect(g.score, plant.points);
    expect(g.inventory[plant.name], 1);
    expect(g.unlocked, contains('Primer brote'));
  });

  test('choque resta una vida y reinicia el nivel', () {
    final g = newGame();
    g.plantsInLevel = 3;
    g.ball = g.obstacles.first.center;
    expect(g.step(Offset.zero, .016), -1);
    expect(g.lives, 2);
    expect(g.plantsInLevel, 0);
  });

  test('saltando no choca con los obstáculos', () {
    final g = newGame();
    g.jump();
    g.ball = g.obstacles.first.center;
    expect(g.step(Offset.zero, .016), isNot(-1));
    expect(g.lives, 3);
  });

  test('al recolectar suficientes plantas pasa de nivel', () {
    final g = newGame();
    g.plantsInLevel = GravityGame.plantsPerLevel - 1;
    g.target = g.ball;
    expect(g.step(Offset.zero, .016), 2);
    expect(g.level, 1);
    expect(g.obstacles.length, levels[1].length);
  });
}
