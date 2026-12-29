# Historial de cambios

Todos los cambios importantes de CaprimedinaUI. El formato sigue
[Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y el proyecto usa
[Versionado Semántico](https://semver.org/lang/es/).

## [5.9.0] - 2026-12-29

Integración completa de **Mapster 1.3.9** rediseñado con la identidad visual de CaprimedinaUI y adaptado para pantallas táctiles, mejoras de rendimiento para Android/MediaTek, autocompletado de correo, búsqueda desde mochila en subasta, nueva barra compacta de Modo Edición y detección dinámica de ventanas en el Puente Winlator.

### Añadido

- **Módulo Mapa Táctil (Mapster 1.3.9 integrado)** (`modulos/mapa.lua`, `modulos/mapa_datos.lua`, `texturas/mapa/`):
  - Integración nativa sin dependencias externas (`Ace3`, `LibStub`, `LibWindow`, `LibBabble`).
  - Marco y cabecera con bordes 9-slice, remaches y paleta dorada/oscura propia de CaprimedinaUI.
  - Botones táctiles amplios en cabecera (**Atrás**, **Mi Zona**, **Zonas**, **Ajustes**, **Mini / Grande**, **X**) y barra inferior con coordenadas grandes (**Jugador / Cursor**), objetivos de misión, bloqueo **Mover / Fijado**, escala **`-` / `+`** y agarre táctil de redimensionado (`42×42px`).
  - **Ventana independiente de 2 pestañas** (`CapriMapConfig`, accesible desde **Ajustes Mapa** en `/capri`, desde el mapa o con `/mapa`): **Ajustes de Mapa** (escala, opacidad, flecha, iconos de misión, FogClear, color de niebla, coordenadas, iconos de grupo/banda, mapa de batalla, ocultar bordes Mini y apertura desde minimapa) y **Zonas e Instancias** (selector táctil en español con zona exterior de entrada para Clásica, BC, Rasganorte y Campos de Batalla).
  - **Abrir mapa al tocar el minimapa** (`minimapClickOpen = true`): click/toque izquierdo en cualquier parte del minimapa abre o cierra el mapa del mundo (click derecho o `Shift/Ctrl/Alt + click` conserva el ping).
  - **Mapas interiores + zona de entrada**: abre el mapa primero para evitar que `OnShow` sobrescriba la zona; si una instancia Clásica/BC no tiene mapa interior en 3.3.5a, muestra automáticamente la zona de entrada.
- **Autocompletado de destinatarios en Correo** (`modulos/correo.lua`): desplegable táctil en `Para:` usando la API nativa `GetAutoCompleteResults` (alts propios, hermandad, amigos y susurros), además de recientes y grupo/banda; solicita `GuildRoster()` y `ShowFriends()` automáticamente.
- **Búsqueda desde mochila en Subasta** (`modulos/subasta.lua`): botón táctil **De mochila** en la pestaña *Comprar* (lista sin duplicados que rellena el nombre y busca al instante) y **Shift + Click** arreglado para PC mediante `HandleModifiedItemClick`.
- **Detección dinámica de ventanas en Puente Winlator** (`modulos/winlator_bridge.lua`): además de `CapriMasterConfigMenu`, `CapriMapShell`, `CapriMapConfig` y `CapriMapPicker`, detecta automáticamente ventanas abiertas de **cualquier otro addon** que tapen el D-Pad o los botones de movimiento y avisa a Winlator 11.3 para ocultarlos temporalmente.

### Cambiado

- **Barra del Modo Edición rediseñada** (`ui.lua`): se reemplazó el panel grande central (`520×210`) que tapaba el objetivo y las barras por una barra compacta superior (`580×58`, `FULLSCREEN_DIALOG`, arrastrable) con indicador de estado, título, subtítulo breve y un único botón **Aceptar**.
- **Optimización de FPS y RAM para MediaTek / Winlator 11.3**:
  - Reducción de frecuencia en los `OnUpdate` continuos de `modulos/barra.lua`, `botones/botones.lua`, `modulos/SmartClick.lua`, `modulos/mapa.lua`, `modulos/recolectar.lua` y `modulos/winlator_bridge.lua`.
  - Caché sin asignaciones de tablas en el escaneo de ventanas de `winlator_bridge.lua` para evitar picos de recolección de basura (GC).

### Corregido

- **Escala y arrastre del mapa del mundo** (`modulos/mapa.lua`): cálculo real del máximo de escala respecto a `UIParent` (`0.992`) y sistema unificado centrado para evitar que el mapa se salga de la pantalla o salte al moverlo.
- **Parpadeo al alejar el mapa** (`modulos/recolectar.lua`): `ActualizarMinimapPins` ya no invoca `SetMapToCurrentZone()` mientras el mapa del mundo está abierto.
- **Autocompletado de `Para:` sobrescrito** (`modulos/correo.lua`): conectado directamente dentro del `SetScript("OnTextChanged", ...)` existente.
- **Botón del minimapa encima de ventanas** (`modulos/menu_config.lua`): estrato de `CapriMinimapBtn` ajustado de `HIGH` a `MEDIUM` para que quede siempre por detrás de la mochila, correo, vendedor y demás ventanas.

---

## [5.8.3] - 2026-12-26

Mejoras de recolección y base de datos (`CaprimedinaUI_Data` v3), correcciones
en ventanas de chat secundarias y slots ampliados en mochila y banco.

### Añadido

- **Tiempo estimado de reaparición** (`modulos/recolectar.lua`, `CaprimedinaUI_Data/fusionar_recoleccion.py`): guarda `last`, `rt`, `rn` y `respawnStats` por servidor y recurso. En el mapa del mundo muestra *Recogido hace*, *Vuelve en* (actualizado cada segundo) y *Reaparición* (medido en ese punto, estimado del mismo recurso o base).
- **Base de datos `CaprimedinaUI_Data` v3** (`nodes.lua`): actualizada con los nodos de Thalassa y tiempos reales de reaparición medidos.
- **Filtro automático por profesión** (`modulos/recolectar.lua`): al iniciar sesión ajusta automáticamente la visibilidad de menas, plantas y peces según las profesiones del personaje (puedes cambiarlo manualmente desde los botones del mapa).

### Cambiado

- **Slots ampliados en mochila y banco** (`core.lua`, `modulos/bag.lua`, `modulos/banco.lua`): tamaño de botón aumentado de `37×37` a `44×44` px (`buttonSize = 48`) con borde proporcional (`~76×76`) y botones del llavero actualizados a `44×44` px.
- **Separación de nodos cercanos** (`modulos/recolectar.lua`, `CaprimedinaUI_Data/fusionar_recoleccion.py`): radio de fusión reducido de `16` a `6` yardas y comparación por nombre normalizado (UTF-8 con tildes y `Ñ`) para no mezclar menas o plantas distintas cercanas.

### Corregido

- **Bloqueo de borrado accidental en el mapa** (`modulos/recolectar.lua`): se eliminó la eliminación de marcadores con clic derecho o `Alt+Clic` en el mapa del mundo.
- **Tooltip del mapa del mundo siempre visible** (`modulos/recolectar.lua`): se reemplazó `WorldMapTooltip` por un tooltip propio hijo de `WorldMapFrame` (`CapriGatherMapTip`) y un escáner por coordenadas del cursor (`CapriGatherMapScanner`), funcionando en pantalla completa y en ventana sin depender de *Mostrar objetivos de misiones*.
- **Falso registro al usar *Buscar hierbas*** (`modulos/recolectar.lua`): los hechizos de rastreo/oficio (*Buscar hierbas*, *Buscar minerales*, *Buscar peces*, *Fundir*, etc.) ya no marcan nodos al activarse.
- **Botones de la barra de filtros del mapa**: se sincroniza correctamente el `FrameLevel` de cada botón hijo para que no queden oscurecidos.
- **Ventanas de chat secundarias y temporales** (`modulos/chat.lua`):
  - Escala `1.8` y ancho completo (`GREAT_P1` / `GREAT_P2`) al abrir el chat en grande en todas las pestañas (incluyendo *Grupo*, *Registro de combate* y susurros temporales en `_G.CHAT_FRAMES`).
  - Al volver a modo pequeño, las pestañas acopladas se anclan con `SetAllPoints(ChatFrame1)` para no desplazarse fuera de su sitio.
  - Al ocultar y volver a mostrar el chat desde una pestaña secundaria, ya no se entremezclan *General* y *Grupo*.
  - Detección, estilo (`alpha = 1`, `DIALOG`, `scale = 1.5`), foco y cierre automático (`OnEditFocusLost` y `WorldFrame`) para los `EditBox` de pestañas secundarias.

---

## [5.8.2] - 2026-12-25

Gran actualización de ecosistema táctil: nuevas ventanas personalizadas de
profesiones, comerciante, subasta, correo y diálogos, panel `/capri` rediseñado,
asistente de bienvenida de 10 pasos, mapa de recolección, botones compactos de
movimiento y **Puente Winlator RGB v2**.

### Añadido

- **Panel de control `/capri`** (`modulos/menu_config.lua`): organización clara por *Módulos principales*, *Ventanas personalizadas*, *Ventanas grandes y apariencia* y *Herramientas y accesos directos*.
- **Tutorial interactivo de bienvenida** (`modulos/tutorial.lua`): asistente paso a paso para elegir entre la interfaz táctil completa o la interfaz clásica de Blizzard.
- **Ventana de Recetas y Oficios** (`modulos/recetas/`): interfaz unificada y táctil para todas las profesiones (Alquimia, Primeros Auxilios, Cocina con hoguera y cola animada, Desuello, Encantamiento integrado con Vestuario, Forja de runas, Fundición, Herboristería, Herrería, Ingeniería, Inscripción, Joyería, Peletería, Pesca, Sastrería y Venenos).
- **Comerciante táctil** (`modulos/vendedor.lua`): pestañas *Comprar / Recomprar / Vender*, buscador, filtro de *Usables* y botón *Vender basura*.
- **Casa de Subastas** (`modulos/subasta.lua`): búsqueda con filtros, compra/puja rápida y pestaña de venta con comparador de precios por unidad.
- **Correo y Diálogos** (`modulos/correo.lua`, `modulos/dialogo.lua`): buzón rápido y lectura ampliada de misiones.
- **Mapa de recolección** (`modulos/recolectar.lua` + addon opcional `CaprimedinaUI_Data`): marcadores filtrables de menas, plantas y peces en mapa del mundo y minimapa.
- **Selector desplegable de 6 barras** (`botones/selector_barra.lua`) y **disposición alternativa** curva/recta.
- **Botones compactos de movimiento** (`Andar`, `Auto-correr`, `Sentar`) con texturas propias (`mov_caminar.tga`, `mov_correr.tga`, `mov_sentar.tga`), escala independiente (por defecto `1.20`) y forma en **L** u **horizontal**.
- **Puente RGB v2 con Winlator** (`modulos/winlator_bridge.lua`): protocolo de `14` celdas (compatible hacia atrás) para sincronizar joystick, salto y acciones con Winlator 11.3; auto-enlaza `INSERT` a `TOGGLEAUTORUN` para auto-correr.
- **Feedback táctil** (`modulos/feedback.lua`): alertas de procs, vida baja, porcentajes en marcos y botón rápido de ítem de misión.

### Cambiado

- **Mochila y Banco** (`modulos/bag.lua`, `modulos/banco.lua`): ventanas de ajuste ampliadas a escala `1.25` para mayor comodidad táctil.
- **Galería y documentación**: nuevas capturas reales de la versión 5.8.2 en `docs/capturas/` y nuevo `README.md` con banner SVG actualizado.

### Corregido

- Se ocultó el contador de oro nativo duplicado de Blizzard en la mochila (`core.lua`).
- Se corrigió el botón de cambio de disposición (*Triángulo/Recto*) para que funcione de forma independiente en los botones de acción y en los de movimiento.
- Se conservan intactas las etiquetas y releases anteriores (`v5.0.0`, `v5.1.0`).

---

## [5.1.0] - 2026-11-27

**Mochila y banco mejorados:** las dos ventanas pasan a tener diseño de bolsa
grande de cuero, con solapa, asa, costuras y remaches.

### Cambiado

- El banco se ve ahora como una bolsa grande de cuero: cuerpo con canto de cuero y filete dorado, solapa con el título, asa de cuerda, hebilla, costuras, remaches y bolsillo lateral para las bolsas del banco. El arte se recompone al cambiar columnas, filas, títulos o escala (`LayoutBankSkin`).
- La mochila del personaje usa la misma piel de bolsa grande: cuerpo de cuero, solapa con título, asa, hebilla, costuras, remaches y placa de dinero. La **ventana de vestuario** queda enmarcada en cuero con remaches en las esquinas, y la tira de bolsas y los paneles de profesión (Principales/Secundarias) pasan a cuero con costura bajo el título. El arte se recompone con `LayoutBagSkin` al cambiar columnas, títulos o escala.
- El **llavero** ya no se mezcla con las bolsas: hay un botón de llave en la solapa que abre una página propia con sus **32 ranuras**; el título cambia a `LLAVERO` y, al pulsar cualquier bolsa de la tira, se vuelve a las bolsas.
- El **precio de las ranuras del banco** se muestra con las mismas monedas que la mochila (`SmallMoneyFrame`), junto al botón *Comprar*, en lugar de `Costo: Xg Xs Xc`. Si el banco está lleno se sigue mostrando `Ranuras al maximo`.

### Corregido

- El banco y la mochila respetan el ajuste **Tamaño** (faltaba aplicar la escala al marco al reorganizarlo).
- Los bordes de la bolsa, la solapa y el bolsillo se dibujan con esquinas fijas y lados estirados (`CrearBorde9`). El cliente 3.3.5 no acepta una textura cuadrada como `edgeFile` de `SetBackdrop`: la parte en 8 tiras y el borde salía con "dientes".
- El bolsillo de las bolsas del banco es más ancho y sus botones ya no quedan pegados al canto.
- La sombra derecha de la mochila salía **azul** porque la llamada al degradado tenía un argumento de menos (el azul 0.30 se colaba como color). Las sombras usan ahora texturas de degradado pregrabadas (`degradado_v.tga`/`degradado_h.tga`) y ya no dependen de `SetGradientAlpha`.
- El **costo de las ranuras del banco** se dibujaba detrás de la placa y no se veía; ahora es hijo de la placa y aparece junto al botón *Comprar* (o "Ranuras al maximo" centrado).
- Si cierras la mochila estando en la página del **llavero**, la página se reinicia: el llavero se cierra y al volver a abrir aparece la mochila normal (antes se reabría el llavero).

### Añadido

- `herramientas/generar_texturas_bolsa.py`: genera de forma reproducible las texturas TGA de la bolsa (cuero, bordes, asa, hebilla, remaches, puntadas y degradados) y las vistas previas del banco (`--vista-previa`) y de la mochila (`--mochila`).
- `herramientas/probar_piel_banco.py`: prueba de humo que carga `bag.lua` con un stub del API y comprueba el banco y la mochila en varios tamaños, escalas y estados (23 escenarios, incluida la página del llavero y las monedas del costo del banco).

---

## [5.0.0] - 2026-11-25

Primera versión publicada en GitHub.

### Añadido

- Interfaz táctil completa para WoW 3.3.5a en Android/Winlator.
- Botones de acción grandes: Atacar, Objetivo y Saltar, con brillo al pulsar.
- Joystick virtual con anillo dorado y círculo interior que se agranda al moverse.
- Teclado virtual en pantalla.
- SmartClick y cámara automática.
- Bolsas y banco personalizados con escala, columnas, títulos y bloqueo.
- Barras de acción curvas con asignación de teclas.
- Bolitas de Jugador y Objetivo rediseñadas, arrastrables y escalables.
- Minimapa escalable con buffs y debuffs que lo siguen y crecen con él.
- Ventanas Grandes: escalado automático y coherente de las ventanas de Blizzard.
- Modo edición con anclajes visibles y menús por elemento.
- Escala de interfaz integrada.
- Modo rendimiento mediante `/perf`.
- Ajustes guardados en `CaprimedinaUIDB` y `SmartClickDB`.

### Notas

- El mapa del mundo queda fuera del escalado automático para no salirse de la pantalla.
- Compatible con el cliente 3.3.5a (build 12340), interfaz `30300`.
- Créditos y licencia: todo el código y las texturas son creación original de Caprimedina.
