#!/usr/bin/env python3
"""Pruebas del lanzador de Brave (usr/local/bin/brave-browser): solo cambia de grafica cuando
una usa nouveau y hay otra. Con un /sys y un Brave falsos.

    python3 -m unittest discover -s pruebas -v
"""
import os
import pathlib
import shutil
import subprocess
import tempfile
import unittest

INCLUDES = pathlib.Path(__file__).resolve().parent.parent / "config" / "includes.chroot_after_packages"
LANZADOR = INCLUDES / "usr/local/bin/brave-browser"
ENTRADAS = INCLUDES / "etc/skel/.local/share/applications"


@unittest.skipUnless(os.name == "posix" and shutil.which("sh"), "necesita sh y enlaces simbólicos")
class Lanzador(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.raiz = pathlib.Path(tmp.name)

    def instalar(self):
        brave = self.raiz / "usr/bin/brave-browser-stable"
        brave.parent.mkdir(parents=True)
        brave.write_text('#!/bin/sh\nprintf "%s\\n" "$@"\n', encoding="utf-8")
        brave.chmod(0o755)

    def grafica(self, nodo, driver):
        destino = self.raiz / "sys/bus/pci/drivers" / driver
        destino.mkdir(parents=True, exist_ok=True)
        d = self.raiz / "sys/class/drm" / nodo / "device"
        d.mkdir(parents=True)
        (d / "driver").symlink_to(destino)

    def abrir(self, *args):
        return subprocess.run(["sh", str(LANZADOR), *args], capture_output=True, text=True,
                              env={**os.environ, "JAIME0_RAIZ": str(self.raiz)})

    def test_con_nouveau_usa_la_otra_grafica(self):
        self.instalar()
        self.grafica("renderD128", "nouveau")
        self.grafica("renderD129", "i915")
        self.assertEqual(self.abrir("--incognito", "https://a.es/?q=a b").stdout.splitlines(),
                         ["--render-node-override=/dev/dri/renderD129", "--incognito", "https://a.es/?q=a b"])

    def test_con_el_controlador_de_nvidia_no_cambia_nada(self):
        self.instalar()
        self.grafica("renderD128", "nvidia")
        self.grafica("renderD129", "i915")
        self.assertEqual(self.abrir("x").stdout.splitlines(), ["x"])

    def test_solo_nouveau_o_sin_graficas_no_cambia_nada(self):
        self.instalar()
        self.assertEqual(self.abrir("x").stdout.splitlines(), ["x"])
        self.grafica("renderD128", "nouveau")
        self.assertEqual(self.abrir("x").stdout.splitlines(), ["x"])

    def test_sin_brave_lo_dice(self):
        r = self.abrir()
        self.assertEqual(r.returncode, 127)
        self.assertIn("no esta instalado", r.stderr)


class Entradas(unittest.TestCase):
    def test_el_menu_usa_el_lanzador(self):
        for nombre in ("brave-browser.desktop", "com.brave.Browser.desktop"):
            texto = (ENTRADAS / nombre).read_text(encoding="utf-8")
            ordenes = [l for l in texto.splitlines() if l.startswith("Exec=")]
            self.assertEqual(len(ordenes), 3, nombre)
            for orden in ordenes:
                self.assertEqual(orden.split()[0], "Exec=/usr/local/bin/brave-browser", nombre)


if __name__ == "__main__":
    unittest.main()
