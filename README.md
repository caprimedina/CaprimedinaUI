<p align="center">
  <img src="docs/banner.svg" alt="CaprimedinaUI" width="100%" />
</p>

<p align="center">
  <a href="https://github.com/caprimedina/CaprimedinaUI/releases"><img src="https://img.shields.io/badge/versión-5.9.0-E8BF62?style=for-the-badge" alt="Versión 5.9.0" /></a>
  <img src="https://img.shields.io/badge/WoW-3.3.5a%20(30300)-1E160B?style=for-the-badge&labelColor=C79E47" alt="WoW 3.3.5a" />
  <img src="https://img.shields.io/badge/Plataforma-Android%20%2F%20Winlator%2011.3-2A1F0F?style=for-the-badge&labelColor=C79E47" alt="Winlator 11.3" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/Licencia-MIT-3B2F1D?style=for-the-badge" alt="Licencia MIT" /></a>
</p>

<p align="center">
  <strong>Interfaz táctil completa en español para jugar World of Warcraft 3.3.5a en Android con Winlator.</strong><br/>
  Rediseño visual dorado/oscuro, botones de acción grandes, mochila y banco unificados, profesiones, subasta, comerciante, correo, teclado virtual y puente RGB en tiempo real con Winlator.
</p>

---

## ✨ Novedades principales (v5.9.0)

| Área | Qué incluye |
| --- | --- |
| **Mapa Táctil (Mapster integrado)** | Mapster 1.3.9 nativo sin dependencias externas con bordes CaprimedinaUI, FogClear, coordenadas, iconos de grupo/banda, apertura al tocar el minimapa, ventana independiente de **Ajustes de Mapa** y **Zonas e Instancias** (`/mapa`). |
| **Interfaz UI & Barras** | Botones de acción táctiles en disposición **curva o recta**, selector desplegable de **6 barras**, aviso rojo por rango, cooldowns claros y nueva barra compacta superior de **Modo Edición**. |
| **Movimiento & Puente Winlator** | Joystick virtual D-Pad + botones compactos de **Andar / Auto-correr / Sentarse** y **Puente RGB v2** (`14` celdas) con detección automática de ventanas de **cualquier addon** que tapen controles en Winlator 11.3. |
| **Rendimiento Android / MediaTek** | Optimización de `OnUpdate` en barras, botones, SmartClick, mapa, recolección y caché sin basura de memoria en el puente RGB. |
| **Mochila y Banco Unificados** | Buscador, botón *Organizar*, slots ampliados (`44×44` px), pestañas de *Profesiones*, *Bolsas*, *Vestuario*, *Llavero* y *Desencantar*. |
| **Ventana de Recetas y Oficios** | Diseño táctil para todas las profesiones (Cocina con hoguera y cola de fabricación animada, Encantamiento integrado con Vestuario, Alquimia, Herrería, Sastrería, Joyería, etc.). |
| **Comerciante Táctil** | Pestañas *Comprar / Recomprar / Vender*, buscador, filtro de *Usables*, cálculo de totales y botón *Vender basura* en un toque. |
| **Casa de Subastas** | Pestañas *Comprar / Mis pujas / Mis ventas / Vender*, botón **De mochila** y **Shift + Click** en PC para buscar al instante cualquier objeto de tu mochila. |
| **Correo & Diálogos** | Buzón rápido con **autocompletado nativo de destinatarios** (alts, hermandad, amigos, grupo y recientes) y diálogos de misiones con lectura grande y entrega rápida. |
| **Mapa de Recolección** | Marcadores de **menas, plantas y peces** en el mapa del mundo y minimapa con tiempos de reaparición y `CaprimedinaUI_Data` v3. |
| **Teclado Virtual** | Teclado táctil integrado en español con botones de canal (*Decir, Grupo, Hermandad, Banda, CdB, Gritar, Susurrar*) y botón *Limpiar*. |
| **Panel `/capri` & Tutorial** | Asistente de bienvenida paso a paso (10 pasos), activación/desactivación por módulos (instantáneos o con recarga) y **Modo Edición** limpio. |

---

## 📸 Galería de capturas

| HUD táctil general | Panel de configuración (`/capri`) |
| :---: | :---: |
| ![HUD general](docs/capturas/01_hud_general.jpg) | ![Panel de configuración](docs/capturas/02_panel_configuracion.jpg) |

| Asistente de bienvenida (10 pasos) | Modo Edición de interfaz |
| :---: | :---: |
| ![Tutorial](docs/capturas/03_tutorial_bienvenida.jpg) | ![Modo edición](docs/capturas/04_modo_edicion.jpg) |

| Selector rápido de 6 barras | Barras en disposición vertical |
| :---: | :---: |
| ![Selector de barras](docs/capturas/05_selector_barras.jpg) | ![Barras rectas](docs/capturas/14_barras_rectas.jpg) |

| Mochila y Banco unificados | Comerciante táctil |
| :---: | :---: |
| ![Mochila y Banco](docs/capturas/06_mochila_y_banco.jpg) | ![Comerciante](docs/capturas/09_comerciante.jpg) |

| Encantamiento + Vestuario | Cocina con cola de fabricación |
| :---: | :---: |
| ![Encantamiento](docs/capturas/07_recetas_encantamiento.jpg) | ![Cocina](docs/capturas/08_recetas_cocina.jpg) |

| Casa de Subastas (Comprar) | Casa de Subastas (Vender) |
| :---: | :---: |
| ![Subasta comprar](docs/capturas/10_subasta_comprar.jpg) | ![Subasta vender](docs/capturas/11_subasta_vender.jpg) |

| Mapa de recolección | Teclado virtual integrado |
| :---: | :---: |
| ![Mapa de recolección](docs/capturas/12_mapa_recoleccion.jpg) | ![Teclado virtual](docs/capturas/13_teclado_virtual.jpg) |

---

## 📦 Instalación

1. Ve a la sección de [**Releases**](https://github.com/caprimedina/CaprimedinaUI/releases) y descarga `CaprimedinaUI-v5.9.0.zip` (o clona este repositorio).
2. Copia la carpeta **`CaprimedinaUI`** dentro de:
   ```text
   World of Warcraft\Interface\AddOns\CaprimedinaUI
   ```
3. *(Opcional — recomendado para el Mapa de Recolección)* Copia también la carpeta **`CaprimedinaUI_Data`** en:
   ```text
   World of Warcraft\Interface\AddOns\CaprimedinaUI_Data
   ```
4. Inicia World of Warcraft 3.3.5a (build `12340`), verifica en el botón **Accesorios** que `CaprimedinaUI` esté activado y entra al mundo.
5. Si es tu primera vez, se abrirá el **Tutorial de Bienvenida**. En cualquier momento puedes abrir el panel con `/capri`.

> **Tip para Winlator:** activa el módulo **Puente Winlator** dentro de `/capri` para que el joystick táctil, salto y los botones de movimiento se sincronicen automáticamente. Si prefieres usar los controles clásicos de Winlator, basta con apagar ese módulo.

---

## ⌨️ Comandos útiles

| Comando | Acción |
| --- | --- |
| `/capri` | Abre el panel principal de configuración y módulos. |
| `/perf` | Activa o desactiva el modo de rendimiento. |
| `/rl` / `/reload` | Recarga la interfaz cuando un módulo principal lo solicita. |

---

## 🗂️ Estructura del repositorio

```text
.
├── CaprimedinaUI/            # Addon principal (WoW 3.3.5a, Interface 30300)
│   ├── CaprimedinaUI.toc
│   ├── core.lua              # Núcleo, inicialización y SavedVariables
│   ├── ui.lua                # Helpers visuales y marcos base
│   ├── config/               # Configuración y opciones guardadas
│   ├── botones/              # Botones táctiles, D-Pad y selector de barras
│   ├── modulos/              # Mochila, banco, recetas, subasta, vendedor, correo,
│   │                         # diálogos, chat, teclado, puente Winlator, etc.
│   └── texturas/             # Iconos, bordes, anillos y animaciones TGA
├── CaprimedinaUI_Data/       # Addon de datos opcional para el mapa de recolección
├── docs/                     # Banner SVG y capturas de pantalla organizadas
├── CHANGELOG.md              # Historial completo de versiones (5.0.0 → 5.8.2)
└── LICENSE                   # Licencia MIT
```

---

## 🕓 Versiones anteriores y descargas

Todas las versiones y releases anteriores (`v5.0.0`, `v5.1.0`) se conservan intactas en la pestaña [**Releases**](https://github.com/caprimedina/CaprimedinaUI/releases).  
Consulta el detalle de cambios de cada versión en [CHANGELOG.md](CHANGELOG.md).

---

## 📄 Licencia

Distribuido bajo la licencia [MIT](LICENSE). Todo el código, diseño y texturas originales pertenecen a **Caprimedina**.
