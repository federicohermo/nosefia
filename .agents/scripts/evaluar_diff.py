"""Evalúa el diff de implementación contra hot paths, sobreingeniería, duplicación y blast radius.

Uso desde la raíz del repo o worktree:

    python .claude/scripts/evaluar_diff.py [base] [--cabeza REF] [--estricto]

Por defecto compara el ancestro común contra `origin/staging` (o `staging`) frente al árbol de
trabajo actual, para poder correrlo antes de commitear. Sale con 1 si detecta bloqueantes (o
alertas con `--estricto`).
"""

import argparse
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from lib.archivos import IGNORADOS, scripts_gd  # noqa: E402
from lib.consola import configurar  # noqa: E402
from lib.evaluacion_diff import evaluar, formatear_informe  # noqa: E402
from lib.repo import RAIZ, TESTS  # noqa: E402

configurar()


def _git(*args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        ["git", *args],
        cwd=RAIZ,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def _resolver_base(base: str | None) -> str:
    candidatas = [base] if base else ["origin/staging", "staging"]
    for ref in candidatas:
        if _git("rev-parse", "--verify", "--quiet", ref).returncode == 0:
            return ref
    print(f"No se encontró ninguna referencia base válida: {', '.join(candidatas)}", file=sys.stderr)
    sys.exit(2)


def _leer_escenas(raiz: Path) -> dict[str, str]:
    base = raiz / "src"
    if not base.is_dir():
        return {}
    escenas: dict[str, str] = {}
    for ruta in sorted(base.rglob("*.tscn")):
        if any(parte in IGNORADOS for parte in ruta.relative_to(raiz).parts):
            continue
        escenas[ruta.relative_to(raiz).as_posix()] = ruta.read_text(encoding="utf-8", errors="replace")
    return escenas


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", nargs="?", default=None)
    parser.add_argument("--cabeza", default=None, help="Compara hasta esta ref en vez del working tree")
    parser.add_argument("--estricto", action="store_true", help="Sale con 1 también ante alertas")
    args = parser.parse_args()

    ref_base = _resolver_base(args.base)
    objetivo = args.cabeza or "HEAD"
    mb = _git("merge-base", ref_base, objetivo)
    if mb.returncode != 0 or not mb.stdout.strip():
        print(f"No se pudo calcular merge-base entre {ref_base} y {objetivo}", file=sys.stderr)
        sys.exit(2)
    ancestro = mb.stdout.strip()

    rango = f"{ancestro}..{args.cabeza}" if args.cabeza else ancestro
    diff = _git("diff", "-U0", rango, "--", "src", TESTS)
    if diff.returncode != 0:
        print(diff.stderr.strip(), file=sys.stderr)
        sys.exit(2)

    informe = evaluar(
        diff.stdout,
        scripts_gd(RAIZ, "src"),
        scripts_gd(RAIZ, TESTS),
        _leer_escenas(RAIZ),
    )
    print(formatear_informe(informe))
    if informe.bloqueantes or (args.estricto and informe.alertas):
        sys.exit(1)


if __name__ == "__main__":
    main()
