# Créditos

## Música

| Pista | Dónde suena | Autor | Licencia |
|---|---|---|---|
| `assets/music/time_for_adventure.mp3` | Título y nivel 1 | (pista original del proyecto) | — |
| `assets/music/bosque_marchito.ogg` | Nivel 2, Bosque Marchito | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/cuevas_purpura.ogg` | Nivel 3, Cuevas Púrpura | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/jefe.ogg` | Peleas con jefes | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |
| `assets/music/victoria.ogg` | Al vencer a un jefe | Compuesta para este juego con `tools/music/compose_chiptunes.py` | Propia, del proyecto |

Para regenerar las pistas propias:

```bash
python3 tools/music/compose_chiptunes.py
for n in bosque_marchito cuevas_purpura jefe victoria; do ffmpeg -y -i tools/music/build/$n.wav -ac 2 -c:a vorbis -strict -2 -b:a 96k assets/music/$n.ogg; done
```

## Sonidos de los jefes

`assets/sounds/boss/*.wav` (rugidos, crujidos, golpes, raíces, cristales, embestida, choque, terremoto, dolor, cambio de fase, caída y voz): generados para este juego con `tools/music/compose_boss_sfx.py`. Propios, del proyecto.
