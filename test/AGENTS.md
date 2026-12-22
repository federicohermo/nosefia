# Instrucciones del directorio

Copia íntegra de `.claude/rules/tests.md`.
Aplicar al alcance `paths` indicado, relativo a la raíz del repo.
Los enlaces relativos del texto copiado se resuelven desde el archivo original.

---
paths:
  - "test/**/*.gd"
---

# Tests con gdUnit4

## Qué merece una prueba

**Sólo valen pruebas de funcionalidad/features (flujos observables por el jugador) y de rendimiento
u optimización.** Una prueba debe detectar una falla real de comportamiento o una regresión medible
de rendimiento.

Qué **NO** se testea:
- **No escribir tests unitarios espejo 1:1** de cada archivo de `src/`. No existe requisito de
  espejo entre `src/` y `test/`.
- **No testear arte, modelos, mallas, posiciones, iluminación, audio ni UI.** Las decisiones
  visuales y de interfaz se revisan jugando. No fijar coordenadas, distancias decorativas, tamaños,
  triángulos, normales, materiales ni layouts. `test/ui/` está prohibido por `gate_de_tests.py`.
- Reubicar o ajustar un elemento de arte o interfaz nunca debe romper una prueba.

Comprobar colisiones o alcance sólo cuando afectan una funcionalidad del jugador. Ejemplos:
limpiar una mancha, abrir una puerta o recoger un producto sin atravesar sólidos. Derivar sus puntos
de prueba de la escena cuando sea posible; no convertir su ubicación actual en contrato.
No ajustar reglas de jugabilidad para satisfacer una aproximación geométrica de un test.

## La forma de una suite

```gdscript
extends GdUnitTestSuite

const Tarea := preload("res://src/dominio/jornada/tarea.gd")
const Turno := preload("res://src/dominio/jornada/turno.gd")


func test_con_un_segundo_restante_la_obligatoria_cuenta() -> void:
	var limpiar := Tarea.new(Tarea.Tipo.LIMPIAR)
	var turno := Turno.new(1.0, [limpiar])
	turno.completar(limpiar)
	assert_int(turno.tareas_cumplidas()).is_equal(1)
```

- **`extends GdUnitTestSuite`** hace que el archivo se descubra como suite.
- **El archivo termina en `_test.gd`**, y **cada `func test_…` afirma algo** (directamente o a
  través de un helper `_...` de la misma suite).
- **Un caso de escena afirma su premisa, además de su resultado**: dónde pegó el rayo que lo
  ubica, hacia qué mira. Cuando el local cambia, la premisa sale roja en vez de pasar por suerte.

## Lo que el gate rechaza

Suites bajo `test/ui/`, tests sin aserción, tests apagados (`do_skip`) o suites con un nombre que
impide que gdUnit4 las corra. Cada regla, con su modo de falla, está en
`.claude/scripts/lib/tdd.py`.

En gdUnit4, el parámetro `do_skip` apaga un test en su función, y la suite entera en `before`.
Saltear un test se decide borrándolo o arreglándolo.

## El test se escribe primero, y en rojo

En una feature o bug funcional, escribir primero la prueba de comportamiento. Evita probar lo que
el código hace en vez de lo que debía hacer. Detalle en
[pruebas y TDD](../../docs/guides/tdd.md).

**gdUnit4 no corre un caso solo desde la línea de comandos.** `-a` toma una suite o una
carpeta, y la forma `suite:caso` la entiende sólo `-i`, que saltea. Para ver fallar un caso se
corre su suite entera. Le costó una vuelta al carril de #266.

## Nombres que dicen qué se rompe

`test_cerrar_con_menos_de_tres_tareas_avisa_al_jefe`, no `test_consecuencias_2`. El nombre es lo
único que se lee cuando la CI está en rojo.

## Nada de nodos colgados

Lo que se instancia se libera. gdUnit4 lo reporta como *orphan nodes* y ensucia las corridas
siguientes:

```gdscript
var reloj := auto_free(Reloj.new())   # se libera al terminar el test
```

## Presupuesto de tiempo en la suite

`almacen.tscn` se instancia cientos de veces en toda la suite.
Si un comportamiento vive en dominio o en un puesto, no instancies el local entero.
Tampoco repitas instancias completas dentro de bucles `for` cuando alcanza con una instancia o dominio puro.

Las pruebas de rendimiento afirman invariantes deterministas, no milisegundos de reloj.
Verificá reutilización de cachés con `is_same`, conteos de señales y construcción diferida en `test/performance/`.
`verificar.py` reporta las suites más lentas y avisa si alguna se desvía de `SEGUNDOS_ESTIMADOS`.
Para recalibrar esas estimaciones desde reportes locales, corré `python .claude/scripts/lib/particiones_de_tests.py`.

## Cómo sale rojo gdUnit4, y qué se lee en la salida cruda

**Desde gdUnit4 6.2.1, lo que no llega a afirmar sale rojo.** Medido el 2026-09-30, con una suite
de sonda por caso:

| Qué pasa | Qué hace el runner |
|---|---|
| una suite hace `preload` de un archivo que no existe | corta la corrida entera antes de correr nada, y sale con 105 |
| un `class_name` recién escrito, sin el `--import` siguiente | lo mismo: `Identifier "X" not declared`, y 105 |
| un caso aborta por un error de script antes de afirmar | el caso sale `FAILED` con el error contado, y el runner sale con 100 |

El corte de los dos primeros lo anuncia «Script errors were detected during test discovery!».
`verificar.py` toma el veredicto del código de salida, así que el nodo `tests` sale rojo en los
tres. Con la versión de antes, medida el 2026-09-01, salían con 0. Un error de parseo dejaba el
dominio entero sin correr con la CI en verde.

**`verificar.py` coteja cada suite con el JUnit de su corrida.** Imprime cuántas verificó, y
una suite que no corrió deja el nodo rojo.

**También se lee la salida cruda cuando el XML da cero errores.** Un callback de señal o el
desmontaje puede fallar fuera del contador del caso. El fixture usa el tipo de la señal y afirma
que su receptor se ejecutó. La ausencia de una reacción no prueba nada si la entrega abortó.
Los errores nuevos y las fugas se corrigen; se distinguen los diagnósticos esperados de
`assert_error` y del debugger remoto deliberadamente inaccesible. `verificar.py` guarda esa
salida en `salida-gdunit4.log`, adentro de su carpeta de `reports/`.

**Re-importá después de crear cada archivo con `class_name` nuevo**, no una vez por worktree. Sin
eso la corrida entera sale con 105 aunque el archivo ya esté en disco, y se lee como «todavía no
lo escribí»:

```bash
"$GODOT_BIN" --headless --path . --import --quit
```

**El rojo del paso 1 se lee en la salida cruda.** Un 105 por el `preload` de lo que todavía no
existe prueba que el archivo falta, no el criterio. El criterio lo prueba el caso `FAILED` por su
aserción, o por el `ERROR: Failed loading resource` del recurso que carga.
