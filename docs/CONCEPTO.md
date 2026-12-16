# Can You NIoT? — Documento de concepto

> Estado: borrador v0.1 · Guion pendiente · Las secciones marcadas con **[Pendiente]** son decisiones abiertas.

## 1. Ficha técnica

| Campo | Valor |
|---|---|
| Título | Can You NIoT? |
| Género | Point and click de investigación / deducción |
| Ambiente | Noir urbano, lluvia, noche |
| Estructura | Niveles (casos) con historia secuencial y un solo final |
| Plataforma | PC (Windows/Linux); exportable a web |
| Motor | Godot 4.8, GDScript, renderer Compatibility |
| Resolución base | 640×360, escalado entero (720p ×2, 1080p ×3) |
| Estilo gráfico | Pixel art 16-32 bits, paleta limitada |
| Idioma | Español (título en inglés) |
| Controles | Mouse (principal) y teclado |
| Referencias | *Papers, Please*, *Her Story*, *Return of the Obra Dinn*, *Ace Attorney*, *VA-11 Hall-A* |

## 2. Premisa

La protagonista (**[Pendiente]** nombre) es estudiante a tiempo parcial y miembro del club NIoT. De noche trabaja como detective independiente: la contratan para resolver incidentes en casas con dispositivos IoT. No visita la escena como en un policial clásico, sino que reconstruye lo que pasó a partir de los datos que dejaron los sensores. Lo hace para ganarse la vida y pagar su departamento.

Cada caso es un encargo pagado. Entre casos avanza una historia principal que conecta los encargos y termina en un único final.

## 3. Pilares de diseño

1. **Los datos cuentan la historia.** Toda la información del caso sale de lo que registraron los dispositivos: logs, audio, fotos y lecturas de sensores. No hay narrador que explique lo que pasó.
2. **Deducir, no adivinar.** Cada conclusión se sostiene con pistas concretas, y el juego valida la lógica, no un clic al azar.
3. **IoT real, sin clase magistral.** Los dispositivos y sus fallas se comportan como en la vida real (sensores PIR, cerraduras inteligentes, cámaras que graban por movimiento, consumo eléctrico), pero se aprende jugando.
4. **Noir de bolsillo.** Atmósfera densa con pocos recursos: lluvia, neón, luz de farola y humor seco de la protagonista.

## 4. Ciclo de juego

```
[Cinemática / encargo] → [Investigación] → [Conclusión] → [Resultado y pago] → [Cinemática] → siguiente caso
```

| Fase | Qué hace el jugador | Qué produce |
|---|---|---|
| Encargo | Lee el pedido del cliente (cinemática con diálogo) | Objetivo del caso y preguntas a responder |
| Investigación | Revisa dispositivos, evidencias y línea de tiempo | Pistas en la libreta |
| Conclusión | Responde las preguntas del caso usando pistas como respaldo | Veredicto |
| Resultado | Ve si acertó y cuánto cobra | Pago, avance de historia |

**[Pendiente]** Consecuencia de fallar: repetir el caso, cobrar menos o una penalización en la historia. Como hay un solo final, la recomendación es que fallar baje el pago y obligue a reintentar, sin ramificar la trama.

## 5. Pantalla de investigación

Layout a 640×360:

```
┌──────────────────────────────────────────────────────────────┐
│ Caso #01 · Cliente · Preguntas del caso            [Concluir] │
├───────────┬──────────────────────────────────┬───────────────┤
│           │                                  │               │
│   MAPA    │          VISOR CENTRAL           │    LIBRETA    │
│  (casa)   │  log / audio / foto / gráfica    │   (pistas)    │
│           │                                  │               │
├───────────┴──────────────────────────────────┴───────────────┤
│ ◄──────────────●──────── LÍNEA DE TIEMPO ──────────────────► │
└──────────────────────────────────────────────────────────────┘
```

### 5.1 Mapa (izquierda)
- Plano de la casa en vista superior con habitaciones y dispositivos IoT.
- Cada dispositivo es un ícono clickeable. Al seleccionarlo, el visor central muestra sus datos.
- Estados visuales: no revisado, revisado, con pista encontrada, sin conexión o dañado.
- Los dispositivos sin datos (apagados, sin batería, manipulados) también son información.

### 5.2 Visor central
Alterna entre los tipos de evidencia del dispositivo seleccionado, con pestañas:

| Tipo | Presentación | Interacción |
|---|---|---|
| Log | Consola con timestamp, dispositivo, evento y valor | Filtrar por dispositivo o rango; marcar línea como pista |
| Audio | Forma de onda + reproductor | Reproducir, adelantar, marcar segmento como pista |
| Foto / cámara | Fotogramas capturados por movimiento | Pasar fotogramas, hacer zoom, marcar zona |
| Gráfica | Serie temporal (temperatura, consumo, humedad, etc.) | Ver el valor en un instante, marcar pico o caída |

### 5.3 Libreta (derecha)
- Lista de pistas recolectadas, cada una con su origen (dispositivo + timestamp).
- **[Pendiente]** Manual o automática. Propuesta híbrida: el jugador marca la evidencia como pista (acción explícita, así se siente que la encontró), pero la libreta la redacta sola con el estilo de la protagonista.
- Las pistas se usan como respaldo al concluir: el jugador elige qué pista sostiene cada respuesta.
- Mecánica de contradicción, opcional: seleccionar dos pistas incompatibles (por ejemplo, "el cliente dice que dormía" y "la TV se encendió a las 03:15") revela una pista nueva.

### 5.4 Línea de tiempo (abajo)
- Eje temporal del período del caso con todos los eventos registrados por los dispositivos.
- Un cursor sincroniza todo: al moverlo, el visor salta al log, fotograma o punto de la gráfica de ese instante, y el mapa resalta qué dispositivos estaban activos.
- Los eventos se pueden filtrar por habitación o por tipo de dispositivo.
- Los huecos (períodos sin datos) se muestran explícitamente, porque muchas veces son la pista.

### 5.5 Barra superior
- Número de caso, cliente, preguntas a responder y botón **Concluir**.
- **[Pendiente]** Límite de tiempo o de acciones. Por defecto sin límite; la presión la pone la historia (el alquiler).

## 6. Diseño de casos

### 6.1 Anatomía de un caso
Cada caso se define completamente en datos (JSON), sin código específico:

- **Contexto:** cliente, encargo, casa, período de tiempo.
- **Dispositivos:** posición en el mapa, tipo y fuentes de evidencia.
- **Eventos:** lista cronológica de lo que registró cada dispositivo.
- **Verdad del caso:** qué pasó realmente (oculto).
- **Preguntas:** lo que el jugador debe responder, con las pistas válidas para cada una.
- **Pago:** monto base y ajustes según el desempeño.

### 6.2 Curva de dificultad (tentativa)

| Caso | Dispositivos | Fuentes nuevas | Concepto IoT |
|---|---|---|---|
| 1 | 3-4 | Log | Sensores de movimiento y puertas |
| 2 | 5-6 | + Cámara | Grabación por movimiento, huecos en el registro |
| 3 | 6-8 | + Gráfica | Consumo eléctrico, temperatura |
| 4 | 8-10 | + Audio | Asistente de voz, sensor de ruido |
| 5+ | 10+ | Todas | Manipulación de datos, dispositivos hackeados |

**[Pendiente]** Número total de casos (sugerido: 5-7 para una primera versión completa).

## 7. Narrativa

- **Estructura:** lineal, un solo final. Cada caso es un episodio que también hace avanzar la trama principal.
- **Presentación:** cinemáticas entre niveles con ilustraciones estáticas y diálogo que avanza en una caja inferior (funcionalidad tipo *Doki Doki Literature Club*). No hay animación.
- **Arte de cinemáticas:** ilustración dibujada o pixel art según la complejidad de cada escena. **[Pendiente]** Estilo definitivo.
- **Guion:** **[Pendiente]** trama principal, antagonista, nombre y trasfondo de la protagonista, personajes del club NIoT.
- **Voces:** no en la primera versión. El sistema de diálogo se diseña para soportarlas después (ver 8.4).
- **Tono:** noir con humor seco y cotidiano (deudas, quincena, clases), como en las frases del menú.

## 8. Arquitectura técnica

### 8.1 Escenas

```
scenes/
  intro/            Logo NIoT (hecho)
  main_menu/        Menú principal (hecho)
  office/           Oficina / selección de caso [por hacer]
  investigation/    Pantalla de investigación [por hacer]
    map_panel, viewer_panel, notebook_panel, timeline_panel
  cutscene/         Reproductor de cinemáticas [por hacer]
  results/          Veredicto y pago [por hacer]
```

### 8.2 Autoloads (globales)

| Autoload | Responsabilidad | Estado |
|---|---|---|
| `SaveSystem` | Guardar y cargar progreso (`user://save.json`) | Básico |
| `Music` | Música persistente entre escenas | Hecho |
| `GameState` | Caso actual, dinero, pistas, progreso de la historia | Por hacer |
| `CaseLoader` | Leer y validar los JSON de casos | Por hacer |

### 8.3 Datos de un caso (borrador de esquema)

```json
{
  "id": "case_01",
  "title": "El refri que sabía demasiado",
  "client": "Sra. Morán",
  "briefing_cutscene": "cs_case01_intro",
  "period": { "start": "2026-11-03T22:00", "end": "2026-11-04T06:00" },
  "map": "res://assets/sprites/maps/case01_house.png",
  "devices": [
    { "id": "pir_kitchen", "type": "motion_sensor", "room": "cocina", "pos": [120, 80] },
    { "id": "cam_door", "type": "camera", "room": "entrada", "pos": [40, 150] },
    { "id": "lock_front", "type": "smart_lock", "room": "entrada", "pos": [30, 160] }
  ],
  "events": [
    { "t": "03:12:04", "device": "lock_front", "kind": "log", "data": "UNLOCK code=****" },
    { "t": "03:12:30", "device": "cam_door", "kind": "photo", "data": "case01/cam_door_0312.png" },
    { "t": "03:13:02", "device": "pir_kitchen", "kind": "log", "data": "MOTION_DETECTED" }
  ],
  "clues": [
    { "id": "c_unlock", "event": 0, "text": "La puerta se abrió con código a las 03:12." }
  ],
  "questions": [
    { "id": "q_who", "text": "¿Quién entró a la casa?",
      "answers": ["hijo", "ladrón", "técnico"], "correct": "hijo",
      "required_clues": ["c_unlock"] }
  ],
  "payout": { "base": 120, "per_wrong": -30 }
}
```

### 8.4 Cinemáticas y diálogo
- Cada línea de diálogo tiene un id único (`cs_case01_intro_004`), personaje, texto e imagen de fondo.
- El texto aparece letra por letra (mismo sistema que el globo del menú).
- Preparado para voces: si existe `assets/audio/voice/<id>.ogg`, se reproduce con la línea; si no existe, se muestra solo el texto.
- **[Pendiente]** Usar Dialogic 2 o un sistema propio simple. Recomendación: propio, porque el formato es lineal y sin ramas.

### 8.5 Audio
- Buses: `Master` → `Music`, `SFX`, `Ambient` (y `Voice` cuando haya voces).
- Música por contexto: menú, investigación (tensa, baja) y cinemáticas.

### 8.6 Guardado
Se guarda al terminar cada caso. Contenido: caso actual, dinero, casos completados y pistas del caso en curso.

## 9. Estado actual

| Área | Estado |
|---|---|
| Intro con logo NIoT | Hecho |
| Menú principal (ambiente, detective, diálogos, audio) | Hecho |
| Sistema de guardado | Solo detecta si existe partida |
| Pantalla de investigación | Por hacer |
| Formato de casos (JSON) | Borrador (8.3) |
| Cinemáticas | Por hacer |
| Guion | Por escribir |

## 10. Próximos pasos sugeridos

1. Escribir el **caso 1 completo en papel**: qué pasó, eventos, pistas, preguntas y solución.
2. Maquetar la **pantalla de investigación** con datos de ese caso (sin arte final).
3. Implementar `CaseLoader` y `GameState` para cargar el caso desde JSON.
4. Hacer jugable el caso 1 de inicio a fin, con arte placeholder.
5. Prototipar el reproductor de cinemáticas con una escena de prueba.
6. Definir guion, nombre de la protagonista y número de casos.

## 11. Decisiones abiertas

- Nombre y trasfondo de la protagonista.
- Libreta: anotación manual, automática o híbrida.
- Consecuencia de fallar un caso.
- Número total de casos.
- Estilo de las ilustraciones de las cinemáticas.
- Dialogic 2 o sistema de diálogo propio.
- Límite de tiempo o acciones en la investigación.
