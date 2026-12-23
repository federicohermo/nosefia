"""Guarda estática de compatibilidad WebGL2 móvil para el proyecto.

    python .github/scripts/verificar_compatibilidad_movil.py

Evita regresiones medidas en teléfonos reales (LG K52 / PowerVR GE8320, Moto G82 / Adreno 619,
Samsung A56 / Xclipse 540):
1. Compresión móvil activada en `export_presets.cfg` y `project.godot` (evita 134 descompresiones
   S3TC/BPTC por CPU en Android).
2. Prohibido ASTC HDR en texturas `.exr`/`.hdr` (las GPUs ASTC-LDR-only aceptan el enum sin error
   y decodifican el lightmap a negro).
"""

import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]


def problemas_estaticos(raiz: Path) -> list[str]:
    problemas: list[str] = []

    presets_path = raiz / "export_presets.cfg"
    if not presets_path.is_file():
        problemas.append("falta `export_presets.cfg`.")
    else:
        presets = presets_path.read_text(encoding="utf-8")
        if "vram_texture_compression/for_mobile=true" not in presets:
            problemas.append(
                "`export_presets.cfg` debe tener `vram_texture_compression/for_mobile=true` "
                "para exportar ETC2 en Android sin descomprimir S3TC por CPU."
            )

    proyecto_path = raiz / "project.godot"
    if not proyecto_path.is_file():
        problemas.append("falta `project.godot`.")
    else:
        proyecto = proyecto_path.read_text(encoding="utf-8")
        if "textures/vram_compression/import_etc2_astc=true" not in proyecto:
            problemas.append(
                "`project.godot` debe tener `textures/vram_compression/import_etc2_astc=true` "
                "para generar variantes ETC2."
            )

    for patron in ("*.exr.import", "*.hdr.import"):
        for archivo in sorted(raiz.rglob(patron)):
            rel = str(archivo.relative_to(raiz)).replace("\\", "/")
            if rel.startswith((".godot/", "export/", "build/", ".claude/", ".agents/")):
                continue
            texto = archivo.read_text(encoding="utf-8", errors="replace")
            if re.search(r"^\s*compress/hdr_compression\s*=\s*[12]\b", texto, re.M):
                problemas.append(
                    f"`{rel}` usa `compress/hdr_compression` VRAM (ASTC HDR): en GPUs móviles "
                    "con solo ASTC LDR (PowerVR GE8320, Adreno 619, Xclipse 540) los lightmaps "
                    "se decodifican a negro. Usar `compress/hdr_compression=0` (RGBE9995)."
                )
            if re.search(r"^\s*path\.astc\s*=", texto, re.M):
                problemas.append(
                    f"`{rel}` todavía referencia `path.astc`: reimportar con "
                    "`compress/hdr_compression=0` para servir RGBE9995 estándar de WebGL2."
                )

    return problemas


def main() -> None:
    raiz = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else RAIZ
    problemas = problemas_estaticos(raiz)
    if not problemas:
        print("compatibilidad móvil estática: ok.")
        sys.exit(0)
    for problema in problemas:
        print(f"- {problema}", file=sys.stderr)
    sys.exit(1)


if __name__ == "__main__":
    main()
