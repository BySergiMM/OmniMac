# OmniMac — Estudio de consumo y optimización

Mediciones en Apple Silicon, macOS 26.5. CPU media obtenida por diferencia de
tiempo de CPU (`ps -o cputime`) durante la ventana indicada; RSS con `ps -o rss`.
Script reproducible en `scripts/` del historial de desarrollo.

## Resultados (antes → después)

| Escenario | CPU media | RAM (RSS) | Hilos |
|---|---|---|---|
| **Reposo** (notch plegado) — antes | 0,12 % | 64 MB | 4 |
| **Reposo** (notch plegado) — **después** | **0,02 %** | **48 MB** | **3** |
| **Expandido + música** — antes¹ | 9,4 % | 72 MB | 7 |
| **Expandido + música** — **después** | **2,1 %** | 72 MB | 7 |

Reposo largo (3 min) tras optimizar: **0,02 % CPU, 48 MB, 3 hilos** — estable, sin fugas.
Despertares de CPU en reposo (*idle wakeups*): ~75/s, impacto de batería insignificante.

¹ La animación del ecualizador (SwiftUI `repeatForever`) más la barra de progreso
animada 1,5 s eran el grueso del coste; el perfilado (`sample`) lo situó en
renderizado de SwiftUI (`SwiftUICore`, `CA::Transaction::commit`).

## Medición 0.3.0 (4 de septiembre de 2026)

Repetida con la misma metodología tras añadir Sonido, Utilidades, Rendimiento, calendario,
temporizador, disposiciones y Sparkle (7 módulos frente a 5):

| Escenario | CPU media | RSS | Memoria física real (footprint) | Hilos | Disco |
|---|---|---|---|---|---|
| **Reposo** (notch plegado, 60 s) | **0,017 %** | 119 MB | **50 MB** | 6 | 7 MB |
| Plegado con Spotify en pausa (30 s) | 0,033 % | 119 MB | 50 MB | 6 | |
| **Expandido + música** (pestaña Música, Spotify sonando, 30 s) | 2,9 % | 119 MB | 50 MB | 6 | |

- La CPU en reposo es la misma que en 0.2.0 (0,017 %): los módulos nuevos no tienen temporizadores
  en reposo (CoreAudio, batería y música avisan por notificación; los gráficos solo muestrean con la
  pestaña abierta).
- El RSS sube de 72 a 119 MB, pero la **memoria física real** (lo que enseña Monitor de Actividad,
  `footprint`) se queda en **50 MB**: la diferencia son páginas *limpias y compartidas* de frameworks
  del sistema que ahora enlazamos (Vision para el OCR, CoreAudio, EventKit, Sparkle) y que macOS
  descarta o comparte con otras apps sin coste.
- Los 7 MB de disco son 5 MB de Sparkle (actualizaciones) + 2 MB de app.

## Medición 0.4.1 (5 de septiembre de 2026)

Misma metodología (60 s de reposo con el cursor lejos del notch, `ps -o cputime`, `footprint`),
más dos cosas nuevas: despertares por segundo (diferencia de `IDLEW` entre dos muestras de `top`)
y recuento de objetos con `heap` antes y después de abrir y cerrar el notch 10 veces con Spotify.

| Escenario | CPU media | RSS | Memoria física real | Despertares | Hilos |
|---|---|---|---|---|---|
| **Reposo** (notch plegado, 60 s) | **0,017 %** | 64 MB | **19 MB** | **0,7/s** | 6 |
| Plegado con Spotify en pausa (30 s) | 0,000 % | 64 MB | 19 MB | 1,0/s | 6 |
| Tras abrir y cerrar el notch 10 veces | — | — | 27 MB | 0,7/s | 6 |
| **Expandido + música** (pestaña Música, Spotify sonando, 30 s) | 2,1 % | — | 25 MB | — | 8 |

- La memoria física real baja de 50 a 19 MB frente a 0.3.0 porque ahora la ventana de Ajustes
  destruye su vista al cerrarse (antes quedaba oculta con sus gráficos vivos) y porque esta medida
  es de un arranque limpio sin haber abierto Ajustes; con el notch usado sube a 25–27 MB y ahí se queda.
- Los objetos que antes crecían con cada apertura ya no crecen: `NSMachPort` y `CFRunLoopSource`
  (el tap de clics del notch no se invalidaba) y `CFRunLoop`/`CFRunLoopMode`/colas de run loop
  (los AppleScript en GCD dejaban un run loop por hilo de trabajo; ahora corren en `ScriptThread`).
- Ajustes: al cerrar la ventana con la página Rendimiento o Sonido a la vista seguían muestreando
  (0,37 % de CPU con la ventana oculta). Ahora la vista se destruye al cerrar y se crea al abrir.

**Dos trampas de medición que nos engañaron** (documentadas para no repetirlas):

1. Consultar la app por Accesibilidad (para leer la altura del notch) le cuesta a *ella* unos 3 ms
   por consulta: un sondeo cada 10 s inflaba el reposo a 0,047 %. `scripts/dev/notch.swift height`
   lee ahora el marco con `CGWindowList`, que no despierta a la app.
2. Las columnas `IDLEW` y `CSW` de `top -l N` son contadores acumulados desde que arrancó el
   proceso (el «+» solo indica que han crecido). Tomar el valor bruto como tasa «descubrió» una
   fuga de 35 despertares por segundo por cada apertura del notch que no existía: `proc_pidinfo`
   daba 4 cambios de contexto por segundo y 0 ms de CPU. `scripts/dev/wakeups.sh` resta dos muestras.

## Medición 0.4.2 (8 de septiembre de 2026)

Misma metodología (`scripts/dev/measure.sh`: calentar abriendo y cerrando el notch una vez,
60 s de reposo comprobando cada 5 s que sigue plegado, `ps -o cputime` para la CPU y
`footprint` para la memoria real). Arranque limpio, sin abrir Ajustes.

| Escenario | CPU media | RSS | Memoria física real | Hilos | Disco |
|---|---|---|---|---|---|
| **Reposo** (notch plegado, 60 s) | **0,017 %** | 80 MB | **35 MB** | 6 | 14 MB |
| Con la ventana de Novedades abierta antes | 0,017 % | 110 MB | 37 MB | 6 | |

- La CPU en reposo no se mueve (0,017 % por cuarta versión seguida): lo añadido desde 0.4.1
  —limpiador de apps, ecualizador, ventana de Novedades— **no tiene nada corriendo en reposo**.
- La memoria real sube de 19 a 35 MB y el disco de 12 a 14 MB. El disco son los dos
  registros de cambios en Recursos y el código nuevo; la memoria, los marcos que ahora se
  enlazan y las vistas nuevas ya recorridas.
- El ecualizador y el volumen por app solo montan el motor de audio **si hay algo guardado
  que aplicar y alguna app sonando**; en reposo, con todo a 100 %, no hay tap ni temporizador.

## Medición 0.5.0 (9 de septiembre de 2026)

Misma metodología (`scripts/dev/measure.sh`: calentar abriendo y cerrando el notch una
vez, 60 s de reposo comprobando cada 5 s que sigue plegado, `ps -o cputime` para la CPU
y `footprint` para la memoria real). Esta versión añade doce módulos, así que se mide
también el caso peor de cada uno.

| Escenario | CPU media | RSS | Memoria real | Hilos |
|---|---|---|---|---|
| **Reposo** (notch plegado, 60 s, tres muestras) | **0,017–0,033 %** | 82–83 MB | **27–36 MB** | 6–7 |
| Notch abierto con música (30 s) | 0,93 % | 84 MB | 29 MB | 9 |
| **Motor de audio activo** (volumen por app y audio sonando, 40 s) | **0,55 %** | 133 MB | **72 MB** | 8 |
| Página de Rendimiento abierta (60 s) | 1,57 % | — | — | — |
| Despertares en reposo | **1,0/s**, igual tras tres ciclos de abrir y cerrar el notch | | | |

En disco: **16 MB**.

**La medida está cuantizada.** `measure.sh` cuenta el tiempo de CPU en centésimas de
segundo sobre una ventana de 60 s, así que el escalón mínimo es 0,017 %. Un «0,033 %»
son dos escalones, no una medida fina: por eso el reposo se da como intervalo y con
tres muestras.

**Lo que cuesta cada cosa, medido una por una** (50 repeticiones, media):

| Lectura | Coste |
|---|---|
| `coreTicks` (CPU por núcleo) | 0,01 ms |
| `memory` (presión y swap) | 0,00 ms |
| `battery` | 0,03 ms |
| `thermalState` | 0,00 ms |
| `diskSpace` **rápido** | 0,09 ms |
| `diskSpace` **«disponible para lo importante»** | **4,96 ms** |

Ese último dato cambió el diseño de los avisos. Con la lectura precisa, el vigilante de
alertas metía picos de 0,083 % en el reposo —cinco escalones— porque macOS calcula el
espacio purgable cada vez. Para un aviso de «queda poco disco» sobra con el hueco a
secas, y con eso las alertas encendidas quedan **indistinguibles** de tenerlas apagadas:

| | Tres muestras |
|---|---|
| Alertas apagadas | 0,017 · 0,033 · 0,017 % |
| Alertas encendidas (antes) | 0,083 · 0,017 · 0,033 % |
| Alertas encendidas (ahora) | 0,017 · 0,033 · 0,017 · 0,033 % |

**Dos cosas que se pagan y conviene saber:**

- **El motor de audio duplica la memoria real** (de ~30 a 72 MB) mientras está
  montado. Solo se monta si hay algo guardado que aplicar **y** alguna app sonando; en
  cuanto deja de haberlo, se desmonta. Con todo a 100 % no existe.
- **La página de Rendimiento cuesta 1,57 %** mientras se mira. Eran 5,67 % hasta que se
  agruparon las notificaciones de SwiftUI: doce propiedades `@Published` cambiaban por
  muestra y cada una recalculaba el diseño de la página entera. Ahora se avisa una vez.

## Espacio en disco (6 de septiembre de 2026)

| Qué | Cuánto | Notas |
|---|---|---|
| La app instalada | **12 MB** | 8 MB de binario universal (Apple silicon + Intel), 3 MB de Sparkle, 1 MB de recursos |
| Preferencias y disposiciones | < 10 KB | `~/Library/Preferences` y `~/Library/Application Support/OmniMac` |
| Historial del portapapeles en disco | 0 por defecto | Solo si se activa la opción en Ajustes › Portapapeles |
| Caché (`~/Library/Caches/com.seergiii.omnimac`) | **antes: 20 MB** · ahora ≤ 16 MB y limpiada a diario | 10 MB de restos del instalador de Sparkle y ~10 MB de carátulas de Spotify (146 imágenes) que la caché web guardaba sin tope útil |

Desde 0.4.2 la caché web está acotada (16 MB en disco, 4 MB en memoria) y Ajustes › Inicio ›
Almacenamiento enseña los tamaños, limpia a mano («Limpiar ahora» dice cuánto ha liberado) y
limpia sola una vez al día con un único temporizador de un solo disparo y una hora de
tolerancia: coste en reposo, cero. Nada de lo que se borra es necesario: las carátulas se
vuelven a descargar (100–300 KB cada una) y Sparkle recrea su carpeta cuando hay una
actualización; si hay una en marcha, esa carpeta no se toca.

## Corto plazo (mientras la usas)

- La interacción es fluida.
- El único pico de CPU (2,1 %) ocurre **solo** los segundos que tienes el notch
  abierto con música sonando. Al plegarlo, todo el trabajo se detiene.

## Largo plazo (todo el día en segundo plano)

- **0,02 % de CPU y ~48 MB** en reposo: es el 99 % del tiempo de vida de la app.
- Sin procesos hijo, sin fugas de memoria (RSS plano), y los temporizadores se
  paran cuando no se usan. Impacto de batería insignificante.

## Medición 0.5.1 (11 de septiembre de 2026)

Misma metodología (`scripts/dev/measure.sh`). Varios arranques limpios, con Spotify sonando y
con Spotify en pausa, para descartar que la música cambie algo con el notch plegado.

| Escenario | CPU media | RSS | Memoria real | Hilos |
|---|---|---|---|---|
| **Reposo** (notch plegado, 60 s, seis muestras en tres arranques) | **0,017–0,033 %** | 84–86 MB | **33–37 MB** | 6–9 |
| Notch abierto con música (30 s, dos muestras) | 2,3 % | 86 MB | 29 MB | 8 |
| Página de Rendimiento abierta (60 s, dos muestras) | 2,6 % | 124–125 MB | 59 MB | 7 |
| Despertares en reposo | **0,3/s**; 0,7/s tras tres ciclos de abrir y cerrar el notch | | | |

En disco: **16 MB**, igual que en 0.5.0.

- **La memoria sube respecto a 0.5.0** (real: de 27–36 a 33–37 MB; RSS: de 82–83 a 84–86 MB).
  No sale de lo nuevo, porque los dos arreglos de esta versión no corren en reposo, ni de la
  música, porque con Spotify en pausa sale lo mismo. Se publica la cifra de ahora.
- **Notch abierto con música: 2,3 %, no 0,93 %.** La 0.5.0 dio 0,93 % en una sola muestra; ahora
  dos muestras limpias dan 2,30 y 2,27 %, en la línea de la 0.4.1 (2,1 %). El código del notch no
  ha cambiado desde entonces: con una sola muestra de referencia, lo prudente es quedarse con esta.
  (La segunda muestra se tomó después de abrir Ajustes, con la memoria ya más alta: 126 MB de RSS
  y 54 MB reales. La CPU, la misma.)
- **Lo que cuesta arreglar los nombres.** `SystemText.repaired` pasa por el nombre de cada proceso
  en cada muestra de la lista, unos 445 nombres cada 4 s y solo con la página de Rendimiento a la
  vista. Tal como se escribió costaba 2 µs por nombre: 0,9 ms por muestra, un 0,02 % de CPU. Con la
  salida rápida para los nombres ASCII (casi todos lo son, y el error nunca está en ellos) son
  0,015 ms por muestra, 61 veces menos, con exactamente el mismo resultado.
- **Página de Rendimiento abierta: 2,6 %** (0.5.0: 1,57 %, en una sola muestra). Con la salida
  rápida da lo mismo que sin ella (2,62 y 2,57 %), así que no es el arreglo de los nombres; el
  resto de la página no ha cambiado desde 0.5.0. Solo cuesta mientras la página está a la vista.
- **Al cerrar Ajustes la CPU vuelve al reposo (0,017 %), pero la memoria no baja del todo**: con la
  página de Rendimiento abierta la memoria real llega a 59 MB, y al cerrar la ventana se queda en
  54. No la retiene OmniMac: ver «Lo que queda en memoria al cerrar Ajustes», justo debajo.
- **Una medida descartada.** La primera de la página de Rendimiento abrió Ajustes con
  `open -b com.seergiii.omnimac`, y lo que se midió ya era otro proceso: LaunchServices tiene
  registrada además una copia vieja que ya no existe. Se repitió abriendo la app por su ruta.

## Lo que queda en memoria al cerrar Ajustes (11 de septiembre de 2026)

La pregunta que dejó abierta la medición de la 0.5.1: si Ajustes destruye su vista al cerrarse
(desde la 0.4.1), ¿por qué la memoria real se queda en 54 MB y no vuelve a los 33–37 del reposo?

**OmniMac no retiene nada de la página.** Lo que se queda es lo que macOS estrena la primera vez
que se abre una ventana de SwiftUI —metadatos de Swift, símbolos, tipografías, cachés de los
marcos— y el hueco que eso deja en el asignador de memoria. Y no crece: abrir y cerrar Ajustes
cinco veces deja lo mismo que una.

Método: en cada foto, `footprint`, `vmmap --summary`, un memgraph de `leaks` y `heap` sobre él.
Cada ciclo abre Ajustes, pasa a Rendimiento, espera 60 s, cierra la ventana y espera 20 s. Todo
sin Accesibilidad (la fila se elige con un clic de verdad y la ventana se cierra con el botón
rojo), para no contar también lo que la app crea para atender a un cliente de Accesibilidad.

En la app de verdad (0.5.1, arranque limpio y tres ciclos seguidos):

| Momento | CPU media | RSS | Memoria real | Objetos vivos |
|---|---|---|---|---|
| **Reposo recién abierta** (60 s) | 0,017 % | 82 MB | **36 MB** | 9,5 MB |
| Con la página de Rendimiento a la vista | 2,4 % | — | pico de **66 MB** | — |
| **Tras cerrar Ajustes** (primer ciclo) | — | 118 MB | **55 MB** | 17,7 MB |
| Tras el tercer ciclo | — | 119 MB | **55 MB** | 17,8 MB |
| Reposo tras cerrar (60 s) | 0,033 % | 121 MB | 56 MB | 18,2 MB |

Los 19 MB que no vuelven están ahí desde el primer ciclo: el segundo y el tercero no suman nada.
El último reposo sube medio megabyte, y entre medias `measure.sh` abre y cierra el notch una vez
para calentar, así que no es de Ajustes.

**Qué hay en lo que se queda.** Medido en una copia de la app con otro identificador y todos los
módulos apagados, para que la diferencia saliera limpia y sin tocar la app que había en marcha.
Por eso sus cifras absolutas no se comparan con las de arriba; lo que cuenta es la diferencia:

| Foto (copia, módulos apagados) | Memoria real | Objetos vivos | Sucio en malloc | Sucio y vacío |
|---|---|---|---|---|
| Recién abierta | 11 MB | 3,1 MB | 6,9 MB | 1,5 MB |
| Tras abrir y cerrar Ajustes en **Inicio** (no mide nada) | 40 MB | 11,9 MB | 29,4 MB | 8,1 MB |
| Tras pasar después por **Rendimiento** | 46 MB | 13,3 MB | 34,8 MB | 9,7 MB |
| Tras cinco ciclos de Rendimiento (otra tanda, mismo arranque) | 46 MB | 13,5 MB | 34,9 MB | 9,4 MB |

- **Nada de la página sigue vivo.** Su `SystemStats` se libera (queda solo el de la barra de
  menús), no queda ninguna `NSHostingView<SettingsView>` ni grafo de SwiftUI de Ajustes, y con
  ellos se van el histórico y la lista de procesos. Lo único nuestro que sobrevive está hecho a
  propósito: la ventana, que el controlador reutiliza (86 KB de objetos con su marco), y el
  cliente de los sensores de temperatura (`Temperature.Bridge.shared`, unos 8 KB con sus 47
  servicios).
- **Es la ventana, no la página.** Abrir Ajustes en Inicio, que no muestrea, ya deja 29 de los
  34 MB. Rendimiento añade unos 5 la primera vez: sus vistas, los trazos de las gráficas y el hueco
  que deja su muestreo. En la app de verdad la subida es menor porque al arrancar ya ha pagado
  parte de ese estreno: el notch también es SwiftUI.
- **De quién son los objetos vivos:** metadatos de Swift (2 MB, el runtime no los suelta nunca),
  símbolos e imágenes de CoreUI (1,6 MB), tipografías de CoreGraphics, CoreText y SwiftUI
  (1,4 MB), cachés de métodos de Objective-C (0,8 MB) y cachés de SwiftUI, de trazos y de capas.
  Todos cuelgan de variables globales de los marcos del sistema; ninguno, de código de OmniMac.
- **El resto es hueco del asignador.** De los 34,9 MB sucios en malloc, 13,5 son objetos vivos,
  unos 12 son huecos en páginas que comparten con algún objeto vivo (esos no se pueden devolver) y
  9,4 son páginas sucias sin nada vivo: lo que malloc puede devolver al sistema cuando macOS avisa
  de presión de memoria. (No se ha provocado presión para comprobarlo: afectaría a todo el Mac.)
  Sin presión se quedan, y la siguiente vez que se abre Ajustes se reutilizan: por eso los ciclos
  siguientes no suben.
- **No crece.** El segundo ciclo aún estrena algo (140 KB: más cachés de métodos y formateadores
  de números); del segundo al quinto, unos 18 KB por ciclo, entre ellos contabilidad de KVO de
  AppKit en la ventana reutilizada. En 60 s de reposo después, ni un objeto de diferencia.

No hay nada que arreglar en el código. Soltar también la ventana al cerrar ahorraría esos 86 KB,
sus capas y los 18 KB por ciclo —menos de 1 MB en total— a cambio de que Ajustes olvidara su
tamaño entre una apertura y otra: no compensa.

## Medición 0.5.2 (17 de septiembre de 2026, macOS 27 «Golden Gate», Apple M5)

Primera medición en **macOS 27.0 (26A428)** y en un **Apple M5**, con la 0.5.2 ya publicada
(build 11, binario universal). Misma metodología (`scripts/dev/measure.sh`: calentar abriendo y
cerrando el notch una vez, 60 s de reposo comprobando cada 5 s que sigue plegado, `ps -o cputime`
para la CPU y `footprint` para la memoria real; despertares con `scripts/dev/wakeups.sh`, restando
dos muestras de `top`). Trece muestras de reposo en varios arranques.

| Escenario | CPU media | RSS | Memoria real | Despertares | Hilos |
|---|---|---|---|---|---|
| **Reposo** (notch plegado, arranque limpio, 60 s) | **0,017–0,033 %** | 85–100 MB | **23 MB** | **0,0/s** | 4–5 |
| Reposo tras abrir y cerrar Ajustes | 0,017–0,033 % | 85–100 MB | 36–41 MB | 0,0/s | 4–5 |

- **Las cifras se mantienen en macOS 27 y en el M5.** La CPU en reposo es el mismo intervalo
  cuantizado que en la 0.5.0 y la 0.5.1 (0,017–0,033 %); los arreglos de macOS 27 (escondedor,
  foco del portapapeles, batería de AirPods, bloqueo de teclado) no añaden nada en reposo.
- **Despertares: 0,0/s**, aún más bajos que los 0,3/s de la 0.5.1; el M5 y macOS 27 no cambian el
  patrón de «nada sondea con el notch plegado».
- **Memoria real: 23 MB** en un arranque limpio (dentro de los 19–27 MB de la 0.5.1), y 36–41 MB
  tras abrir Ajustes, en línea con los 33–37 MB publicados. La diferencia es la ventana de SwiftUI
  que macOS estrena la primera vez (ver «Lo que queda en memoria al cerrar Ajustes»).
- **Dos muestras descartadas por arranque**: la primera medida justo tras `open` dio 0,200 % y, una
  vez, 0,550 %, con la app aún asentándose (13 hilos bajando a 4–5). measure.sh calienta con un
  ciclo del notch, pero el propio arranque bleedea al primer intento; las trece muestras estables se
  toman después.
- **No se han vuelto a medir las siete apps de la comparativa** (Amphetamine, AltTab, Rectangle,
  Maccy, BoringNotch, Ice, FineTune): eso pide descargarlas otra vez y el permiso de Sergi, y la
  tabla de abajo sigue siendo un retrato coherente del 3–11 de septiembre en el otro Mac. La fila de
  OmniMac de esa tabla es la de la 0.5.1; esta medición de la 0.5.2 confirma que su consumo no se mueve.

## Medición 0.5.5 (1 de octubre de 2026, macOS 27.0, Apple M5)

Primera medición con el ecualizador nuevo, que pasa los coeficientes al hilo de audio sin cerrojos.
Compilación de `main` (`ea64241`) con `./build.sh`, binario universal; el `Info.plist` aún dice 0.5.4
porque `release.sh` sube la versión al publicar. Misma metodología que en la 0.5.2
(`scripts/dev/measure.sh` y `scripts/dev/wakeups.sh`); las tres muestras de reposo se tomaron tras
90 s de asentarse la app.

| Escenario | CPU media | RSS | Memoria real | Despertares | Hilos |
|---|---|---|---|---|---|
| **Reposo** (notch plegado, 60 s, tres muestras) | **0,033 %** en las tres | 87 MB | **37 MB** | **0,7/s** | 4–5 |
| Notch abierto, Spotify sonando y ecualizador activo (30 s) | 0,90 % | — | 40 MB | — | 7 |

- **La CPU en reposo sigue en el intervalo publicado** (0,017–0,033 %). Sin audio sonando el
  ecualizador no monta el tap, así que el cambio no se nota en reposo.
- **Despertares: 0,7/s**, en reposo y tras abrir y cerrar el notch tres veces, frente a 0,0/s en la
  0.5.2 y 0,3/s en la 0.5.1. Sigue por debajo de uno por segundo; `wakeups.sh` mide pocos segundos
  después de reabrir la app.
- **Caso peor comprobado de verdad**: el alto del panel era 232 (abierto) al empezar y al acabar la
  medida. No es comparable con el «expandido + música» de versiones anteriores, que no tenía el
  ecualizador activo.
- **Una muestra descartada**: la primera, justo tras abrir la app recién compilada, dio 0,417 %
  con la app aún asentándose, igual que pasó en la 0.5.2.

## Medición 0.5.6 (6 de octubre de 2026, macOS 27.0, Apple M5)

Primera medición con la sección de batería, sus avisos y el aviso del cargador en el notch.
Compilación de la rama de trabajo con `./build.sh` (binario universal; el `Info.plist` dice 0.5.5
porque `release.sh` sube la versión al publicar). Misma metodología (`scripts/dev/measure.sh`,
`scripts/dev/wakeups.sh`, `footprint`), con el cargador puesto, que es cuando los avisos leen la
temperatura de la batería (una vuelta de cada dos).

| Escenario | CPU media | RSS | Memoria real | Despertares | Hilos |
|---|---|---|---|---|---|
| **0.5.6, reposo** (notch plegado, 60 s, tres muestras) | 0,233 / 0,267 / 0,250 % | 85–86 MB | 37–38 MB | 0,3/s (0,0/s tras abrir y cerrar el notch) | 4–6 |
| **0.5.5 publicada, mismo día y mismas condiciones** (dos muestras) | 0,250 / 0,250 % | 85 MB | 37 MB | — | 4–5 |
| 0.5.5 publicada, 60 s solo con `ps`, sin consultar la altura del notch | 0,233 / 0,233 % | — | — | — | — |

- **Los cambios de la 0.5.6 no suben el consumo**: medida junto a la 0.5.5 en las mismas
  condiciones, gasta lo mismo. La memoria real tampoco se mueve (37–38 MB).
- **Ninguna de las dos dio ese día el 0,033 % de la medición de la 0.5.5** (1 de octubre), ni
  siquiera midiendo sin las consultas de Accesibilidad del script. **Causa encontrada (10 de
  octubre): no era reposo.** En ese Mac Spotify tenía un volumen propio (2,5 %) en Sonido, y con eso
  el mezclador mantiene abierta su toma de audio mientras Spotify esté abierto, suene o esté en
  pausa: 0,32–0,35 %. Es a propósito: si esperara a que Spotify empezara a sonar para engancharse,
  los primeros instantes saldrían al 100 % en vez de al 2,5 %. Sin volúmenes por app, la misma
  compilación da **0,033 % y 0,017 %** en dos muestras de 60 s: las cifras públicas siguen siendo
  ciertas para el reposo, y el coste del mezclador es el caso aparte que ya pide `RELEASE.md`.

## Medición de la barra de la música (11 de octubre de 2026, 0.5.9 sin publicar, Apple M5)

La barra de progreso del notch se actualizaba con cada consulta a Spotify (cada 2 s, con una
transición de SwiftUI de 0,35 s) e iba a saltos. Se probaron dos cambios. Notch abierto en la
pestaña de música, Spotify sonando (con un volumen propio, así que el mezclador también trabaja),
dos muestras de 30 s con `ps -o cputime`:

| | CPU |
|---|---|
| Antes: salto con cada consulta + transición de 0,35 s | 2,83 / 2,83 % |
| Paso seco cada segundo (`TimelineView` de 1 s) | 1,63 / 1,80 % |
| **Deslizamiento continuo con Core Animation + tiempo cada segundo** (el que se queda) | **1,33 / 1,30 %** |
| Notch plegado con música | 0,37 % (el mezclador; la barra solo trabaja con el notch abierto) |

El deslizamiento es un `CABasicAnimation` lineal de la posición actual al final de la canción: lo
interpola el servidor de ventanas, y la app solo lo rehace cuando Spotify corrige la posición, se
pausa, se salta o cambia la canción. Por eso gasta menos que el paso por segundo, que repintaba
SwiftUI dentro de la app. Comprobado en el Mac: el relleno crece unos 0,2 pt cada 80 ms sin saltos
(tampoco con las correcciones cada 2 s), cuadra con el punto de la canción (92 % a 3:19 de 3:36),
vuelve al principio al cambiar de canción y en pausa no se mueve.

## Memoria tras las capturas (12 de octubre de 2026, 0.5.9 sin publicar, macOS 27, Apple M5)

Al preparar la 0.5.9, la medición en reposo dio **117 MB** de memoria real en vez de los 37 de
siempre: la app venía de hacer capturas con scroll. `vmmap` lo situaba en «Malloc Large (empty)»,
memoria ya liberada que no volvía al sistema. Reproducido fuera de la app: en macOS 27, 30 bloques
de 6,8 MB (lo que ocupa una imagen de la zona) siguen contando entero al liberarlos (197 MB), y
`malloc_zone_pressure_relief` no los devuelve. Con `MallocStackLogging` salieron tres fuentes:
las copias de las imágenes de la zona, el montaje de la imagen final y el historial del
portapapeles, que sacaba un TIFF sin comprimir de cada imagen copiada solo para medirla.

Arreglo: las imágenes grandes de la captura se piden con `mmap` y se devuelven al soltarlas
(`MappedImage`), la imagen final se monta copiando filas, el PNG del portapapeles se hace con
ImageIO y el TIFF solo si una app lo pide, y el historial mide por los píxeles.

| Memoria real (`footprint`), Safari, captura de 6440 px | Antes | Después |
|---|---|---|
| Recién abierta | 32 MB | 32 MB |
| Tras 1 captura con scroll | 154 MB | 49 MB |
| Tras 3 | 255 MB | 52 MB |
| Tras 4, y 30 s después | 271 MB | 54 → 51 MB |

Lo que queda tras las capturas es el historial del portapapeles, que guarda esas imágenes a
propósito. **Reposo** con la app recién abierta (`scripts/dev/measure.sh`, 60 s, notch plegado):
**0,200 % de CPU, 86 MB de RSS, 37 MB de memoria real, 5 hilos**, lo mismo que la 0.5.6 en las
mismas condiciones (el volumen propio de Spotify mantiene el mezclador despierto, ver la 0.5.6).

## Medición 0.6.1 (8 de diciembre de 2026, macOS 27, Apple M5)

Con un monitor externo sin notch (2560 pt) además de la pantalla del portátil, y la
configuración de uso diario: casi todos los módulos encendidos, **el escondedor de la barra
de menús encendido y plegado** (en macOS 27 pone 12 iconos de relleno para esconder los
iconos también en el monitor externo, que es lo nuevo de esta versión). Para comparar lo
comparable, `main` (la 0.6.0 con el arreglo de Ajustes) se compiló y midió el mismo día, en
el mismo Mac, con las mismas pantallas y los mismos ajustes: cada una recién abierta y siete
minutos sin tocar nada, con una muestra de `footprint` cada 50 s.

| Escenario | CPU media | Memoria real | Despertares | Hilos |
|---|---|---|---|---|
| **0.6.1, reposo** (`measure.sh`, 60 s) | **0,017–0,033 %** | — | 1,0/s (0,7/s tras abrir y cerrar el notch 3 veces) | 4 |
| 0.6.1, recién abierta, 7 min sin tocar | — | **41–42 MB** | — | — |
| `main` (0.6.0), recién abierta, 7 min sin tocar | — | 36 MB | — | — |

- **La CPU y los despertares no cambian.**
- **Unos 5 MB más de memoria con el escondedor plegado y un monitor sin notch.** Casi todo
  está en las categorías de los iconos de la barra (`CG Image` y `CoreAnimation`, unas 70
  regiones más que en `main`): son los 12 rellenos, cada uno con su ventanita. Sin monitor
  externo, o con el escondedor apagado (viene apagado de serie), no se crean. Por eso las
  cifras públicas, que son las de la configuración de serie, no cambian.
- `measure.sh` y `wakeups.sh` abren y cierran el notch y Ajustes y dejan la memoria más alta
  un rato (macOS 27 no devuelve en seguida los bloques liberados): tras ellos salió 47–48 MB,
  y no se ha tomado como cifra de reposo.

## Medición 0.6.0 (15 de noviembre de 2026, macOS 27, Apple M5)

Primera medición con la música sonando a los lados del notch, el aviso de volumen y brillo
(que escucha las teclas con un `CGEventTap` a nivel HID, solo para los eventos de teclas
multimedia) y los avisos a los lados. Compilación de la rama de trabajo (el mismo código que quedó en `main`), con el aviso de
volumen y brillo **encendido** y los avisos a los lados, Spotify abierto y con volumen propio en
Sonido (el mezclador despierto, como en la 0.5.6). Mismo método: `scripts/dev/measure.sh`,
`scripts/dev/wakeups.sh`, `footprint` y `ps -o cputime`.

| Escenario | CPU media | RSS | Memoria real | Despertares | Hilos |
|---|---|---|---|---|---|
| **Reposo**, recién abierta y tras 90 s (60 s) | **0,017 %** | 87 MB | **38 MB** | 0,7/s (1,0/s tras abrir y cerrar el notch) | 5 |
| Reposo tras un rato de uso (60 s, solo `ps`) | 0,017 % | 78 MB | 40 MB | — | 5 |
| Notch plegado, Spotify sonando (la música a los lados, dos de 30 s) | 0,000 / 0,067 % | — | — | — | — |
| **Notch abierto en la pestaña de música, Spotify sonando** (30 s) | **1,03 %** | — | 46 MB | — | — |

- **Las ondas de la música sonando no gastan en reposo**: son capas de Core Animation que mueve el
  servidor de ventanas. Con `symbolEffect` de SwiftUI, la primera versión, gastaban un 15–17 %
  todo el rato; no llegó a publicarse.
- **El aviso de volumen y brillo no cuesta nada mientras no pulsas teclas**: el tap solo recibe
  los eventos de teclas multimedia.
- **Dos muestras descartadas**: 1,83 % en la primera pasada de `measure.sh` (la app venía de
  horas de pruebas y la siguiente pasada dio 0,117 %, y 0,017 % midiendo solo con `ps`) y 2,83 %
  en los primeros 30 s con música justo después de que `wakeups.sh` reabriera la app.
- Las cifras públicas (0,017–0,033 % de CPU, 86 MB de RSS, 33–37 MB de memoria real) se mantienen:
  38 MB está en el mismo margen que la 0.5.6 (37–38 MB).

## Comparativa con las apps a las que sustituye (8 de septiembre de 2026)

Misma metodología para todas: **cada app medida en aislamiento** (solo ella y el sistema),
50 s de reposo tras 15 s de arranque, sin ninguna ventana suya abierta. CPU = tiempo de CPU
consumido / tiempo transcurrido; RAM = RSS, sumando procesos ayudantes si los tiene.
OmniMac se mide en caliente (tras abrir y cerrar el notch una vez), que es su estado normal; su
fila es la de la 0.5.1, medida el 11 de septiembre.

Ice, FineTune y AppCleaner se descargaron el 8 de septiembre de 2026, se midieron y se
borraron. Las otras cinco conservan la medición del 3 de septiembre, mismo Mac y mismo método.

| App | Sustituye a (módulo de OmniMac) | CPU reposo | RSS | Hilos | Disco | Versión |
|---|---|---|---|---|---|---|
| **OmniMac** | — (las ocho en una) | **0,017–0,033 %** | **86 MB** | 6 | 16 MB | 0.5.1 |
| **Amphetamine** | Mantener despierto | 0,000 % | 100 MB | 5 | 7 MB | 5.3.2 |
| **AltTab** | ⌘Tab por ventanas | 0,020 % | 212 MB | 9 | 11 MB | 11.5.0 |
| **Rectangle** | Atajos de ventanas | 0,040 % | 84 MB | 4 | 9 MB | 1.100 |
| **Maccy** | Portapapeles | 0,020 % | 91 MB | 4 | 10 MB | 2.7.1 |
| **BoringNotch** | Notch dinámico | 0,340 % | 149 MB | 7 | 19 MB | 2.7.3 |
| **Ice** | Barra de menús | 0,040 % | 99 MB | 6 | 8 MB | 0.11.12 |
| **FineTune** | Sonido (volumen por app y ecualizador) | 0,000 % | 116 MB | 6 | 11 MB | 1.9.0 |
| **Las 7 residentes juntas** | — | **0,460 %** | **851 MB** | — | 75 MB | — |
| *AppCleaner* | *Limpiador de apps* | *0,000 %* | *90 MB* | *6* | *9 MB* | *3.6.8* |

**OmniMac hace el trabajo de las siete que viven en la barra de menús con 86 MB en vez de
851: un 90 % menos de memoria y entre un 93 y un 96 % menos de CPU** (0,017–0,033 % frente a
0,460 %). En disco, 16 MB frente a 84 MB entre las ocho.

Matices honestos, para que las cifras signifiquen algo:

- **AppCleaner va aparte a propósito.** No vive en segundo plano: se abre, se usa y se cierra.
  Sumar sus 90 MB al total sería hacer trampa, así que está fuera del total y en cursiva.
- **Ice no arranca sin permiso de Accesibilidad.** Medida al primer intento, con su ventana de
  bienvenida delante, daba 3,52 %; eso es la ventana, no la app. Con los permisos concedidos y
  sin ventanas se queda en 0,040 %.
- **La memoria real (`footprint`) solo la tenemos de las cuatro medidas este mes**: OmniMac
  33–37 MB (0.5.1), FineTune 49 MB, Ice 37 MB, AppCleaner 33 MB. Para las otras cuatro solo hay RSS, así
  que la comparativa se hace **RSS contra RSS**, que es lo comparable.
- AltTab captura miniaturas de las ventanas en segundo plano: su RAM crece con el uso (en
  sesiones largas pasó de 300 MB).
- BoringNotch y OmniMac son apps de notch: **no se pueden medir a la vez**, se disparan
  mutuamente. De ahí el aislamiento.
- FineTune marca 0,000 % en reposo porque sin audio sonando no hay nada que procesar. OmniMac
  hace lo mismo: sin nada guardado que aplicar no monta ni el tap ni el temporizador.
- Un solo Mac (Apple silicon, macOS 26.5), una sola tanda: son órdenes de magnitud, no décimas.
- Las ocho hacen bien lo suyo. El punto no es que sean malas, es que OmniMac hace las ocho
  cosas con un solo proceso residente.

## Optimizaciones aplicadas

1. **Hover del notch: de sondeo a eventos.** Antes un `Timer` a 10 Hz leía la
   posición del ratón *siempre*, incluso con el Mac en reposo. Ahora se usa un
   `NSTrackingArea .activeAlways` + monitores de `mouseMoved`: **cero trabajo con
   el ratón quieto**. (El mayor ahorro en reposo: 0,12 % → 0,03 %.)

2. **AppleScript en proceso.** Cada consulta de música lanzaba un proceso
   `osascript` (fork+exec, ~50 ms de CPU). Ahora se usa `NSAppleScript` en una
   cola en serie (~1 ms) y los scripts del *poll* se **compilan una vez y se
   cachean**. Menos CPU y sin procesos hijo.

3. **Ecualizador con CoreAnimation.** La animación SwiftUI `repeatForever`
   redibujaba en el hilo principal cada fotograma (~9 % de CPU). Reescrito con
   capas `CABasicAnimation`, que corren en el compositor/GPU. (9,4 % → 6,25 %.)

4. **Barra de progreso sin bucle continuo.** La animación lineal de 1,5 s
   mantenía el `CADisplayLink` activo el ~75 % del tiempo. Bajada a una
   transición de 0,35 s que se apaga entre *polls*. (6,25 % → 2,1 %.)

5. **Portapapeles a 1 Hz** (antes 2 Hz) con tolerancia, y sondeo inmediato al
   abrir el panel para no perder nada.

6. **Monitor de permisos acotado.** El temporizador que vigila el permiso de
   Accesibilidad vivía para siempre en la vista de Ajustes; ahora solo corre
   **mientras la ventana de Ajustes está abierta**.

7. **Tolerancia en todos los temporizadores.** Permite a macOS agrupar los
   despertares (*timer coalescing*) → menos consumo de batería.

## Principios de diseño para mantenerla óptima

- **Nada sondea en reposo.** Lo que no está en pantalla no consume: los
  temporizadores de música y el vigilante del notch solo viven mientras está
  expandido.
- **El trabajo por fotograma va a CoreAnimation**, no al hilo principal.
- **Sin procesos externos** en caminos calientes.
- Cada módulo desactivado en Ajustes **libera sus recursos** (`stop()`).
