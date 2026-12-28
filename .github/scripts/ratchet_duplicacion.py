"""Ratchet de duplicación sobre el diff de GDScript usando `jscpd`.

Falla únicamente si el diff introduce un clon nuevo en `src/` (6+ líneas, 50+ tokens),
manteniendo congelados los clones preexistentes del repositorio.

Uso desde la raíz del repo o worktree:

    python .github/scripts/ratchet_duplicacion.py [base] [--cabeza REF]
"""

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(RAIZ / ".claude" / "scripts"))

from lib.consola import configurar  # noqa: E402
from lib.evaluacion_diff import parsear_lineas_agregadas  # noqa: E402

configurar()

MIN_LINEAS = 6
MIN_TOKENS = 50


def _normalizar_ruta(ruta: str) -> str:
    norm = ruta.replace("\\", "/").lstrip("./")
    if not norm.startswith("src/"):
        norm = f"src/{norm}"
    return norm


def clones_en_diff(clones: list[dict], agregadas: dict[str, set[int]]) -> list[dict]:
    """Filtra clones reportados por `jscpd` que tocan líneas agregadas en el diff."""
    nuevos: list[dict] = []
    for clon in clones:
        primero = clon.get("firstFile", {})
        segundo = clon.get("secondFile", {})
        r1 = _normalizar_ruta(str(primero.get("name", "")))
        r2 = _normalizar_ruta(str(segundo.get("name", "")))
        i1 = int(primero.get("start", 0))
        f1 = int(primero.get("end", 0))
        i2 = int(segundo.get("start", 0))
        f2 = int(segundo.get("end", 0))
        toca_1 = any(i1 <= ln <= f1 for ln in agregadas.get(r1, set()))
        toca_2 = any(i2 <= ln <= f2 for ln in agregadas.get(r2, set()))
        if toca_1 or toca_2:
            nuevos.append({
                "archivo_a": r1,
                "inicio_a": i1,
                "fin_a": f1,
                "archivo_b": r2,
                "inicio_b": i2,
                "fin_b": f2,
                "lineas": int(clon.get("lines", f1 - i1 + 1)),
                "tokens": int(clon.get("tokens", 0)),
            })
    return nuevos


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


def _ejecutar_jscpd(carpeta_src: Path, carpeta_salida: Path) -> list[dict]:
    npx = shutil.which("npx")
    if npx is None:
        print("No se encontró `npx` en PATH para ejecutar `jscpd`.", file=sys.stderr)
        sys.exit(2)
    comando = [
        npx,
        "--yes",
        "jscpd",
        "--silent",
        "--min-lines",
        str(MIN_LINEAS),
        "--min-tokens",
        str(MIN_TOKENS),
        "--format",
        "gdscript",
        "--reporters",
        "json",
        "--output",
        str(carpeta_salida),
        str(carpeta_src),
    ]
    hecho = subprocess.run(
        comando, cwd=RAIZ, capture_output=True, text=True, encoding="utf-8", errors="replace"
    )
    reporte = carpeta_salida / "jscpd-report.json"
    if hecho.returncode != 0 or not reporte.is_file():
        print(f"Falló `jscpd`: {(hecho.stdout + hecho.stderr).strip()}", file=sys.stderr)
        sys.exit(2)
    datos = json.loads(reporte.read_text(encoding="utf-8"))
    return list(datos.get("duplicates", []))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", nargs="?", default=None)
    parser.add_argument("--cabeza", default=None)
    args = parser.parse_args()

    ref_base = _resolver_base(args.base)
    objetivo = args.cabeza or "HEAD"
    mb = _git("merge-base", ref_base, objetivo)
    if mb.returncode != 0 or not mb.stdout.strip():
        print(f"No se pudo calcular merge-base entre {ref_base} y {objetivo}", file=sys.stderr)
        sys.exit(2)
    ancestro = mb.stdout.strip()

    rango = f"{ancestro}..{args.cabeza}" if args.cabeza else ancestro
    diff = _git("diff", "-U0", rango, "--", "src")
    if diff.returncode != 0:
        print(diff.stderr.strip(), file=sys.stderr)
        sys.exit(2)

    agregadas = parsear_lineas_agregadas(diff.stdout)
    if not agregadas:
        print("Ratchet jscpd: sin cambios en src/, 0 clones nuevos.")
        return

    with tempfile.TemporaryDirectory(prefix="jscpd-nosefia-") as tmp:
        clones = _ejecutar_jscpd(RAIZ / "src", Path(tmp))

    nuevos = clones_en_diff(clones, agregadas)
    if not nuevos:
        print(f"Ratchet jscpd: 0 clones nuevos en el diff ({len(clones)} preexistentes fuera del diff).")
        return

    print(f"Ratchet jscpd: {len(nuevos)} clon(es) nuevo(s) tocando el diff:")
    for c in nuevos:
        print(
            f"  - {c['archivo_a']}:{c['inicio_a']}-{c['fin_a']} <-> "
            f"{c['archivo_b']}:{c['inicio_b']}-{c['fin_b']} "
            f"({c['lineas']} líneas, {c['tokens']} tokens)"
        )
    sys.exit(1)


if __name__ == "__main__":
    main()
