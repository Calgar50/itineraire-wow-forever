"""Feu vert de l'installateur pour Questie : écrit outils/feu-vert.json après une suite de tests VERTE.

L'installateur (6 et plus) n'installe une nouvelle version de Questie ou de QuestieDB que si elle ne dépasse pas les
versions de ce fichier, c'est-à-dire celles avec lesquelles tous les tests d'Itinéraire viennent de passer (veille
quotidienne sur GitHub). Une version de Questie qui casserait Itinéraire reste donc en attente chez les joueurs.

Usage : python -I outils/feu_vert.py <version de Questie> <version de QuestieDB>
Écrit « change=true|false » dans GITHUB_OUTPUT s'il est défini. Code de sortie 1 si les versions sont invalides.
"""
import datetime
import json
import os
import pathlib
import re
import sys

FILE = pathlib.Path(__file__).resolve().parent / "feu-vert.json"
VERSION = re.compile(r"[0-9]+(\.[0-9]+)*")


def main():
    if len(sys.argv) != 3 or not all(VERSION.fullmatch(v) for v in sys.argv[1:]):
        sys.exit("usage : feu_vert.py <questie> <questiedb> (versions numériques)")
    questie, questiedb = sys.argv[1], sys.argv[2]
    old = {}
    if FILE.exists():
        old = json.loads(FILE.read_text(encoding="utf-8"))
    changed = old.get("questie") != questie or old.get("questiedb") != questiedb
    if changed:
        data = {
            "_lisez-moi": "Dernières versions de Questie et QuestieDB avec lesquelles tous les tests d'Itinéraire passent "
                          "(outils/feu_vert.py, veille quotidienne). L'installateur 6 n'installe rien de plus récent.",
            "questie": questie,
            "questiedb": questiedb,
            "teste": datetime.date.today().isoformat(),
        }
        FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8", newline="\n")
    print(f"feu vert : Questie {questie} + QuestieDB {questiedb}" + (" (nouveau)" if changed else " (inchangé)"))
    out = os.environ.get("GITHUB_OUTPUT")
    if out:
        with open(out, "a", encoding="utf-8") as f:
            f.write(f"change={'true' if changed else 'false'}\n")


if __name__ == "__main__":
    main()
