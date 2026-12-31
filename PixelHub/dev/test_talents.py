from pathlib import Path
src=Path(__file__).with_name("test_sim.py").read_text("utf8")
exec(src.split('assert(NS.Active("infobar")')[0]+"''')\n")
lua.execute(r"""
KNOWN.SetSpellByID=true
if not UnitClass then UnitClass=function() return "Mage","MAGE" end end
SlashCmdList.PIXELHUB("talents")
W=PixelHubTalentsFrame
assert(W and W.shown and W.spent==0)
function click(b,button) b.sc.OnClick(b,button or "LeftButton") end
function use(k,p)
 click(W.classes[k])
 W.Choose(p)
 click(W.load)
end
use("MAGE",2)

local models,trees,nodes,edges=0,0,0,0
for k,cl in pairs(NS.TalentData) do
 local covered={}
 for j,model in ipairs(cl.models) do
  use(k,j)
  assert(W.spent==51 and W.preset==j,k)
  assert(W.totals[model[1]]>=31,k)
  covered[model[1]]=true
  models=models+1
  local code=model[3]
  local parts={} for part in (code.."-"):gmatch("(%d*)%-") do parts[#parts+1]=part end
  -- Vider, puis construire uniquement au clic, avec les prérequis parfois à droite.
  click(W.clear)
  assert(W.spent==0)
  for t,part in ipairs(parts) do
   local goal=0
   for i=1,#part do goal=goal+tonumber(part:sub(i,i)) end
   for pass=1,8 do
    for i=1,#part do
     local b=W.panels[t].nodes[i]
     local want=tonumber(part:sub(i,i))
     local got=tonumber(b.rank.text:match("(%d)/"))
     for n=got+1,want do click(b) end
    end
    if W.totals[t]==goal then break end
   end
   assert(W.totals[t]==goal,k.."-"..j.."-"..t)
  end
  assert(W.spent==51)
  for t,tree in ipairs(cl.trees) do
   assert(covered[t] or j<#cl.models)
   for i,n in ipairs(tree[4]) do
    local b=W.panels[t].nodes[i]
    local old=b.rank.text
    click(b)
    assert(W.spent==51 and b.rank.text==old,"52")
   end
  end
 end
 click(W.clear)
 for t,tree in ipairs(cl.trees) do
  trees=trees+1
  for i,node in ipairs(tree[4]) do
   nodes=nodes+1
   local b=W.panels[t].nodes[i]
   assert(b.node==node and b.shown)
   if node[4]>0 then edges=edges+1 end
   click(b,"RightButton") assert(W.spent==0)
   click(b)
   if node[1]>0 or node[4]>0 then assert(W.spent==0) else
    assert(W.spent==1)
    click(b,"RightButton") assert(W.spent==0)
   end
  end
 end
end
assert(models==28 and trees==27 and nodes==467 and edges==72)
use("MAGE",2) assert(W.totals[2]==32)
click(W.save) click(W.clear) assert(W.spent==0)
click(W.restore) assert(W.spent==51)
W.Choose(1) assert(W.totals[2]==32)
click(W.load) assert(W.totals[1]==35)
click(W.undo) assert(W.totals[2]==32)
click(W.classes.DRUID) assert(W.current=="DRUID" and W.spent==0)
W.Choose(4) click(W.load) assert(W.totals[2]==41)
click(W.classes.MAGE) assert(W.spent==51 and W.totals[2]==32)
click(W.clear)
local tree=W.panels[1].nodes
for n=1,5 do click(tree[2]) end
click(tree[2]) assert(W.spent==5)
click(tree[4]) assert(W.spent==6)
click(tree[2],"RightButton") assert(W.spent==6)
click(tree[4],"RightButton") click(tree[2],"RightButton") assert(W.spent==4)
click(W.undo) assert(W.spent==5)
click(W.clear)
local n=0
for t,b in ipairs(W.panels) do
 for i,r in ipairs(b.nodes) do
  if r.shown then n=n+1 end
 end
end
assert(n==53)
click(W.classes.DRUID) W.Choose(3) click(W.load) assert(W.totals[3]==33)
click(W.classes.MAGE) W.Choose(2) click(W.load)
print("TALENTS OK",models,trees,nodes,edges)
""")
