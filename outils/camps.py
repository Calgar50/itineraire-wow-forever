"""Importe les camps de farm de Forever Routes dans Itineraire/Donnees/Camps.lua (version épinglée, SHA-256 vérifié).

  Camps.lua   camps de monstres par niveau (où farmer quand les quêtes manquent), donjons de montée,
              réapparition / pièces / butins des monstres de ces camps, valeur des objets chez le marchand
              -> Forever Routes 0.4.4 (Joe Brenan, GPL-3.0-or-later), fichiers Guides/Grind.lua et Guides/Farm.lua ;
                 butins, pièces et réapparitions tirés de VMaNGOS (GPL-2.0-or-later).

Les tables gardent leur forme d'origine, rangées dans ns.ext.CAMPS (pas de collision avec le code d'Itinéraire).
Licences et mentions : LICENSE (GPL v3) et THIRD_PARTY.md.

Usage : python -I outils/camps.py               (télécharge, vérifie, écrit)
        python -I outils/camps.py --empreinte   (affiche le SHA-256 du fichier épinglé, sans rien écrire)
        python -I outils/camps.py --sortie=F    (écrit dans F au lieu de Donnees/Camps.lua)
"""
import hashlib
import io
import json
import pathlib
import re
import sys
import urllib.request
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "Itineraire" / "Donnees" / "Camps.lua"

# Forever Routes sur CurseForge : fichier épinglé et son empreinte dans outils/epingles.json (tenu à jour par
# outils/veille.py).
_PIN = json.loads((pathlib.Path(__file__).resolve().parent / "epingles.json").read_text(encoding="utf-8"))["camps"]
PROJECT, FILE_ID, VERSION, SHA256 = int(_PIN["projet"]), int(_PIN["fichier"]), str(_PIN["version"]), str(_PIN["sha256"])
if not re.fullmatch(r"[0-9a-f]{64}", SHA256) or not re.fullmatch(r"[0-9][0-9.]*", VERSION):
    sys.exit("epingles.json : empreinte ou version invalide pour les camps")
URL = f"https://www.curseforge.com/api/v1/mods/{PROJECT}/files/{FILE_ID}/download"
PARTS = ["ForeverRoutes/Guides/Grind.lua", "ForeverRoutes/Guides/Farm.lua"]
HEAD = "local D = ForeverRoutes.data\n"
TAILLE_MAX = 32 * 1024 * 1024

# Rien d'exécutable dans des fichiers de données : seulement des tables et des chaînes.
FORBIDDEN = re.compile(r"\b(function|require|loadstring|load|setfenv|getfenv|RunScript|_G|rawset|rawget|pcall)\b")


def code_only(text):
    """Le texte sans les commentaires ni le contenu des chaînes (pour la vérification de sécurité)."""
    text = re.sub(r"\[(=*)\[.*?\]\1\]", '""', text, flags=re.S)
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"', '""', text)
    text = re.sub(r"'(?:[^'\\\n]|\\.)*'", "''", text)
    text = re.sub(r"--[^\n]*", "", text)
    return text


def fetch():
    req = urllib.request.Request(URL, headers={"User-Agent": "Mozilla/5.0 (Itineraire-outils)"})
    with urllib.request.urlopen(req, timeout=120) as r:
        if r.status != 200:
            sys.exit(f"{URL} : HTTP {r.status}")
        data = r.read(TAILLE_MAX + 1)
    if len(data) > TAILLE_MAX:
        sys.exit("archive trop grosse")
    return data


def body(text, name):
    text = text.replace("\r\n", "\n")
    if text.count(HEAD) != 1:
        sys.exit(f"{name} : en-tête « {HEAD.strip()} » introuvable (ou plusieurs)")
    text = text.replace(HEAD, "", 1)
    code = code_only(text)
    bad = FORBIDDEN.findall(code)
    if bad:
        sys.exit(f"{name} : mots interdits dans un fichier de données : {sorted(set(bad))}")
    others = set(re.findall(r"\b([A-Za-z_]\w*)\s*\.", code)) - {"D"}
    if others:
        sys.exit(f"{name} : références inattendues {sorted(others)}")
    assigns = re.findall(r"^D\.(\w+)\s*=", code, flags=re.M)
    if not assigns:
        sys.exit(f"{name} : aucune table D.xxx")
    return text, assigns


def main():
    raw = fetch()
    digest = hashlib.sha256(raw).hexdigest()
    if "--empreinte" in sys.argv:
        print(f"Forever Routes {VERSION} (fichier {FILE_ID}) : {digest}")
        return
    if digest != SHA256:
        sys.exit(f"SHA-256 {digest} différent de l'empreinte épinglée {SHA256}")
    zf = zipfile.ZipFile(io.BytesIO(raw))
    chunks, tables = [], []
    for part in PARTS:
        info = zf.getinfo(part)
        if info.file_size > TAILLE_MAX:
            sys.exit(f"{part} : trop gros")
        text, assigns = body(zf.read(part).decode("utf-8"), part)
        chunks.append(text.strip() + "\n")
        tables += assigns
    banner = (
        f"-- Itinéraire : données reprises de Forever Routes {VERSION} (Joe Brenan,\n"
        f"-- https://www.curseforge.com/wow/addons/forever-quest-routes, fichier CurseForge {FILE_ID} : {', '.join(p.split('/', 1)[1] for p in PARTS)}).\n"
        f"-- Licence : GPL-3.0-or-later ; butins, pièces et réapparitions tirés de VMaNGOS (GPL-2.0-or-later). Voir LICENCE.txt et TIERS.txt.\n"
        f"-- Fichier produit par outils/camps.py : ne pas modifier à la main.\n"
        f"local _, ns = ...\n"
        f"ns.ext = ns.ext or {{}}\n"
        f"local D = {{}}\n"
        f"ns.ext.CAMPS = D\n"
        f"ns.ext.SOURCES = ns.ext.SOURCES or {{}}\n"
        f"ns.ext.SOURCES[\"Forever Routes\"] = \"{VERSION}\"\n"
    )
    out = next((pathlib.Path(a.split("=", 1)[1]) for a in sys.argv[1:] if a.startswith("--sortie=")), OUT)
    out.write_text(banner + "\n".join(chunks), encoding="utf-8", newline="\n")
    print(f"Donnees/Camps.lua  <- Forever Routes {VERSION} ({len(raw)} octets, tables : {', '.join(tables)})")


if __name__ == "__main__":
    main()
