# atelier_gens.sh <atelier> <sortie> <noms…> : fabrique, allège et met en pose ces personnes (trois à la fois)
cd "$(dirname "$0")"; A=$1; O=$2; shift 2; mkdir -p $A $O
printf '%s\n' $@ | xargs -P 3 -I{} python3 persos.py fait $A {} 2>&1 | grep -v "^FAIT"
/Applications/Blender.app/Contents/MacOS/Blender -b --python allege.py -- $A $@ 2>&1 | grep -E "Error|error|line"
python3 persos.py pose $A $O $@
