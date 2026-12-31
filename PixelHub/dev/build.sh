#!/bin/bash
# Teste, puis fabrique PixelHub-v<version>.zip à côté des sept dossiers. Prérequis : pip install lupa
set -eo pipefail
cd "$(dirname "$0")/../.."
V=$(sed -n 's/^## Version: //p' PixelHub/PixelHub.toc | tr -d '\r')
ZIP="PixelHub-v$V.zip"
grep -q "ns.version = \"$V\"" PixelHub/Core.lua || { echo "Version différente entre PixelHub.toc et Core.lua"; exit 1; }
[ ! -e PixelHub/CLAUDE.md ] || grep -q "^### v$V" PixelHub/CLAUDE.md || { echo "Ajoute la v$V au journal de CLAUDE.md"; exit 1; }
[ ! -e "$ZIP" ] || { echo "$ZIP existe déjà : change de version ou déplace-le"; exit 1; }
python3 PixelHub/dev/check_data.py
python3 PixelHub/dev/test_lessons.py
python3 PixelHub/dev/test_secrets.py
python3 PixelHub/dev/test_talents.py
python3 PixelHub/dev/test_sim.py | tail -1 | grep -q "TOUT OK" || { echo "Tests en échec"; exit 1; }
python3 PixelHub/dev/test_en.py | tail -1 | grep -q "ANGLAIS OK" || { echo "Version anglaise en échec : lance dev/test_en.py"; exit 1; }
[ ! -e PixelHub/dev/test_phrases.py ] || python3 PixelHub/dev/test_phrases.py | tail -1 | grep -q "PHRASES OK" || { echo "Vraies phrases du jeu en échec : lance dev/test_phrases.py"; exit 1; }
zip -qr9 "$ZIP" PixelHub PixelHub_Terrain PixelHub_Terrain_0 PixelHub_Terrain_1 PixelHub_Resources PixelHub_Gear PixelHub_Uses '!PixelHub_Errors' -x '*__pycache__*'
unzip -tq "$ZIP"
