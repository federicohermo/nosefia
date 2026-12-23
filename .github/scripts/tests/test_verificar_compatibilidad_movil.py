"""Tests de la guarda estática de compatibilidad WebGL2 móvil."""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from verificar_compatibilidad_movil import problemas_estaticos  # noqa: E402


class CompatibilidadMovilTest(unittest.TestCase):
    def _base_valida(self, raiz: Path) -> None:
        (raiz / "export_presets.cfg").write_text(
            "vram_texture_compression/for_desktop=true\n"
            "vram_texture_compression/for_mobile=true\n",
            encoding="utf-8",
        )
        (raiz / "project.godot").write_text(
            "[rendering]\ntextures/vram_compression/import_etc2_astc=true\n",
            encoding="utf-8",
        )
        (raiz / "almacen.exr.import").write_text(
            'path="res://.godot/imported/almacen.ctexarray"\ncompress/hdr_compression=0\n',
            encoding="utf-8",
        )

    def test_configuracion_valida_no_reporta_problemas(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            self._base_valida(raiz)
            self.assertEqual(problemas_estaticos(raiz), [])

    def test_detecta_astc_hdr_en_lightmap(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            self._base_valida(raiz)
            (raiz / "almacen.exr.import").write_text(
                'path.astc="res://.godot/imported/almacen.astc.ctexarray"\n'
                "compress/hdr_compression=1\n",
                encoding="utf-8",
            )
            problemas = problemas_estaticos(raiz)
            self.assertEqual(len(problemas), 2)
            self.assertTrue(any("ASTC HDR" in p for p in problemas))
            self.assertTrue(any("path.astc" in p for p in problemas))

    def test_detecta_for_mobile_apagado(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            raiz = Path(tmp)
            self._base_valida(raiz)
            (raiz / "export_presets.cfg").write_text(
                "vram_texture_compression/for_mobile=false\n",
                encoding="utf-8",
            )
            problemas = problemas_estaticos(raiz)
            self.assertTrue(any("for_mobile=true" in p for p in problemas))


if __name__ == "__main__":
    unittest.main()
