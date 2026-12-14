# Can You NIoT?

Juego point and click de detective: analizas logs, cámaras y sensores de casas
IoT para encontrar lo que no cuadra. Pixel art, estilo noir.

Estado actual: **menú principal funcional** (las demás pantallas aún no existen).

## Requisitos

- [Godot 4.8](https://godotengine.org/download) (versión estándar, no .NET)
- Python 3 con `pillow` y `numpy` (solo para regenerar arte y sonidos)
- `ffmpeg` (solo para regenerar la lluvia en `.ogg`)

## Cómo correrlo

1. Abre Godot y elige **Importar** → selecciona `project.godot`.
2. Presiona **F5**.

## Decisiones técnicas

| Tema | Decisión |
|---|---|
| Resolución base | 640×360, escalado entero (x2 = 720p, x3 = 1080p) |
| Filtro de texturas | Nearest (sin suavizado) |
| Renderer | Compatibility (funciona en PCs modestas y en web) |
| Buses de audio | `Master` → `Music`, `SFX`, `Ambient` |
| Idioma | Español (el título queda en inglés) |

## Estructura

```
assets/
  palettes/   paleta .gpl (se importa en Aseprite/Pixelorama)
  sprites/    PNG exportados, agrupados por pantalla
  audio/      music/ (ogg), sfx/ (wav), ambient/ (ogg en loop)
  fonts/      fuente para los menús del juego y los diálogos
data/         datos en JSON (ventanas del menú, más adelante casos y logs)
scenes/       escenas .tscn por pantalla
scripts/      autoload/ (globales) y un script por componente
tools/        generadores de arte y sonido (Godot ignora esta carpeta)
```

## Regenerar el arte del menú

Todo el arte del menú se genera desde la paleta en
`assets/palettes/canyouniot_noir_menu.gpl`. Si cambias un color, corre:

```bash
pip install pillow numpy
cd tools/art
python gen_background.py   # cielo, edificios y ventanas
python gen_title.py        # título y letrero neón (desde ref/title_font_ref.png)
python gen_lamp.py         # farola y cono de luz
python gen_detective.py    # detective (placeholder)
python gen_ui.py           # textos de las opciones
python gen_hat.py          # sombrero cursor
python ../audio/gen_sfx.py # efectos y lluvia
```

Si un sprite se redibuja a mano, exporta el PNG con el **mismo nombre y tamaño**
y ya no corras su generador (si no, se sobrescribe).

## Agregar assets

- **Música del menú:** deja `assets/audio/music/menu_theme.ogg` y suena sola en loop.
- **Música en general:** `.ogg` (Vorbis), 44.1 kHz, estéreo.
- **Efectos:** `.wav` de 16 bits, mono, cortos.
- **Ambiente en loop:** `.ogg`; en Godot, pestaña Import → activar *Loop*.
- **Fuente:** `.ttf` u `.otf` en `assets/fonts/`.
- **Sprites animados:** sprite sheet horizontal (cuadros del mismo tamaño, uno al lado del otro).
