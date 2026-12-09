# 🌻 Gravity Garden — Flutter

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white) ![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white) ![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)

Videojuego para Android hecho con Flutter y Dart, desarrollado en la materia de **Desarrollo de Aplicaciones Móviles**. Parte del proyecto base *Gravity Ball* (Juan Pablo Zaldumbide) y lo amplía con un personaje animado, plantas medicinales, niveles y logros.

## 📚 Contenido

1. [Descripción y objetivo](#1-descripción-y-objetivo)
2. [Sensores utilizados](#2-sensores-utilizados)
3. [Arquitectura de la solución](#3-arquitectura-de-la-solución)
4. [Instalación y ejecución](#4-instalación-y-ejecución)
5. [Capturas de pantalla](#5-capturas-de-pantalla)

---

## 1. Descripción y objetivo

Controlas a un pequeño **jardinero** inclinando el celular. Tu misión es **recolectar plantas** por todo el jardín sin chocar con los obstáculos.

- Cada planta da puntos y se guarda en el **inventario**.
- La primera vez que encuentras una especie, el juego se pausa y muestra su **ficha**: qué tipo de planta es, para qué se usa y dónde se encuentra.
- Al recoger **5 plantas** pasas al siguiente nivel.
- Si chocas pierdes una vida (hay 3) y el nivel se reinicia.

**Objetivo didáctico:** aprender a leer los sensores del celular desde Flutter y, de paso, conocer plantas medicinales.

### Niveles

| Nivel | Obstáculos |
|---|---|
| 1 – 3 | Muros fijos (se pueden saltar) en distintas posiciones |
| 4 | Bloques pequeños y lentos que van de lado a lado |
| 5 | Bloques más grandes y rápidos |
| 6 | Un bloque largo en el centro; las plantas aparecen al otro lado y hay que cruzarlo rápido |

Los obstáculos móviles (grises) **no se pueden saltar**: hay que esperar a que estén en un extremo para cruzar. Después del nivel 6 se vuelve al nivel 1 conservando los puntos.

### Plantas

| Planta | Puntos | Tipo |
|---|---|---|
| 🌱 Brote | 10 | Planta joven |
| 🌷 Tulipán | 20 | Flor ornamental |
| 🌵 Cactus | 30 | Suculenta |
| 🌻 Girasol | 50 | Flor de semilla |
| 🌼 Manzanilla | 25 | Medicinal |
| 🌿 Hierbabuena | 20 | Medicinal |
| 🪴 Sábila | 35 | Medicinal |
| 🌸 Valeriana | 40 | Medicinal |
| 🍃 Eucalipto | 30 | Medicinal |
| 🌺 Flor de Jamaica | 30 | Medicinal |
| 🏵️ Caléndula | 35 | Medicinal |

> La información de las plantas es educativa y no reemplaza el consejo de un médico.

### Logros

| Logro | Cómo se consigue |
|---|---|
| Primer brote | Recolectar la primera planta |
| Jardinero | 200 puntos en una partida |
| Explorador | Llegar al nivel 3 |
| Maestro jardinero | Llegar al nivel 6 |
| Botánico | Recolectar todas las especies |
| Coleccionista | Recolectar 30 plantas en total |

---

## 2. Sensores utilizados

Se usa el paquete [`sensors_plus`](https://pub.dev/packages/sensors_plus). El juego usa **un solo sensor, el acelerómetro**, para dos cosas distintas.

### Acelerómetro → caminar (inclinación)

El acelerómetro mide la aceleración en m/s² sobre los ejes X, Y y Z del celular, **incluida la gravedad**. Cuando el celular está casi quieto, lo único que mide es cómo se reparte la gravedad (~9.8 m/s²) entre sus ejes, y eso indica cuánto y hacia dónde está inclinado.

```dart
accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
    .listen((e) {
  tilt = Offset(-e.x, e.y);   // inclinación → fuerza sobre el personaje
  ...
});
```

| Eje | Significado | Uso en el juego |
|---|---|---|
| X | Izquierda / derecha del celular | Movimiento horizontal (se invierte para coincidir con la pantalla) |
| Y | Arriba / abajo del celular | Movimiento vertical |
| Z | Perpendicular a la pantalla | Solo se muestra en pantalla |

Mientras más inclinado está el celular, más fuerza recibe el personaje y más rápido camina.

### Acelerómetro → saltar (sacudida)

Con el mismo sensor se calcula la **fuerza total** de la aceleración:

```dart
final force = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
if (game.running && force > 20) game.jump();
```

En reposo la fuerza es ~9.8 m/s² (la gravedad). Al **sacudir** el celular supera los 20 m/s² y el personaje salta durante 1.1 s, pasando por encima de los muros fijos.

### ¿Por qué no el giroscopio?

El giroscopio mide **velocidad de giro**, no inclinación. Para usarlo en el movimiento habría que sumar sus valores en el tiempo, y el personaje se iría desviando. Se probó usarlo para agacharse (girar la muñeca), pero no funcionó bien y se quitó. El detalle está en [`decisiones.md`](decisiones.md).

### Sin sensor

Si el sensor no está disponible (por ejemplo, en un emulador), el botón 🎮 activa un **control manual** con flechas, y el botón **Saltar** reemplaza la sacudida.

---

## 3. Arquitectura de la solución

La lógica del juego está separada de la interfaz: `GravityGame` no sabe nada de sensores ni de widgets, por eso se puede probar con tests sin un celular.

```mermaid
flowchart TD
    A[Acelerómetro] --> B[sensors_plus]
    B --> C["GamePage: inclinación y sacudida"]
    M["Control manual / botón Saltar"] --> C
    T[Ticker: cada cuadro] --> E[GravityGame.step]
    C --> E
    E --> F["Posición, obstáculos, colisiones, puntos, inventario y logros"]
    F --> G[setState]
    G --> H["GamePainter (Canvas): jardín, obstáculos, planta y jardinero"]
    F --> I["Fichas de plantas, avisos de logros y vibración"]
```

### Pantallas

```mermaid
flowchart LR
    S[SplashPage<br/>pantalla de carga] --> M[MenuPage]
    M --> J[GamePage]
    M --> I[InventoryPage]
    M --> L[AchievementsPage]
```

### Estructura del código

```text
flutter_gravity_ball/
├── lib/
│   ├── main.dart        # Pantallas, sensores, ciclo de vida y dibujo (GamePainter)
│   └── game.dart        # Motor: plantas, niveles, obstáculos, física y logros
├── test/
│   ├── game_test.dart   # Pruebas del motor
│   └── widget_test.dart # Pruebas de pantallas
├── Especificaciones.md  # Ideas y fases del proyecto
├── decisiones.md        # Decisiones de diseño y valores de ajuste
└── pubspec.yaml         # Dependencias
```

| Clase | Responsabilidad |
|---|---|
| `GravityGame` | Estado y reglas: movimiento, salto, colisiones, niveles, inventario, logros |
| `Plant` | Datos de cada planta: puntos, tipo, uso y lugar |
| `Level` / `Obstacle` | Distribución de obstáculos; los móviles se desplazan con `sin(tiempo × velocidad)` |
| `Achievement` | Logro con la condición que lo desbloquea |
| `GamePage` | Lee los sensores, avanza el juego en cada cuadro y muestra el HUD |
| `GamePainter` | Dibuja el jardín y anima al jardinero (pasos, mirada, salto con sombra) |

### Física

En cada cuadro se actualiza la velocidad y la posición según el tiempo transcurrido (`dt`):

```dart
velocity = (velocity + tilt * (walkForce * dt)) * pow(.97, dt * 60);
ball = ball + velocity * dt;
```

- `walkForce = 70`: sensibilidad de la inclinación.
- `.97`: fricción.
- `maxSpeed = 320`: velocidad máxima en píxeles por segundo.
- Rebote en los bordes con pérdida de velocidad (`.65`).
- Colisión: se busca el punto del obstáculo más cercano al personaje y se compara la distancia con su radio.

---

## 4. Instalación y ejecución

### Requisitos

- Flutter SDK estable (Dart 3.4 o superior).
- Android Studio con Android SDK.
- Un celular Android con depuración USB activada (o un emulador).

```bash
flutter doctor -v
```

### Clonar y preparar

```bash
git clone https://github.com/chico20200/juego_flutter_test.git
cd juego_flutter_test
flutter pub get
```

Si no existe la carpeta `android/`, genérala con `bash preparar.sh` (macOS/Linux) o `.\preparar.bat` (Windows).

### Ejecutar en el celular

1. Activa las **opciones de desarrollador** y la **depuración USB**.
2. Conecta el celular por cable y acepta la autorización.
3. Ejecuta:

```bash
flutter devices
flutter run
```

### Cómo jugar

1. Toca **Jugar** en el menú y luego **Jugar / continuar**.
2. **Inclina** el celular para mover al jardinero.
3. **Sacude** el celular (o toca **Saltar**) para saltar los muros fijos.
4. Recoge 5 plantas para pasar de nivel.

### Generar la APK

```bash
flutter build apk --release
```

Archivo: `build/app/outputs/flutter-apk/app-release.apk`. Para instalarla con el celular conectado:

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Pruebas

```bash
flutter analyze
flutter test
```

---

## 5. Capturas de pantalla

| Pantalla de carga | Menú | Juego |
|---|---|---|
| <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/ae582aaa-e70e-411b-a75c-1d12cca98b8f" />
 | <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/c9785211-96e6-4aff-a1d8-acb9a0ad19f0" />
 | <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/5e9c8d5b-45e4-4c7f-ac5f-338661e24869" />
 |

| Nueva planta | Inventario | Logros |
|---|---|---|
| <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/b103f2eb-4b60-4b85-a8b4-df784b35524e" />
 | <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/34b7e56f-e59d-4567-874d-56cce16b8efa" />
| <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/f392907d-ead1-49eb-959f-bd4079904364" />
 |

| Nivel 4 (obstáculos móviles) | 
|---|
| <img width="720" height="1600" alt="image" src="https://github.com/user-attachments/assets/e2f05566-9cdb-4bcd-bbf9-b6aa9585facc" /> | 

---

**Autor:** Sebastian Chico · Proyecto de Desarrollo de Aplicaciones Móviles.
Basado en *Gravity Ball* de Juan Pablo Zaldumbide.
