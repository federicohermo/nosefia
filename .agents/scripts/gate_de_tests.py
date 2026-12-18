"""El gate de higiene de tests: sin tests de UI, sin tests apagados y sin tests sin aserción.

Lo que decide vive en `lib/tdd.py`; acá está el disco y el código de salida.

Uso:
    python .claude/scripts/gate_de_tests.py
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from lib.consola import configurar  # noqa: E402

configurar()

from lib.archivos import scripts_gd  # noqa: E402
from lib.repo import CAPAS_CON_TEST_OBLIGATORIO, RAIZ, TESTS  # noqa: E402
from lib.tdd import violaciones  # noqa: E402


def main() -> None:
    scripts = scripts_gd(RAIZ, "src")
    tests = scripts_gd(RAIZ, TESTS)
    hallazgos = violaciones(scripts, tests, CAPAS_CON_TEST_OBLIGATORIO, TESTS)

    if not hallazgos:
        print(
            f"tdd: {len(tests)} archivos en `{TESTS}/`. "
            "Ningún test está en `test/ui/`, apagado ni sin aserción."
        )
        sys.exit(0)

    for ruta, problema in hallazgos:
        print(f"{ruta}  {problema}")

    print(
        f"\n{len(hallazgos)} {'hallazgo' if len(hallazgos) == 1 else 'hallazgos'}. "
        "Sólo se escriben tests de funcionalidad y rendimiento; ningún test puede estar apagado, "
        "sin aserción ni bajo `test/ui/`."
    )
    sys.exit(1)


if __name__ == "__main__":
    main()
