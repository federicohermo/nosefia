# Sólo tests de funcionalidad y rendimiento

**2026-12-17**

Hasta hoy el harness exigía un test espejo 1:1 para cada `.gd` de `dominio/` y `sistemas/`,
cobraba en rojo una cita `AC-<COD>-###` en `test/` para cada criterio de un spec `ratified`, y
acumulaba más de quinientas suites (incluyendo tests unitarios espejo y pruebas de arte, mallas,
posiciones, iluminación, audio y UI) repartidas en seis runners de CI.

**Decisión: el repo conserva únicamente pruebas de funcionalidad/features y de rendimiento u
optimización.** Se eliminan el espejo 1:1 obligatorio, las pruebas sobre arte/modelos/posiciones/UI
y el ancla `AC↔test` en `gate_de_specs.py`. Los specs se concentran en comportamiento durable y no
fijan detalles mutables de arte o interfaz.

Por qué: el historial de fallos de CI mostró que los tests unitarios espejo y las pruebas sobre
arte, geometría y UI generaban alto costo de mantenimiento y falsos rojos sin proteger la
experiencia observable del jugador. Simplificar y borrar lo frágil deja una suite chica y rápida
(~80 suites en 2 particiones de CI) que protege lo que importa: que el juego funcione y corra bien.

Qué se conserva:
- `gate_de_capas.py` (dirección de dependencias y subcarpetas declaradas).
- `gate_de_tests.py` (rechaza `test/ui/`, tests sin aserción, apagados o mal nombrados).
- `gate_de_specs.py` (estructura de los contratos e integridad de IDs `BR`/`AC`/`OQ`).
- Suites de gdUnit4 de funcionalidad/features y rendimiento/optimización, y tests esenciales del
  harness Python.
