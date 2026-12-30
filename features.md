# Funcionalidades de One Menu para ParraOS

Funciones de [One Menu](https://coffeebreak.software/one-menu/) comparadas con lo que ya hace ParraOS.
Sacadas el 29/12/2026 de su web, su documentación y su historial de cambios (versión 26.20.0), sin probar la app.

Hay **34 tareas pendientes**, cada una con su issue: 11 de complejidad baja, 13 media y 10 alta.

## Lo que ParraOS ya tiene

| Función de One Menu | En ParraOS |
|---|---|
| Uso de CPU, GPU y memoria | Hecho. Falta la CPU por núcleo ([#6](https://github.com/Luisparrach22/ParraOS/issues/6)) y afinar la memoria ([#5](https://github.com/Luisparrach22/ParraOS/issues/5)) |
| Temperatura | Hecho, chip y batería. Falta verla en la barra de menú ([#13](https://github.com/Luisparrach22/ParraOS/issues/13)) |
| Velocidad de red | Hecho para todo el Mac. Falta por proceso ([#33](https://github.com/Luisparrach22/ParraOS/issues/33)) |
| Historial del portapapeles | A medias: solo texto, 20 elementos y sin teclado ni búsqueda |
| Borrar todo el historial | Hecho |
| Panel en la barra de menú con Liquid Glass | Hecho |

El notch con la música y el pomodoro con n8n son propios de ParraOS: One Menu no los anuncia.

## Tareas pendientes

### Complejidad baja

Cambio pequeño, de pocos archivos.

| Issue | Función | Qué hace | Antes |
|---|---|---|---|
| [#1](https://github.com/Luisparrach22/ParraOS/issues/1) | Ventana de Preferencias | One Menu reúne sus ajustes en una ventana de Preferencias. ParraOS no tiene ninguna, y varias funciones de la lista necesitan un sitio donde configurarse. | — |
| [#2](https://github.com/Luisparrach22/ParraOS/issues/2) | Abrir ParraOS al iniciar sesión | La app se abre sola al encender el Mac. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#3](https://github.com/Luisparrach22/ParraOS/issues/3) | Evitar que el Mac se suspenda | Un interruptor que mantiene el Mac despierto mientras está activado. | — |
| [#4](https://github.com/Luisparrach22/ParraOS/issues/4) | Mostrar el uso del disco | Espacio usado y libre del disco en el panel. | — |
| [#5](https://github.com/Luisparrach22/ParraOS/issues/5) | Memoria usada igual que en el Monitor de Actividad | Desde la versión 26.20, One Menu enseña la memoria en uso como el Monitor de Actividad. En ParraOS sale entre 0,6 y 0,8 GB por debajo (está en las limitaciones del README). | — |
| [#6](https://github.com/Luisparrach22/ParraOS/issues/6) | Uso de CPU por núcleo | Además del total, enseña cuánto trabaja cada núcleo. | — |
| [#7](https://github.com/Luisparrach22/ParraOS/issues/7) | Elegir la frecuencia del monitor y poder apagarlo | One Menu permite elegir cada cuánto se leen las métricas y desactivar el monitor del sistema. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#8](https://github.com/Luisparrach22/ParraOS/issues/8) | Atenuar los monitores externos | Un control deslizante baja la luz de todas las pantallas externas. Es solo por software, así que vale para cualquier monitor. | — |
| [#9](https://github.com/Luisparrach22/ParraOS/issues/9) | Elegir cuántos elementos guarda el portapapeles | One Menu guarda 100 elementos por defecto y deja subir el número. ParraOS guarda 20 fijos. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#10](https://github.com/Luisparrach22/ParraOS/issues/10) | Impedir que se abran ciertas apps | La función «Zapp» de One Menu cierra las apps elegidas en cuanto intentan abrirse. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#11](https://github.com/Luisparrach22/ParraOS/issues/11) | Personalizar la apariencia | One Menu permite cambiar su apariencia. La web no detalla las opciones, así que aquí se propone lo básico. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |

### Complejidad media

Varias partes o un permiso nuevo del sistema.

| Issue | Función | Qué hace | Antes |
|---|---|---|---|
| [#12](https://github.com/Luisparrach22/ParraOS/issues/12) | Atajos de teclado globales | Atajos que funcionan desde cualquier app y que se pueden cambiar. Es la base del gestor de ventanas, del selector y del portapapeles. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#13](https://github.com/Luisparrach22/ParraOS/issues/13) | Métricas en la barra de menú | One Menu deja elegir qué se ve en la barra de menú, por ejemplo la temperatura o el disco. ParraOS solo enseña su icono. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1), [#4](https://github.com/Luisparrach22/ParraOS/issues/4) |
| [#14](https://github.com/Luisparrach22/ParraOS/issues/14) | Ventana del portapapeles manejada con el teclado | Con ⌘⇧V se abre una ventana con el historial, que se recorre con las flechas. Enter pega el elemento, P lo pega como texto plano y Ctrl+V pega el último como texto plano sin abrir la ventana. | [#12](https://github.com/Luisparrach22/ParraOS/issues/12) |
| [#15](https://github.com/Luisparrach22/ParraOS/issues/15) | Buscar en el portapapeles | Busca por contenido, nombre de archivo, app o título de la ventana de donde se copió. | [#14](https://github.com/Luisparrach22/ParraOS/issues/14) |
| [#16](https://github.com/Luisparrach22/ParraOS/issues/16) | Guardar imágenes, archivos y texto con formato | One Menu guarda texto con y sin formato, imágenes y archivos, y enseña una vista previa con la barra espaciadora. | [#14](https://github.com/Luisparrach22/ParraOS/issues/14) |
| [#17](https://github.com/Luisparrach22/ParraOS/issues/17) | Conservar el portapapeles al cerrar la app | En One Menu el historial se mantiene. En ParraOS solo está en memoria y se borra al cerrar. | [#9](https://github.com/Luisparrach22/ParraOS/issues/9) |
| [#18](https://github.com/Luisparrach22/ParraOS/issues/18) | Excluir apps del portapapeles | Lo que se copia desde las apps de una lista no se guarda nunca. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#19](https://github.com/Luisparrach22/ParraOS/issues/19) | Modo limpieza del teclado | Desactiva el teclado para limpiarlo sin apagar el Mac. | — |
| [#20](https://github.com/Luisparrach22/ParraOS/issues/20) | Colocar ventanas con el teclado | Atajos por defecto de One Menu, con Ctrl+Opción: ← y → mitades, ↑ pantalla completa, U I J K esquinas, C centrar y F ajustar a 16:9. | [#12](https://github.com/Luisparrach22/ParraOS/issues/12) |
| [#21](https://github.com/Luisparrach22/ParraOS/issues/21) | Limpieza de disco | Busca archivos que se pueden borrar, como cachés y registros, enseña cuánto ocupan y los elimina. | [#4](https://github.com/Luisparrach22/ParraOS/issues/4) |
| [#22](https://github.com/Luisparrach22/ParraOS/issues/22) | Carpetas propias en la limpieza de disco | Permite añadir rutas propias, con `~` y con `*` en los nombres. | [#21](https://github.com/Luisparrach22/ParraOS/issues/21), [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |
| [#23](https://github.com/Luisparrach22/ParraOS/issues/23) | Mover archivos del Finder con un atajo | Un atajo mueve los archivos seleccionados en el Finder. La copia sigue en segundo plano, con un panel de progreso. | [#12](https://github.com/Luisparrach22/ParraOS/issues/12) |
| [#24](https://github.com/Luisparrach22/ParraOS/issues/24) | Evitar la suspensión con la tapa cerrada | La versión avanzada de evitar la suspensión: el Mac sigue despierto aunque se cierre la tapa. | [#3](https://github.com/Luisparrach22/ParraOS/issues/3) |

### Complejidad alta

Muchos casos o APIs difíciles del sistema.

| Issue | Función | Qué hace | Antes |
|---|---|---|---|
| [#25](https://github.com/Luisparrach22/ParraOS/issues/25) | Colocar ventanas arrastrándolas a los bordes | Al llevar una ventana a un lado o a una esquina, ocupa esa mitad o ese cuarto. Con Mayús pulsada no se ajusta. | [#20](https://github.com/Luisparrach22/ParraOS/issues/20) |
| [#26](https://github.com/Luisparrach22/ParraOS/issues/26) | Zonas de ventana personalizadas | Define zonas propias con decimales, porcentajes o fracciones (0.4, 25%, 1/3), limitadas a ciertos tamaños de pantalla. Si varias comparten atajo, cada pulsación pasa a la siguiente. | [#20](https://github.com/Luisparrach22/ParraOS/issues/20), [#25](https://github.com/Luisparrach22/ParraOS/issues/25) |
| [#27](https://github.com/Luisparrach22/ParraOS/issues/27) | Sugerir ventanas para el hueco libre | Tras ajustar una ventana a un lado, enseña las demás abiertas para colocar una en el hueco (Auto-Layout). | [#20](https://github.com/Luisparrach22/ParraOS/issues/20) |
| [#28](https://github.com/Luisparrach22/ParraOS/issues/28) | Encajar una ventana en el espacio libre | Al arrastrar con ⌘, la ventana ocupa el espacio que queda libre bajo el cursor. Con Ctrl+Espacio, la ventana activa se ajusta a una de las ya colocadas. | [#25](https://github.com/Luisparrach22/ParraOS/issues/25) |
| [#29](https://github.com/Luisparrach22/ParraOS/issues/29) | Cambiar el tamaño de dos ventanas a la vez | Con dos ventanas juntas, al cambiar el tamaño de una con ⌘ pulsada se ajusta también la otra. | [#20](https://github.com/Luisparrach22/ParraOS/issues/20) |
| [#30](https://github.com/Luisparrach22/ParraOS/issues/30) | Colocar varias ventanas de una vez | Desde la versión 26.9.1, One Menu coloca varias ventanas a la vez. La web no da más detalles, así que hay que concretar el funcionamiento. | [#26](https://github.com/Luisparrach22/ParraOS/issues/26) |
| [#31](https://github.com/Luisparrach22/ParraOS/issues/31) | Selector de ventanas con Alt+Tab | Alt+Tab recorre todas las ventanas abiertas, no solo las apps. Al soltar se pasa a la elegida, y Q cierra su app. | [#12](https://github.com/Luisparrach22/ParraOS/issues/12) |
| [#32](https://github.com/Luisparrach22/ParraOS/issues/32) | Buscar ventanas y pestañas | Alt+S abre el selector con un buscador que también encuentra pestañas del navegador y de otras apps. Las flechas despliegan las pestañas de una ventana. | [#31](https://github.com/Luisparrach22/ParraOS/issues/31) |
| [#33](https://github.com/Luisparrach22/ParraOS/issues/33) | Ventana de monitorización con procesos | Al pulsar el medidor de CPU o de RAM se abre una ventana con el consumo de cada proceso y su historial. Los procesos hijos se suman a su app. | [#12](https://github.com/Luisparrach22/ParraOS/issues/12) |
| [#34](https://github.com/Luisparrach22/ParraOS/issues/34) | Cambiar de escritorio más rápido | Acelera la animación al cambiar de Space, con velocidad configurable. One Menu lo ofrece desde macOS 26.6. | [#1](https://github.com/Luisparrach22/ParraOS/issues/1) |

## Por dónde empezar

1. **Preferencias** ([#1](https://github.com/Luisparrach22/ParraOS/issues/1)) y **atajos globales** ([#12](https://github.com/Luisparrach22/ParraOS/issues/12)): muchas de las demás dependen de ellas.
2. **Rápidas y sin dependencias**: evitar la suspensión ([#3](https://github.com/Luisparrach22/ParraOS/issues/3)), disco ([#4](https://github.com/Luisparrach22/ParraOS/issues/4)), CPU por núcleo ([#6](https://github.com/Luisparrach22/ParraOS/issues/6)) y atenuar monitores ([#8](https://github.com/Luisparrach22/ParraOS/issues/8)).
3. **Colocar ventanas con el teclado** ([#20](https://github.com/Luisparrach22/ParraOS/issues/20)): es la base de casi todo el gestor de ventanas.

El gestor de ventanas, el selector, la limpieza del teclado y pegar desde el portapapeles necesitan el permiso
de **Accesibilidad**. Con la firma local, macOS puede volver a pedirlo al recompilar.

## Sin issue

| Función de One Menu | Motivo |
|---|---|
| Velocidad de los ventiladores | El MacBook Air M4 no tiene ventiladores |
| Sincronizar con iCloud | CloudKit necesita una cuenta de pago de Apple Developer, y ParraOS usa firma local |
| Licencias, prueba gratuita y versión Pro | No hacen falta en una app de uso personal |
