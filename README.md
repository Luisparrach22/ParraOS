# MediMac

App nativa para macOS que monitoriza en tiempo real el uso de **CPU, RAM, GPU y disco**
(espacio libre y velocidad de lectura/escritura). Vive en la barra de menú, sin icono en el Dock.

> Estado: **Fase 2** (monitor, menú de la barra y panel del notch). Los controles rápidos
> llegarán en la siguiente fase.

## Requisitos

- macOS 14 o superior (probada en un MacBook Air M4).
- Xcode con el SDK de macOS.
- [DynamicNotchKit](https://github.com/MrKai77/DynamicNotchKit) 1.1.0: Xcode la descarga sola
  por Swift Package Manager al abrir el proyecto.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Generar el proyecto

El archivo `.xcodeproj` no se guarda en git: se genera a partir de `project.yml`.

```bash
cd MediMac
xcodegen generate
```

Hay que volver a ejecutarlo cada vez que se añadan o se borren archivos, o se cambie `project.yml`.

## Ejecutar

1. Abre `MediMac.xcodeproj` en Xcode.
2. Elige el esquema **MediMac** y pulsa ▶︎ (`⌘R`).
3. Aparecerá un icono de indicador en la barra de menú. Al pulsarlo se abre el panel con las métricas.
4. El botón **Mostrar en notch** abre el panel en el notch de la cámara (o como ventana flotante si la
   pantalla no tiene notch). Se queda abierto hasta pulsar **Ocultar notch**.

Para pasar los tests: `⌘U` en Xcode, o desde la terminal:

```bash
xcodebuild -project MediMac.xcodeproj -scheme MediMac -destination 'platform=macOS,arch=arm64' test
```

## Estructura de carpetas

```
MediMac/
├── project.yml          → configuración del proyecto para XcodeGen
├── MediMac/
│   ├── App/             → punto de entrada (MediMacApp) con el MenuBarExtra
│   ├── Models/          → SystemStats: los valores de una lectura
│   ├── Monitor/         → SystemMonitor (temporizador de 1 s) y un lector por recurso
│   ├── Notch/           → NotchController: muestra y oculta el panel con DynamicNotchKit
│   ├── Views/           → vistas SwiftUI (MenuBarView, NotchView)
│   │   └── Components/  → vistas reutilizables (MetricView: nombre, valor y barra)
│   ├── Utilities/       → formateadores de texto (%, GB, MB/s)
│   └── Resources/       → Info.plist (generado) y Assets.xcassets
└── MediMacTests/        → tests de los cálculos de CPU y velocidad de disco
```

## Cómo se lee cada métrica

| Métrica | Fuente |
|---|---|
| CPU | `host_processor_info`: diferencia de ticks ocupados / ticks totales entre dos lecturas |
| RAM | `host_statistics64`: memoria de apps + cableada + comprimida (como el Monitor de Actividad) |
| GPU | IOKit, `IOAccelerator` → `PerformanceStatistics` → `Device Utilization %` |
| Disco libre | `URLResourceValues` sobre `/` (incluye el espacio purgable, como el Finder) |
| Velocidad de disco | IOKit, `IOBlockStorageDriver` → `Statistics` → `Bytes (Read)` / `Bytes (Write)` |

## Limitaciones conocidas

- **GPU:** Apple no documenta la lectura de `IOAccelerator`, así que puede dejar de funcionar en
  futuras versiones de macOS. Si falla, la app muestra "N/D" y sigue funcionando.
- La primera lectura de CPU y de disco es 0, porque se calculan comparando con la lectura anterior.
- La app necesita el **App Sandbox desactivado** para leer IOKit, por lo que no se puede publicar
  en la Mac App Store tal como está.
