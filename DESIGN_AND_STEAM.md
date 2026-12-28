# Biblia de Diseño y Hoja de Ruta Steam — Forja del Eclipse

## 1. Visión del Juego

**Forja del Eclipse** (*Kingmaker's Garage: Steam 3D Edition*) es un juego comercial **3D cel-shaded en 1ra/3ra persona** que fusiona la gestión táctica de un **taller de armas alquímicas durante el día** con la **defensa intensa contra hordas zombi bajo un eclipse durante la noche**.

El bucle central crea tensión real entre **negocio y supervivencia**:
- ¿Vendes esa *Escopeta de Metralla* limpia o te arriesgas a usarla esta noche asumiendo su desgaste?
- ¿Rentas un *Cañón de Fósforo* para sobrevivir al *Asediador del Eclipse*, sabiendo que si no lo reparas con piezas de zombi antes de la entrega pagarás una **multa**?
- ¿Te animas a hacer **overclock** en el yunque para multiplicar el daño y valor del arma, o te conformas antes de arriesgar un fallo?

---

## 2. Identidad Visual: "Tinta, Latón y Fósforo"

En lugar del clásico estilo marrón genérico de supervivencia, el juego apuesta por una estética **Art-Deco industrial-alquímica tipo cómic 3D**:
- **Contornos de tinta `#140f1a`:** cascos invertidos (`ink_outline.gdshader`) en armas, herramientas, clientes, zombis, muebles y barricadas.
- **Sombreado cel escalonado (`cel_toon.gdshader`):** bandas nítidas de luz, brillo de borde dorado y sombras con tinte violeta en lugar de negro sucio.
- **Paleta de Día (*Amanecer de Latón*):** yeso crema/ocre, nogal envejecido, latón bruñido, acentos de esmalte turquesa y fuego ámbar del horno.
- **Paleta de Noche (*Eclipse Violeta*):** cielo índigo/ciruela con anillo solar ardiente (`eclipse_sky.gdshader`), baliza roja giratoria, faroles cian alquímicos y zombis con vetas bioluminiscentes verde ácido/magenta (`acid_pulse.gdshader`).

---

## 3. Sistemas y Fórmulas de Equilibrio

### Rarezas
| Nivel | Nombre | Multiplicador | Color |
| :---: | :--- | :---: | :---: |
| 0 | Chatarra | `0.75×` | `#8d8076` |
| 1 | Gremio | `1.00×` | `#e8e4dc` |
| 2 | Refinado | `1.35×` | `#2ecc71` |
| 3 | Maestro | `1.85×` | `#38bdf8` |
| 4 | Reliquia del Eclipse | `2.65×` | `#ffcf56` |

### Overclock ("Push Your Luck")
- Probabilidad base de fallo en el nivel `s`:
  $$P_{\text{fallo}}(s) = \text{clamp}\!\left(1 - e^{-0.20 \cdot s} - B_{\text{piedad}} - B_{\text{precisión}},\; 0.03,\; 0.85\right)$$
- **Piedad:** cada fallo añade `+4%` (`+0.04`) de bonificación contra el fallo; al subir de nivel se reinicia a `0`.
- **Daño efectivo:** escala con `base × rareza × 1.22^s × rasgo`; cuando la durabilidad baja del `35%`, el daño se degrada progresivamente; en `0%` el arma se atasca (`0` de daño) hasta repararla.

### Economía de Propiedad, Multas y Descuento del 10%
- **`propio`**: arma comprada o inicial; permanece en tu arsenal permanentemente.
- **`rentado`**: arma temporal con fecha límite (`rental_due_day`). Si se liquida con durabilidad `≥ 80%` a tiempo, concede un **descuento especial del 10%** aplicable a tu siguiente compra o renta y `+15` de reputación. Si se entrega dañada o vencida, cobra una **MULTA** escalada al valor base y al daño faltante.
- **`en_venta`**: arma propia expuesta en el estante de venta; aún puede empuñarse en combate y perder durabilidad (lo cual reduce su oferta de venta si no se repara).
- **`cliente_reparar`**: encargo de un visitante que debe repararse al menos al `75%` usando **piezas de zombi** (*Engranajes, Tubos de Fósforo, Láminas de Acero, Núcleos Rúnicos*).

### Escalada de Horda
- **Día 1:** *Caminantes de Ceniza*.
- **Día 2:** se suman *Corredores de Bilis* y *Brutos Blindados*.
- **Día 3 (y cada 3 días):** se suman *Escupidores de Fósforo* y el jefe **Asediador del Eclipse**.

---

## 4. Arquitectura Técnica

- **Motor:** Godot 4.8 (`GL Compatibility`) para máximo rendimiento en PCs antiguos, Linux, Steam Deck y CI headless.
- **Audio:** Síntesis procedural (`SfxSynth`) sin dependencias externas de audio licenciadas.
- **Persistencia:** JSON local (`user://save_forja.json`) con respaldo automático mediante `SteamService.sync_cloud_save()`.
- **Integración Steam (`SteamService`):** detección segura de `Engine.has_singleton("Steam")`. Si GodotSteam no está compilado aún, el juego opera sin errores en modo local y prepara los 6 logros:
  - `PRIMERA_REPARACION`
  - `SOBREVIVE_NOCHE_1`
  - `OVERCLOCK_MAESTRO`
  - `CERO_MULTAS`
  - `DESCUENTO_REAL`
  - `MATA_ASEDIADOR`

---

## 5. Hoja de Ruta Comercial para Steam

1. **Fase 1 — Vertical Slice Jugable (Actual):** taller 3D, 1P/3P, 4 herramientas, 6 armas, 5 zombis + jefe, economía completa, overclock, audio procedural, CI y tests.
2. **Fase 2 — Arte y Pulido Audiovisual:** reemplazar mallas primitivas clave con assets low-poly detallados en Blender manteniendo el mismo estilo de tinta/latón, añadir música dinámica día/noche y partículas de clima.
3. **Fase 3 — Integración GodotSteam Real:** instalar el GDExtension de GodotSteam, asignar `AppID` y `DepotID` reales en `steam/app_build.vdf`, conectar Steam Cloud y Steam Input (glifo nativo de Steam Deck).
4. **Fase 4 — Steam Next Fest & Demo:** publicar página de tienda con cápsulas ilustradas en estilo *Tinta, Latón y Fósforo*, demo de 3 días (culminando en el primer *Asediador del Eclipse*) y telemetría de equilibrio.
5. **Fase 5 — Lanzamiento 1.0:** expansiones del taller, más contratos de facciones, reliquias exclusivas y modo infinito de asedio.
