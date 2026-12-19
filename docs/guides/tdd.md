# Pruebas de funcionalidad y rendimiento

## Qué se prueba

**Sólo valen las pruebas de funcionalidad/features (flujos observables por el jugador) y las de
rendimiento u optimización.** No se escriben tests unitarios espejo 1:1 por archivo de `src/` ni
tests sobre arte, modelos, mallas, posiciones, iluminación, audio o UI.

Godot no mide cobertura de ramas. El foco es mantener una suite chica, rápida y con señal real
sobre lo que el jugador puede notar o sobre regresiones medibles de rendimiento.

## Las reglas del gate de tests

Las verifica `gate_de_tests.py`, en el nodo `tdd` de `verificar.py`: rechaza `test/ui/`, tests sin
aserción, tests apagados (`do_skip`) y suites mal nombradas que gdUnit4 no ejecutaría. Cada regla,
con el modo de falla que cierra, está en `.claude/scripts/lib/tdd.py` y en
[la regla de tests](../../.claude/rules/tests.md).

UI, arte y presentación no se testean; las reglas del juego se bajan a `dominio/`. Ver
[la regla de presentación](../../.claude/rules/presentacion.md).

## El ciclo, y por qué el orden importa

1. **El test funcional primero**, sobre el comportamiento esperado. Se corre y **falla**.
2. Lo mínimo para que pase.
3. Limpiar, con el test en verde de testigo.

**Un test escrito después del código suele describir la implementación actual**, en vez de
comprobar lo que la funcionalidad tenía que hacer.

**El rojo del paso 1 tiene que ser el rojo que se espera.** Un
`nonexistent function 'consecuencia'` no verifica el criterio: verifica que el archivo no
existe. Si el test falla por eso, escribir la firma vacía y volver a correr. El rojo útil dice
«esperaba AVISO, recibí NINGUNA».

## Qué hace testeable a un juego

El tiempo y el azar entran por parámetro: lo pide la
[constitución](../architecture/constitution.md), y el ejemplo está en
[la regla de dominio](../../.claude/rules/dominio.md).

**El estado se pregunta, no se mira.** Si para saber si el turno terminó hay que leer una
etiqueta del HUD, la regla está en el HUD. El dominio tiene que poder contestarlo.

Las tres son la misma idea: **lo que el dominio necesita del mundo, se lo dan.** Así, «dos
jornadas graves seguidas y lo echan» es un test de tres líneas.

## Lo que igual hay que probar a mano

Los gates no cubren si el juego se siente bien, si una tarea del turno es tediosa o si la
paranoia funciona. Eso es playtesting y no tiene gate, a propósito.

**No escribirlo como criterio de aceptación.** Uno que se cierra mirando no lo cierra nadie. Si
hay que playtestear algo, va al Backlog de Notion, que es donde el equipo mira lo que no es
código.
