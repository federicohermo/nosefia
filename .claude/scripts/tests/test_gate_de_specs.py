"""Los tests del gate de specs: integridad de IDs y citas rotas entre AC y BR."""

import tempfile
import unittest
from pathlib import Path

from gate_de_specs import problemas_de_los_ids
from lib.specs import Spec


class LosIds(unittest.TestCase):
    def _leible(self, spec_armado: Spec, texto: str) -> Spec:
        spec_armado.ruta.parent.mkdir(parents=True, exist_ok=True)
        spec_armado.ruta.write_text(texto, encoding="utf-8")
        return spec_armado

    def test_dos_capacidades_con_el_mismo_codigo(self):
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp)
            texto = "---\nschema_version: 1\ncapability_id: CAP-DEM\nstatus: draft\n---\n"
            uno = Spec(base / "uno" / "uno.md")
            uno.codigo, uno.estado, uno.criterios = "DEM", "draft", {"AC-DEM-001": []}
            otro = Spec(base / "otro" / "otro.md")
            otro.codigo, otro.estado, otro.criterios = "DEM", "draft", {"AC-DEM-002": []}
            for s in (uno, otro):
                self._leible(s, texto)
            hallazgos = problemas_de_los_ids([uno, otro])
            self.assertTrue(any("ya es de" in h for h in hallazgos))

    def test_un_criterio_que_verifica_una_regla_inexistente(self):
        with tempfile.TemporaryDirectory() as tmp:
            uno = Spec(Path(tmp) / "uno" / "uno.md")
            uno.codigo, uno.estado = "DEM", "draft"
            uno.reglas = ["BR-DEM-001"]
            uno.criterios = {"AC-DEM-001": ["BR-DEM-009"]}
            self._leible(uno, "---\nschema_version: 1\ncapability_id: CAP-DEM\nstatus: draft\n---\n")
            hallazgos = problemas_de_los_ids([uno])
            self.assertTrue(any("BR-DEM-009" in h and "no declara" in h for h in hallazgos))

    def test_un_criterio_que_no_nombra_ninguna_regla(self):
        with tempfile.TemporaryDirectory() as tmp:
            uno = Spec(Path(tmp) / "uno" / "uno.md")
            uno.codigo, uno.estado, uno.reglas = "DEM", "draft", ["BR-DEM-001"]
            uno.criterios = {"AC-DEM-001": []}
            self._leible(uno, "---\nschema_version: 1\ncapability_id: CAP-DEM\nstatus: draft\n---\n")
            hallazgos = problemas_de_los_ids([uno])
            self.assertTrue(any("no nombra qué regla" in h for h in hallazgos))


if __name__ == "__main__":
    unittest.main()
