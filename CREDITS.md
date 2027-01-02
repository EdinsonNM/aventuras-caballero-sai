# Créditos

## Música

| Pista | Dónde suena | Autor | Licencia |
|---|---|---|---|
| `assets/music/time_for_adventure.mp3` | Título y nivel 1 | (pista original del proyecto) | — |
| `assets/music/bosque_marchito.ogg` | Nivel 2, Bosque Marchito | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/cuevas_purpura.ogg` | Nivel 3, Cuevas Púrpura | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/jefe.ogg` | Peleas con jefes | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/victoria.ogg` | Al vencer a un jefe | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/cabalgata.ogg` | Camino al Castillo (a caballo) | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/pradera_dorada.ogg` | Nivel 5, Pradera Dorada | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/pueblo_tejados.ogg` | Nivel 6, Pueblo de los Tejados | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/techos_tormenta.ogg` | Nivel 7, Techos de la Tormenta | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/dragon_mecanico.ogg` | Jefe del nivel 7, Dragón Mecánico | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/robot_gigante.ogg` | Jefe del nivel 5, Robot Gigante | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/castillo_morgrath.ogg` | Nivel 4, Castillo de Morgrath | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/jefe_final.ogg` | Pelea con Morgrath | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/bajada_fabrica.ogg` | Bajada en globo a la fábrica | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/final.ogg` | Créditos finales | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |

Para regenerar las pistas propias:

```bash
python3 tools/music/compose_chiptunes.py
for n in bosque_marchito cuevas_purpura jefe victoria castillo_morgrath jefe_final final cabalgata pradera_dorada robot_gigante pueblo_tejados techos_tormenta dragon_mecanico bajada_fabrica; do ffmpeg -y -i tools/music/build/$n.wav -ac 2 -c:a vorbis -strict -2 -b:a 96k assets/music/$n.ogg; done
```

## Sonidos de los jefes

`assets/sounds/boss/*.wav` (rugidos, crujidos, golpes, raíces, cristales, embestida, choque, terremoto, dolor, cambio de fase, caída y voz): generados para este juego con `tools/music/compose_boss_sfx.py`. Propios, del proyecto.

## Sonidos del castillo

`assets/sounds/castle/*.wav` (escudo que bloquea, hechizos, teletransporte, picado de gárgola, sierras, llamaradas, truenos, cañones, jaulas, derrumbes, puente levadizo, aldeanos y la voz, orbes, invocación, rayos y transformación de Morgrath): generados para este juego con `tools/music/compose_castle_sfx.py`. Propios, del proyecto.

## Arte del castillo

Morgrath (normal y forma final), el caballero oscuro, el mago esqueleto, la gárgola y las cuatro primeras ilustraciones del final se dibujaron con ChatGPT para este juego. Las tres del caballero con la carta (`ending_05` a `ending_07`) se generaron con Higgsfield (Nano Banana). Los bloques de piedra y lava del castillo salen de `tools/make_castle_tileset.gd`.

## Camino al Castillo

Lucero (el caballo) y los obstáculos se dibujan con `tools/art/draw_horse.py`; el galope y el relincho, con `tools/music/compose_ride_sfx.py`. Propios, del proyecto.

## Comerciante

El comerciante, su puesto, los iconos de armas y las hojas de Sai con el arco y el mangual se dibujan con `tools/art/draw_merchant.py` (a partir de los dibujos del aldeano y de Sai); los sonidos del arco, del mangual y de la tienda, con `tools/music/compose_item_sfx.py`. Propios, del proyecto.

## Guardia con escudo

Se dibuja con `tools/art/draw_shield_guard.py`, a partir del esqueleto y del casco de `assets/sprites/knight.png`; el escudo es propio, del proyecto.

## Pradera Dorada

El tileset, los rollos de paja, los molinos y el caballero mensajero se dibujan con `tools/art/draw_meadow.py` (a partir de los de la Pradera de Lumen y de las hojas de Sai). Propios, del proyecto. Los robots se dibujan con `tools/art/draw_robot.py`, `tools/art/draw_wheel_robot.py` y `tools/art/draw_drone.py` y sus sonidos salen de `tools/music/compose_item_sfx.py`. El Robot Gigante es un diseño propio, dibujado por piezas con `tools/art/draw_giant_robot.py`; sus sonidos salen de `tools/music/compose_boss_sfx.py`.

## Pueblo de los Tejados

Las casas, el puesto, la torre del reloj, las farolas, la calle y el pueblo del fondo (nivel 6) se dibujan con `tools/art/draw_town.py`; el tanque y su piloto, con `tools/art/draw_tank.py`; los robots peleador y espadachín, con `tools/art/draw_boxer_robot.py` y `draw_sword_robot.py`; el Tanque Gigante, con `tools/art/draw_giant_tank.py`. Propios, del proyecto.

## Techos de la Tormenta

Los edificios, las escaleras, las veletas, los depósitos y la ciudad del fondo (nivel 7) se dibujan con `tools/art/draw_storm_roofs.py`; el Dragón Mecánico, diseño propio, con `tools/art/draw_dragon.py`. El viento sale de `tools/music/compose_item_sfx.py` y el rugido de `tools/music/compose_boss_sfx.py`. Propios, del proyecto.

El globo, los enemigos del aire, las grúas, la fábrica y la chimenea de la bajada se dibujan con `tools/art/draw_factory.py`. Propios, del proyecto.
