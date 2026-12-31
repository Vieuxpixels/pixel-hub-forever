"""Regénération : python dev/make_talents.py <AddOns> <wowsims/forever à la révision 02312ef>."""
import json, re, sys
from pathlib import Path
from foreverdb import D, F, FR, flat, pairs

ws = Path(sys.argv[2])
classes = {
    "warrior": ("Guerrier", "Armes", "Fureur", "Protection"),
    "paladin": ("Paladin", "Sacré", "Protection", "Vindicte"),
    "hunter": ("Chasseur", "Maîtrise des bêtes", "Précision", "Survie"),
    "rogue": ("Voleur", "Assassinat", "Combat", "Finesse"),
    "priest": ("Prêtre", "Discipline", "Sacré", "Ombre"),
    "shaman": ("Chaman", "Élémentaire", "Amélioration", "Restauration"),
    "mage": ("Mage", "Arcanes", "Feu", "Givre"),
    "warlock": ("Démoniste", "Affliction", "Démonologie", "Destruction"),
    "druid": ("Druide", "Équilibre", "Combat farouche", "Restauration"),
}

def models(cl):
    path = ws / "ui/specs" / cl
    for p in sorted(path.rglob("*")):
        if p.name == 'presets.ts':
            for key, code in re.findall(r"^export const .*?makePresetTalents\('([^']+)', '([0-5-]+)'",p.read_text("utf8"),re.M):
                yield key,code
        elif p.name == 'defaults.siml' or 'builds' in p.parts and p.suffix in ('.json','.siml'):
            code = re.search(r'(?:talents "|"talentsString": ")([0-5-]+)',p.read_text("utf8"))
            if code:
                yield p.parent.name if p.name=='defaults.siml' else p.name.split('.')[0],code[1]
    if cl=='druid':
        # Adaptation au nouvel emplacement de Cœur de fauve (1.60.1).
        yield "Regrowth","05302001-052-5053005103113051"

def getTrees(cl):
    trees = json.loads((ws / ('ui/sim/talents/trees/'+cl+'.json')).read_text("utf8"))
    for tree in trees:
        tab = int(tree['backgroundUrl'].split('/')[-1].split('.')[0])
        slots = {(t.tier,t.col):(k,t) for k,t in pairs(D.talent) if t.tab==tab}
        ids = [slots[t['location']['rowIdx'],t['location']['colIdx']][0] for t in tree['talents']]
        out = []
        assert len(slots)==len(ids)==len(set(ids))
        for k,r in zip(ids,tree['talents']):
            t = D.talent[k]
            sid = t.ranks[1]
            assert sid==r['spellId'] and len(t.ranks)==r['maxPoints']
            req = r.get('prereqLocation')
            before = slots[req['rowIdx'],req['colIdx']][0] if req else None
            assert (t.pre[1] if t.pre else None)==before
            if before: assert t.pre[2]+1==len(D.talent[before].ranks)
            out.append([t.tier,t.col,len(t.ranks),ids.index(before)+1 if before else 0,sid,F.spell[sid].n,FR.spell[sid] or "",flat(t.ranks)])
        yield [tab,tree['name'],D.ttab[tab].icon,out]

def verify(trees,code):
    ranks=code.split('-')
    assert len(ranks)<=3
    sums=[]
    for (_,_,_,nodes),r in zip(trees, ranks+['']*(3-len(ranks))):
        assert len(r)<=len(nodes)
        pts=list(map(int,r.ljust(len(nodes),'0')))
        for i,(tier,col,cap,req,*_) in enumerate(nodes):
            if not pts[i]:continue
            assert pts[i]<=cap and (not req or pts[req-1]==nodes[req-1][2]),(i,pts[i],cap,req)
            assert sum(p for p,t in zip(pts,nodes) if t[0]<tier)>=tier*5,(i,tier)
        sums.append(sum(pts))
    assert sum(sums)==51,sums
    return sums
# Un modèle principal par arbre. Les deux rôles farouches partagent le même arbre.
choices = {
    'warrior': ['Arms', 'Fury', 'Balanced'],
    'paladin': ['Holy', 'protection', 'unsealed_wrath'],
    'hunter': ['bm', 'mm', 'dps'],
    'rogue': ['Asn Muti', 'Combat SS', 'Death Mark with Slice'],
    'priest': ['Disc', 'Holy', 'dps'],
    'shaman': ['elemental', 'enhancement', 'Riptide'],
    'mage': ['Arcane', 'Fire', 'Frost Med'],
    'warlock': ['aff_wrack', 'demo_shadow_brand', 'destro'],
    'druid': ['balance', 'Cat', 'Regrowth', 'Bear'],
}

def lua_table(seq):
    if isinstance(seq,(list,tuple)):
        return '{'+','.join(map(lua_table,seq))+'}'
    return json.dumps(seq,ensure_ascii=False)

def generate():
    lines = ['-- ForeverDB, GPL-3.0 et WoWSims Forever, MIT (voir CREDITS.txt).',
             '-- Généré par dev/make_talents.py. Rangée, colonne, maximum, parent, sort, noms, rangs.',
             'local _, ns = ...','ns.TalentData = {}']
    seen=set()
    for cl,names in classes.items():
        trees=list(getTrees(cl))
        profiles=dict(models(cl))
        assert len(trees)==3
        lines.append('ns.TalentData.'+cl.upper()+' = {')
        lines.append('    name='+lua_table(names[0])+', trees={')
        for idx,(tab,en,icon,nodes) in enumerate(trees):
            lines.append('        { '+lua_table(names[idx+1])+', '+lua_table(en)+', '+str(icon)+', {')
            for n in nodes:
                lines.append('            '+lua_table(n)+',')
                seen.add((tab,n[0],n[1]))
            lines.append('        } },')
        lines.append('    }, models={')
        for i,key in enumerate(choices[cl]):
            code=profiles[key]
            totals=verify(trees,code)
            assert totals.index(max(totals))==min(i,2) if i<3 else totals[1]>=31
            lines.append('        '+lua_table([i+1 if i<3 else 2,key,code])+',')
            print(cl,key,'/'.join(map(str,totals)),code)
        lines.append('    },')
        lines.append('}')
    assert len(seen)==len(pairs(D.talent))==467
    Path(__file__).resolve().parents[1].joinpath('Modules/TalentData.lua').write_text('\n'.join(lines)+'\n','utf8')

if __name__=='__main__':
    generate()
