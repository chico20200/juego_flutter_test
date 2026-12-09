# Decisiones del videojuego

Registro de las decisiones clave de diseño de **Gravity Garden**, separando
las que tomó el usuario (Sebastian) de las que tomó Claude al implementar.

## Decisiones de Sebastian

| # | Decisión | Detalle |
|---|----------|---------|
| 1 | Cambiar la pelota por un personaje animado | Definido en `Especificaciones.md`. |
| 2 | El objetivo es recolectar plantas en un inventario | Cada planta da puntos. |
| 3 | Agregar niveles, puntuación y logros | Para motivar a seguir jugando. |
| 4 | Interfaz con menús, botones y pantalla de carga | Fase 4 de las especificaciones. |
| 5 | **Quitar la opción de agacharse** | No funcionaba bien con los sensores y no aportaba al juego. |
| 6 | **Caminar más lento** | Velocidad bajada (ver tabla de valores). |
| 7 | **Salto más largo**, aunque se camine más lento | Más tiempo en el aire para compensar la menor velocidad. |
| 8 | **Niveles 4, 5 y 6 con obstáculos que se mueven de lado a lado** | Hay que esperar a que el obstáculo esté en un extremo para cruzar. |
| 9 | Nivel 4: obstáculos pequeños y lentos | |
| 10 | Nivel 5: obstáculos más grandes y rápidos | |
| 11 | Nivel 6: un bloque largo que hay que cruzar rápido para agarrar plantas | |
| 12 | **Más plantas, sobre todo medicinales** | |
| 13 | **Cada planta tiene descripción**: qué tipo es, para qué se usa y dónde se encuentra | |

## Decisiones de Claude

| # | Decisión | Por qué |
|---|----------|---------|
| 1 | El movimiento usa el **acelerómetro** (inclinación), no el giroscopio | El giroscopio mide velocidad de giro, no inclinación; con él el personaje se desviaría con el tiempo. |
| 2 | **Saltar = sacudir el celular** (fuerza total > 20 m/s²) | El primer intento (mover el celular arriba/abajo en el eje Z) casi nunca se detectaba. Sacudir es un gesto fácil y fiable. |
| 3 | Botón **Saltar** y **control manual** (🎮) en pantalla | Para emuladores o celulares donde la sacudida no se detecte bien. |
| 4 | Al saltar se pasa **por encima de los muros fijos** | Le da utilidad al salto. |
| 5 | Los **obstáculos móviles no se pueden saltar** (se dibujan grises) | Si se pudieran saltar, los niveles 4–6 perderían sentido: bastaría con sacudir el celular en vez de esperar el momento para cruzar. |
| 6 | Chocar quita una vida (hay 3) y **reinicia el nivel** | La especificación dice que el nivel se reinicia; las vidas evitan perder toda la partida de golpe. |
| 7 | Se pasa de nivel al recoger **5 plantas** | Niveles cortos, adecuados para un juego de celular. |
| 8 | Después del nivel 6 se vuelve al nivel 1 conservando los puntos | Sencillo y permite seguir jugando. |
| 9 | En el nivel 6 la planta aparece **en la mitad contraria** al personaje | Obliga a cruzar el bloque largo en cada planta, que es la idea del nivel. |
| 10 | Las plantas **no aparecen en la zona que recorre** un obstáculo móvil | Evita plantas imposibles o injustas de recoger. |
| 11 | Al encontrar una planta **por primera vez** el juego se pausa y muestra su ficha; las repetidas solo muestran un aviso corto | Mostrar la ficha completa en cada planta interrumpiría demasiado el juego. La ficha siempre se puede ver en el Inventario. |
| 12 | En el inventario las plantas no encontradas aparecen como ❔ | Da ganas de completar la colección. |
| 13 | Nota "no reemplaza el consejo de un médico" en el inventario | Las descripciones de plantas medicinales son educativas. |
| 14 | El personaje se dibuja con figuras (sin imágenes) | Lo más simple; no requiere assets. |
| 15 | Inventario y logros se guardan solo **en memoria** | Simplicidad. Se pierden al cerrar la app (se podría agregar `shared_preferences`). |
| 16 | Logro nuevo: **Maestro jardinero** (llegar al nivel 6) | Acompaña a los niveles nuevos. |

## Valores de ajuste

Se cambian en `lib/game.dart` (salvo la sacudida, que está en `lib/main.dart`).

| Valor | Antes | Ahora |
|-------|-------|-------|
| Fuerza al caminar (`walkForce`) | 95 | 70 |
| Velocidad máxima (`maxSpeed`) | 450 px/s | 320 px/s |
| Duración del salto (`jumpDuration`) | 0.7 s | 1.1 s |
| Fuerza de sacudida para saltar | — | 20 m/s² |
| Nivel 4: tamaño / recorrido / velocidad | — | 12 % del ancho / ±38 % / 1.0 |
| Nivel 5: tamaño / recorrido / velocidad | — | 30 % del ancho / ±33 % / 1.8 |
| Nivel 6: tamaño / recorrido / velocidad | — | 80 % del ancho / ±10 % / 2.0 |
