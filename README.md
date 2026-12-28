# ParraOS

App nativa para macOS que monitoriza en tiempo real el uso de **CPU, RAM y GPU**, la velocidad de
**internet** (bajada y subida) y la **temperatura** del chip y de la batería. Vive en la barra de menú,
sin icono en el Dock. También incluye un **pomodoro**, un **historial del portapapeles** y una
**vista previa de las ventanas** al pasar el cursor por el Dock.

> Estado: **Fase 2** (monitor, menú de la barra y notch al estilo Dynamic Island con la música
> de Apple Music). Los controles rápidos llegarán en la siguiente fase.

## Descarga

**[Descargar ParraOS.dmg](https://github.com/Luisparrach22/ParraOS/releases/latest/download/ParraOS.dmg)**
(última versión, ahora la [1.0.1](https://github.com/Luisparrach22/ParraOS/releases/tag/v1.0.1)).
Necesita un Mac con Apple Silicon (M1 o posterior) y macOS 14 o superior.

<p align="center">
  <img src="docs/instalador-parraos.png" alt="Ventana del instalador de ParraOS" width="520">
</p>

1. Abre el `.dmg` y arrastra **ParraOS** a **Aplicaciones**.
2. La app no está firmada con un certificado de Apple Developer, así que la primera vez macOS la bloqueará.
   Para abrirla: **Ajustes del Sistema → Privacidad y seguridad → Abrir igualmente**.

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
   desde el 80 %. Con clic derecho en el icono sale el menú para cerrar la app.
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
6. **Portapapeles**: el panel guarda los últimos 20 textos copiados. Al pulsar uno se vuelve a copiar, listo
   para pegarlo con `⌘V`.
7. **Vista previa del Dock**: se activa con el interruptor del panel. Al pasar el cursor por el icono de una app
   abierta se ven sus ventanas, y al pulsar una se trae al frente. Necesita dos permisos en Ajustes del Sistema →
   Privacidad y seguridad: **Accesibilidad** (saber qué icono se señala) y **Grabación de pantalla** (miniaturas).

Para pasar los tests: `⌘U` en Xcode, o desde la terminal:

```bash
xcodebuild -project ParraOS.xcodeproj -scheme ParraOS -destination 'platform=macOS,arch=arm64' test
```

## Estructura de carpetas

```
ParraOS/
├── project.yml          → configuración del proyecto para XcodeGen
├── ParraOS/
│   ├── App/             → punto de entrada (ParraOSApp) con el MenuBarExtra
│   ├── Models/          → SystemStats (métricas), NowPlaying (canción que suena) y DockWindow (ventana abierta)
│   ├── Monitor/         → SystemMonitor (temporizador de 1 s) y un lector por recurso, música y portapapeles incluidos
│   ├── Notch/           → NotchController: notch recogido/desplegado con DynamicNotchKit
│   ├── Dock/            → vista previa del Dock: DockPreviewController (cuándo y dónde se muestra)
│   │                      y DockWindowReader (ventanas y miniaturas)
│   ├── Controls/        → MusicController (anterior, reproducir/pausar y siguiente) y PomodoroTimer
│   ├── Views/           → MenuBarView, NotchView (desplegado), NotchCompactViews (recogido) y DockPreviewView
│   │   └── Components/  → vistas reutilizables (MetricView, GaugeView, MusicView, ArtworkView, PomodoroView, ClipboardView)
│   │                      y PanelStyle (colores y tarjetas del panel)
│   ├── Utilities/       → formateadores de texto (%, GB, MB/s)
│   └── Resources/       → Info.plist (generado), AppIcon.icon (icono de la app) y Assets.xcassets
│                          (MenuBarIcon, el icono de la barra de menú)
├── ParraOSTests/        → tests de CPU, velocidad de red, temperatura media, pomodoro, portapapeles y posición de la vista previa
└── docs/                → captura del instalador que se ve en este README
```

## Cómo se lee cada métrica

| Métrica | Fuente |
|---|---|
| CPU | `host_processor_info`: diferencia de ticks ocupados / ticks totales entre dos lecturas |
| RAM | `host_statistics64`: memoria de apps + cableada + comprimida |
| GPU | IOKit, `IOAccelerator` → `PerformanceStatistics` → `Device Utilization %` |
| Internet | `getifaddrs`: bytes recibidos y enviados de las interfaces Wi-Fi/Ethernet (`en*`), diferencia por segundo |
| Temperatura | IOKit (API privada `IOHIDEventSystemClient`): media de los sensores `tdie` del chip y de la batería. Cada 5 s, porque es lento |
| Música | Aviso `com.apple.Music.playerInfo` al cambiar de canción o pausar; AppleScript solo al arrancar y para la carátula |

## Consumo

Medido en un MacBook Air M4 con Música sonando (compilación Debug): **~0,3 % de CPU** (de un núcleo),
**30 MB** de memoria. Para conseguirlo, la temperatura se lee cada 5 s, la música se actualiza por
avisos en vez de preguntar cada segundo, y las barras del notch las anima Core Animation.

El pomodoro programa un único aviso para el final, el portapapeles solo compara un número cada segundo y
la vista previa del Dock espera a que el Dock avise. Medido sin música y con todo cerrado (Debug): **~0,02 % de CPU**
con la vista previa activada y **~0,65 %** con un pomodoro en marcha en el notch. La memoria sube unos segundos
al capturar ventanas y después se libera.

Para ahorrar batería, CPU, GPU, RAM, internet y temperaturas solo se leen mientras se ven: con el panel
de la barra de menú abierto o con el notch desplegado. El resto del tiempo solo se leen la música, que el
notch recogido necesita, y el portapapeles. Con todo cerrado, el consumo baja de **~0,06 %** a **~0,01 % de CPU**.

## Limitaciones conocidas

- **GPU:** Apple no documenta la lectura de `IOAccelerator`, así que puede dejar de funcionar en
  futuras versiones de macOS. Si falla, la app muestra "N/D" y sigue funcionando.
- **Temperatura:** usa funciones privadas de IOKit (las mismas que apps como Stats). Si una versión
  futura de macOS las cambia, se muestra "N/D". Apple no indica qué sensor es CPU y cuál GPU, por eso
  se muestra la media de todo el chip.
- La primera lectura de CPU y de internet es 0, porque se calculan comparando con la lectura anterior.
  Por lo mismo, al abrir el panel o el notch, el primer valor es la media de todo el tiempo que estuvieron
  cerrados; al segundo siguiente ya es el real.
- **RAM:** la suma de apps + cableada + comprimida sale entre 0,6 y 0,8 GB por debajo de la
  "Memoria usada" del Monitor de Actividad, que también cuenta la memoria reservada por el hardware.
- **Música:** solo Apple Music. Desde macOS 15.4 Apple no deja leer la música de otras apps
  (Spotify, navegador…) sin usar APIs privadas.
- **Permiso de Música:** si lo deniegas, el notch no muestra música. Se cambia en Ajustes del Sistema →
  Privacidad y seguridad → Automatización. Con la firma local, macOS puede volver a pedirlo tras recompilar.
- **Notch en monitores externos:** como no tienen notch, no se ve nada hasta pasar el cursor por el
  centro de la parte de arriba de la pantalla; entonces se despliega igual que en el MacBook y al
  quitar el cursor se esconde. Esa zona (300 pt de ancho) tapa los clics de la barra de menú que caigan debajo.
- **Vista previa del Dock:** usa funciones privadas de macOS (las mismas que apps como AltTab) que pueden cambiar.
  Las ventanas que el Organizador visual aparta a un lado no se pueden capturar: se ve el icono de la app.
  Al pulsar una ventana de otro escritorio se activa su app, pero no se puede elegir la ventana exacta.
- **Permisos de la vista previa:** con la firma local, macOS los pierde al recompilar o actualizar la app. Hay que
  quitar ParraOS de las dos listas y volver a añadirla.
- **Portapapeles:** solo guarda texto, no imágenes ni archivos, y se borra al cerrar la app. Descarta lo que los
  gestores de contraseñas marcan como secreto. Si se copian dos textos en menos de un segundo, solo guarda el último.
  Si macOS pregunta, hay que permitir a ParraOS pegar desde otras apps.
- La app necesita el **App Sandbox desactivado** para leer IOKit, por lo que no se puede publicar
  en la Mac App Store tal como está.
