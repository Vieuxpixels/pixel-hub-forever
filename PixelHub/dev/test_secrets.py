from pathlib import Path
src=Path(__file__).with_name("test_sim.py").read_text("utf8")
exec(src.split('assert(NS.Active("infobar")')[0]+"''')\n")
lua.execute("""
do local Q,CI,camp,n1,tw=C_QuestLog,C_Item,NS.Camp,NS.GuideTo,NS.ToWorld local a,b,c=Q.IsQuestFlaggedCompleted,Q.IsOnQuest,CI.GetItemCount local done,on,bag={},{},{} Q.IsQuestFlaggedCompleted=function(q) return done[q] or false end Q.IsOnQuest=function(q) return on[q] or false end CI.GetItemCount=function(i) return bag[i] or 0 end NS.Camp=function() return "Horde" end local G,far NS.GuideTo=function(n) G=n end NS.ToWorld=function(m) if m~=2652 then return 1,2,3 end end
SlashCmdList.PIXELHUB("secrets") local W=PixelHubSecretsFrame assert(W.shown) local function rows() local t={} for i,r in ipairs(W.rows) do if r.shown then t[#t+1]=r end end return t end

W.tabs.dawn.sc.OnClick(W.tabs.dawn)
local torch=W.rows[1]
local function nextSpot(r) r.sc.OnClick(r,"RightButton") end
local function guide(r) r.sc.OnClick(r,"LeftButton") end
local function check(r,k)
 local step=r.entry.step
 assert(step.more and #step.more==k)
 local mark=r.entry.mark
 for i=1,k+1 do
  guide(r) assert(G~=nil)
  nextSpot(r) assert(r.entry.mark==mark)
 end
 assert(step.index==1)
end
check(torch,7)
W.sc.OnMouseWheel(W,-8)
local count=0
for _,r in ipairs(W.rows) do
 if r.shown and r.entry.step.more then
  count=count+1
  local t=r.entry.step
  if #t.more==4 then check(r,4) else
   G=nil guide(r) assert(G)
   G=nil nextSpot(r) guide(r) assert(not G)
  end
 end
end
assert(count==2,count)
W.tabs.signs.sc.OnClick(W.tabs.signs)
for i=1,4 do local r=W.rows[i] assert(r.entry.step.hint and not r.entry.step.at) G=nil guide(r) assert(not G) end
end
print("SECRETS OK")
""")
