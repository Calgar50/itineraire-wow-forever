"""Contrôle d'une mise à jour automatique des données AVANT publication (2e étape de la veille sur GitHub).

La 1re étape (outils/veille.py + tests) tourne sans droit d'écriture et rend ses fichiers ; celle-ci, qui a le droit
de publier, ne lance AUCUN code venu d'ailleurs : elle recopie seulement les fichiers autorisés et les vérifie.

  - seuls ces fichiers peuvent changer : Itineraire/Donnees/*.lua, Itineraire/Itineraire.toc (ligne « ## Version »
    seulement, et la version doit monter), outils/epingles.json, outils/feu-vert.json (feu vert de l'installateur
    pour Questie, après des tests verts), CHANGELOG.md, partage/paquet/_LISEZ-MOI.txt ;
  - les fichiers de données ne contiennent que des tables et des chaînes (aucun mot de code interdit, aucune
    référence à autre chose que ns.ext) ;
  - epingles.json : commits et empreintes au bon format.

Usage : python -I outils/verifier_maj.py <dossier rendu par la 1re étape>
Code de sortie : 0 si tout est bon (fichiers recopiés dans le dépôt), 1 sinon (rien n'est recopié).
"""
import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ALLOWED = [re.compile(p) for p in (r"Itineraire/Donnees/[A-Za-z]+\.lua", r"Itineraire/Itineraire\.toc",
                                    r"outils/epingles\.json", r"outils/feu-vert\.json", r"CHANGELOG\.md",
                                    r"partage/paquet/_LISEZ-MOI\.txt")]
FORBIDDEN = re.compile(r"\b(function|require|loadstring|load|dofile|loadfile|setfenv|getfenv|RunScript|_G|rawset|rawget"
                       r"|pcall|xpcall|setmetatable|getmetatable|CreateFrame|hooksecurefunc|SendChatMessage)\b")
MAX_FILE = 64 * 1024 * 1024


def code_only(text):
    text = re.sub(r"\[(=*)\[.*?\]\1\]", '""', text, flags=re.S)
    text = re.sub(r'"(?:[^"\\\n]|\\.)*"', '""', text)
    text = re.sub(r"'(?:[^'\\\n]|\\.)*'", "''", text)
    text = re.sub(r"--[^\n]*", "", text)
    return text


def version_of(text):
    m = re.search(r"^## Version:\s*([0-9]+)\.([0-9]+)\.([0-9]+)\s*$", text, re.M)
    return tuple(int(x) for x in m.groups()) if m else None


def check(rel, new_bytes):
    text = new_bytes.decode("utf-8")
    if rel.startswith("Itineraire/Donnees/"):
        code = code_only(text)
        bad = sorted(set(FORBIDDEN.findall(code)))
        if bad:
            raise ValueError(f"{rel} : mots de code interdits {bad}")
        others = sorted(set(m for m in re.findall(r"\bns\.(\w+)", code) if m != "ext"))
        if others:
            raise ValueError(f"{rel} : références inattendues {others}")
    elif rel == "Itineraire/Itineraire.toc":
        old = (ROOT / rel).read_text(encoding="utf-8")
        strip = lambda t: [l for l in t.replace("\r\n", "\n").split("\n") if not l.startswith("## Version:")]
        if strip(old) != strip(text):
            raise ValueError("Itineraire.toc : seule la ligne « ## Version » peut changer")
        vo, vn = version_of(old), version_of(text)
        if not (vo and vn and vn > vo):
            raise ValueError(f"Itineraire.toc : la version doit monter ({vo} -> {vn})")
    elif rel == "outils/feu-vert.json":
        data = json.loads(text)
        for key in ("questie", "questiedb"):
            if not re.fullmatch(r"[0-9]+(\.[0-9]+)*", str(data.get(key, ""))):
                raise ValueError(f"feu-vert.json : {key} invalide")
        if set(data) - {"_lisez-moi", "questie", "questiedb", "teste"}:
            raise ValueError("feu-vert.json : clés inattendues")
    elif rel == "outils/epingles.json":
        pins = json.loads(text)
        for repo, e in pins["donnees"].items():
            if not re.fullmatch(r"[A-Za-z0-9_.-]+", repo) or not re.fullmatch(r"[0-9a-f]{40}", e["commit"]):
                raise ValueError(f"epingles.json : {repo} invalide")
            for path, sha in e["fichiers"].items():
                if not re.fullmatch(r"[0-9a-f]{64}", sha) or ".." in path:
                    raise ValueError(f"epingles.json : {repo}/{path} invalide")
        c = pins["camps"]
        if not (isinstance(c["projet"], int) and isinstance(c["fichier"], int) and re.fullmatch(r"[0-9a-f]{64}", c["sha256"])
                and re.fullmatch(r"[0-9]+(\.[0-9]+)*", c["version"])):
            raise ValueError("epingles.json : camps invalide")


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    src = pathlib.Path(sys.argv[1]).resolve()
    staged = []
    for p in sorted(src.rglob("*")):
        if p.is_symlink():
            sys.exit(f"lien symbolique refusé : {p}")
        if not p.is_file():
            continue
        rel = p.relative_to(src).as_posix()
        if rel in ("resume.md", "version.txt"):
            continue
        if not any(a.fullmatch(rel) for a in ALLOWED):
            sys.exit(f"fichier non autorisé dans la mise à jour : {rel}")
        if p.stat().st_size > MAX_FILE:
            sys.exit(f"fichier trop gros : {rel}")
        data = p.read_bytes()
        try:
            check(rel, data)
        except (ValueError, KeyError, UnicodeDecodeError, json.JSONDecodeError) as e:
            sys.exit(f"refusé : {e}")
        staged.append((rel, data))
    data_changed = any(rel.startswith("Itineraire/") or rel == "outils/epingles.json" for rel, _ in staged)
    if data_changed and not any(rel == "Itineraire/Itineraire.toc" for rel, _ in staged):
        sys.exit("refusé : données changées sans nouvelle version")
    if not staged:
        sys.exit("refusé : mise à jour vide")
    for rel, data in staged:
        dest = (ROOT / rel).resolve()
        if ROOT not in dest.parents:
            sys.exit(f"chemin hors du dépôt : {rel}")
        dest.write_bytes(data)
    print(f"{len(staged)} fichier(s) vérifié(s) et recopié(s) : " + ", ".join(rel for rel, _ in staged))


if __name__ == "__main__":
    main()
