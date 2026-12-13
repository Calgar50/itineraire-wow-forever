"""Veille des données reprises par Itinéraire : regarde chaque source, met à jour ce qui a vraiment changé.

  Questie (GitHub, dernière version publiée)  -> Donnees/Politique.lua          (outils/politique_questie.py)
  Dropdon, DonData, Guildon Crafts, Finddon   -> Donnees/Butins, Objets, Entrees,
                                                 Recettes, PNJ, Marchandises    (outils/donnees.py)
  Forever Routes (CurseForge)                 -> Donnees/Camps.lua             (outils/camps.py)

Une nouvelle version d'une source ne compte que si le CONTENU repris change (une source republiée à l'identique ne
déclenche rien). Tout ce qui arrive est vérifié : empreintes SHA-256 (GitHub les publie pour Questie), tailles
bornées, archives sans chemin piégé, fichiers de données sans code (contrôle des outils d'import), et vraisemblance
après coup (pas de liste qui fond de plus de 30 %).

Sans option : dit seulement ce qui a changé (rien n'est écrit).
--appliquer        met à jour outils/epingles.json, régénère les fichiers concernés, monte la version d'Itinéraire
                   (x.y.z -> x.y.z+1) et note la mise à jour (CHANGELOG, _LISEZ-MOI) ; écrit le résumé.
--questie=DOSSIER  où décompresser Questie et QuestieDB (sert aussi aux tests sur la vraie base) ; téléchargés
                   seulement si Questie a changé ou s'il y a autre chose à tester.
--questie-toujours avec --questie : décompresse Questie et QuestieDB même sans changement (essai des tests).
--shortest-path=DOSSIER  y met Data/Zones.lua de la dernière version de Shortest Path (tests sur les vraies cartes).
--resume=FICHIER   résumé en Markdown (notes de version).
Si GITHUB_OUTPUT est défini : change=true|false et version=… y sont écrits (GitHub Actions), et alerte=politique
quand les listes de la nouvelle Questie n'ont pas pu être reprises (les anciennes sont gardées, le reste continue,
le workflow ouvre un ticket).
Code de sortie : 0 (rien à faire, ou fait), 1 (erreur : ne rien publier).

Usage : <python avec lupa> -I outils/veille.py [--appliquer] [--questie=DOSSIER] [--resume=FICHIER]
"""
import datetime
import hashlib
import io
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUTILS = ROOT / "outils"
DONNEES = ROOT / "Itineraire" / "Donnees"
EPINGLES = OUTILS / "epingles.json"
TOC = ROOT / "Itineraire" / "Itineraire.toc"
CHANGELOG = ROOT / "CHANGELOG.md"
LISEZ_MOI = ROOT / "partage" / "paquet" / "_LISEZ-MOI.txt"
UA = "Itineraire-veille (+https://github.com/Calgar50/itineraire-wow-forever)"
MAX_SMALL = 64 * 1024 * 1024
MAX_QUESTIE = 400 * 1024 * 1024
MIN_KEEP = 0.7  # une liste ne doit pas fondre de plus de 30 % d'un coup

REPO_RE = re.compile(r"[A-Za-z0-9_.-]+")
SHA1_RE = re.compile(r"[0-9a-f]{40}")


def log(msg):
    print(msg, flush=True)


def get(url, limit=MAX_SMALL, api=False):
    headers = {"User-Agent": UA}
    token = os.environ.get("GITHUB_TOKEN")
    if api and token and url.startswith("https://api.github.com/"):
        headers["Authorization"] = "Bearer " + token  # (jamais affiché)
        headers["Accept"] = "application/vnd.github+json"
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=180) as r:
        if r.status != 200:
            raise RuntimeError(f"{url} : HTTP {r.status}")
        data = r.read(limit + 1)
    if len(data) > limit:
        raise RuntimeError(f"{url} : réponse trop grosse")
    return data


def get_json(url, api=True):
    return json.loads(get(url, 8 * 1024 * 1024, api=api).decode("utf-8"))


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def read_pins():
    return json.loads(EPINGLES.read_text(encoding="utf-8"))


def write_pins(pins):
    EPINGLES.write_text(json.dumps(pins, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")


def run_tool(*args):
    """Lance un outil d'import d'Itinéraire avec le même Python (liste d'arguments, jamais de shell)."""
    cmd = [sys.executable, "-I", *[str(a) for a in args]]
    res = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
    out = (res.stdout or "") + (res.stderr or "")
    if res.returncode != 0:
        raise RuntimeError(f"{' '.join(str(a) for a in args)} : échec\n{out.strip()}")
    return out.strip()


# -----------------------------------------------------------------------------------------------------------------
# Sources
# -----------------------------------------------------------------------------------------------------------------
def check_donnees(pins):
    """Dépôts de DonCoohd : nouveau commit ET contenu différent d'un fichier repris -> nouvelles épingles."""
    changes = {}
    for repo, entry in pins["donnees"].items():
        if not REPO_RE.fullmatch(repo):
            raise RuntimeError(f"nom de dépôt invalide : {repo}")
        head = get_json(f"https://api.github.com/repos/WoW-Forever-Addons/{repo}/commits/HEAD")
        sha = head.get("sha", "")
        if not SHA1_RE.fullmatch(sha):
            raise RuntimeError(f"{repo} : commit illisible")
        if sha == entry["commit"]:
            log(f"  {repo} : à jour ({sha[:7]})")
            continue
        files, differ = {}, []
        for path, old in entry["fichiers"].items():
            data = get(f"https://raw.githubusercontent.com/WoW-Forever-Addons/{repo}/{sha}/{path}")
            files[path] = sha256(data)
            if files[path] != old:
                differ.append(path)
        if differ:
            when = head.get("commit", {}).get("committer", {}).get("date", "")[:10]
            changes[repo] = {"commit": sha, "fichiers": files, "quoi": differ, "date": when}
            log(f"  {repo} : {sha[:7]} du {when} -> changé : {', '.join(differ)}")
        else:
            log(f"  {repo} : nouveau commit {sha[:7]}, fichiers repris identiques (rien à faire)")
    return changes


def check_camps(pins, workdir):
    """Forever Routes : fichier CurseForge plus récent dont les camps ou butins changent -> nouvelle épingle."""
    pin = pins["camps"]
    listing = get_json(f"https://www.curseforge.com/api/v1/mods/{int(pin['projet'])}/files?pageIndex=0&pageSize=5"
                       "&sort=dateCreated&sortDescending=true&removeAlphas=true", api=False)
    files = [f for f in listing.get("data", []) if isinstance(f.get("id"), int)]
    if not files:
        raise RuntimeError("Forever Routes : liste des fichiers vide")
    new = max(files, key=lambda f: f["id"])
    if new["id"] <= int(pin["fichier"]):
        log(f"  Forever Routes : à jour ({pin['version']})")
        return None
    m = re.fullmatch(r"ForeverRoutes-([0-9]+(?:\.[0-9]+)*)\.zip", str(new.get("fileName", "")))
    if not m:
        raise RuntimeError(f"Forever Routes : nom de fichier inattendu {new.get('fileName')!r}")
    data = get(f"https://www.curseforge.com/api/v1/mods/{int(pin['projet'])}/files/{new['id']}/download")
    candidate = {"projet": pin["projet"], "fichier": new["id"], "version": m.group(1), "sha256": sha256(data)}
    # Le contenu repris change-t-il ? (Camps.lua régénéré à part, comparé sans son en-tête)
    trial = dict(pins, camps=candidate)
    tmp_pins = workdir / "epingles.json"
    tmp_pins.write_text(json.dumps(trial), encoding="utf-8")
    out = workdir / "Camps.lua"
    backup = EPINGLES.read_bytes()
    try:
        EPINGLES.write_bytes(tmp_pins.read_bytes())
        run_tool(OUTILS / "camps.py", f"--sortie={out}")
    finally:
        EPINGLES.write_bytes(backup)
    if body(out.read_text(encoding="utf-8"), "-- Generated by") == body((DONNEES / "Camps.lua").read_text(encoding="utf-8"),
                                                                       "-- Generated by"):
        log(f"  Forever Routes : {candidate['version']} publié, camps et butins identiques (rien à faire)")
        return None
    log(f"  Forever Routes : {pin['version']} -> {candidate['version']} (camps ou butins changés)")
    candidate["_date"] = str(new.get("dateCreated", ""))[:10]
    return candidate


def body(text, marker):
    i = text.find(marker)
    return text[i:] if i >= 0 else text


def politique_version():
    m = re.search(r"reprises de Questie ([0-9.]+)", (DONNEES / "Politique.lua").read_text(encoding="utf-8"))
    return m.group(1) if m else None


def questie_release():
    rel = get_json("https://api.github.com/repos/Questie/Questie/releases/latest")
    m = re.fullmatch(r"bundle/v([0-9]+(?:\.[0-9]+)*)\+v([0-9]+(?:\.[0-9]+)*)", str(rel.get("tag_name", "")))
    if not m:
        raise RuntimeError(f"Questie : étiquette inattendue {rel.get('tag_name')!r}")
    asset = next((a for a in rel.get("assets", []) if re.fullmatch(r"Questie-v[0-9.]+\+v[0-9.]+\.zip", a.get("name", ""))),
                 None)
    if not asset or not str(asset.get("digest", "")).startswith("sha256:"):
        raise RuntimeError("Questie : archive ou empreinte absente")
    return m.group(1), m.group(2), asset


def extract_questie(asset, dest):
    """Questie et QuestieDB seulement, dans `dest` (vidé d'abord), empreinte et chemins vérifiés."""
    data = get(asset["browser_download_url"], MAX_QUESTIE)
    if "sha256:" + sha256(data) != asset["digest"]:
        raise RuntimeError("Questie : empreinte SHA-256 différente de celle publiée par GitHub")
    dest = pathlib.Path(dest).resolve()
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        total = 0
        for info in z.infolist():
            name = info.filename
            top = name.split("/", 1)[0]
            if top not in ("Questie", "QuestieDB"):
                continue
            target = (dest / name).resolve()
            if dest not in target.parents and target != dest:
                raise RuntimeError(f"Questie : chemin piégé dans l'archive : {name}")
            total += info.file_size
            if total > 2 * MAX_QUESTIE:
                raise RuntimeError("Questie : archive trop grosse une fois décompressée")
            if name.endswith("/"):
                target.mkdir(parents=True, exist_ok=True)
            else:
                target.parent.mkdir(parents=True, exist_ok=True)
                with z.open(info) as src, open(target, "wb") as out:
                    shutil.copyfileobj(src, out)
    return dest / "Questie", dest / "QuestieDB"


def extract_shortest_path(dest):
    """Shortest Path Forever (dernière version publiée) : seulement Data/Zones.lua (rectangles des zones, pour les
    tests sur les vraies cartes : tests/cartes_reelles.lua), empreinte GitHub vérifiée."""
    rel = get_json("https://api.github.com/repos/cjber/shortest-path-forever/releases/latest")
    asset = next((a for a in rel.get("assets", [])
                  if re.fullmatch(r"ShortestPathForever-v[0-9.]+-forever\.zip", a.get("name", ""))), None)
    if not asset or not str(asset.get("digest", "")).startswith("sha256:"):
        raise RuntimeError("Shortest Path : archive ou empreinte absente")
    data = get(asset["browser_download_url"], MAX_SMALL * 2)
    if "sha256:" + sha256(data) != asset["digest"]:
        raise RuntimeError("Shortest Path : empreinte SHA-256 différente de celle publiée par GitHub")
    want = "ShortestPathForever/Data/Zones.lua"
    with zipfile.ZipFile(io.BytesIO(data)) as z:
        info = z.getinfo(want)
        if info.file_size > MAX_SMALL:
            raise RuntimeError("Shortest Path : Zones.lua trop gros")
        target = pathlib.Path(dest).resolve() / "ShortestPathForever" / "Data" / "Zones.lua"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(z.read(info))
    return target.parent.parent, asset["name"]


def politique_body(text):
    lines = [l for l in text.splitlines() if not l.startswith("--") and "SOURCES" not in l]
    return "\n".join(lines)


# -----------------------------------------------------------------------------------------------------------------
# Vraisemblance, version, notes
# -----------------------------------------------------------------------------------------------------------------
def count_camps(text):
    return text.count("{m=")


def count_hidden(text):
    m = re.search(r'for id in \("([0-9 ]*)"\)', text)
    return len(m.group(1).split()) if m else 0


def bump_version():
    toc = TOC.read_text(encoding="utf-8")
    m = re.search(r"^## Version:\s*([0-9]+)\.([0-9]+)\.([0-9]+)\s*$", toc, re.M)
    if not m:
        raise RuntimeError("version introuvable dans Itineraire.toc")
    new = f"{m.group(1)}.{m.group(2)}.{int(m.group(3)) + 1}"
    nl = "\r\n" if "\r\n" in toc else "\n"
    TOC.write_bytes(re.sub(r"^## Version:.*$", "## Version: " + new, toc, count=1, flags=re.M)
                    .replace("\r\n", "\n").replace("\n", nl).encode("utf-8"))
    return new


def note(version, lines):
    today = datetime.date.today().strftime("%d/%m/%Y")
    text = CHANGELOG.read_text(encoding="utf-8")
    nl = "\r\n" if "\r\n" in text else "\n"
    entry = f"- v{version} ({today}) : données à jour (outils/veille.py, automatique) :" + "".join(nl + "  - " + l for l in lines)
    CHANGELOG.write_bytes((text.rstrip("\r\n") + nl + entry + nl).encode("utf-8"))
    lm = LISEZ_MOI.read_text(encoding="utf-8")
    lm2 = re.sub(r"version [0-9]+\.[0-9]+\.[0-9]+ du [0-9]{2}/[0-9]{2}/[0-9]{4}", f"version {version} du {today}", lm, count=1)
    if lm2 == lm:
        raise RuntimeError("_LISEZ-MOI : ligne de version introuvable")
    LISEZ_MOI.write_bytes(lm2.encode("utf-8"))


def output(**kv):
    path = os.environ.get("GITHUB_OUTPUT")
    if path:
        with open(path, "a", encoding="utf-8") as f:
            for k, v in kv.items():
                f.write(f"{k}={v}\n")


# -----------------------------------------------------------------------------------------------------------------
def main():
    opts = dict(a.split("=", 1) if "=" in a else (a, "1") for a in sys.argv[1:])
    apply = "--appliquer" in opts
    qdir = opts.get("--questie")
    resume_path = opts.get("--resume")
    pins = read_pins()
    lines, errors = [], []

    with tempfile.TemporaryDirectory(prefix="iti-veille-") as tmp:
        work = pathlib.Path(tmp)
        log("Dépôts de DonCoohd :")
        try:
            don = check_donnees(pins)
        except Exception as e:  # une source muette ne doit pas bloquer les autres
            don = {}
            errors.append(f"DonCoohd : {e}")
            log(f"  ERREUR : {e}")
        log("Forever Routes :")
        try:
            camps = check_camps(pins, work)
        except Exception as e:
            camps = None
            errors.append(f"Forever Routes : {e}")
            log(f"  ERREUR : {e}")
        log("Questie :")
        q_version, qdb_version, asset = None, None, None
        try:
            q_version, qdb_version, asset = questie_release()
            log(f"  publié : Questie {q_version} + QuestieDB {qdb_version} ; listes d'Itinéraire d'après {politique_version()}")
            output(questie=q_version, questiedb=qdb_version)  # (feu vert de l'installateur si les tests passent)
        except Exception as e:
            errors.append(f"Questie : {e}")
            log(f"  ERREUR : {e}")
        questie_new = bool(q_version) and q_version != politique_version()
        anything = bool(don) or bool(camps) or questie_new

        q_src = None
        if asset and (questie_new or (qdir and (anything or "--questie-toujours" in opts))):
            target = pathlib.Path(qdir) if qdir else work / "questie"
            q_src, qdb_src = extract_questie(asset, target)
            log(f"  Questie et QuestieDB décompressés dans {target}")
        sp_dir = opts.get("--shortest-path")
        if sp_dir:
            try:
                where, name = extract_shortest_path(sp_dir)
                log(f"  Shortest Path : {name} -> {where} (cartes des tests)")
            except Exception as e:
                errors.append(f"Shortest Path : {e}")
                log(f"  ERREUR : {e}")
        if questie_new and q_src:
            trial = work / "Politique.lua"
            try:
                run_tool(OUTILS / "politique_questie.py", q_src, f"--sortie={trial}")
                if politique_body(trial.read_text(encoding="utf-8")) == politique_body((DONNEES / "Politique.lua").read_text(encoding="utf-8")):
                    log(f"  listes de Questie {q_version} identiques : rien à faire")
                    questie_new = False
                else:
                    before = count_hidden((DONNEES / "Politique.lua").read_text(encoding="utf-8"))
                    after = count_hidden(trial.read_text(encoding="utf-8"))
                    if after < before * MIN_KEEP:
                        raise RuntimeError(f"Questie {q_version} : {after} quêtes cachées au lieu de {before} (refusé)")
                    lines.append(f"Questie {q_version} : quêtes jamais proposées et étiquettes ({before} -> {after} cachées)")
            except Exception as e:
                # Listes de Questie illisibles ou invraisemblables (Questie a changé ses fichiers : outil à adapter).
                # Les listes déjà embarquées restent bonnes pour jouer : on les garde et le RESTE de la veille continue
                # (autres données, tests avec la dernière QuestieDB, feu vert de l'installateur). Sans ça, une Questie
                # qui déplace une fonction retenait toutes les mises à jour chez les joueurs (du 09 au 13/12/2026).
                # « alerte » fait ouvrir le ticket par le workflow : la panne reste visible tant qu'elle dure.
                questie_new = False
                errors.append(f"listes de Questie {q_version} non reprises (celles de {politique_version()} gardées)")
                log(f"  ERREUR : listes de Questie {q_version} non reprises, celles de {politique_version()} gardées :\n{e}")
                output(alerte="politique")
        anything = bool(don) or bool(camps) or questie_new

        if not anything:
            log("Rien de nouveau." + (" (sources en erreur : " + " ; ".join(errors) + ")" if errors else ""))
            output(change="false")
            return 1 if errors and not apply else 0
        if not apply:
            log("Changements trouvés (rien écrit : --appliquer pour les prendre).")
            output(change="true")
            return 0

        # --- appliquer ---
        if questie_new:
            run_tool(OUTILS / "politique_questie.py", q_src)
        if don:
            for repo, c in don.items():
                pins["donnees"][repo] = {"commit": c["commit"], "fichiers": c["fichiers"]}
                lines.append(f"{repo} ({c['commit'][:7]} du {c['date']}) : {', '.join(c['quoi'])}")
        if camps:
            old = count_camps((DONNEES / "Camps.lua").read_text(encoding="utf-8"))
            lines.append(f"Forever Routes {pins['camps']['version']} -> {camps['version']} : camps de farm et butins")
            pins["camps"] = {k: v for k, v in camps.items() if not k.startswith("_")}
        write_pins(pins)
        if don:
            log(run_tool(OUTILS / "donnees.py"))
        if camps:
            log(run_tool(OUTILS / "camps.py"))
            new = count_camps((DONNEES / "Camps.lua").read_text(encoding="utf-8"))
            if new < old * MIN_KEEP:
                raise RuntimeError(f"camps : {new} au lieu de {old} (refusé)")
        version = bump_version()
        note(version, lines)
        summary = [f"Données à jour automatiquement (veille quotidienne) :", ""] + [f"- {l}" for l in lines]
        if errors:
            summary += ["", "Sources non reprises cette fois (gardées telles quelles) : " + " ; ".join(errors)]
        summary += ["", "Contenu vérifié (empreintes, aucune ligne de code dans les données, listes qui ne fondent pas) "
                        "et suite de tests passée avant publication. Un /reload suffit (pas de nouveau fichier)."]
        if resume_path:
            pathlib.Path(resume_path).write_text("\n".join(summary) + "\n", encoding="utf-8")
        log("\n".join(summary))
        output(change="true", version=version)
        return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as e:
        print(f"ÉCHEC de la veille : {e}", file=sys.stderr)
        sys.exit(1)
