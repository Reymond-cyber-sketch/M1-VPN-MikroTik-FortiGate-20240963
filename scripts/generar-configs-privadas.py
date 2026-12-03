#!/usr/bin/env python3
"""Genera copias locales de las configuraciones con una PSK ingresada por teclado."""

from getpass import getpass
from pathlib import Path
import os
import tempfile


def quoted(value, routeros=False):
    result = value.replace("\\", "\\\\").replace('"', '\\"')
    if routeros:
        result = result.replace("$", "\\$")
    return '"' + result + '"'


def save_private(path, text):
    descriptor, temporary = tempfile.mkstemp(dir=path.parent, prefix=".m1-")
    try:
        with os.fdopen(descriptor, "w", encoding="utf-8", newline="\n") as file:
            file.write(text)
        os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


def main():
    root = Path(__file__).resolve().parents[1]
    router = (root / "configuraciones/R-SUC-20240963.rsc").read_text(encoding="utf-8")
    fortigate = (root / "configuraciones/FGT-20240963.conf").read_text(encoding="utf-8")
    router_marker = "/ip ipsec identity\nadd peer=M1-FGT\n"
    fortigate_marker = 'config vpn ipsec phase1-interface\n    edit "VPN-TO-WEB"\n'
    if router.count(router_marker) != 1 or fortigate.count(fortigate_marker) != 1:
        raise SystemExit("No se encontraron las entradas únicas esperadas de la VPN.")

    psk = getpass("PSK que compartirán ambos extremos: ")
    if not psk or any(ord(char) < 32 or ord(char) == 127 for char in psk):
        raise SystemExit("La PSK no puede estar vacía ni contener caracteres de control.")

    router = router.replace(
        router_marker, "/ip ipsec identity\nadd peer=M1-FGT secret=" + quoted(psk, True) + "\n"
    )
    fortigate = fortigate.replace(
        fortigate_marker, fortigate_marker + "        set psksecret " + quoted(psk) + "\n"
    )
    destination = root / "privado"
    destination.mkdir(mode=0o700, exist_ok=True)
    os.chmod(destination, 0o700)
    for name, contents in [("R-SUC-20240963.rsc", router), ("FGT-20240963.conf", fortigate)]:
        output = destination / name
        save_private(output, contents)
        print(output)
    print("Copias locales generadas. La carpeta privado/ está excluida del repositorio.")


if __name__ == "__main__":
    main()
