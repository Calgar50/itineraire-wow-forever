"""Importe les données d'autres addons WoW Forever dans Itineraire/Donnees/ (versions épinglées, SHA-256 vérifié).

  Butins.lua        butins des donjons et raids (boss -> objets)    Dropdon (MIT), tiré d'All The Things (MIT)
  Objets.lua        nom / qualité / niveaux de secours des objets   Dropdon (MIT), tiré d'All The Things (MIT)
  Entrees.lua       entrées des donjons vérifiées en jeu            DonData (MIT)
  Recettes.lua      recettes de métiers (résultat, compétence)      Guildon Crafts (GPL v3 : CMaNGOS, ForeverDB, ATT)
  PNJ.lua           vendeurs, entraîneurs, rares + positions        Finddon (GPL v3 : CMaNGOS, ForeverDB, ATT)
  Marchandises.lua  ce que vendent les vendeurs                     Finddon (GPL v3 : CMaNGOS, ForeverDB)

Les tables gardent leur forme d'origine, rangées dans ns.ext (pas de collision avec le code d'Itinéraire).
Licences et mentions : LICENSE (GPL v3) et THIRD_PARTY.md.

Usage : python -I outils/donnees.py            (télécharge, vérifie, écrit)
        python -I outils/donnees.py --empreintes (affiche les SHA-256 des versions épinglées, sans rien écrire)
Versions épinglées : outils/epingles.json (tenu à jour par outils/veille.py).
"""
import hashlib
import json
import pathlib
import re
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "Itineraire" / "Donnees"
BASE = "https://raw.githubusercontent.com/WoW-Forever-Addons"

# dépôt, fichier, sortie, renommages, licence ; le commit et l'empreinte SHA-256 de chaque fichier sont dans
# outils/epingles.json (tenu à jour par outils/veille.py).
SOURCES = [
    ("dropdon", "Data/Drops.lua", "Butins.lua", {"DROPS": "BUTINS"}, "MIT (DonCoohd) ; données d'All The Things (MIT)"),
    ("dropdon", "Data/Names.lua", "Objets.lua", {"ITEM_FALLBACK": "OBJETS"}, "MIT (DonCoohd) ; données d'All The Things (MIT)"),
    ("dondata", "Data/Dungeon_Entrances.lua", "Entrees.lua", {"DUNGEON_ENTRANCES": "ENTREES"}, "MIT (DonCoohd)"),
    ("guildon-crafts", "Data/Recipes.lua", "Recettes.lua", {"RECIPES": "RECETTES"},
     "GPL v3 (CMaNGOS classic-db, ForeverDB.net) ; All The Things (MIT)"),
    ("finddon", "Data/NPCs.lua", "PNJ.lua", {"NPC_COUNT": "PNJ_NB", "NPC_DATA": "PNJ"},
     "GPL v3 (CMaNGOS classic-db, ForeverDB.net) ; All The Things (MIT)"),
    ("finddon", "Data/Goods.lua", "Marchandises.lua", {"GOODS_COUNT": "MARCHANDISES_NB", "GOODS_DATA": "MARCHANDISES"},
     "GPL v3 (CMaNGOS classic-db, ForeverDB.net)"),
]
EPINGLES = pathlib.Path(__file__).resolve().parent / "epingles.json"


def pins():
    """Liste (dépôt, commit, fichier, sortie, renommages, licence, sha256 attendu) d'après epingles.json."""
    data = json.loads(EPINGLES.read_text(encoding="utf-8"))["donnees"]
    out = []
    for repo, path, name, renames, licence in SOURCES:
        entry = data[repo]
        out.append((repo, entry["commit"], path, name, renames, licence, entry["fichiers"][path]))
    return out

# Rien d'exécutable dans des fichiers de données : seulement des tables et des chaînes.
FORBIDDEN = re.compile(r"\b(function|require|loadstring|load|setfenv|getfenv|RunScript|_G|rawset|rawget|pcall)\b")


def fetch(repo, sha, path):
    url = f"{BASE}/{repo}/{sha}/{path}"
    if not re.fullmatch(r"[0-9a-f]{40}", sha):
        sys.exit(f"Commit invalide : {sha}")
    req = urllib.request.Request(url, headers={"User-Agent": "Itineraire-outils"})
    with urllib.request.urlopen(req, timeout=60) as r:
        if r.status != 200:
            sys.exit(f"{url} : HTTP {r.status}")
        return r.read()


def code_only(text):
    """Le texte sans les commentaires ni le contenu des chaînes (pour la vérification de sécurité)."""
    text = re.sub(r"\[(=*)\[.*?\]\1\]", '""', text, flags=re.S)  # chaînes longues [==[ ... ]==]
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"', '""', text)
    text = re.sub(r"'(?:[^'\\\n]|\\.)*'", "''", text)
    text = re.sub(r"--[^\n]*", "", text)
    return text


def convert(raw, repo, sha, path, renames, licence):
    text = raw.decode("utf-8").replace("\r\n", "\n")
    head = "local _, ns = ...\n"
    if not text.count(head) == 1:
        sys.exit(f"{repo}/{path} : en-tête « local _, ns = ... » introuvable")
    for old, new in renames.items():
        n = len(re.findall(rf"\bns\.{old}\b", text))
        if n != 1:
            sys.exit(f"{repo}/{path} : ns.{old} trouvé {n} fois (attendu : 1)")
        text = re.sub(rf"\bns\.{old}\b", f"ns.ext.{new}", text)
    code = code_only(text)
    others = [m for m in re.findall(r"\bns\.(\w+)", code) if m != "ext"]
    if others:
        sys.exit(f"{repo}/{path} : références inattendues {sorted(set(others))}")
    bad = FORBIDDEN.findall(code)
    if bad:
        sys.exit(f"{repo}/{path} : mots interdits dans un fichier de données : {sorted(set(bad))}")
    banner = (
        f"-- Itinéraire : données reprises de {repo} (https://github.com/WoW-Forever-Addons/{repo}, fichier {path},\n"
        f"-- commit {sha}). Licence : {licence}. Voir LICENCE.txt et TIERS.txt.\n"
        f"-- Fichier produit par outils/donnees.py : ne pas modifier à la main.\n"
    )
    # (pour /iti controle : d'où vient ce fichier)
    source = f'ns.ext.SOURCES = ns.ext.SOURCES or {{}}\nns.ext.SOURCES["{repo}/{path}"] = "{sha[:7]}"\n'
    return banner + text.replace(head, head + "ns.ext = ns.ext or {}\n" + source, 1)


def main():
    show = "--empreintes" in sys.argv
    OUT.mkdir(parents=True, exist_ok=True)
    for repo, sha, path, out, renames, licence, expected in pins():
        raw = fetch(repo, sha, path)
        digest = hashlib.sha256(raw).hexdigest()
        if show:
            print(f"{repo}/{path}  {digest}")
            continue
        if digest != expected:
            sys.exit(f"{repo}/{path} : SHA-256 {digest} différent de l'empreinte épinglée {expected or '(aucune)'}")
        (OUT / out).write_text(convert(raw, repo, sha, path, renames, licence), encoding="utf-8", newline="\n")
        print(f"Donnees/{out}  <- {repo}/{path}  ({len(raw)} octets)")


if __name__ == "__main__":
    main()
