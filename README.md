# ParraOS

App nativa para macOS que monitoriza en tiempo real el uso de **CPU, RAM y GPU**, la velocidad de
**internet** (bajada y subida) y la **temperatura** del chip y de la batería. Vive en la barra de menú,
sin icono en el Dock. También incluye un **pomodoro**, un **historial del portapapeles** y controles para
mantener el Mac despierto, atenuar los monitores externos, bloquear apps, colocar ventanas y limpiar el disco.

> Estado: **versión 1.1.0**. Las funciones hechas y las pendientes están en [features.md](features.md).

## Descarga

**[Descargar ParraOS.dmg](https://github.com/Luisparrach22/ParraOS/releases/latest/download/ParraOS.dmg)**
(última versión, ahora la [1.1.0](https://github.com/Luisparrach22/ParraOS/releases/tag/v1.1.0)).
Necesita un Mac con Apple Silicon (M1 o posterior) y macOS 14 o superior.

<p align="center">
  <img src="docs/instalador-parraos.png" alt="Ventana del instalador de ParraOS" width="520">
</p>

1. Abre el `.dmg` y arrastra **ParraOS** a **Aplicaciones**.
2. La app no está firmada con un certificado de Apple Developer, así que la primera vez macOS la bloqueará.
   Para abrirla: **Ajustes del Sistema → Privacidad y seguridad → Abrir igualmente**.

## Manual de uso

**[Manual de ParraOS en PDF](docs/manual-parraos.pdf)**: todas las funciones explicadas paso a paso y con imágenes,
la lista de atajos y qué hacer si algo no funciona.

Para cambiarlo se edita `docs/manual/manual.html` (las imágenes están en `docs/manual/img`) y se vuelve a crear el PDF
desde la carpeta del proyecto:

```bash
swift docs/manual/crear-pdf.swift
```

Los números de página y el índice se ponen solos, y avisa si el contenido de una página no cabe o si falla un enlace.

## Requisitos

- macOS 14 o superior (probada en un MacBook Air M4).
- Xcode 26 o superior con el SDK de macOS (el icono de la app está hecho con Icon Composer).
- [DynamicNotchKit](https://github.com/MrKai77/DynamicNotchKit) 1.1.0: Xcode la descarga sola
  por Swift Package Manager al abrir el proyecto.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Iconos

| Icono | Archivo | Detalles |
|---|---|---|
| App | `Resources/AppIcon.icon` | Creado con Icon Composer. En macOS 26 se ve con el efecto Liquid Glass; para versiones anteriores Xcode genera solo `AppIcon.icns`. Como la app no aparece en el Dock, se ve en Finder, Launchpad y Ajustes del Sistema. |
| Barra de menú | `Assets.xcassets/MenuBarIcon` | PDF vectorial de 18×18 pt en modo plantilla: macOS lo pinta en blanco o negro según el modo claro u oscuro. |

## Generar el proyecto

El archivo `.xcodeproj` no se guarda en git: se genera a partir de `project.yml`.

```bash
cd ParraOS
xcodegen generate
```

Hay que volver a ejecutarlo cada vez que se añadan o se borren archivos, o se cambie `project.yml`.

## Ejecutar

1. Abre `ParraOS.xcodeproj` en Xcode.
2. Elige el esquema **ParraOS** y pulsa ▶︎ (`⌘R`).
3. Aparecerá el icono de ParraOS en la barra de menú, junto a la batería. Al pulsarlo se abre el panel
   con las métricas. Los medidores de CPU, GPU y RAM se ven en verde, en ámbar desde el 50 % y en rojo
   desde el 80 %. Debajo hay una barra por cada núcleo de la CPU. Con clic derecho en el icono
   sale el menú para abrir las Preferencias y para cerrar la app.
4. **Notch**, como la Dynamic Island del iPhone:
   - Recogido: si suena música en la app Música, se ven la carátula a la izquierda y unas barras de
     sonido a la derecha. Sin música, el notch se ve normal.
   - Al pasar el cursor por el notch se despliega con la canción (⏮ ⏯ ⏭) y las métricas.
     Al quitar el cursor se vuelve a recoger.
   - La primera vez que suene música, macOS pedirá permiso para que ParraOS controle Música.
5. **Pomodoro**: se maneja desde el panel o desde el notch desplegado. Son 25 minutos de concentración,
   que se pueden cambiar con − y + antes de empezar (de 5 en 5, entre 5 y 120; la app recuerda
   los elegidos), y 5 de descanso, que empieza solo; cada fase termina con un sonido. En marcha, el tiempo
   que queda se ve en el notch recogido.
   Al terminar la concentración, la app avisa a [n8n](https://n8n.io) en `http://localhost:5678/webhook/pomodoro`
   con los minutos hechos, para apuntarlos en Google Sheets. Es opcional: sin n8n, el pomodoro funciona igual.
   Los flujos están en `docs/n8n-pomodoros.json`: al importarlos hay que elegir la hoja y poner las credenciales.
6. **Portapapeles**: guarda los últimos 100 textos, imágenes y archivos copiados (se puede cambiar entre 20 y 500).
   En el panel, al pulsar uno se vuelve a copiar. Con `⌘⇧V` se abre una ventana para usarlo con el teclado:
   flechas para moverse, `↩` para pegar, `P` para pegar sin formato, espacio para la vista previa, `⌫` para borrar y
   `⌘F` para buscar por contenido, app o ventana. Con `⌃V` se pega lo último sin formato. Pegar directamente
   necesita el permiso de **Accesibilidad**; sin él, lo elegido queda copiado para pegarlo con `⌘V`.
7. **Controles**: en el panel se puede mantener despierto el Mac (también con la tapa cerrada), bloquear el teclado
   2 minutos para limpiarlo y, si hay monitores externos, bajarles el brillo.
8. **Ventanas**: `⌃⌥` con `←` `→` (mitades), `↑` (pantalla completa), `U` `I` `J` `K` (esquinas), `C` (centrar) y
   `F` (16:9) coloca la ventana activa. `⌃Espacio` la lleva al sitio de otra ya colocada. Necesita el permiso de
   **Accesibilidad**, igual que bloquear el teclado. Con el ratón:
   - Al arrastrar una ventana a un lado o a una esquina ocupa esa mitad o ese cuarto. Con `⇧` no se coloca.
   - Al arrastrarla con `⌘` se encaja en el hueco libre que hay bajo el cursor.
   - Con dos ventanas pegadas, al cambiar el ancho de una con `⌘` se ajusta también la otra.
   - Al colocar una a la izquierda o a la derecha sale la lista de las demás, para elegir la del otro lado.
   - En Preferencias → Ventanas se definen zonas propias (`0.4`, `25%` o `1/3`) con su atajo y sus pantallas.
   - `⌃⌥G` guarda el sitio de todas las ventanas que se ven. En Preferencias → Ventanas se le pone nombre y un atajo para
     recuperarlo.
9. **Selector de ventanas**: `⌥⇥` abre la lista de todas las ventanas; con `⇥` se avanza y al soltar `⌥` se pasa a la
   elegida. `Q` cierra su app y `→` enseña sus pestañas. Con `⌥S` se busca por título, también entre las pestañas de
   Safari y otras apps, y se elige con `↩`. En macOS 27, `⌃⇧←` y `⌃⇧→` cambian de escritorio sin la animación.
10. **Procesos**: al pulsar el medidor de CPU o de RAM, o con `⌃⌥A`, se abre una ventana con la CPU, la memoria y la red
   de cada app, sumando los procesos que abre. Se puede ordenar por columnas, buscar y desplegar cada app, y al elegir
   una se ve su historial de los últimos 5 minutos.
11. **Mover archivos**: con archivos seleccionados en el Finder, `⌃⌥M` pide una carpeta y los mueve en segundo plano.
   Si ya existe uno con el mismo nombre, pregunta. La primera vez macOS pide permiso para controlar el Finder.
12. **Limpieza de disco**: en Preferencias → Limpieza se analizan las cachés, los registros y las rutas que se añadan,
    y lo elegido se mueve a la Papelera. No admite carpetas del sistema ni otras demasiado generales, como Documentos.
13. **Preferencias**: abrir la app al iniciar sesión, duración del pomodoro, modo claro u oscuro, transparencia del
   panel, frecuencia de las métricas (o apagarlas), métricas que se ven en
   la barra de menú, portapapeles (tamaño, apps excluidas y si se conserva al cerrar la app), atajos de teclado y
   apps que no se deben abrir.

Para pasar los tests: `⌘U` en Xcode, o desde la terminal:

```bash
xcodebuild -project ParraOS.xcodeproj -scheme ParraOS -destination 'platform=macOS,arch=arm64' test
```

## Estructura de carpetas

```
ParraOS/
├── project.yml          → configuración del proyecto para XcodeGen
├── ParraOS/
│   ├── App/             → punto de entrada (ParraOSApp), MenuBarController (icono de la barra, panel y menú),
│   │                      ClipboardWindowController, WindowSuggestionController (ventana para el hueco),
│   │                      WindowSwitcherController (selector), ProcessWindowController (procesos) y FloatingPanel
│   │                      (la ventana sin bordes que usan los paneles)
│   ├── Models/          → SystemStats (métricas), NowPlaying (canción que suena), ClipboardItem, ventanas y zonas, atajos y ajustes
│   ├── Monitor/         → SystemMonitor (temporizador de 1 s) y un lector por recurso, música y portapapeles incluidos.
│   │                      ProcessMonitor, ProcessReader y ProcessNetworkReader son los de la ventana de procesos
│   ├── Notch/           → NotchController: notch recogido/desplegado con DynamicNotchKit
│   ├── Controls/        → MusicController, PomodoroTimer y AppControls, que junta SleepBlocker (mantener despierto),
│   │                      LidSleepBlocker (tapa cerrada), ScreenDimmer (monitores externos), AppBlocker (apps bloqueadas),
│   │                      KeyboardCleaner (bloqueo del teclado), DiskCleaner y CleanPath (limpieza de disco y sus
│   │                      rutas), FinderMover (mover archivos) y GlobalShortcuts (atajos). Paster pega en la app
│   │                      activa. WindowManager coloca ventanas, WindowDragger las del ratón, WindowSpace calcula
│   │                      los huecos, AppWindow mueve la ventana de otra app y WindowSwitcher y WindowTab leen las
│   │                      ventanas y pestañas del selector. SpaceSwitcher cambia de escritorio
│   ├── Views/           → MenuBarView, ClipboardWindowView, KeyboardCleaningView, FileMoveView,
│   │                      WindowSuggestionView, WindowSwitcherView, ProcessesView,
│   │                      NotchView (desplegado) y NotchCompactViews (recogido)
│   │   ├── Preferences/ → PreferencesView y una vista por pestaña
│   │   └── Components/  → vistas reutilizables (MetricView, GaugeView, CoresView, ControlsView, MusicView, ArtworkView,
│   │                      PomodoroView, ClipboardView, ClipboardImage)
│   │                      y PanelStyle (colores, fondo y tarjetas del panel)
│   ├── Utilities/       → formateadores de texto (%, GB, MB/s)
│   └── Resources/       → Info.plist (generado), AppIcon.icon (icono de la app) y Assets.xcassets
│                          (MenuBarIcon, el icono de la barra de menú)
├── ParraOSTests/        → tests de las métricas, los controles, el pomodoro, el portapapeles y los ajustes
└── docs/                → manual de uso en PDF y su versión editable, captura del instalador que se ve en este README y flujos de n8n
```

## Cómo se lee cada métrica

| Métrica | Fuente |
|---|---|
| CPU | `host_processor_info`: diferencia de ticks ocupados / ticks totales entre dos lecturas, de cada núcleo y de todos |
| RAM | `host_statistics64`: la memoria del Mac menos la libre y la de caché |
| Disco | `URL.resourceValues`: espacio total y libre, como en el Finder. Tarda unos 40 ms, por eso se lee en segundo plano y cada 30 s |
| GPU | IOKit, `IOAccelerator` → `PerformanceStatistics` → `Device Utilization %` |
| Internet | `getifaddrs`: bytes recibidos y enviados de las interfaces Wi-Fi/Ethernet (`en*`), diferencia por segundo |
| Procesos | `proc_pid_rusage`: tiempo de CPU entre dos lecturas y memoria, como en el Monitor de Actividad. La red sale de `nettop`. La CPU es el porcentaje de todo el Mac, no de un núcleo |
| Temperatura | IOKit (API privada `IOHIDEventSystemClient`): media de los sensores `tdie` del chip y de la batería. Cada 5 s, porque es lento |
| Música | Aviso `com.apple.Music.playerInfo` al cambiar de canción o pausar; AppleScript solo al arrancar y para la carátula |

## Consumo

Medido en un MacBook Air M4 con Música sonando (compilación Debug): **~0,3 % de CPU** (de un núcleo),
**30 MB** de memoria. Para conseguirlo, la temperatura se lee cada 5 s, la música se actualiza por
avisos en vez de preguntar cada segundo, y las barras del notch las anima Core Animation.

El pomodoro programa un único aviso para el final y el portapapeles solo compara un número cada segundo.
Medido sin música y con todo cerrado (Debug): **~0,65 % de CPU** con un pomodoro en marcha en el notch.

Para ahorrar batería, CPU, GPU, RAM, internet y temperaturas solo se leen mientras se ven: con el panel
de la barra de menú abierto o con el notch desplegado. El resto del tiempo solo se leen la música, que el
notch recogido necesita, y el portapapeles. Con todo cerrado, el consumo baja de **~0,06 %** a **~0,01 % de CPU**.

Los controles no usan temporizadores: mantener despierto y atenuar se piden una vez a macOS, y las apps bloqueadas
se detectan con un aviso del sistema. Con el panel abierto (Debug): **~1,3 % de CPU**.

Las métricas de la barra de menú se actualizan cada 5 segundos como mínimo: leerlas cuesta un 0,1 % de CPU, pero
macOS gasta un 1,7 % en redibujar el texto si cambia cada segundo. Con CPU y temperatura a la vista: **~0,7 % de CPU**.
Colocar ventanas con el ratón no gasta nada en reposo: macOS solo avisa mientras se arrastra algo. Las posiciones se
leen del servidor de ventanas (~0,3 ms) y no de cada app, y solo con el cursor en un borde o con `⌘` pulsada.
El selector lee las ventanas al abrirlo, y las pestañas solo al buscar o al desplegarlas: cerrado no gasta nada.
La ventana de procesos lee cada 3 segundos y solo mientras se ve: **~1,9 % de CPU** (de un núcleo), con `nettop` incluido.
Las imágenes copiadas ocupan como mucho 100 MB de memoria; al pasarse, se quitan las más antiguas.

## Limitaciones conocidas

- **GPU:** Apple no documenta la lectura de `IOAccelerator`, así que puede dejar de funcionar en
  futuras versiones de macOS. Si falla, la app muestra "N/D" y sigue funcionando.
- **Temperatura:** usa funciones privadas de IOKit (las mismas que apps como Stats). Si una versión
  futura de macOS las cambia, se muestra "N/D". Apple no indica qué sensor es CPU y cuál GPU, por eso
  se muestra la media de todo el chip.
- La primera lectura de CPU y de internet es 0, porque se calculan comparando con la lectura anterior.
  Por lo mismo, al abrir el panel o el notch, el primer valor es la media de todo el tiempo que estuvieron
  cerrados; al segundo siguiente ya es el real.
- **Monitores externos:** se atenúan cambiando la gamma, así que mientras tanto no se aplica su perfil de color.
- **Apps bloqueadas:** macOS avisa cuando la app ya se está abriendo, por eso su icono puede verse un instante.
  Si se bloquea Música, el notch se queda sin canciones.
- **Música:** solo Apple Music. Desde macOS 15.4 Apple no deja leer la música de otras apps
  (Spotify, navegador…) sin usar APIs privadas.
- **Permiso de Música:** si lo deniegas, el notch no muestra música. Se cambia en Ajustes del Sistema →
  Privacidad y seguridad → Automatización. Con la firma local, macOS puede volver a pedirlo tras recompilar.
- **Notch en monitores externos:** como no tienen notch, no se ve nada hasta pasar el cursor por el
  centro de la parte de arriba de la pantalla; entonces se despliega igual que en el MacBook y al
  quitar el cursor se esconde. Esa zona (300 pt de ancho) tapa los clics de la barra de menú que caigan debajo.
- **Abrir al iniciar sesión:** hay que activarlo con la app en Aplicaciones. Si se activa ejecutándola desde Xcode,
  macOS apunta la copia de compilación.
- **Pomodoro y n8n:** si n8n está cerrado al terminar la concentración, ese pomodoro no se apunta.
- **Portapapeles:** se borra al cerrar la app, a no ser que se active «Conservar al cerrar la app»; entonces se guarda
  sin cifrar en `~/Library/Application Support/ParraOS`. Descarta lo que los gestores de contraseñas marcan como secreto.
  Si se copian dos cosas en menos de un segundo, solo guarda la última, y si se cambia de app justo después de copiar
  puede apuntar la app equivocada. Si macOS pregunta, hay que permitir a ParraOS pegar desde otras apps.
- **Atajos:** `⌘⇧V` y `⌃V` dejan de llegar a las demás apps (por ejemplo, `⌃V` en la terminal), y
  tampoco `⌃Espacio`, que en Xcode y otros editores abre el autocompletado. Se cambian o se quitan en
  Preferencias → Atajos.
- **Ventanas:** macOS también coloca ventanas al arrastrarlas a los bordes. Para que no se mezclen, conviene desactivarlo
  en Ajustes del Sistema → Escritorio y Dock. Cambiar dos a la vez solo funciona con ventanas una al lado de la otra.
- **Distribuciones:** al recuperarlas no se abren las apps cerradas. Si una app tiene varias ventanas se colocan en orden,
  de delante a atrás, así que pueden intercambiarse. Con el Organizador visual solo se guardan las del grupo que se ve.
- **Selector de ventanas:** de otros escritorios solo sale el nombre de la app, porque macOS no da sus ventanas. Las
  pestañas se leen con Accesibilidad: no funciona con apps que las dibujan como una página web, como VS Code. Si en
  alguna tarda, se puede excluir en Preferencias → Ventanas.
- **Procesos:** macOS no deja leer los de administrador, como WindowServer. Solo se sabe la CPU que gastan entre todos,
  así que su memoria no está en la fila Sistema. El historial solo se guarda mientras la ventana está a la vista. Para
  saber de qué app es cada proceso se usa una función privada de macOS.
- **Cambio de escritorio:** macOS no tiene una función para ello, así que se imita un gesto muy rápido del trackpad con datos
  que Apple no documenta, tomados de [InstantSpaceSwitcher](https://github.com/jurplel/InstantSpaceSwitcher) (licencia MIT).
  Está hecho para macOS 27 y una actualización puede romperlo. El gesto normal del trackpad no cambia. No hay ajuste de velocidad.
- **Tapa cerrada:** usa una llamada de macOS (`kPMSetClamshellSleepState`) que Apple casi no documenta. Se quita al
  desactivarla, al cerrar la app o al reiniciar. Con la tapa cerrada el Mac se calienta más y gasta batería.
- **Limpieza del teclado:** el botón de encendido no se puede bloquear.
- **Limpieza de disco:** no toca los archivos de Apple ni los ocultos, y el espacio se libera al vaciar la Papelera.
  Conviene cerrar antes las apps, porque pueden estar usando sus cachés.
- **Accesibilidad:** con la firma local, macOS puede volver a pedir el permiso tras recompilar.
- La app necesita el **App Sandbox desactivado** para leer IOKit, por lo que no se puede publicar
  en la Mac App Store tal como está.
