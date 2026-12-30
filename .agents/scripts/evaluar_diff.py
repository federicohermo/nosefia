"""Evalúa el diff de implementación contra hot paths, duplicación, comentarios y blast radius.

Uso desde la raíz del repo o worktree:

    python .claude/scripts/evaluar_diff.py [base] [--cabeza REF] [--estricto]

Por defecto compara el ancestro común contra `origin/staging` (o `staging`) frente al árbol de
trabajo actual, incluyendo archivos sin seguimiento en `src/` y `test/`. Con `--cabeza REF`, lee
todos los archivos desde esa misma revisión de git sin mezclar cambios locales.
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


def _leer_escenas_disco(raiz: Path) -> dict[str, str]:
    base = raiz / "src"
    if not base.is_dir():
        return {}
    escenas: dict[str, str] = {}
    for ruta in sorted(base.rglob("*.tscn")):
        if any(parte in IGNORADOS for parte in ruta.relative_to(raiz).parts):
            continue
        escenas[ruta.relative_to(raiz).as_posix()] = ruta.read_text(encoding="utf-8", errors="replace")
    return escenas


def _leer_arbol_git(ref: str) -> tuple[dict[str, str], dict[str, str], dict[str, str]]:
    """Lee `src/*.gd`, `test/*.gd` y `src/*.tscn` directamente desde una revisión de git."""
    listado = _git("ls-tree", "-r", "--name-only", ref, "--", "src", TESTS)
    if listado.returncode != 0:
        print(listado.stderr.strip(), file=sys.stderr)
        sys.exit(2)
    rutas = [
        r.replace("\\", "/")
        for r in listado.stdout.splitlines()
        if r.endswith((".gd", ".tscn")) and not any(p in IGNORADOS for p in Path(r).parts)
    ]
    if not rutas:
        return {}, {}, {}
    consulta = "\n".join(f"{ref}:{r}" for r in rutas) + "\n"
    lote = subprocess.run(
        ["git", "cat-file", "--batch"],
        cwd=RAIZ,
        input=consulta.encode("utf-8"),
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=True,
    )
    buf = lote.stdout
    pos = 0
    src: dict[str, str] = {}
    tests: dict[str, str] = {}
    escenas: dict[str, str] = {}
    for ruta in rutas:
        fin_cab = buf.index(b"\n", pos)
        cabecera = buf[pos:fin_cab].decode("utf-8", errors="replace")
        pos = fin_cab + 1
        partes = cabecera.split()
        if len(partes) < 3 or partes[-1] == "missing":
            continue
        tam = int(partes[2])
        contenido = buf[pos : pos + tam].decode("utf-8", errors="replace")
        pos += tam + 1
        if ruta.endswith(".tscn") and ruta.startswith("src/"):
            escenas[ruta] = contenido
        elif ruta.startswith("src/"):
            src[ruta] = contenido
        elif ruta.startswith(f"{TESTS}/"):
            tests[ruta] = contenido
    return src, tests, escenas


def _leer_src_base(ancestro: str, rutas_tocadas: set[str]) -> dict[str, str]:
    base_src: dict[str, str] = {}
    for ruta in sorted(rutas_tocadas):
        if not (ruta.startswith("src/") and ruta.endswith(".gd")):
            continue
        hecho = _git("show", f"{ancestro}:{ruta}")
        if hecho.returncode == 0:
            base_src[ruta] = hecho.stdout
    return base_src


def _untracked_como_agregadas(src: dict[str, str], tests: dict[str, str]) -> dict[str, set[int]]:
    hecho = _git("ls-files", "--others", "--exclude-standard", "--", "src", TESTS)
    if hecho.returncode != 0:
        return {}
    extra: dict[str, set[int]] = {}
    todos = {**src, **tests}
    for cruda in hecho.stdout.splitlines():
        ruta = cruda.replace("\\", "/")
        if ruta in todos:
            extra[ruta] = set(range(1, len(todos[ruta].splitlines()) + 1))
        elif ruta.endswith(".tscn") and ruta.startswith("src/"):
            extra[ruta] = {1}
    return extra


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
    nombres = _git("diff", "--name-only", rango, "--", "src", TESTS)
    if diff.returncode != 0 or nombres.returncode != 0:
        print((diff.stderr + nombres.stderr).strip(), file=sys.stderr)
        sys.exit(2)

    rutas_tocadas = {r.replace("\\", "/") for r in nombres.stdout.splitlines() if r}
    if args.cabeza:
        src, tests, escenas = _leer_arbol_git(args.cabeza)
        extra: dict[str, set[int]] = {}
    else:
        src = scripts_gd(RAIZ, "src")
        tests = scripts_gd(RAIZ, TESTS)
        escenas = _leer_escenas_disco(RAIZ)
        extra = _untracked_como_agregadas(src, tests)

    src_base = _leer_src_base(ancestro, rutas_tocadas)
    informe = evaluar(diff.stdout, src, tests, escenas, src_base=src_base, extra_agregadas=extra)
    print(formatear_informe(informe))
    if informe.bloqueantes or (args.estricto and informe.alertas):
        sys.exit(1)


if __name__ == "__main__":
    main()
