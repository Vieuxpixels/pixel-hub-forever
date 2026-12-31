from pathlib import Path
src=Path(__file__).with_name("test_sim.py").read_text("utf8")
exec(src.split('assert(NS.Active("infobar")')[0]+"''')\n")
lua.execute("""
GetProfessions=function() return 1 end
GetProfessionInfo=function() return "Cuisine",1,35,75,0,0,185,20 end
NS.PlayerWorld=function() return 0,1420,0 end
NS.RecipeWorld=function(map,x,y) return 0,map+x,y end
NS.GuideTo=function(...) point={...} end
NS.CraftsCommand()
W=PixelHubCraftsFrame
W.View("learn")
P=W.learn

""")
lua.execute("""
local function click(b) b.sc.OnClick(b) end
local function find(id)
 W.View("learn")
 for i=1,90 do
  for _,b in ipairs(P.rows) do if b.entry and b.entry.spell==id then click(b) return b.entry end end
  W.sc.OnMouseWheel(W,-7)
 end
 error(id)
end
local e=find(7751)
local zone=1420
C_Map.GetBestMapForUnit=function() return zone end
click(P.zone)
local nearby=find(7751)
assert(nearby.zone==zone and #nearby.sources==1 and nearby.teacher==nearby.sources[1].name)
assert(#nearby.sources==1 and nearby.sources[1].kind=="V" and nearby.sources[1].place.maps[zone])
assert(not P.arrows[1].shown)
click(P.guide) assert(point[3]==1420.658)
zone=1429 fire("ZONE_CHANGED_NEW_AREA")
for _,b in ipairs(P.rows) do assert(not b.entry or b.entry.spell~=7751) end
zone=nil W.Refresh() assert(not P.rows[1].shown and not P.guide.shown)
zone=1420 fire("ZONE_CHANGED") assert(P.rows[1].shown)
click(P.zone)
e=find(7751) assert(#e.sources==4 and not e.zone)

assert(e.ready and e.rank==1 and #e.sources==4 and e.sources[1].price==40)
click(P.guide)
assert(point[1]=="Martine Tramblay" and point[3]==1420.658 and point[4]==0.597)
click(P.arrows[2]) click(P.guide) assert(point[1]~="Martine Tramblay")
UnitFactionGroup=function() return "Alliance" end
NS.PlayerWorld=function() return 0,1429,0 end
find(7751) click(P.guide) assert(point[1]=="Tharynn Bouden" and point[3]==1429.419)
UnitFactionGroup=function() return "Horde" end
assert(find(2539).sources[1].kind=="T" and P.guide.shown)
assert(not find(7753).ready)
NS.PlayerWorld=function() return 0,1413,0 end
assert(find(1250156).sources[1].kind=="D")
click(P.guide) assert(point[1]=="Hurleur solécaille")
assert(find(24801).rank==285 and P.guide.shown)
assert(find(1250155).sources[1].kind=="D" and P.guide.shown)
assert(find(1262978).sources[1].instance=="Mortemines" and not P.guide.shown)
assert(find(1252566).sources[1].kind=="D")
local T=C_TradeSkillUI
T.IsTradeSkillLinked=function() return false end
T.IsTradeSkillGuild=function() return false end
T.GetAllRecipeIDs=function() return {7751} end
T.GetRecipeInfo=function(id) return {learned=id==7751} end
fire("TRADE_SKILL_LIST_UPDATE") flush()
assert(NS.KnownRecipes()[7751])
W.View("learn")
for _,b in ipairs(P.rows) do assert(b.entry.spell~=7751) end
local db=PixelHubResources
PixelHubResources={lessons={[100]="Test;185;1;0;D:11519:0:60:0"},items={},instances=db.instances,npcs=db.npcs}
UnitLevel=function() return 10 end
W.Refresh()
assert(not P.rows[1].entry.ready and not P.guide.shown)
PixelHubResources=db W.View("route") assert(not P.shown)
print("RECETTES OK")
""")
