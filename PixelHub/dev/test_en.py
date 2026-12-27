#!/usr/bin/env python3
"""Rejoue test_sim.py avec un client anglais : aucune erreur Lua, et aucun texte français affiché.
Les attentes du test, écrites pour le français, sont traduites ; celles qui ne tiennent pas en anglais sont ignorées."""
import os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
source = open(os.path.join(HERE, "test_sim.py"), encoding="utf8").read()
pairs = re.findall(r'^L\["(.*?)"\] = "(.*)"$', open(os.path.join(HERE, "..", "Locale_enUS.lua"), encoding="utf8").read(), re.M)
words = dict(pairs)
longest = sorted((k for k in words if len(k.strip()) >= 4 and re.search(r"[A-Za-zÀ-ÿ]{3}", k)), key=len, reverse=True)
# Fragments cherchés par le test, qui ne sont pas des textes entiers.
PIECES = {"Barre": "Info bar", "1 inédite sur 2": "1 new quest out of 2", "en cause": "to blame", "Créature": "Creature", "Mieux que le tien": "Better than yours", "emplacement vide": "empty slot",
    "en cours": "in progress", "lieu inconnu": "unknown place", "suite de quêtes": "quest chain", "suite de": "quest chain", "trop cher": "too expensive", "3 améliorations": "3 possible", "Acheté": "Bought",
    "Gagné par": "Won by", "Mieux": "Better", "Pas assez": "Not enough", "Pour toi : ": "For you", "Pour toi": "For you", "Très en dessous": "Far below", "Tu as gagné": "You won", "bradée": "dumped",
    "dernier scan": "last scan", "dépassée": "undercut", "liera": "will bind", "se liera": "will bind", "moins chère": "cheapest", "personne": "nobody", "vendu": "sold", "marchand": "endor"}
def translate(m):
    text = m[1].replace("Équipé : ", "Equip: ")
    if text in PIECES: return '"%s"' % PIECES[text]
    if text in words: return '"%s"' % words[text]
    if re.search("[À-ÿ]| ", text):
        for k in longest:
            if k in text and ("%" not in k): return '"%s"' % text.replace(k, words[k])
    return '"%s"' % text
start = source.index("function fire(e,...)")
head, body = source[:start], source[start:]
body = re.sub(r'"((?:[^"\\\n]|\\.)*)"', translate, body)
body = re.sub(r"\bassert\(", "CHECK(", body)
head = head.replace("log={} frames={}", "LOCALE='enUS' MISSED=0 function CHECK(c,...) if not c then MISSED=MISSED+1 local i=debug.getinfo(2,'l') MISSES=(MISSES or '')..i.currentline..':'..tostring((...)):sub(1,80)..'\\n' end return c,... end SHOWN={} log={} frames={}", 1)
head = head.replace("function M:SetText(t) self.text=t end", "function M:SetText(t) self.text=t if type(t)=='string' then SHOWN[t]=true end end", 1)
body = body.replace('print("TOUT OK")', "")
# Tout ce qui passe par le chat et les infobulles est relevé aussi.
body = body.replace("function fire(e,...)", """do local p=print print=function(...) for i=1,select("#",...) do local t=select(i,...) if type(t)=="string" and (...)=="|cffff774cPixel-Hub|r:" or type(t)=="string" and tostring((...)):find("Pixel%-Hub") then SHOWN[t]=true end end p(...) end
for _,k in ipairs({"AddLine","AddDoubleLine"}) do local o=GameTooltip[k] GameTooltip[k]=function(s,a,b,...) if type(a)=="string" then SHOWN[a]=true end if type(b)=="string" then SHOWN[b]=true end return o(s,a,b,...) end end end
function fire(e,...)""", 1)
scope = {"__file__": os.path.join(HERE, "test_sim.py"), "__name__": "test"}
exec(compile(head + body, "test_en", "exec"), scope)
lua = scope["lua"]
# Textes venus du jeu simulé, qui restent français dans ce test.
GAME = {k for k in lua.eval("SHOWN").keys()}
french = {k for k in words if words[k] != k and len(k.strip()) > 3}
left = sorted(t for t in GAME if re.search("[«»éèêàçùâîôûÀÉÊ]", t) or t in french)
print(lua.eval("MISSED"), "attentes ignorées,", len(GAME), "textes affichés")
# Chaque texte du code a sa traduction, et aucune traduction ne sert à rien.
code = "".join(open(os.path.join(folder, f), encoding="utf8").read() for folder in (os.path.join(HERE, ".."), os.path.join(HERE, "..", "Modules")) for f in os.listdir(folder) if f.endswith(".lua") and not f.startswith("Locale"))
asked = set(re.findall(r'\bL\["((?:[^"\\]|\\.)*)"\]', code))
lost, idle = sorted(asked - set(words)), sorted(set(words) - asked)
if __name__ == "__main__":
    for t in lost: print("SANS TRADUCTION :", t)
    for t in idle: print("INUTILISÉE :", t)
    for t in left: print("FRANÇAIS :", t.replace("\n", "\\n")[:160])
    if "-v" in sys.argv: print(lua.eval("MISSES"))
    if "-t" in sys.argv: print("\n".join(sorted(GAME)))
    if lost: sys.exit(1)
    print("ANGLAIS OK")
