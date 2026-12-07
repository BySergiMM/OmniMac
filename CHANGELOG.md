# Cambios

## 0.6.1 — sin publicar

**Arreglado**
- Barra de menús: con un monitor externo sin notch, los iconos escondidos salían en medio de la barra y el « de macOS se quedaba a mitad, lejos de los menús. Ahora el hueco se mide en cada pantalla y los iconos de sobra se esconden junto a los menús de la app. También aguanta un cambio de escalado de la pantalla.
- Tapa cerrada: si OmniMac se cerraba de golpe con el modo activo, el Mac se quedaba sin poder dormir hasta reiniciar. Ahora un pequeño vigilante devuelve el reposo normal en cuanto la app desaparece.
- Notch: el temporizador y el pomodoro sobreviven a un reinicio de la app, y la bandeja de archivos ya no se vacía al conectar o quitar una pantalla. Con una app a pantalla completa en otro monitor, el notch ya no se esconde en la pantalla del portátil.
- Portapapeles: el historial se guarda sin frenar la app, y lo que copias de un gestor de contraseñas sigue fuera del historial aunque luego lo edites.
- Limpiador de apps: ya no propone tirar archivos de otra app instalada con un nombre parecido, ni deja tirar una app que está abierta. Lo que solo coincide por el nombre sale sin marcar.
- ⌘Tab: si se perdía el soltar de la tecla, el selector podía quedarse abierto. Ahora se cierra solo y sale en la pantalla donde tienes el ratón.
- Ventanas y sonido: arrastrar una ventana ya no la toma por un cambio de tamaño, una disposición que dejaba una ventana donde ya no hay pantalla la trae a una que sí está, y el mezclador no se lista a sí mismo como salida.
- Instalador de .dmg: si la imagen parece sospechosa, la enseña en el Finder en vez de abrirla, y no se queda colgado esperando a un disco que no responde.
- Ajustes y Novedades: caben en pantallas pequeñas (desde 1024×640), y las Novedades respetan «Reducir movimiento». En macOS 27, el buscador de comandos se salía de la lista de módulos en Inicio, las notas bajo cada sección salían grandes y alineadas a la derecha, y en la ventana pequeña los botones de Mantener despierto se cortaban. Ya no.

## 0.6.0 — 2026-11-15

**Nuevo**
- Notch: mientras suena música, la carátula se queda a la izquierda del notch y unas ondas se mueven a la derecha, sin tapar nada de la pantalla. En pausa desaparece. Las ondas las mueve Core Animation, así que con la música puesta OmniMac sigue en 0 % de CPU. Y los avisos (canción nueva, cargador, «Texto copiado»…) también pueden salir a los lados en vez de debajo: se elige en Ajustes › Notch › Avisos. Lo pidió teddy-k9 en el issue #4.
- Volumen y brillo: las teclas enseñan su propia barra arriba, junto a la cámara, en lugar del aviso de macOS. Funciona la tecla de silencio y ⌥⇧ para pasos finos. Va apagado de serie (Ajustes › Notch › Volumen y brillo) y necesita el permiso de Accesibilidad. Si el notch está abierto, a pantalla completa, en un monitor externo o con una salida de audio sin volumen propio, macOS sigue enseñando el suyo.
- Reiniciar OmniMac: si algo se queda raro, la cierra y la vuelve a abrir en un segundo, sin tocar tus ajustes. Está en el menú de la barra (⌘R), en el buscador de comandos y en Ajustes › General. Espera a que la anterior se cierre de verdad y, si se ha quedado colgada, la fuerza a salir a los 5 segundos. El cambio de idioma usa lo mismo, así que ya no puede quedarse a medias.

## 0.5.9 — 2026-10-12

**Cambiado**
- Notch: la barra de la canción se desliza de forma continua, y el tiempo avanza cada segundo. Antes iba a saltos de 2–3 segundos, los que tarda OmniMac en volver a preguntar a Spotify. El deslizamiento lo pinta Core Animation fuera de la app, así que gasta menos que antes: con el notch abierto y música sonando, del 2,8 % al 1,3 % de CPU. Y al pausar y seguir ya no se reajusta: se queda justo donde iba y sigue desde ahí.
- Captura con scroll: ahora te desplazas tú. Eliges la zona y no se mueve nada solo: bajas o subes a tu ritmo, con la rueda o el trackpad, OmniMac va cosiendo lo que pasa por la zona y terminas con «Listo» (u otra vez ⇧⌘8); Esc cancela. Antes desplazaba OmniMac sola y la pantalla se movía sin que supieras hacia dónde. Y puedes ir deprisa, de un tirón: graba la zona a 30 imágenes por segundo y cose cada una con la anterior, así que no hace falta parar cada poco. Si aun así se pierde el hilo, el aviso te pide volver un poco atrás.

**Arreglado**
- Captura con scroll: en las apps con varios paneles (Claude, Mail, Slack, Ajustes) no cosía nada y copiaba solo lo que se veía. Si la zona cogía también un panel de al lado que no se mueve, ninguna fila encajaba; y la barra de desplazamiento de cada zona está en su propio borde, no en el de la zona elegida. Ahora los paneles quietos no cuentan al buscar el encaje y se quitan de la imagen si están pegados a un borde, y la barra se ignora esté donde esté. Si al final no se ha podido coser nada, el aviso lo dice en vez de copiar una captura normal sin más.
- Capturas: la app se quedaba con la memoria de cada captura. Tras unas cuantas con scroll pasaba de 32 MB a más de 250 y ahí se quedaba, porque macOS 27 no devuelve al sistema los bloques grandes ya liberados. Ahora las imágenes de la captura se piden y se devuelven aparte: tras cuatro capturas largas se queda en unos 50 MB.
- Portapapeles: al copiar una imagen, el historial sacaba un TIFF sin comprimir solo para ver si era demasiado grande, 14 MB o más en cada imagen que tampoco volvían. Ahora lo calcula por los píxeles.

## 0.5.8 — 2026-10-10

**Arreglado**
- Novedades: al abrirlas a mano desde el menú, cada arreglo sale en su propia pantalla. En la 0.5.7 se juntaban dos (los dos hablaban de ventanas) y la ventana decía «2 arreglos» con tres.

## 0.5.7 — 2026-10-10

**Arreglado**
- Capturas, OCR y cuentagotas: si tenías una ventana de OmniMac abierta detrás (las Novedades, Ajustes), saltaba al centro de la pantalla al empezar, por encima de lo que ibas a capturar: desde el menú de la barra parecía que «Captura con scroll» abría las Novedades y no dejaba capturar, y el cuentagotas podía coger el color de esa ventana. Ahora el velo no trae delante nada de OmniMac.
- Capturas y OCR: un clic suelto, sin arrastrar, cerraba el velo sin hacer nada. Ahora se sigue esperando a que arrastres; Esc sale.
- ⌘Tab por ventanas: desde una ventana de OmniMac (Ajustes, Novedades), el selector se saltaba la última ventana que usabas y te llevaba a la anterior. Ahora vuelve a la última.

## 0.5.6 — 2026-10-10

**Nuevo**
- Rendimiento: la batería por dentro. La capacidad máxima (la misma cifra que Ajustes del Sistema), los mAh de hoy frente a los de fábrica, los ciclos frente a los previstos, si está cargando y cuánto le falta, los vatios del cargador y la temperatura. Una lectura al día va formando la evolución: cuánta capacidad ha perdido y cuántos ciclos lleva desde la primera. Todo se lee sin permisos, y un botón lleva al límite de carga de macOS (26.4 o posterior), que es quien lo pone de verdad: OmniMac no controla la carga.
- Avisos de batería: «Ya puedes desenchufar» al porcentaje que elijas, también por debajo del 80 % (adonde no llega el límite de macOS), una vez por carga y apagado de fábrica; «La batería se está calentando» si pasa de 40 °C con el cargador puesto; y el de batería baja ahora deja elegir el porcentaje. OmniMac pide permiso para avisarte en cuanto hay un aviso encendido, y si las notificaciones están desactivadas, Ajustes te lo dice y te lleva a activarlas.
- Notch: al enchufar el cargador, un aviso con los vatios y la carga («Cargando · 30 W · 57 %»). Se puede apagar en Ajustes › Notch › Avisos.
- Utilidades: capturas de pantalla al portapapeles. ⇧⌘7 captura una zona, y ⇧⌘8 hace una **captura con scroll**: eliges la zona que se desplaza (una web, un chat largo), OmniMac baja sola hasta el final y lo cose todo en una imagen, sin repetir la cabecera ni el pie fijos de las webs. Esc o «Listo» para parar antes. La de scroll necesita Accesibilidad para mover la rueda.

**Arreglado**
- ⌘Tab por ventanas: si el ratón estaba quieto donde aparece el selector, elegía la ventana que había debajo en vez de la anterior. Ahora el ratón solo cuenta cuando se mueve, aunque sea un píxel. Y al moverlo rápido ya no se pierde la celda a la que apuntas, que antes a veces no cambiaba.
- Avisos de Rendimiento: si macOS no dejaba enseñar notificaciones, se perdían sin decir nada. Ahora la página lo dice, y un botón «Enviar un aviso de prueba» manda uno al momento para ver cómo te llegan (con un modo de concentración activo, macOS lo guarda en el Centro de notificaciones sin enseñarlo).
- Notificaciones: con una ventana de OmniMac delante (Ajustes, por ejemplo), macOS no enseñaba sus avisos. Ahora salen igual.
- Si se abría una segunda copia de OmniMac (otra con el mismo identificador, por ejemplo una bajada de nuevo), las dos se quedaban abiertas: dos notch, dos iconos y los atajos repetidos. Ahora la segunda le pide a la primera que enseñe sus Ajustes y se cierra.

## 0.5.5 — 2026-10-01

**Cambiado**
- Mantener despierto: el modo «tapa cerrada» viene apagado, y al actualizar se apaga también si lo tenías encendido. Al encenderlo, OmniMac te explica qué regla de administrador necesita (el archivo `/etc/sudoers.d/omnimac-lid`, tu usuario y exactamente dos comandos de `pmset`) y qué cuesta (cualquier programa que corra con tu usuario podría usarlos), y te pide permiso antes de pedirte la contraseña. Si dices que no, no se instala nada. Si ya tienes la regla de una versión anterior, no se vuelve a instalar, pero tampoco se usa hasta que aceptes.
- Instalador de .dmg: antes de copiar nada te enseña quién firmó la app (su Team ID) y te avisa si no es el mismo que el de la que ya tienes o si no hay una firma de la que fiarse; con un aviso, el botón por defecto es «No instalar». Una firma rota se rechaza y el `.dmg` se queda donde está. Ya no pierde la marca de «descargado de Internet»: la app instalada conserva la del `.dmg` (sin la aprobación que le hubieras dado al disco), así que Gatekeeper la revisa al abrirla. Son dos avisos seguidos: el primero pide permiso para montar el disco y el segundo enseña el Team ID.
- Instalador .pkg: ya no instala la regla de administrador de «tapa cerrada» (antes la creaba en todos los Mac, usaras el modo o no), y su bienvenida y su final salen en español o en inglés según el idioma del sistema.

**Arreglado**
- Ajustes › Inicio: la fecha de la última comprobación de actualizaciones salía siempre en español, aunque la app estuviera en inglés. Ahora sigue el idioma de la app.
- Sonido: el ecualizador podía leer a medias unos coeficientes que el hilo principal estaba cambiando (una carrera de datos entre hilos). Ahora se publican sin cerrojos y el hilo de audio siempre ve un juego completo.
- Lo que la documentación decía de la red y de las API privadas era incompleto: no es cierto que nada salga del Mac (mientras suena Spotify se descarga la carátula desde la dirección que Spotify da) ni que solo se use una API privada (son cuatro: dos van enlazadas directamente, y si macOS las quitara la app se caería; las otras dos se buscan al vuelo y solo desactivarían la temperatura y el golpe háptico). README, SECURITY, CONTRIBUTING y la web lo dicen ahora tal cual, y también que el permiso de Accesibilidad se pide al arrancar si un módulo activado lo necesita.
- Si tenías la regla de «tapa cerrada» de un `.pkg` anterior, sigue en tu disco aunque ya no la uses. Para quitarla: `sudo rm /etc/sudoers.d/omnimac-lid`.

## 0.5.4 — 2026-09-29

**Arreglado**
- Barra de menús: los iconos propios de OmniMac se fuerzan a visibles al crearse. macOS guarda la visibilidad de cada icono junto a su posición, y ese estado se puede quedar pegado en «oculto»: entonces el icono no volvía a salir ni reiniciando la app ni el Mac. Ahora, pase lo que pase, los iconos de OmniMac aparecen siempre.

## 0.5.3 — 2026-09-18

**Arreglado**
- **macOS 27**: en un portátil con notch, al esconder los iconos de la barra reaparecían al otro lado del notch, junto a los menús de la app, en vez de ocultarse. El expansor crecía hasta el 45 % de la pantalla, pero la zona a la derecha del notch es más estrecha que eso, así que cruzaba al otro lado y se llevaba los iconos con él. Ahora se mide cuánto sitio hay hasta el filo del notch y el expansor se topa ahí: los iconos se meten bajo el notch y desaparecen.

## 0.5.2 — 2026-09-17

**Nuevo**
- **Portapapeles: las apps de las que no se guarda nada.** En Ajustes › Portapapeles hay ahora una lista de apps cuyas copias nunca entran en el historial, con su selector de apps, y un interruptor para los gestores de contraseñas conocidos (1Password, Bitwarden, KeePassXC, Enpass, Dashlane, LastPass, Strongbox, Acceso a Llaveros y Contraseñas), encendido de fábrica. Es un interruptor y no una copia de identificadores, para que el gestor que instales mañana quede cubierto sin volver a Ajustes; debajo se enseñan los que tienes instalados de verdad, en vez de prometer una lista de apps que no tienes. Lo que una app marque como confidencial no se guarda nunca, esté en la lista o no.

**Arreglado**
- Portapapeles: al abrir el historial desde el icono de la barra o desde el buscador de comandos, la app de delante era OmniMac y el ⌘V se lo comía él: quedaba copiado, pero no se pegaba en ningún sitio. Ahora se vuelve a la app donde estabas.
- Portapapeles: copiar dos cosas seguidas perdía la primera, porque se miraba el portapapeles una vez por segundo. Mientras copias se mira cuatro veces por segundo y se vuelve a la calma a los cuatro segundos; en reposo se mira igual que antes y el consumo no cambia.
- Portapapeles: en el panel, el ratón quieto le robaba al teclado el elemento elegido cuando la lista se desplazaba. Ahora el ratón solo manda si lo mueves de verdad.
- Portapapeles: no había forma de buscar nada que empezara por una cifra, porque el número pegaba directamente ese elemento. Los números buscan, y para elegir por número es ⌘1–⌘9, que además funciona mientras buscas.
- Portapapeles: el panel se quedaba flotando por encima de todo al pulsar en otra app, y allí ni Esc lo cerraba. Ahora se cierra al perder el foco.
- Portapapeles: los textos de más de 20.000 caracteres se recortaban en silencio; ahora la fila lo dice. Y Ajustes ya no promete que sin «Guardar en disco» nada toque el disco: los anclados se guardan siempre.
- Novedades: en una versión que solo arreglara cosas, «Novedades…» no hacía nada al pulsarlo —el recorrido descarta los arreglos a propósito y se quedaba sin ninguna pantalla—. Pedidas a mano se enseñan también los arreglos, y si no hubiera nada que enseñar, se dice.
- Barra de menús: los iconos saltaban de sitio. Al quitar un icono de estado, macOS borra la posición donde lo habías dejado, y rehacerlos perdía el sitio de la línea y de la flecha. Ahora se guardan y se devuelven, se respeta el orden al arrancar, y «Recolocar» ya no mueve la línea, que es el límite que pones tú: moverla destapaba de golpe lo que tuvieras escondido.
- **macOS 27**: el escondedor de la barra no escondía nada y la línea desaparecía. La barra de menús es ahora una sola ventana y macOS descarta cualquier icono que llegue a la mitad del ancho de la pantalla, en vez de recortarlo como antes; el expansor medía 10 000 puntos. Ahora, en macOS 27, mide el 45 % de la pantalla más estrecha, se recalcula al cambiar de monitores y no se dibuja mientras está plegado.
- **macOS 27**: al elegir algo en el historial del portapapeles no se pegaba, y tras cerrar el panel con Esc lo que escribías no llegaba a tu app. Al cerrarse el panel, AppKit hacía ventana clave al panel del notch y el teclado se quedaba en OmniMac. El notch ya solo puede ser ventana clave mientras enseña algo, y el ⌘V del pegado espera a que ninguna ventana nuestra tenga el foco y a que sueltes ⌥, ⇧ y ⌃ (con ⌥⇧⌘V salía con las teclas aún apretadas).
- **macOS 27**: la tarjeta de AirPods salía sin la batería. macOS 27 escribe el nivel con un espacio duro antes del «%» («100 %»), y al leerlo se quedaba pegado ese carácter y el número no se entendía. Ahora se leen solo las cifras. Añadido también el identificador de los AirPods Pro más nuevos.
- **Bloqueo del teclado**: dejaba pasar las teclas de brillo, volumen y multimedia. Llegan como un tipo de evento distinto (las normales no), y además el sistema las atiende antes que un filtro a nivel de sesión. Ahora el filtro va al nivel más bajo (HID) y también las atrapa, y se vuelve a activar solo si macOS lo desactiva por saturación.
- Actualizaciones: Sparkle 2.10.0, que arregla la aplicación de las actualizaciones por diferencias en macOS 27.

## 0.5.1 — 2026-09-11

**Arreglado**
- Rendimiento: algunos nombres de apps salían con letras rotas, como «Servicio de la m√°quina virtual para Claude». El nombre ya llega así de macOS; ahora OmniMac lo arregla antes de enseñarlo y no toca lo que está bien escrito. Lo mismo en el mezclador de volumen, en ⌘Tab por ventanas, en el aviso de ⌘Q y en el limpiador de apps.
- Notch: el clic en la batería abría Ajustes del Sistema en General. Ahora abre Batería.

## 0.5.0 — 2026-09-09

**Nuevo**
- **El notch funciona en cualquier Mac.** La geometría se saca de la pantalla y no del modelo: donde no hay notch físico dibuja una isla flotante dimensionada al ancho del monitor. Sirve en un iMac, en un Mac mini con pantalla externa y en un MacBook anterior a 2021.
- **Rendimiento de verdad, no tres gráficas.** CPU por núcleo con los de eficiencia y los de rendimiento en colores distintos, GPU, memoria con su presión y el intercambio, disco (lectura, escritura y espacio libre), red y **temperatura**. Y lo que de verdad se pregunta uno cuando el Mac va lento: **qué apps se están comiendo la CPU y la memoria**, por nombre.
- **Temperatura**: media del chip, el diodo más caliente, el SSD, la batería y todos los sensores del chip, uno a uno. El estado térmico del sistema va siempre; los grados, solo si macOS los deja leer.
- **Avisos** cuando la CPU lleva rato al máximo, la memoria está al límite, queda poco disco, el Mac se calienta o la batería baja. Cada uno sale una vez y no se repite hasta que la cosa vuelve a estar bien.
- **Ecualizador de 10 bandas**, general o por app, con nueve ajustes preparados (más graves, voz y pódcast, rock, modo noche…).
- **Amplificación por encima del 100 %** (hasta 400 %) con limitador de picos, para que no cruja al sumar varias apps.
- **Prioridad de salidas**: al conectar unos auriculares se ponen solos, y al desconectarlos vuelve la anterior.
- **Mezclador suelto** con ⌃⌥⌘V: un atajo, las barras de lo que suene y fuera.
- **Escondedor de la barra de menús**: pulsa la flecha y los iconos que no usas a diario aparecen; la vuelves a pulsar y se guardan.
- **Limpiador de apps**: desinstala una app con todo lo que deja detrás y encuentra los restos de las apps que ya borraste. Todo va a la papelera, nunca se borra del todo.
- **Buscador de comandos** con ⌥Espacio: escribe y ejecuta cualquier función de OmniMac o abre cualquier app. Busca por letras sueltas y en orden («slmi» encuentra «Silenciar el micrófono»). **Apagado de fábrica**, porque ⌥Espacio es el atajo de Raycast y de Alfred.
- **Pegar sin formato** con ⌥⇧⌘V.
- **Limpiar el rastreo de los enlaces** al copiarlos: fuera «utm_source», «fbclid», el «si» de Spotify. Solo si lo copiado es un enlace entero, y nunca toca parámetros que no conozca.
- **Brillo por debajo del mínimo de macOS** con ⌃⌥⌘− y ⌃⌥⌘+, para trabajar de noche.
- **Instalador de .dmg**: al terminar una descarga, OmniMac pregunta si monta el disco, copia la app a Aplicaciones, lo expulsa y manda el .dmg a la papelera. Nunca hace nada sin preguntar.
- Los iconos del notch se reordenan arrastrándolos, y las gráficas de rendimiento se pueden poner en el notch, en la barra de menús o en ningún sitio.
- Ventana de **Novedades** al actualizar, que puedes saltarte.
- **Todos los atajos se pueden cambiar**, uno a uno, desde Ajustes. Y si otra app ya tiene esa combinación, OmniMac **lo dice** en vez de quedarse callado: antes `RegisterEventHotKey` fallaba, no había ningún aviso y la función simplemente no hacía nada. Quien tuviera Rectangle o Magnet pulsaba ⌃⌥→ y no pasaba nada, sin explicación.

**Arreglado**
- **«Mantener despierto» ya no se apaga sin decir por qué.** La sesión se puede parar sola —por la batería, por el temporizador, porque la app se cierra o se actualiza—, y con la tapa cerrada eso duerme el Mac en el acto: abrías el portátil, salía la pantalla de bloqueo y no había forma de saber qué había pasado. La notificación no valía, porque se manda justo cuando el Mac se está durmiendo y puede no llegar a entregarse. Ahora el motivo se **guarda en disco** y te lo cuenta al volver, en Ajustes y con el café en naranja en el notch. Además avisa **diez puntos antes** del corte por batería, mientras el aviso todavía se puede ver, y la regla se mira también al arrancar la sesión (antes, si ya estabas por debajo del umbral, la sesión empezaba igual y se caía sola más tarde).
- **Los menús iban a tirones.** La causa era el monitor global de ratón del notch: mientras existe, macOS despierta la app en cada movimiento del ratón de todo el sistema. Ahora se quita mientras hay un menú abierto.
- El icono de la barra de menús es ahora el mismo destello que el de la app; antes eran dos dibujos distintos.
- El escondedor de la barra se tragaba los iconos de la propia OmniMac.
- El limpiador decía «liberados X MB» aunque no hubiera movido nada. Ahora solo cuenta lo que de verdad llegó a la papelera, y avisa de que macOS no deja que ninguna app toque las carpetas de Contenedores: esas hay que quitarlas desde el Finder.
- Con las gráficas en la barra de menús se medía **todo** (GPU, disco, sensores y los 445 procesos del sistema) para dibujar una línea de CPU: costaba un 1,9 % en reposo. Ahora el icono pide solo lo que enseña.
- Dieciocho traducciones corregidas, la barra lateral de Ajustes es más ancha y ya no solapa con los textos largos.

## 0.4.2 — 2026-09-06

- Ajustes › Inicio › Almacenamiento: muestra lo que ocupa la app y la caché (carátulas descargadas y restos de actualizaciones de Sparkle), un botón «Limpiar ahora» que avisa de cuánto ha liberado, y limpieza automática una vez al día (activada por defecto, se puede apagar). La caché web queda acotada a 16 MB en disco.

## 0.4.1 — 2026-09-05

- Ajustes: al cambiar el idioma, OmniMac se reinicia y vuelve a abrir Ajustes ya en el idioma nuevo; los selectores de las filas quedan centrados en vertical.
- Ajustes: al cerrar la ventana se destruye su contenido, así las páginas Rendimiento y Sonido dejan de muestrear de verdad (antes seguían midiendo con la ventana oculta: 0,37 % de CPU).
- Notch: el tap de clics se invalida al plegar (antes cada apertura dejaba un puerto Mach y una fuente del run loop huérfanos) y el reencuadre del panel espera a que termine la animación de plegado.
- Música: los AppleScript corren en un hilo propio con run loop (`ScriptThread`) en vez de en GCD, que iba acumulando run loops y fuentes por cada sondeo.
- Rendimiento medido de nuevo (`docs/PERFORMANCE.md`): reposo 0,02 % de CPU, menos de un despertar por segundo, sin crecimiento de memoria tras abrir y cerrar el notch.
- Código: comentarios de cabecera en todos los archivos, herramientas de prueba en `scripts/dev` (`quickbuild.sh`, `wakeups.sh`, `measure.sh`…) y generador de la web inglesa en `docs/site/tools`.

## 0.4.0 — 2026-09-04

- **Interfaz en inglés y español**: sigue el idioma del Mac y se puede fijar en Ajustes › Inicio › General › Idioma (cambiarlo reinicia la app). Textos de permisos localizados.
- Notch: la tarjeta de AirPods se abre en un panel más recogido y centrado (440×172) y se pliega antes (3,2 s; 2,2 s tras la batería); sombra estable durante la animación.
- Instalación con Homebrew: `brew install --cask BySergiMM/tap/omnimac`.
- Capturas de la web en inglés (`--snapshots … --lang en`).

## 0.3.1 — 2026-09-04

- Notch: al conectar AirPods o Beats se despliega con una tarjeta animada al estilo iPhone (modelo y batería de cada pieza) y se pliega solo; opción para cerrar el aviso de macOS (experimental). Sin pedir permisos.

## 0.3.0 — 2026-09-04

**Nuevo**
- Notch: pestañas Calendario, Sonido (volumen por app), Temporizador/Pomodoro (tiempos configurables) y Rendimiento; cada pestaña y cada botón de la cabecera se puede activar o desactivar.
- Notch: vistazo rápido al cambiar de canción, avisos «desplegando el notch» (opcional), se oculta con apps a pantalla completa, batería clicable, AirDrop y bandeja con selector de archivos.
- Atajos de ventanas: tercios, mitades superior/inferior, casi maximizar, más grande/pequeño, restaurar, otra pantalla, ajuste arrastrando a los bordes, ciclar tamaños y **disposiciones** (⌃⌥1…9 guarda/aplica, mantener libera, ⌃⌥0 deshace).
- ⌘Tab: búsqueda escribiendo, ⌘W/⌘M/⌘H/⌘Q, ⌥Tab opcional.
- Portapapeles: imágenes y archivos, búsqueda, anclados (⌥P), pausa, historial en disco opcional.
- Mantener despierto: hasta una hora concreta, más duraciones, tiempo restante en la barra, aviso al terminar, parada por batería, disparadores (cargador, pantalla externa) y modo tapa cerrada (una sola contraseña, también desde el instalador).
- Utilidades: copiar texto de la pantalla (OCR, ⇧⌘2), copiar un color (⇧⌘6), silenciar micrófono (⌃⌥⌘M), bloquear teclado (⌃⌥⌘L), ocultar iconos del escritorio, evitar ⌘Q accidental.
- Sonido: salida/entrada, volumen, balance, silencio, volumen por app, ⌃⌥⌘O para ciclar salida; sincronizado en tiempo real con las teclas de volumen.
- Rendimiento: tres gráficos (CPU, memoria, red) en Ajustes y en el notch.
- Actualizaciones automáticas (Sparkle + GitHub Releases) e instalador `.pkg`.
- Binario universal (Apple silicon e Intel), macOS 14.2 o posterior.
- El panel del notch se adapta al ancho del notch de cada pantalla: las pestañas nunca quedan debajo.
- Web de presentación con capturas reales generadas por la propia app (`OmniMac --snapshots <carpeta>`).
- Ajustes al estilo Ajustes del Sistema.

**Arreglos**
- El notch va por encima de la barra de menús, mide exactamente lo que el notch físico y no se ve al cambiar de escritorio; abre al llegar al borde superior; AirDrop funciona con un destino único de arrastre.

## 0.2.0
- Primera versión con Mantener despierto, ⌘Tab por ventanas, Notch, Atajos de ventanas y Portapapeles.
