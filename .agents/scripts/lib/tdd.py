"""Higiene de la suite de tests, verificada en vez de pedida.

Sólo se escriben pruebas de **funcionalidad/features** (comportamiento observable por el jugador)
y **rendimiento/optimización**. No hay tests unitarios espejo 1:1 ni tests sobre arte, modelos,
posiciones o UI.

Las reglas que este gate verifica:

1. **Ningún test en `test/ui/`.** La UI no se testea con suites automatizadas.
2. **Ningún test sin una sola aserción** (directa o mediante un helper local `_...()` del mismo
   archivo que sí afirme). Un test que corre y no afirma nada es verde permanente.
3. **Ningún test salteado ni `assert_not_yet_implemented`.** Saltear un test es una decisión que
   se toma borrándolo o arreglándolo, no dejándolo apagado.
4. **Ningún `func test_…` en un archivo que no sea un `*_test.gd`**, ni un `*_test.gd` vacío sin
   funciones `test_…`.

Todo lo de acá es puro: recibe rutas y textos, devuelve hallazgos. Quien camina el disco es
`gate_de_tests.py`.
"""

import re

#: Una función de test de gdUnit4. El prefijo `test_` es la convención del framework.
_FUNCION_DE_TEST = re.compile(r"^func\s+(test_\w*)\s*\(", re.MULTILINE)

#: Cualquier función a nivel de archivo, para saber dónde empieza y termina cada una.
_CUALQUIER_FUNCION = re.compile(r"^func\s+(\w+)\s*\(", re.MULTILINE)

#: Una aserción de gdUnit4: `assert_that`, `assert_int`, `assert_array`, …
#: `assert_not_yet_implemented` queda EXCLUIDA a propósito: declara que el test está apagado.
_ASERCION = re.compile(r"\bassert_(?!not_yet_implemented)\w+\s*\(")

#: Las formas de apagar un test sin borrarlo en gdUnit4 6.2.1.
_APAGADO = re.compile(r"\bassert_not_yet_implemented\b")
_PARAMETRO_DE_SALTEO = re.compile(r"\b_?do_skip\b")
_ANTES_DE_LA_SUITE = re.compile(r"^func\s+before\s*\(", re.MULTILINE)

SUFIJO_DE_TEST = "_test.gd"
CARPETAS_PROHIBIDAS = ("ui",)


def ruta_de_test(ruta_script: str, capas: tuple[str, ...], dir_tests: str) -> str | None:
    """Dónde viviría un test espejo, o `None` si la capa no exige espejo."""
    normalizada = ruta_script.replace("\\", "/")
    for capa in capas:
        if not normalizada.startswith(f"{capa}/"):
            continue
        raiz = capa.split("/", 1)[0]
        resto = normalizada[len(raiz) + 1 :]
        return f"{dir_tests}/{resto[:-3]}{SUFIJO_DE_TEST}"
    return None


def _todas_las_funciones(texto: str) -> list[tuple[str, str]]:
    """Todas las funciones de nivel superior del archivo: `(nombre, cuerpo)`."""
    encontradas = [(m.group(1), m.start()) for m in _CUALQUIER_FUNCION.finditer(texto)]
    resultado = []
    for i, (nombre, inicio) in enumerate(encontradas):
        fin = encontradas[i + 1][1] if i + 1 < len(encontradas) else len(texto)
        resultado.append((nombre, texto[inicio:fin]))
    return resultado


def funciones_de_test(texto: str) -> list[tuple[str, str]]:
    """Las funciones `test_…` de un archivo, con su cuerpo: `(nombre, cuerpo)`."""
    return [(nombre, cuerpo) for nombre, cuerpo in _todas_las_funciones(texto) if nombre.startswith("test_")]


def _helpers_con_asercion(texto: str) -> set[str]:
    """Helpers locales del archivo que contienen aserciones (directa o transitivamente)."""
    cuerpos = {
        nombre: cuerpo
        for nombre, cuerpo in _todas_las_funciones(texto)
        if not nombre.startswith("test_")
    }
    con_asercion = {nombre for nombre, cuerpo in cuerpos.items() if _ASERCION.search(cuerpo)}
    cambio = True
    while cambio:
        cambio = False
        for nombre, cuerpo in cuerpos.items():
            if nombre in con_asercion:
                continue
            if any(re.search(rf"\b{re.escape(h)}\s*\(", cuerpo) for h in con_asercion):
                con_asercion.add(nombre)
                cambio = True
    return con_asercion


def _afirma(cuerpo: str, helpers: set[str]) -> bool:
    if _ASERCION.search(cuerpo):
        return True
    return any(re.search(rf"\b{re.escape(h)}\s*\(", cuerpo) for h in helpers)


def _parametros(cuerpo: str) -> str:
    """El código entre los paréntesis de la firma, sin comentarios ni textos."""
    codigo = []
    profundidad = 0
    i = cuerpo.index("(")
    while i < len(cuerpo):
        caracter = cuerpo[i]
        if caracter == "#":
            fin = cuerpo.find("\n", i)
            i = len(cuerpo) if fin == -1 else fin
            continue
        if caracter in "\"'":
            fin = cuerpo.find(caracter, i + 1)
            i = len(cuerpo) if fin == -1 else fin + 1
            codigo.append(" ")
            continue
        if caracter == "(":
            profundidad += 1
        elif caracter == ")":
            profundidad -= 1
            if profundidad == 0:
                break
        codigo.append(caracter)
        i += 1
    return "".join(codigo)


def _forma_de_apagado(cuerpo: str) -> str | None:
    salteo = _PARAMETRO_DE_SALTEO.search(_parametros(cuerpo))
    if salteo:
        return salteo.group(0)
    apagado = _APAGADO.search(cuerpo)
    return apagado.group(0) if apagado else None


def violaciones(
    scripts: dict[str, str],
    tests: dict[str, str],
    capas: tuple[str, ...],
    dir_tests: str,
) -> list[tuple[str, str]]:
    """Los hallazgos, como `(archivo, qué está mal)`.

    `scripts` son los `.gd` de `src/` y `tests` los de `test/`, los dos como `ruta` → texto.
    """
    hallazgos: list[tuple[str, str]] = []

    for ruta in sorted(scripts):
        destino = ruta_de_test(ruta, capas, dir_tests)
        if destino is None or destino in tests:
            continue
        hallazgos.append(
            (ruta, f"no tiene test: falta `{destino}`.")
        )

    for ruta in sorted(tests):
        texto = tests[ruta]
        normalizada = ruta.replace("\\", "/")

        for prohibida in CARPETAS_PROHIBIDAS:
            prefijo = f"{dir_tests}/{prohibida}/"
            if normalizada.startswith(prefijo):
                hallazgos.append(
                    (
                        ruta,
                        f"no se permiten tests en `{prefijo}`: sólo se testean funcionalidad y "
                        "rendimiento, nunca UI ni arte.",
                    )
                )
                break
        else:
            funciones = funciones_de_test(texto)

            if funciones and not normalizada.endswith(SUFIJO_DE_TEST):
                hallazgos.append(
                    (
                        ruta,
                        f"tiene {len(funciones)} `func test_…` y no se llama `*{SUFIJO_DE_TEST}`: "
                        "el archivo no se descubre como suite y esos tests no corren.",
                    )
                )
                continue

            if not normalizada.endswith(SUFIJO_DE_TEST):
                continue

            if not funciones:
                hallazgos.append((ruta, "es un `*_test.gd` sin una sola `func test_…`."))
                continue

            antes = _ANTES_DE_LA_SUITE.search(texto)
            salteo = antes and _PARAMETRO_DE_SALTEO.search(_parametros(texto[antes.start() :]))
            if salteo:
                hallazgos.append(
                    (
                        ruta,
                        f"la suite está apagada (`{salteo.group(0)}` en `before`): ninguno de sus "
                        "tests corre. Arreglala o borrala.",
                    )
                )

            helpers = _helpers_con_asercion(texto)
            for nombre, cuerpo in funciones:
                apagado = _forma_de_apagado(cuerpo)
                if apagado:
                    hallazgos.append(
                        (
                            ruta,
                            f"`{nombre}` está apagado (`{apagado}`): un test que no puede "
                            "fallar es verde permanente. Arreglalo o borralo.",
                        )
                    )
                elif not _afirma(cuerpo, helpers):
                    hallazgos.append(
                        (ruta, f"`{nombre}` no tiene una sola aserción: no puede fallar nunca.")
                    )

    return hallazgos
