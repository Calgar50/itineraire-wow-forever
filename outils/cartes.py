"""Fait tests/cartes.lua (géométrie des vraies cartes du jeu) à partir du relevé qu'Itinéraire fait en jeu.

Itinéraire relève les cartes une fois par version du jeu (Geo.RecordMaps : nom, type, parent, trois coins en
coordonnées du monde, niveaux) dans la sauvegarde du COMPTE, ItineraireDB.cartes. Ce relevé ne contient que des
données du jeu (aucune donnée personnelle) ; seul ce qui sert aux tests en est recopié.

La sauvegarde est lue dans un Lua bridé (ni fichiers, ni commandes, ni Python, ni bytecode).

Usage : <python avec lupa> -I outils/cartes.py <...\\WTF\\Account\\<compte>\\SavedVariables\\Itineraire.lua>
"""
import pathlib
import re
import sys

import lupa.lua51 as lupa

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tests" / "cartes.lua"
MAX_SV = 64 * 1024 * 1024

BRIDE = r"""
io, os, package, require, module, dofile, loadfile, load, loadstring, python = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
debug, string.dump = nil, nil
"""


def refuser_attributs(obj, nom, ecriture):
    raise AttributeError("accès refusé")


def lua_str(s):
    s = str(s)
    out = []
    for ch in s:
        o = ord(ch)
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif o < 32 or o == 127:
            out.append("\\%03d" % o)
        else:
            out.append(ch)
    return '"' + "".join(out) + '"'


def num(v):
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        return None
    return v


def fmt(v):
    v = float(v)
    return str(int(v)) if v == int(v) else ("%.2f" % v).rstrip("0").rstrip(".")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    sv = pathlib.Path(sys.argv[1])
    if sv.stat().st_size > MAX_SV:
        sys.exit("sauvegarde trop grosse")
    src = sv.read_bytes()
    if src[:1] == b"\x1b":
        sys.exit("bytecode refusé")
    rt = lupa.LuaRuntime(unpack_returned_tuples=True, register_eval=False, register_builtins=False,
                         attribute_filter=refuser_attributs)
    rt.execute(BRIDE)
    rt.execute(src.decode("utf-8", errors="replace"))
    db = rt.globals().ItineraireDB
    cartes = db and db["cartes"]
    if not cartes or not cartes["maps"]:
        sys.exit("pas de relevé des cartes dans cette sauvegarde (lancer le jeu une fois avec Itinéraire 3.5.0 ou plus)")
    build = str(cartes["build"] or "?")
    if not re.fullmatch(r"[0-9A-Za-z.?]+", build):
        sys.exit(f"version du jeu inattendue : {build!r}")
    lines = [
        "-- Géométrie des vraies cartes de WoW Forever (relevée en jeu par Itinéraire, Geo.RecordMaps ; outils/cartes.py).",
        f"-- Version du jeu {build}, relevé du {cartes['at']}. Données du jeu (World of Warcraft, Blizzard) pour les tests.",
        "-- [carte] = { n = nom, t = type, p = parent, i = continent, a = coin (0,0), c = coin (1,0), b = coin (1,1),",
        "--   lo / hi = niveaux } ; coins en coordonnées du monde (ordre de C_Map.GetWorldPosFromMapPos).",
        f"CARTES_BUILD = {lua_str(build)}",
        "CARTES = {",
    ]
    count = 0
    for key in sorted(int(k) for k in cartes["maps"].keys()):
        e = cartes["maps"][key]
        parts = [f"n = {lua_str(e['n'] or '')}"]
        for f in ("t", "p", "i", "lo", "hi"):
            v = num(e[f])
            if v is not None:
                parts.append(f"{f} = {fmt(v)}")
        for f in ("a", "c", "b"):
            v = e[f]
            if v is not None and num(v[1]) is not None and num(v[2]) is not None:
                parts.append(f"{f} = {{ {fmt(v[1])}, {fmt(v[2])} }}")
        lines.append(f"\t[{key}] = {{ {', '.join(parts)} }},")
        count += 1
    lines.append("}")
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    print(f"tests/cartes.lua : {count} cartes (jeu {build})")


if __name__ == "__main__":
    main()
