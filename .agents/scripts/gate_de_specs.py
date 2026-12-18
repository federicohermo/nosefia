"""El gate de los specs de capacidad: forma e integridad de IDs.

    python .claude/scripts/gate_de_specs.py

Corre como el nodo `specs` de `verificar.py`. Verifica tres cosas:

1. **La forma.** Frontmatter con `capability_id` y `status` válidos, y un archivo por capacidad
   con el nombre de su carpeta.
2. **Los IDs.** El código de tres letras es único en el repo, ningún ID está duplicado, y cada
   criterio nombra una regla que existe en su propio spec.
3. **Los archivos del régimen viejo.** `spec.md`, `research.md`, `plan.md` y `tasks.md` no se
   escriben más.

No exige citas `AC↔test`: los specs describen el contrato durable del juego y los tests cubren
funcionalidad observable y rendimiento, sin acoplarse a cada renglón ni a detalles mutables.
"""

import os
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from lib.consola import configurar  # noqa: E402

configurar()

from lib.repo import RAIZ  # noqa: E402
from lib.specs import PROHIBIDOS, SPECS, specs_del_repo  # noqa: E402


def _relativa(ruta: Path) -> str:
    try:
        return ruta.relative_to(RAIZ).as_posix()
    except ValueError:
        return ruta.as_posix()


def problemas_de_forma() -> list[str]:
    hallazgos: list[str] = []
    for prohibido in PROHIBIDOS:
        for archivo in SPECS.rglob(prohibido):
            hallazgos.append(
                f"{_relativa(archivo)}: el régimen viejo. El plan es el issue, y su forma es "
                "`.github/ISSUE_TEMPLATE/task-brief.md`"
            )
    for carpeta in sorted(p for p in SPECS.glob("*") if p.is_dir()):
        if carpeta.name.startswith("_"):
            continue
        archivo = carpeta / f"{carpeta.name}.md"
        if not archivo.is_file():
            hallazgos.append(
                f"{_relativa(carpeta)}: una capacidad es `<nombre>/<nombre>.md`, y falta "
                f"`{carpeta.name}.md`"
            )
    return hallazgos


def problemas_de_los_ids(specs: list) -> list[str]:
    hallazgos: list[str] = []
    codigos: dict[str, str] = {}
    for spec in specs:
        hallazgos.extend(spec.problemas)
        if spec.codigo:
            if spec.codigo in codigos:
                hallazgos.append(
                    f"{_relativa(spec.ruta)}: el código `{spec.codigo}` ya es de "
                    f"`{codigos[spec.codigo]}`. Un código identifica a una sola capacidad"
                )
            else:
                codigos[spec.codigo] = spec.nombre
        if not spec.criterios:
            hallazgos.append(f"{_relativa(spec.ruta)}: no declara un solo criterio")
        for criterio, reglas in spec.criterios.items():
            if not reglas:
                hallazgos.append(
                    f"{_relativa(spec.ruta)}: `{criterio}` no nombra qué regla verifica"
                )
            for regla in reglas:
                if regla not in spec.reglas:
                    hallazgos.append(
                        f"{_relativa(spec.ruta)}: `{criterio}` verifica `{regla}`, que este "
                        "spec no declara"
                    )
    return hallazgos


def main() -> int:
    if not SPECS.is_dir():
        print("OK — no hay `specs/` todavía: nada que verificar.")
        return 0
    specs = specs_del_repo()
    hallazgos = problemas_de_forma() + problemas_de_los_ids(specs)

    if hallazgos:
        for hallazgo in hallazgos:
            print(f"- {hallazgo}")
        return 1

    ratificados = sum(1 for s in specs if s.estado == "ratified")
    criterios = sum(len(s.criterios) for s in specs)
    print(f"OK — {len(specs)} capacidades, {criterios} criterios, {ratificados} ratificadas.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
