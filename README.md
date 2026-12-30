# Can You NIoT?

Juego point and click de detective: analizas logs, cámaras y sensores de casas
IoT para encontrar lo que no cuadra. Pixel art, estilo noir.

El concepto completo del juego está en [`docs/CONCEPTO.md`](docs/CONCEPTO.md).

Estado actual: **intro con el logo de NIoT, menú principal, escena de historia
Pre-Nivel 1, investigación del caso 1, tienda, escenas Pre-Nivel 2, investigación del
caso 2, escenas Post-Nivel 2 y Pre-Nivel 3, investigación del caso 3 y menú de
opciones**. Falta la escena final del caso 3
(`post_nivel_3.txt` solo muestra el pago).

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
python import_scene.py     # ilustraciones de las escenas de historia (y sus arreglos, scene_fix.py)
python gen_office.py       # oficina NIoT (Mía, café, tuppers, letrero) desde ref/office/
python gen_gameplay_ui.py  # marcos, botones, iconos y cursores de la investigación
python gen_shop.py         # tienda, objetos de la oficina y menú de opciones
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
`pre_nivel_1.txt` y al terminar empieza el caso 1.

```
@personaje Mía = mia                 nombre visible = id del retrato
@tarjeta 6 de abril de 2026 | 3:00 PM fecha y hora grandes en pantalla negra
@narracion Texto...                  texto centrado en pantalla negra
@pago                                "Caso N Completado" y el pago del caso, en grande
@nota Texto... | -M                  texto centrado con una firma abajo a la derecha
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
  llamados `Mia_Alegre.png`, `Cristian_Triste.png`, etc.). Expresiones de Mía: alegre,
  aliviada, avergonzada, confiada, deduciendo, dubitativa, emocionada, enojada, eureka,
  melancolica, neutral, sonrojada, sorprendida. El desconocido usa `misterioso`.
  - `domenica` (vicepresidenta): alegre, aliviada, confiada, dubitativa, enojada,
    nerviosa, neutral, sorprendida.
  - `presi` (presidente): alegre, aliviado, confiado, dubitativo, enojado, nervioso,
    neutral, sorprendido.
  - `juan`: alegre, aliviado, neutral, temblando, triste.
- **Ilustraciones:** `python import_scene.py` recorta cada cuadro de
  `tools/art/ref/scenes/Escena_<Nombre>.png` (tira de cuadros de 672×378) a 640×360.
  Si es una cuadrícula de cuadros de 1024×576, 480×270 o 448×252 la deja tal cual y la escena la muestra a
  la resolución de la ventana. Las de 640×360 pueden venir en varias hojas
  (`Escena_<Nombre>_hoja1.png`, `_hoja2.png`…).
- **Controles:** clic, Espacio o Enter avanzan (si el texto se está escribiendo,
  lo completan). Mantener Ctrl avanza rápido. Rueda arriba o H abren el historial.
  La rueda de opciones (o Esc) deja salir a mitad de escena; "Continuar" la retoma en
  la misma línea.
- **Al exportar el juego**, agrega `*.txt, *.json` en *Export → Resources → Filters to
  export non-resource files*, o los guiones y datos no se incluyen.

## Investigación (gameplay)

`scenes/gameplay/investigation.tscn` carga el caso que indique `Flow`.
`Flow.LEVELS` lista los niveles (historia previa, caso y escena final);
`Flow.play_level(i)` reproduce la historia, luego el caso y, al resolverlo, la escena
final, el pago y la tienda. Para agregar un nivel basta con sumarlo a la lista.

Al entrar suena la radio policial en negro (clic la salta), con una onda rosa que sigue
la voz en vivo: `RadioWave` lee el analizador del bus `Radio`, así que sirve con
cualquier audio. Después los paneles llegan uno a uno y empieza la música en orden
aleatorio.

| Zona | Qué hace |
|---|---|
| Header | Rueda: abre el menú de opciones. Botón para silenciar la música (es el mismo volumen del slider). Caso y estado de Mía |
| Mapa | Plano con puertas, ventanas y muebles; clic en un sensor lo abre en el visor. Orbe gris = sin revisar, cian = viéndolo, morado = revisado |
| Visor | Registros del sensor. En las listas, las flechas ▲▼ (o ↑/↓, la rueda o un clic) eligen el registro y la página cambia sola (←/→ saltan de página). En la humedad, las flechas ◀▶ o un clic en la curva cambian de lectura. "Marcar como pista" (o Enter / doble clic) la guarda; en una línea ya marcada el botón dice "Quitar pista" |
| Timeline | Pistas en orden de hora; las flechas mueven el carrusel. Clic en una pista: descripción breve y opción de quitarla |
| Libreta | Pistas a la izquierda (con páginas). A la derecha, las preguntas de una en una: sus opciones aparecen al marcar las pistas que las respaldan. Correcta = verde, incorrecta = roja. "Concluir caso" se activa con todas respondidas |
| Oficina | Clic en la taza (sorbo), los tuppers o el letrero; Mía teclea, usa el mouse y dice frases cada cierto rato |

"Continuar" en el menú vuelve a la escena, la investigación o la tienda guardada
(`user://save.json`), con pistas, respuestas, dinero y objetos. "Jugar" empieza de cero.

### Formato de un caso (`data/cases/*.json`)

- `radio` (opcional): audio de la locutora antes del caso; sin él suena `radiopol.wav`; `""` entra directo.
- `musica` (opcional): lista de canciones de la investigación (`oficina` o `salsa`; ver `PLAYLISTS`
  en `music.gd`). La tienda siempre usa la de la oficina.
- `oficina` (opcional): otro lugar para el panel de Mía (`contenedor`; ver `PLACES` en
  `office_panel.gd`, arte en `tools/art/gen_container.py`).
- `dias` (opcional): fechas de la noche del caso. Un registro de otro día muestra la
  fecha en lugar de la hora.
- `mapa.cuartos`: `{id, nombre, rect: [x, y, ancho, alto]}` en un plano de 175×103.
- `mapa.puertas`: `{x, y, largo, eje: "h"|"v", abre: 1|-1}`; opcionales `arco`
  (hueco sin hoja), `principal` (marco grueso) y `gatera`.
- `mapa.ventanas`: `{x, y, largo, eje}` sobre paredes exteriores.
- `mapa.muebles`: `{tipo, rect}`; tipos: `cama`, `sofa`, `mesa`, `meson`, `velador`,
  `lavadora`, `inodoro`, `ducha`, `tv`, `tapete`.
- `sensores`: `{id, codigo, tipo, nombre, icono, pos, eventos}`; cada evento es
  `{fecha, hora, texto, detalle}` y, si alguna opción lo usa, un `id`. Una fecha de otro
  año se escribe completa (`14/02/2022`).
- `vista` del sensor (opcional): `red` muestra Wi-Fi y la `ip` de cada evento, en naranja
  si `conocido` es `false`; `medidor` muestra gota, número y curva con el `valor` (0-99); con
  `"unidad": "°C"`, un termómetro.
- `preguntas`: `{texto, opciones}`; cada opción es `{texto, pistas: [id de evento],
  correcta}`. La opción aparece cuando cualquiera de sus pistas está marcada.

## Tienda

`scenes/shop/shop.tscn` sale después de cada caso. Los objetos (nombre, precio,
descripción y comentario de Mía) están en `data/shop/tienda.json`.

- El pago y el estado de Mía salen del caso: `pago` y `estado_despues` en su JSON.
- `Progress` (autoload) guarda dinero y objetos comprados; la oficina
  (`scenes/gameplay/office.tscn`, la misma en investigación y tienda) los muestra.
- La posición de cada objeto en la oficina la calcula `gen_shop.py` desde
  `ref/office/objetos/` y queda en `assets/sprites/office/objects/objects.json`.
- La flecha llama a `Flow.leave_shop()`: sigue el nivel después del último resuelto o,
  si no hay más, el agradecimiento de la demo (`fin_demo.txt`) y el menú.

## Opciones

`scripts/menu/options_menu.gd` (menú principal y rueda). `Settings` (autoload) guarda
todo en `user://settings.cfg`. SFX incluye el ambiente. Música en 0 = silenciada. En
ventana se usa el múltiplo de 640x360 más grande que quepa. F11 alterna el modo.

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
- Música de la escena de la garita: *Just As Soon*, Kevin MacLeod
  ([incompetech.com](https://incompetech.com)), CC BY 4.0.
- Música de la escena del dormitorio: *Vibing Over Venus*, Kevin MacLeod
  ([incompetech.com](https://incompetech.com)), Creative Commons By Attribution.
- Música de la llamada del desconocido: *On the Ground*, Kevin MacLeod
  ([incompetech.com](https://incompetech.com)), CC BY 4.0.
- Música de la investigación: *Cool Vibes*, *Niles Blues*, *OctoBlues* y
  *Opportunity Walks*, Kevin MacLeod ([incompetech.com](https://incompetech.com)),
  CC BY 4.0. Normalizadas a -22 LUFS.
- Música de la oficina en la llamada: *Dark Jazz Music (No Copyright)*, Ribhav Agrawal ([Pixabay](https://pixabay.com)).
- Música de Mía durmiendo y despertando: *Jazz Restaurant*, Alex Morgan ([Pixabay](https://pixabay.com)).
- Música del tren: *Buenos Aires After Dark*, autor anónimo ([Pixabay](https://pixabay.com)).
- Música de afuera del contenedor: *Noir Jazz Detective: Midnight Mystery*,
  Alex Morgan ([Pixabay](https://pixabay.com)).
- Música de adentro del contenedor: *Surprising*, Mircea Iancu ([Pixabay](https://pixabay.com)).
- También en la investigación: *Accordion and Guitar Whispers (Dark Jazz)*,
  Mircea Iancu, y *Jazz Late Night Club*, Alex Morgan ([Pixabay](https://pixabay.com)).
  El volumen se empareja en `music.gd` (`PLAYLIST_TRIM`).
- Especial de salsa del caso 3: *Old School Salsa*, *Salsa Romántica 01*, *Salsa
  Romántica 02*, *Salsa Intro 04* y *Salsa Estilo New York 04*, Alejandro Piñero
  ([Pixabay](https://pixabay.com)); *No Frills Salsa (Alternate)*, Kevin MacLeod
  ([incompetech.com](https://incompetech.com)), CC BY 4.0.
- Efectos de sonido: CC0 (dominio público).
- Radio policial: sin autor que acreditar.
- Fuente **Tiny5** (The Tiny5 Project Authors), SIL Open Font License 1.1
  (`assets/fonts/tiny5_OFL.txt`).
