# Can You NIoT?

Juego point and click de detective: analizas logs, cámaras y sensores de casas
IoT para encontrar lo que no cuadra. Pixel art, estilo noir.

El concepto completo del juego está en [`docs/CONCEPTO.md`](docs/CONCEPTO.md).

Estado actual: **intro con el logo de NIoT, menú principal, escena de historia
Pre-Nivel 1 y la investigación del caso 1** (al concluir el caso se vuelve al menú).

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
- Python 3 con `pillow`, `numpy`, `scipy` y `opencv-python` (solo para regenerar arte y sonidos)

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
data/         casos (cases/*.json) y guiones de escenas (scenes/*.txt)
scenes/       escenas .tscn por pantalla
scripts/      autoload/ (guardado y música) y un script por componente
tools/        generadores de arte y sonido (Godot ignora esta carpeta)
```

## Regenerar el arte

Todo el arte del menú se genera desde la paleta en
`assets/palettes/canyouniot_noir_menu.gpl`. Si cambias un color, corre:

```bash
pip install pillow numpy scipy opencv-python
cd tools/art
python gen_background.py   # cielo, edificios y ventanas
python gen_title.py        # título y letrero neón (desde ref/title_font_ref.png)
python gen_lamp.py         # farola y cono de luz
python import_logo.py      # logo de la intro desde ref/niot_logo_x12.png
python import_detective.py # detective y luz de la tablet desde ref/detective_sheet.png
python gen_ui.py           # textos de las opciones (fuente m5x7)
python gen_hat.py          # sombrero cursor
python gen_bubble.py       # globo de diálogo
python gen_dialogue_box.py # caja de diálogo, pestaña del nombre, marco del retrato
python import_portraits.py # retratos de diálogo
python import_scene.py     # ilustraciones de las escenas de historia
python gen_office.py       # oficina NIoT (Mía, café, tuppers, letrero) desde ref/office/
python gen_gameplay_ui.py  # marco, botones e iconos de la investigación
python import_notebook.py  # libreta grande desde ref/gameplay/libreta.png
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

## Escenas de historia

Cada escena es un guion de texto en `data/scenes/`. "Jugar" reproduce
`pre_nivel_1.txt` y al terminar vuelve al menú.

```
@personaje Mía = mia                 nombre visible = id del retrato
@tarjeta 6 de abril de 2026 | 3:00 PM fecha y hora grandes en pantalla negra
@narracion Texto...                  texto centrado en pantalla negra
@fondo bus 3                         ilustración assets/sprites/scenes/bus.png, aparece en 3 s
@fondo bus 3 0.9 suave               ...con 0.9 s por cuadro y fundido entre cuadros
@negro 2                             la ilustración se apaga en 2 s
@musica night_in_venice 9 -9         canción, segundos de fundido, volumen en dB
@musica_fin 3                        la música sale en 3 s
@ambiente rain_loop 5 -24            sonido de ambiente en loop
@ambiente_fin 2
@esperar 1                           pausa
Mía (sorprendida): “Texto”           diálogo con expresión
```

Dentro de un diálogo, lo que va **entre paréntesis** se muestra como pensamiento
(morado) y lo que va **entre asteriscos** como acción (cian). Los textos largos
se dividen solos en varias cajas.

- **Retratos:** `assets/sprites/portraits/<id>_<expresión>.png`, 108×108. Se generan
  con `python import_portraits.py` desde `tools/art/ref/portraits/` (PNG de 256×256
  llamados `Mia_Alegre.png`, `Cristian_Triste.png`, etc.).
- **Ilustraciones:** `python import_scene.py` recorta cada cuadro de
  `tools/art/ref/scenes/Escena_<Nombre>.png` (tira de cuadros de 672×378) a 640×360.
- **Controles:** clic, Espacio o Enter avanzan (si el texto se está escribiendo,
  lo completan). Mantener Ctrl avanza rápido. Rueda arriba o H abren el historial.
- **Al exportar el juego**, agrega `*.txt, *.json` en *Export → Resources → Filters to
  export non-resource files*, o los guiones y datos no se incluyen.

## Investigación (gameplay)

`scenes/gameplay/investigation.tscn` carga el caso que indique `Flow`
(`Flow.play_level(guion, caso)` reproduce la escena de historia y luego el caso).

| Zona | Qué hace |
|---|---|
| Header | Engranaje (sin menú aún), silenciar música (bus `Music`), caso y estado de Mía |
| Mapa | Plano de la casa; clic en un sensor lo abre en el visor. Orbe gris = sin revisar, cian = viéndolo, morado = revisado |
| Visor | Registros del sensor. Clic (o ↑/↓) elige una línea, flechas (o ←/→) cambian de página, "Marcar como pista" (o Enter / doble clic) la guarda |
| Libreta | Icono arriba a la derecha del visor. Pistas a la izquierda (con páginas), preguntas a la derecha; "Concluir caso" se activa con todas respondidas. Esc la cierra |
| Timeline | Pistas en orden de hora; las flechas mueven el carrusel |
| Oficina | Clic en la taza (sorbo), los tuppers o el letrero; Mía dice frases cada cierto rato |

### Formato de un caso (`data/cases/*.json`)

- `mapa.cuartos`: `{id, nombre, rect: [x, y, ancho, alto]}` en un plano de 175×103.
- `mapa.puertas`: `[x, y, ancho, 0]` (hueco horizontal) o `[x, y, 0, alto]` (vertical).
- `sensores`: `{id, codigo, tipo, nombre, icono, pos, eventos}`; cada evento es
  `{fecha, hora, texto}` y, si es pista del caso, `"pista": "id"`.
- `preguntas`: `{texto, pistas, respuesta}`. En `pistas`, cada elemento es un
  requisito; `"a|b"` significa que sirve cualquiera de las dos.

Cualquier línea se puede marcar, pero solo las que tienen `pista` responden preguntas.

## Frases de la detective

Están en el nodo `SpeechBubble` de `main_menu.tscn` (propiedad *Phrases* en el
inspector). Se pueden agregar o quitar sin tocar código. Las de Mía en la
oficina están en el nodo `Office` de `investigation.tscn`.

## Créditos

- Fuente **m5x7** por Daniel Linssen.
- Música del menú: *As I Figure*, Kevin MacLeod ([incompetech.com](https://incompetech.com)).
  Licencia Creative Commons: By Attribution 4.0
  ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)).
- Música de la escena del bus: *Night in Venice*, Kevin MacLeod
  ([incompetech.com](https://incompetech.com)).
- Música de la escena de la garita: *Just As Soon* (autor y licencia por confirmar).
