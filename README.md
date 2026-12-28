# Forja del Eclipse

**Juego 3D cel-shaded en 1ra / 3ra persona** de taller de armas y defensa contra hordas zombi, desarrollado en **Godot 4.8 (GDScript)** con estética original **"Tinta, Latón y Fósforo"** para PC y Steam Deck.

> Proyecto sucesor 3D de *Kingmaker's Garage (Mecánico Real)*, rediseñado desde cero para Steam.

## Características principales

- **Cámara intercambiable 1ra / 3ra persona (`V` o botón HUD):**
  - *1ra persona:* viewmodel animado con herramientas y armas, balanceo al caminar, retroceso y apuntado (`RMB`/`LT`).
  - *3ra persona:* cámara al hombro (`SpringArm3D`) con mecánico articulado en cel-shading e iluminación de contorno en tinta `#140f1a`.
- **Ciclo Día / Eclipse / Noche / Amanecer:**
  - **Día:** clientes 3D llegan al mostrador con encargos de **Reparar, Comprar, Vender y Rentar** armas.
  - **Noche:** horda creciente de zombis bioluminiscentes con **5 arquetipos** (*Caminante de Ceniza, Corredor de Bilis, Bruto Blindado, Escupidor de Fósforo* y el jefe **Asediador del Eclipse** cada 3 días).
  - **Amanecer:** reporte detallado de bajas, piezas recolectadas, ventas, **multas por rentas vencidas/dañadas** o **descuento del 10%** ganado.
- **4 herramientas de taller (ranuras `1–4`):**
  1. `Llave de Latón` — ajustes mecánicos y golpe de emergencia.
  2. `Soplete Alquímico` — suelda grietas y repara las 3 barricadas de la calle.
  3. `Cepillo de Bronce` — elimina óxido e icor para mejorar reparaciones.
  4. `Escáner de Fósforo` — inspecciona rareza, daño oculto y probabilidades de overclock.
- **6 arquetipos de armas (ranuras `5–6`):**
  - *Llave-Maza de Yunque*, *Pistola de Remaches*, *Escopeta de Metralla*, *Ballesta de Plasma-Rúnico*, *Sierra-Alabarda* y *Cañón de Fósforo*.
- **Propiedad real, desgaste, multas y descuento del 10%:**
  - Las armas **compradas (`PROPIO`)** son tuyas permanentemente.
  - Las armas **rentadas (`RENTADO`)** y **en venta (`EN VENTA`)** se pueden usar en combate pero sufren desgaste real de durabilidad.
  - Si un arma llega a `0%` de durabilidad, se atasca hasta repararla con **piezas de zombi** (*Engranajes, Tubos de Fósforo, Láminas de Acero, Núcleos Rúnicos*).
  - Si devuelves/liquidas un arma rentada reparada (`≥ 80%`) **a tiempo**, obtienes un **descuento especial del 10%** en tu siguiente compra o renta. Si está dañada o vencida, pagas una **MULTA**.
- **Overclock "Push Your Luck" en el yunque:**
  - Probabilidad de fallo basada en $P_{\text{fallo}}(s) = 1 - e^{-0.20 \cdot s}$ (acotada en `[3%, 85%]`).
  - Sistema de **piedad** (`+4%` por fallo, se reinicia al subir de nivel) y minijuego de aguja de presión.
- **Preparado para Steam:**
  - Renderer **Compatibility (`gl_compatibility`)** ideal para PC y Steam Deck (`1280×800`, stretch `expand`).
  - Soporte de teclado/ratón + mando (Xbox / Steam Deck).
  - Capa segura `SteamService` con auto-detección de GodotSteam, **6 logros** y stub de Steam Cloud.

## Controles

| Acción | Teclado / Ratón | Mando / Steam Deck |
| :--- | :--- | :--- |
| Moverse | `WASD` / Flechas | Stick izquierdo |
| Saltar | `Espacio` | `A` |
| Interactuar (Mostrador / Yunque / Estante / Barricada) | `E` | `X` |
| Atacar / Usar herramienta | Clic Izquierdo | `RT` |
| Apuntar / Zoom | Clic Derecho | `LT` |
| Recargar | `R` | `Y` |
| Cambiar cámara 1ra / 3ra persona | `V` | `Back / View` |
| Reparación rápida | `F` | `B` |
| Ranuras de equipo (4 herramientas + 2 armas) | `1`–`6` | — |
| Iniciar noche anticipadamente | `N` | — |
| Pausa | `Esc` | `Start / Menu` |

## Requisitos y ejecución local

1. Instala **Godot 4.8** (stable, estándar o con soporte GDScript).
2. Abre la carpeta del proyecto desde Godot 4.8 y pulsa **F5**, o ejecútalo desde terminal:

```bash
godot4 --path .
```

### Ejecutar pruebas automatizadas

```bash
godot4 --headless --path . -s res://tests/run_tests.gd
```

### Comprobación de arranque sin interfaz

```bash
godot4 --headless --path . --quit
```

## Estructura del proyecto

- `project.godot` — Configuración Godot 4.8, autoloads, InputMap y renderer.
- `scripts/autoload/` — `game_data.gd` (datos y fórmulas), `game_state.gd` (reglas, economía, guardado), `steam_service.gd` (logros y Steam Cloud).
- `shaders/` & `scripts/art/` — Shaders cel-shading/tinta/eclipse/ácido, paleta, fábricas de materiales y modelos 3D procedurales.
- `scripts/audio/` — Síntesis procedural de efectos de sonido (`SfxSynth`).
- `scripts/world/` & `scenes/main.tscn` — Taller 3D, barricadas, calle del eclipse e iluminación día/noche.
- `scripts/player/`, `scripts/npc/`, `scripts/horde/`, `scripts/ui/` — Controlador 1P/3P, clientes, hordas zombi, pickups e interfaz Art-Deco.
- `tests/run_tests.gd` — Suite automatizada de pruebas de núcleo, economía y guardado.
- `export_presets.cfg`, `.github/workflows/build.yml`, `steam/app_build.vdf.example` — Configuración CI y exportación a Steam.

Consulta [DESIGN_AND_STEAM.md](DESIGN_AND_STEAM.md) para la biblia de diseño, identidad visual y hoja de ruta comercial de Steam.
