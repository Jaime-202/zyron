#!/usr/bin/env python3
"""menu-energia: cierra Brave y Spotify y elimina los restos de cualquier programa antes de apagar.

Usa procesos falsos. Un "ps" de prueba limita el menú a ellos: nunca toca los del usuario.
"""
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

MENU = Path(__file__).resolve().parent.parent / "config/includes.chroot_after_packages/usr/local/bin/menu-energia"
NORMAL = "import time; print('listo', flush=True); time.sleep(60)"
TERCO = "import signal, time; signal.signal(15, signal.SIG_IGN); print('listo', flush=True); time.sleep(60)"
# El hilo principal termina solo (SYS_exit) y queda otro con las señales bloqueadas.
RESTO = """
import ctypes, signal, threading, time
signal.pthread_sigmask(signal.SIG_BLOCK, {signal.SIGTERM, signal.SIGHUP})
threading.Thread(target=time.sleep, args=(60,)).start()
print('listo', flush=True)
ctypes.CDLL(None).syscall(60, 0)
"""


@unittest.skipUnless(os.uname().machine == "x86_64" and shutil.which("ps"), "necesita x86_64 y ps")
class PruebasMenuEnergia(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.t = Path(tmp.name)
        self.procesos = []
        self.addCleanup(self.limpiar)

    def limpiar(self):
        for p in self.procesos:
            p.kill()
            p.wait()
            p.stdout.close()

    def guion(self, nombre, texto):
        f = self.t / nombre
        f.write_text("#!/bin/sh\n" + texto)
        f.chmod(0o755)

    def abrir(self, nombre, codigo, *args):
        enlace = self.t / "prog" / nombre
        enlace.parent.mkdir(exist_ok=True)
        if not enlace.exists():
            enlace.symlink_to(sys.executable)
        p = subprocess.Popen([str(enlace), "-c", codigo, *args], stdout=subprocess.PIPE)
        self.procesos.append(p)
        p.stdout.readline()
        return p

    def estado(self, p):
        return subprocess.run(["ps", "-o", "stat=", "-p", str(p.pid)], capture_output=True, text=True).stdout.strip()

    def menu(self, opcion):
        pids = ",".join(str(p.pid) for p in self.procesos)
        self.guion("ps", f"exec {shutil.which('ps')} -o pid=,stat=,comm=,args= -p {pids}\n")
        self.guion("rofi", f"cat >/dev/null; echo '{opcion}'\n")
        for orden in ("systemctl", "hyprctl"):
            self.guion(orden, f"echo {orden} \"$@\" >> {self.t}/ordenes\n")
        inicio = time.monotonic()
        subprocess.run(["sh", str(MENU)], env={**os.environ, "PATH": f"{self.t}:{os.environ['PATH']}"}, check=True)
        return (self.t / "ordenes").read_text().strip(), time.monotonic() - inicio

    def resto(self, nombre):
        p = self.abrir(nombre, RESTO)
        for _ in range(50):
            if self.estado(p).startswith("Z"):
                break
            time.sleep(0.05)
        self.assertRegex(self.estado(p), "^Z.*l")
        p.send_signal(signal.SIGTERM)
        time.sleep(0.2)
        self.assertRegex(self.estado(p), "^Z.*l", "SIGTERM no debería bastar")
        return p

    def test_cierra_y_elimina_restos_antes_de_cada_salida(self):
        for opcion, orden in (("Apagar", "systemctl poweroff"), ("Reiniciar", "systemctl reboot"),
                              ("Cerrar sesión", "hyprctl dispatch hl.dsp.exit()")):
            with self.subTest(opcion):
                (self.t / "ordenes").unlink(missing_ok=True)
                abierto, resto = self.abrir("brave", NORMAL), self.resto("spotify")
                hecha, tardo = self.menu(opcion)
                self.assertEqual(hecha, orden)
                self.assertLess(tardo, 4)
                self.assertEqual(abierto.wait(2), -signal.SIGTERM)
                self.assertEqual(resto.wait(2), -signal.SIGKILL)

    def test_no_toca_hijos_ni_otros_programas(self):
        hijo, otro = self.abrir("brave", NORMAL, "--type=renderer"), self.abrir("kitty", NORMAL)
        self.menu("Apagar")
        self.assertIsNone(hijo.poll())
        self.assertIsNone(otro.poll())

    def test_elimina_restos_de_cualquier_programa(self):
        resto = self.resto("otroprograma")
        self.menu("Apagar")
        self.assertEqual(resto.wait(2), -signal.SIGKILL)

    def test_suspender_no_cierra_nada(self):
        p = self.abrir("brave", NORMAL)
        self.assertEqual(self.menu("Suspender")[0], "systemctl suspend")
        self.assertIsNone(p.poll())

    def test_si_no_se_cierra_apaga_igualmente(self):
        self.abrir("brave", TERCO)
        hecha, tardo = self.menu("Apagar")
        self.assertEqual(hecha, "systemctl poweroff")
        self.assertGreater(tardo, 4.5)
        self.assertLess(tardo, 9)


if __name__ == "__main__":
    unittest.main()
