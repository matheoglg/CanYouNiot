# Can You NIoT?

Juego point and click de detective: analizas logs, cámaras y sensores de casas
IoT para encontrar lo que no cuadra. Pixel art, estilo noir.

El concepto completo del juego está en [`docs/CONCEPTO.md`](docs/CONCEPTO.md).

Estado actual: **intro con el logo de NIoT + menú principal funcional** (las demás
pantallas aún no existen).

## Flujo al iniciar

| Segundo | Qué pasa |
|---|---|
| 0.4 | El logo de NIoT aparece con un pop (sonido `ui_pop.wav`) |
| 3.0 | Empieza la música |
| 4.6 | El logo se desvanece |
| 5.0 | Aparece el menú aclarándose desde negro |

Cualquier tecla o clic se salta la intro. Los tiempos se cambian en el nodo
`Intro` (`scenes/intro/intro.tscn`).

## Requisitos

- [Godot 4.8](https://godotengine.org/download) (versión estándar, no .NET)
- Python 3 con `pillow`, `numpy` y `scipy` (solo para regenerar arte y sonidos)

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
scripts/      autoload/ (guardado y música) y un script por componente
tools/        generadores de arte y sonido (Godot ignora esta carpeta)
```

## Regenerar el arte del menú

Todo el arte del menú se genera desde la paleta en
`assets/palettes/canyouniot_noir_menu.gpl`. Si cambias un color, corre:

```bash
pip install pillow numpy scipy
cd tools/art
python gen_background.py   # cielo, edificios y ventanas
python gen_title.py        # título y letrero neón (desde ref/title_font_ref.png)
python gen_lamp.py         # farola y cono de luz
python import_logo.py      # logo de la intro desde ref/niot_logo_x12.png
python import_detective.py # detective y luz de la tablet desde ref/detective_sheet.png
python gen_ui.py           # textos de las opciones (fuente m5x7)
python gen_hat.py          # sombrero cursor
python gen_bubble.py       # globo de diálogo
python ../audio/gen_sfx.py # chispazo de la farola
```

Si un sprite se redibuja a mano, exporta el PNG con el **mismo nombre y tamaño**
y ya no corras su generador (si no, se sobrescribe).

## Agregar assets

- **Música del menú:** `assets/audio/music/menu_theme.ogg` (suena sola en loop; para cambiarla, reemplaza el archivo).
- **Música en general:** `.ogg` (Vorbis), 44.1 kHz, estéreo.
- **Efectos:** `.wav` PCM de 16 bits, cortos. Godot no abre WAV de 24 bits "extensible"; conviértelos con
  `ffmpeg -i entrada.wav -c:a pcm_s16le salida.wav`.
- **Ambiente en loop:** `.ogg`; en Godot, pestaña Import → activar *Loop*.
- **Fuente:** `.ttf` u `.otf` en `assets/fonts/`.
- **Sprites animados:** sprite sheet horizontal (cuadros del mismo tamaño, uno al lado del otro).

## Frases de la detective

Están en el nodo `SpeechBubble` de `main_menu.tscn` (propiedad *Phrases* en el
inspector). Se pueden agregar o quitar sin tocar código.

## Créditos

- Fuente **m5x7** por Daniel Linssen.
- Música del menú: *As I Figure*, Kevin MacLeod ([incompetech.com](https://incompetech.com)).
  Licencia Creative Commons: By Attribution 4.0
  ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).
