---
paths:
  - "specs/**"
---

# Specs

`specs/<capability>/<capability>.md` es el contrato durable de una capacidad, y el código
contesta a él. Nombre de carpeta en inglés, texto en español, incluidas las palabras EARS y
DADO/CUANDO/ENTONCES. Plantilla:
[capability-spec.md](../../specs/_template/capability-spec.md). Formato de referencia:
spec-anchored agentic development.

**Un spec no es un issue.** El spec es el contrato durable de una funcionalidad; el issue es el
plan descartable de un cambio, con la forma de
[task-brief.md](../../.github/ISSUE_TEMPLATE/task-brief.md). Un issue toca un spec sólo si cambia
lo que el juego tiene que hacer. No se crean `spec.md`, `research.md`, `plan.md` ni `tasks.md`.

## Qué declara un spec

- Comportamiento durable y observable del juego. **Sin rutas de archivo, sin nombres de clase ni
  nombres de escena.** Tampoco fija detalles mutables de arte, posiciones, medidas o UI. Todo eso
  cambia al iterar el juego y no pertenece a un contrato durable.
- Reglas `BR-<COD>-###` y criterios `AC-<COD>-###`. El código de tres letras es único en el
  repo. Un ID no se renumera y no se reutiliza. **Retirar es borrar**: lo que sale del juego
  se borra entero y el número queda como hueco. Nunca un «*Retirada*».
- Cada AC es DADO/CUANDO/ENTONCES **con los valores que deciden**, y nombra las reglas que
  verifica.
- Un valor de balance se cita, nunca se copia: el número exacto sale del dominio.
- Un hueco va a `OQ-<COD>-###`. No se inventa un valor por defecto.
- Una funcionalidad que se quita borra su spec.

## Qué verifica `gate_de_specs.py`

El nodo `specs` verifica únicamente la estructura y la integridad del contrato:

- frontmatter válido con `capability_id` y `status`;
- código de tres letras único entre todos los specs;
- ningún ID `BR` ni `AC` duplicado;
- cada spec declara al menos un criterio;
- todo `AC` referencia reglas `BR` declaradas en el mismo spec;
- ningún encabezado marcado como «Retirada».

No exige citar cada `AC-<COD>-###` desde un archivo de test.

## Cambios

- Un cambio de comportamiento actualiza el spec y sus pruebas funcionales en el mismo PR. La rama es
  `feature/`, o `bugfix/` si el bug era una regla sin escribir. El spec va primero. Un
  refactor, un bug que no cambia ninguna regla y una mejora visual, de audio, UI o rendimiento no lo
  tocan.
- Si el código no cumple un AC, se corrige el código, no el spec. **Nunca se ajusta el spec para
  que coincida con el código**: si difieren, eso es el hallazgo. Ver la
  [constitución](../../docs/architecture/constitution.md).
