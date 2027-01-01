import lupa.lua51 as L
import os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","")
lua=L.LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
log={} frames={} timers={} calls={} UNKNOWNOBJECT='Inconnu' function GetLocale() return LOCALE or 'frFR' end
local function N(t) return setmetatable(t or {}, {__index=function(_,k) return nil end}) end
local M={} M.__index=function(f,k)
 if type(k)=="string" and k:match("^%u") then
  local real=M[k]; if real then return real end
  if k:match("^Create") then return function(s,...) return new(k,nil,s) end end
  assert(KNOWN[k], "methode inconnue "..k)
  return function() end end end
function new(ty,name,parent) local f=setmetatable({ty=ty,name=name,parent=parent,sc={},shown=true,pts={}},M) frames[#frames+1]=f if name then _G[name]=f end return f end
KNOWN={} function M:Cancel() end function M:RegisterEvent(e) self.ev=self.ev or {} self.ev[e]=true end M.RegisterUnitEvent=M.RegisterEvent function M:SetAttribute(k,v) self.at=self.at or {} self.at[k]=v end function M:SetTexCoord(l,r,t,b) assert(l>=0 and r<=1 and l<r and t<b and t>=0 and b<=1) end function M:SetSize(w) self.w=w end
for w in ("SetSnapToPixelGrid SetTexelSnappingBias SetHorizTile SetHyperlink SetVertTile SetVertexColor SetCreature SetFacing SetNumeric SetItemByID AddDoubleLine SetMultiLine SetScrollChild SetVerticalScroll HighlightText SetWordWrap SetTextInsets EnableKeyboard SetPropagateKeyboardInput SetAllPoints SetColorTexture SetWidth SetHeight SetTexture SetFont SetTextColor SetJustifyH SetShadowOffset SetShadowColor SetMovable SetClampedToScreen EnableMouse RegisterForDrag RegisterForClicks StartMoving StopMovingOrSizing SetUserPlaced SetToplevel Raise SetTextScale SetFromAlpha SetToAlpha SetDuration SetScaleFrom SetScaleTo IsPlaying SetLooping SetDegrees SetOffset SetSmoothing SetOrder SetStartDelay Play Stop SetAtlas SetAlpha SetDesaturated SetBlendMode SetHighlightTexture  SetHitRectInsets SetPortraitToAsset SetTitle SetVertexColor SetColorTexture SetScale SetUnit SetFacing SetAnimation SetHeight SetFixedFrameStrata SetFixedFrameLevel SetFrameLevel SetGradient SetRotation"):gmatch("%S+") do KNOWN[w]=true end
bit=bit or {band=function(a,b) local r,m=0,1 while a>0 and b>0 do if a%2==1 and b%2==1 then r=r+m end a,b,m=math.floor(a/2),math.floor(b/2),m*2 end return r end} GetInventoryItemTexture=function() return 1 end
for w in ("GetModelFileID SetEnabled SetBagItem GetOwner SetJustifyV SetClipsChildren ClearModel SetKeepModelOnHide SetCamDistanceScale SetClampRectInsets"):gmatch("%S+") do KNOWN[w]=true end UnitIsVisible=function() return true end
function M:SetScript(k,f) self.sc[k]=f end function M:GetScript(k) return self.sc[k] end
function M:HookScript(k,f) local o=self.sc[k] self.sc[k]=function(...) if o then o(...) end f(...) end end
function M:Show() local w=self.shown self.shown=true if not w and self.sc.OnShow then self.sc.OnShow(self) end end
function M:Hide() self.shown=false end function M:SetShown(v) if v then self:Show() else self:Hide() end end function M:IsShown() return self.shown end
function M:SetText(t) self.text=t end function M:GetStringWidth() return 100 end
function M:SetPoint(...) self.pts[#self.pts+1]={...} end function M:ClearAllPoints() self.pts={} end
function M:GetPoint() return "CENTER",nil,"CENTER",12,34 end
function M:SetFrameStrata(s) if not self.fixed then self.strata=s end end function M:GetParent() return self.parent end function M:GetFrameLevel() return 5 end
function M:SetFixedFrameStrata(v) self.fixed=v end function M:HasFixedFrameStrata() return self.fixed or false end function M:HasFixedFrameLevel() return true end
function M:GetAlpha() return 1 end function M:GetNumPoints() return self.pts and #self.pts or 0 end function M:IsProtected() return false end function M:IsObjectType(t) return t==self.ty end
function M:GetCenter() return self.cx or 0,0 end function M:GetEffectiveScale() return 1 end function M:GetWidth() return self.w or 0 end
function issecurevariable(a) return a=="BlizzBtn" end
function M:GetName() return self.name end function M:GetRegions() return M_GetRegions(self) end function M:IsForbidden() return false end
function M:SetParent(p) self.parent=p end function M:GetFrameStrata() return self.strata end function M:GetObjectType() return self.ty end
function M:GetChildren() local r={} for _,f in ipairs(frames) do if f.parent==self then r[#r+1]=f end end return unpack(r) end
function M:SetChecked(v) self.ck=v end function M:GetChecked() return self.ck end
SPELLBOOK_FONT_COLOR={GetRGB=function() return .2,.1,.05 end} QuestFont_Huge={GetFont=function() return "m",18,"" end}
SOUNDKIT=setmetatable({},{__index=function(_,k) SND=SND or {} SND[k]=true return 1 end}) function PlaySound(i) assert(i) end function UIFrameFadeIn() end
for i,n in ipairs({"Force","Agi","Endu","Int","Esprit"}) do _G["SPELL_STAT"..i.."_NAME"]=n end HEALTH="Vie" MANA="Mana"
FILT={available=true,unavailable=false} function IsTradeskillTrainer() return false end C_Trainer={GetTrainerType=function() return 0 end}
function GetTrainerServiceTypeFilter(k) return FILT[k] end function SetTrainerServiceTypeFilter(k,v) FILT[k]=v end
SV={{"A","available",1,8,100},{"B","unavailable",2,16,300},{"C","unavailable",3,16,200},{"D","used",4,2,5}}
function GetNumTrainerServices() return FILT.unavailable and 4 or 1 end function GetTrainerServiceInfo(i) local x=SV[i] return x[1],x[2],x[3],x[4],"" end function GetTrainerServiceCost(i) return SV[i][5],false end C_TooltipInfo={GetTrainerService=function(i) return {id=900+i} end}
function UnitRace() return "Orc","Orc" end date=date or os.date Enum={TooltipDataLineType={QuestObjective=8,QuestTitle=17,QuestPlayer=18},ItemClass={Consumable=0,Weapon=2,Gem=3,Armor=4,Reagent=5,Tradegoods=7,ItemEnhancement=8,Recipe=9},TrainerType={General=0},AddOnProfilerMetric={LastTime=3},PowerType={Mana=0},SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1},WeaponSlot={MainHand=0}} RAID_CLASS_COLORS={HUNTER={r=.6,g=.8,b=.4}}
function UnitStat(u,i) return 20,20+i end function UnitHealthMax() return 200 end function UnitPowerMax() return 150 end function M:IsMouseOver() return MOUSE end
C_SpellBook={GetCurrentLevelSpells=function(l) if l==13 then return {5,6} end end,GetNumSpellBookSkillLines=function() return 1 end,GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=3} end,GetSpellBookItemInfo=function(s) return {spellID=s} end,GetSpellBookItemLevelLearned=function(s) return s==2 and 14 or 1 end}
C_Spell={GetSpellTexture=function() return 1 end,GetSpellName=function(id) return SPN and SPN[id] and SPN[id][1] or id==7620 and "Pêche" or nil end,GetSpellSubtext=function(id) return SPN and SPN[id] and SPN[id][2] or "" end}
function GetProfessions() return nil,nil,nil,4 end function GetProfessionInfo() return "Pêche",1,RANK or 75,150,0,0,356,5 end function GetRealZoneText() return "Fossoyeuse" end strsplit=strsplit or function(sep,t) local r={} for p in (t..sep):gmatch("(.-)"..sep) do r[#r+1]=p end return unpack(r) end function GetBindingText(k) return k end
INV={[16]=2493,[17]=77} function GetInventoryItemID(_,s) return INV[s] end function ClearOverrideBindings() BOUND=nil end function SetOverrideBinding(_,_,k,a) BOUND=k..":"..a end function SetOverrideBindingClick(_,_,k,b) BOUND=k..":"..b end
CV={Sound_MusicVolume="0.1",Sound_SFXVolume="0.3",SoftTargetInteract="1"} C_CVar={GetCVar=function(n) return CV[n] end,SetCVar=function(n,v) CV[n]=v return true end} function IsAltKeyDown() return false end IsControlKeyDown=IsAltKeyDown
function GetMerchantNumItems() return 0 end ERR_FISH_ESCAPED="Perdu !" CopyTable=function(t) local r={} for k,v in pairs(t) do r[k]=v end return r end C_CVar.GetCVarDefault=function(n) return "2" end C_VideoOptions={} function M:GetUnboundedStringWidth() return 80 end GetQuestID=function() return 0 end tContains=function(t,v) for _,x in ipairs(t) do if x==v then return true end end return false end function M:GetVerticalScroll() return 0 end function M:GetVerticalScrollRange() return 0 end function time() return 1000 end BLIZZ=0 HANDLER=function() BLIZZ=BLIZZ+1 end function geterrorhandler() return HANDLER end function seterrorhandler(f) HANDLER=f end function debugstack() return "Interface/AddOns/Blizzard_X/a.lua:1\nInterface/AddOns/Fautif/b.lua:2" end function debuglocals() return "x = 1" end EventUtil={} EVR={} EventRegistry={RegisterCallback=function(_,e,f) local o=EVR[e] EVR[e]=o and function(...) o(...) f(...) end or f end} function M:ShowHighlighted() self.sel=false self:Show() end function M:ShowSelected() self.sel=true self:Show() end
function M:GetRect() local r=rawget(self,"rc") or {300,300,200,28} return unpack(r) end function GetCursorPosition() return CX or 0,CY or 0 end EditModeManagerFrame=new("Frame","EditModeManagerFrame") EditModeManagerFrame.SelectSystem=function() end EditModeMagnetismManager={magneticFrames={}} function PickupInventoryItem() end function PutItemInBackpack() end ChatFrame1=new("Frame") ChatFrame1.reg=true function M:IsEventRegistered() return self.reg end function M:UnregisterEvent() self.reg=false end
function RequestTimePlayed() assert(not ChatFrame1.reg) end function CreateColor(...) assert(select('#',...)==4) return {} end function UnitClass() return 'Chasseur','HUNTER' end C_Texture={GetAtlasInfo=function() return {width=1612,height=856,leftTexCoord=0,rightTexCoord=.8,topTexCoord=.1,bottomTexCoord=.9} end,GetAtlasExists=function() return true end}
TPL={EditModeSystemSelectionTemplate=1,SecureActionButtonTemplate=1,PortraitFrameTemplate=1,UIPanelButtonTemplate=1,UICheckButtonTemplate=1,TooltipBackdropTemplate=1}
function CreateFrame(t,n,p,x) assert(not x or TPL[x]) return new(t,n,p) end
UIParent=new("Frame","UIParent") Minimap=new("Minimap","Minimap",UIParent)
db1=new("Button","LibDBIcon10_Zeta",Minimap) db2=new("Button","LibDBIcon10_Alpha",Minimap) db1.fadeOut={Play=function() FADE="play" end,Stop=function() FADE="stop" end} db1.SetAlpha=function(_,v) AL=v end db1.fixed=true db1.strata="MEDIUM"
function mk(n,p,x,w) local b=new("Button",n,p) b.cx=x b.w=w b.sc.OnClick=function() end return b end
Minimap.w=140 Minimap.cx=0 MinimapCluster=new("Frame","MinimapCluster",UIParent) MinimapBackdrop=new("Frame","MinimapBackdrop",Minimap)
other=mk("BlizzBtn",Minimap,80,32) custom=mk("CustomBtn",Minimap,80,32) anon=mk(nil,MinimapBackdrop,80,32) pin=mk("Foo1",Minimap,20,24) pin2=mk("HandyNotesPin1",Minimap,80,30)
MerchantFrame=new("Frame","MerchantFrame",UIParent) MerchantFrame.TitleContainer=new("Frame",nil,MerchantFrame)
QuestInfoFrame={} function QuestInfo_Display() end function QuestInfo_ShowRewards() end
UISpecialFrames={} SlashCmdList={} STANDARD_TEXT_FONT="x"
function strtrim(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function hooksecurefunc(o,k,f) local old=o[k] rawset(o,k,function(...) old(...) f(...) end) end
C_Timer={After=function(_,f) timers[#timers+1]=f end}
function flush() local t=timers timers={} for _,f in ipairs(t) do f() end end
ADDONS={{"PixelHub","PixelHub"},{"OpenMap","OpenMap"}}
C_AddOns={LoadAddOn=function(n) if n=='PixelHub_Resources' then LOADRES() end if n=='PixelHub_Gear' then LOADGEAR() end if n=='PixelHub_Uses' then LOADUSES() end end,GetNumAddOns=function() return #ADDONS end,GetAddOnInfo=function(i) return ADDONS[i][1],ADDONS[i][2] end,IsAddOnLoaded=function() return true end}
spike=1
C_AddOnProfiler={IsEnabled=function() return true end,GetAddOnMetric=function(n) return n=="OpenMap" and spike or 0.1 end}
C_Map={GetAreaInfo=function(i) return "Z"..i end,GetBestMapForUnit=function() return 1 end,GetPlayerMapPosition=function() return {GetXY=function() return PX or .451,.62 end} end}
C_CurrencyInfo={GetCoinTextureString=function(n) return n.."c" end}
function GetNetStats() return 0,0,20,35 end function GetFramerate() return 60 end function GetMoney() return 500 end
function GetInventoryItemDurability(s) if s==5 then return 20,100 end end
function CanMerchantRepair() return true end function GetRepairAllCost() return 100,true end function RepairAllItems() calls.rep=(calls.rep or 0)+1 end
C_MerchantFrame={IsSellAllJunkEnabled=function() return true end,GetNumJunkItems=function() return 3 end,SellAllJunkItems=function() calls.junk=(calls.junk or 0)+1 end}
shift=false combat=false function IsShiftKeyDown() return shift end function InCombatLockdown() return combat end
function Ambiguate(n) return (n:gsub("%-.*","")) end function GetTime() return 100 end
C_FriendList={IsLegacyFriendSystemEnabled=function() return true end,IsFriend=function(g) return g=="ami" end}
C_BattleNet={GetAccountInfoByGUID=function(g) return g=="x" and {isFriend=false} or nil end}
function IsPlayerInGuildFromGUID(g) return g=="guilde" end function DeclineGroup() calls.dec=(calls.dec or 0)+1 end function StaticPopup_Hide() end
function UnitLevel() return 12 end function Screenshot() calls.shot=true end
function UnitNameUnmodified() return "Arthus","Pixeltest" end Constants={CharacterNameSeparatorConsts={CHARACTERNAME_SURNAME_SEPARATOR=" "}} function GetRealmName() return "R" end function UnitFactionGroup() return "Horde" end function UnitOnTaxi() return false end function GetUnitSpeed() return 0,7 end
MailFrame=new("Frame","MailFrame",UIParent) MailFrame.TitleContainer=false SendMailFrame=new("Frame","SendMailFrame",MailFrame) SendMailNameEditBox=new("Edit","E1") SendMailSubjectEditBox=new("Edit","E2") function M:SetFocus() end function M:GetText() return self.text or "" end function MailFrameTab_OnClick() end
function SendMail() end hsf=hooksecurefunc function hooksecurefunc(a,b,c) if type(a)=="string" then return hsf(_G,a,b) end return hsf(a,b,c) end function M:EnableMouseWheel() end
GameTooltip=new("T","GT") function M:SetOwner() end function M:AddLine() end ATTACHMENTS_MAX_RECEIVE=16 FREE=10
BOX={{m=50,c=0,it={}},{m=0,c=0,it={11,12}},{m=0,c=500,it={13}},{m=70,c=0,it={14}},{m=0,c=0,it={99}}} WALLET=500 GetMoney=function() return WALLET end
function GetInboxNumItems() return #BOX,#BOX end function GetInboxHeaderInfo(i) local b=BOX[i] if b then local n=0 for _ in pairs(b.it) do n=n+1 end return nil,nil,"s","t",b.m,b.c,2,n end end
function HasInboxItem(i,s) return BOX[i] and BOX[i].it[s]~=nil end function GetInboxItem(i,s) return "n",BOX[i].it[s] end
local function gone(i) if BOX[i].m==0 and next(BOX[i].it)==nil then table.remove(BOX,i) end end
function TakeInboxMoney(i) WALLET=WALLET+BOX[i].m BOX[i].m=0 gone(i) fire("MAIL_SUCCESS") end function TakeInboxItem(i,s) local id=BOX[i].it[s] if id==99 then return fire("MAIL_FAILED",99) end BOX[i].it[s]=nil FREE=FREE-1 gone(i) fire("MAIL_SUCCESS",id) end
C_Mail={SetOpeningAll=function() end,IsCommandPending=function() return false end} ATTACHMENTS_MAX_SEND=3 ATT={} CUR=nil
BAG={{id=1,q=1,c=7,s=5,n=20},{id=2,q=1,c=7,s=5,n=3},{id=3,q=1,c=7,s=6,n=4},{id=4,q=0,c=7,s=6,n=1},{id=5,q=2,c=4,s=1,n=1,b=true},{id=6,q=1,c=0,s=1,n=5},{id=7,q=1,c=7,s=5,n=1},{id=8,q=1,c=7,s=5,n=1}}
function HasSendMailItem(i) return ATT[i]~=nil end function GetCursorInfo() return CUR end function ClearCursor() CUR=nil end function ClickSendMailItemButton(i,rm) if rm then ATT[i].l=nil ATT[i]=nil else ATT[i]=CUR CUR.l=true CUR=nil end end
C_Item={GetItemCount=function() return 0 end,GetWeaponEnchantInfo=function() return {} end,GetItemInfo=function() end,GetItemInfoInstant=function(id) local x=BAG[id] or {} return id,"","","",7,x.c,x.s end,GetItemSubClassInfo=function(c,s) return "sous"..s end,GetItemClassInfo=function(c) return "classe"..c end}
function M:SetAutoFocus() end function M:SetMaxLetters() end function M:ClearFocus() end function M:HasFocus() end
C_Container={GetContainerItemID=function(b,s) return BAG[s] and BAG[s].id end,PickupContainerItem=function(b,s) CUR=BAG[s] end,GetContainerNumSlots=function(b) return b==0 and #BAG or 0 end,GetContainerItemInfo=function(b,s) local x=BAG[s] return {itemID=x.id,quality=x.q,isBound=x.b or false,isLocked=x.l or false,stackCount=x.n} end,CalculateTotalNumberOfFreeBagSlots=function() return FREE end,GetContainerItemQuestInfo=function() return {} end}
PC=0 function debugprofilestop() PC=PC+1 return PC end function date() return "2026" end function GetZoneText() return "Z" end
function CreateVector2D(x,y) return {x=x,y=y,GetXY=function() return x,y end} end
C_Minimap={GetViewRadius=function() return 100 end} function GetCVar() return "0" end function GetPlayerFacing() return 0 end
TICK={} ALLT={} C_Timer.NewTicker=function(_,f) ALLT[#ALLT+1]=f if _==1 then TICK[1]=f end return {Cancel=function() end} end
C_Map.GetWorldPosFromMapPos=function(m,v) return m==2 and 9 or 0,CreateVector2D(1000-v.y*1000,1000-v.x*1000) end
C_Map.GetMapPosFromWorldPos=function(c,v,m) return m,CreateVector2D((1000-v.y)/1000,(1000-v.x)/1000) end C_Map.GetUserWaypoint=function() end
TQ=0 C_SuperTrack={SetSuperTrackedQuestID=function(q) TQ=q or 0 end,GetSuperTrackedQuestID=function() return TQ end,IsSuperTrackingUserWaypoint=function() return false end}
C_QuestLog={IsComplete=function() return false end,GetHeaderIndexForQuest=function() end,GetNumQuestLogEntries=function() return 0 end,GetInfo=function() end,GetTitleForQuestID=function() return "Q" end,GetQuestsOnMap=function() return {{questID=7,x=.6,y=.62},{questID=8,x=.451,y=.9}} end,GetNextWaypoint=function() end} function GetQuestUiMapID() return 1 end
WorldMapFrame=new("Frame","WorldMapFrame",UIParent) CANV=new("Frame",nil,WorldMapFrame) CANV.w=1000 function M:GetHeight() return 1000 end function M:GetLeft() return 0 end function M:GetTop() return 0 end function M:GetRight() return 1000 end function M:GetBottom() return -1000 end
WorldMapFrame.ScrollContainer=CANV WorldMapFrame.GetCanvas=function() return CANV end WorldMapFrame.GetCanvasScale=function() return 1 end WorldMapFrame.GetMapID=function() return 1 end WorldMapFrame.GetPinFrameLevelsManager=function() return {GetValidFrameLevel=function() return 2000 end} end
function M:IsVisible() return self.shown end
XP,XPM,REST,CAPPED=100,1000,nil,false function UnitXP() return XP end function UnitXPMax() return XPM end function GetXPExhaustion() return REST end GameRulesUtil={CanShowExperienceBar=function() return not CAPPED end}
secret={} function issecretvalue(v) return v==secret end function canaccessvalue(v) return v~=secret end
''')
lua.execute('PixelHubDB={modules={vendor={repair=true,junk=true},errors={popup=true},spells={bars=true},diagnostic={spoken=true},auction={auto=true}},mail={alts={Arthus={class="HUNTER",realm="R",faction="Horde"}},favorites={Arthus=true}}}')
# cadre de métal des grandes fenêtres : teinté à la couleur du thème
lua.execute('PIECES={} NineSliceUtil={GetLayout=function(n) return n=="Dialog" end,ApplyLayoutByName=function(f) for i=1,8 do local t=f:CreateTexture() t.SetDesaturated=function(s,v) s.grey=v end t.SetVertexColor=function(s,...) s.rgb={...} end PIECES[#PIECES+1]=t end end} function M_GetRegions(self) local r={} for _,f in ipairs(frames) do if f.parent==self and f.ty=="CreateTexture" then r[#r+1]=f end end return unpack(r) end')
lua.execute('PanoramaDB={values={farclip=7000,volumeFog=true,waterDetail=3,Gamma=1},touched={farclip=true,volumeFog=true,waterDetail=true}} function QuestLogQuests_Update() end QuestObjectiveTracker={EndLayout=function() end}')
lua.execute('ForeverAnglerDB={key="PAGEDOWN",boost=true,autoLure=false,restock=0,biteSum=9000,biteN=775,catches={[6308]=107},zones={Fossoyeuse={k=9,e=0,bs=20,bn=2,fish={[6308]=9}}}}')
lua.execute('CLICKS={} function WorldMapFrame:AddCanvasClickHandler(f,p) CLICKS[p]=f if p==110 then CLICK=f end end C_QuestLog.IsQuestFlaggedCompleted=function() return false end C_QuestLog.IsOnQuest=function() return false end GetInstanceInfo=function() return INST or "Dehors",INST and "party" or "none",1,"",5,0,false,INST and 36 or 0 end IsInRaid=function() return false end GetNumGroupMembers=function() return 0 end C_LootHistory={GetSortedInfoForDrop=function(e,k) return LH and LH[k] end,GetInfoForEncounter=function() return {encounterName="Edwin VanCleef"} end,GetLootHistoryTime=function() return 5000 end} Enum.EncounterLootDropRollState={NeedMainSpec=0,NeedOffSpec=1,Transmog=2,Greed=3,NoRoll=4,Pass=5} C_Map.GetMapInfo=C_Map.GetMapInfo or function(m) return {name="Zone"..m,mapID=m} end CanDualWield=function() return DUAL or false end TooltipUtil={GetDisplayedItem=function() return "x",TIPLINK end} C_Item.GetItemStats=function(l) return IT and IT[l] and IT[l].st end C_Item.IsEquippableItem=function(l) return IT~=nil and IT[l]~=nil end C_Item.EquipItemByName=function(l,s) EQ={l,s} end C_PlayerInfo={CanUseItem=function() return true end} function GetInventoryItemLink(u,s) return WORN and WORN[u] and WORN[u][s] end UnitIsDeadOrGhost=function() return false end UnitExists=function(u) return PARTY and PARTY[u]~=nil or u=="player" end UnitIsUnit=function(a,b) return a==b end CanInspect=function() return true end NotifyInspect=function(u) INSP=u end ClearInspectPlayer=function() INSP=nil end UnitGroupRolesAssigned=function() return "NONE" end Constants.TraitConsts={INSPECT_TRAIT_CONFIG_ID=-1} C_ClassTalents={GetActiveConfigID=function() return 5 end} SPENT={0,0,0} C_Traits={GetConfigInfo=function(c) return c==5 and {treeIDs={9}} or nil end,GetGroupDisplayInfoByTreeID=function() return {{groupID=33,orderIndex=2},{groupID=31,orderIndex=0},{groupID=32,orderIndex=1}} end,GetGroupCurrencyInfo=function(c,ids) local r={} for i,id in ipairs(ids) do r[#r+1]={traitNodeGroupID=id,currencyInfos={{spent=SPENT[id-30]}}} end return r end} CCB=new("Frame","ContainerFrameCombinedBags") CCB.shown=false CCB.UpdateItems=function() end CCB.EnumerateValidItems=function(f) return ipairs(f.btn or {}) end HandyNotes_ForeverBooksCharDB={collected={geomancy=true,rumi=false}} function M_noop() end')
lua.execute('SLOW=0 CMP=0 VoiceOver={FuzzySearchBestKeys=function() CMP=CMP+1 return {similarity=1} end} VoiceOver.DataModules={HasGossipFor=function(self,d) SLOW=SLOW+1 if d.name=="boum" then error("x") end VoiceOver.FuzzySearchBestKeys() return d.unitGUID=="g1" end}')
def data(d):
    for x in ('Data','Names_frFR'): lua.eval('function(s) assert(loadstring(s))() end')(open(R+'../'+d+'/'+x+'.lua',encoding='utf8').read())
lua.globals().LOADRES=lambda: data('PixelHub_Resources')
lua.globals().LOADGEAR=lambda: data('PixelHub_Gear')
lua.globals().LOADUSES=lambda: data('PixelHub_Uses')
lua.execute('TooltipDataProcessor={AddTooltipPostCall=function(k,f) if k==1 then SPELLF=f return end local o=TIPF TIPF=o and function(...) o(...) f(...) end or f end} Enum.TooltipDataType={Item=0,Spell=1} Enum.UIMapType={Zone=3} function HandleModifiedItemClick() end function OpenWorldMap(m) OPENED=m WorldMapFrame.shown=true end C_Item.GetItemIconByID=function() return 1 end C_Map.GetMapChildrenInfo=function() return {{name="Fossoyeuse",mapID=1420}} end')
lua.execute(r"""
Enum.AuctionHouseNotification={AuctionSold=4,AuctionWon=2} Enum.AuctionHouseSortOrder={Price=0,Name=1} Enum.ItemCommodityStatus={Item=1,Commodity=2} Enum.AuctionHouseFilter={UsableOnly=2} Enum.AuctionStatus={Active=0,Sold=1}
ITEM_QUALITY_COLORS={[1]={hex="|cffffffff"}} READY=true COPPER=true AHLOG={} OWN={} LOTSC={} LOTSI={} REP={} BROWSE={}
local function L(n) return function(...) AHLOG[#AHLOG+1]={n,...} end end
C_AuctionHouse={IsThrottledMessageSystemReady=function() return READY end,SupportsCopperValues=function() return COPPER end,
GetNumCommoditySearchResults=function(id) return #(LOTSC[id] or {}) end,GetCommoditySearchResultInfo=function(id,i) return LOTSC[id][i] end,
GetNumItemSearchResults=function(k) return #(LOTSI[k.itemID] or {}) end,GetItemSearchResultInfo=function(k,i) return LOTSI[k.itemID][i] end,
MakeItemKey=function(id) return {itemID=id,itemLevel=0,itemSuffix=0,battlePetSpeciesID=0} end,GetItemKeyInfo=function(k) assert(k.itemLevel) return {itemName="Obj"..k.itemID} end,
GetItemKeyFromItem=function(l) return {itemID=BAG[l.s].id,itemLevel=0} end,GetItemCommodityStatus=function(l) return BAG[l.s].c==4 and 1 or 2 end,IsSellItemValid=function(l,e) assert(e==false) return OPENAH end,
SendSearchQuery=function(k) AHLOG[#AHLOG+1]={"search",k.itemID} end,SendBrowseQuery=function(q) assert(q.sorts and q.searchString) AHLOG[#AHLOG+1]={"browse",q.searchString} end,GetBrowseResults=function() return BROWSE end,HasFullBrowseResults=function() return true end,
ReplicateItems=L"replicate",GetNumReplicateItems=function() return #REP end,GetReplicateItemInfo=function(i) local r=REP[i+1] return "Objet"..r[1],1,r[2],1,true,1,"",0,0,r[3],0,nil,nil,nil,nil,0,r[1],true end,
StartCommoditiesPurchase=L"start",ConfirmCommoditiesPurchase=L"confirm",CancelCommoditiesPurchase=L"cancelbuy",PlaceBid=L"bid",CloseAuctionHouse=function() AHLOG[#AHLOG+1]={"close"} OPENAH=false fire("AUCTION_HOUSE_CLOSED") end,
GetAvailablePostCount=function(l) local n=0 for _,b in ipairs(BAG) do if b.id==BAG[l.s].id then n=n+b.n end end return n end,PostCommodity=function(l,d,n,p) AHLOG[#AHLOG+1]={"post",BAG[l.s].id,d,n,p} return NEEDC or false end,PostItem=function(l,d,n,b,p) assert(b==nil) AHLOG[#AHLOG+1]={"postitem",BAG[l.s].id,d,n,p} return false end,ConfirmPostCommodity=L"postok",ConfirmPostItem=L"postok",
CalculateCommodityDeposit=function() return 5 end,CalculateItemDeposit=function() return 5 end,QueryOwnedAuctions=L"owned",GetNumOwnedAuctions=function() return #OWN end,GetOwnedAuctionInfo=function(i) return OWN[i] end,CanCancelAuction=function() return true end,GetCancelCost=function() return 0 end,CancelAuction=L"cancel"}
ItemLocation={CreateFromBagAndSlot=function(_,b,s) return {b=b,s=s} end} C_Item.DoesItemExist=function(l) return BAG[l.s]~=nil end C_Item.GetItemID=function(l) return BAG[l.s].id end
C_MerchantFrame.GetItemInfo=function() end C_TradeSkillUI={GetRecipeInfo=function() return {learned=true} end,GetRecipeSchematic=function() return {quantityMin=1} end}
IsInGuild=function() return false end C_ChatInfo={RegisterAddonMessagePrefix=function() return 0 end}
SuperMarketDB={markets={["R-Horde"]={items={[2589]={obs={1000,50,2000,60},qty=5}}}}} function IsModifiedClick() return false end
""")
lua.execute(r"""
UnitGUID=UnitGUID or function(u) return u=="player" and "Player-1-A" or u=="target" and "Player-1-B" or nil end UnitIsPlayer=UnitIsPlayer or function() return true end
STAT={} CMPS={} function GetStatistic(id) return STAT[id] or "--" end function GetComparisonStatistic(id) return CMPS[id] or "--" end function GetAchievementInfo(id) return id,"Victoires "..id end C_AchievementInfo={IsValidAchievement=function() return true end}
function SetAchievementComparisonUnit(u) ASKED=u end function ClearAchievementComparisonUnit() ASKED=nil end function GetInboxInvoiceInfo(i) return INVOICE end
Enum.DamageMeterSessionType={Overall=0,Current=1} Enum.DamageMeterType={DamageDone=0,HealingDone=2,Interrupts=5,Dispels=6,DamageTaken=7,AvoidableDamageTaken=8,Deaths=9}
DM={[0]={},[1]={}} DMT={60,20} C_DamageMeter={IsDamageMeterAvailable=function() return true end,GetCombatSessionFromType=function(s,t) return {combatSources=DM[s][t] or {},durationSeconds=DMT[s+1]} end,
GetCombatSessionSourceFromType=function(s,t,g) return {combatSpells={{spellID=7620,totalAmount=30},{spellID=7620,totalAmount=5},{spellID=9,totalAmount=50}}} end} CV.damageMeterEnabled="1"
function SRC(n,c,a,me) return {name=n,classFilename=c,totalAmount=a,amountPerSecond=a/10,isLocalPlayer=me or false,sourceGUID="g"..n} end
""")
def boot():
    ns=lua.table()
    lua.globals().NS=ns
    for l in open(R+"PixelHub.toc"):
        l=l.strip().replace("\\","/")
        if l.endswith(".lua"):
            f=lua.eval("function(s,n) return assert(loadstring(s,n)) end")(open(R+l).read(),"@"+l); f("PixelHub",ns)
lua.execute(open(R+'../!PixelHub_Errors/Capture.lua').read())
lua.execute('HANDLER("Interface/AddOns/Tot/x.lua:3: raté")')
boot()
lua.execute(r'''
function fire(e,...) for _,f in ipairs(frames) do if f.sc.OnEvent and rawget(f,"ev") and f.ev[e] then local ok,er=pcall(f.sc.OnEvent,f,e,...) if not ok then error(er) end end end end
fire("ADDON_LOADED","x") fire("PLAYER_LOGIN") flush()
assert(NS.Active("infobar") and not NS.Active("invites"))
do -- barre d'infos : expérience par heure, temps avant le niveau, repos
local gt,now,ul,lvl=GetTime,100,UnitLevel,12 GetTime=function() return now end UnitLevel=function() return lvl end
local m=NS.byKey.infobar local function has(t) for _,f in ipairs(frames) do if f.shown and f.text==t then return true end end end
local function see(s,t) now=now+s m.Changed() assert(has(t),t) end
see(0,"|cffffd100–|r XP/h") assert(has("Niv. 13 : |cffffd100–|r") and has("Repos |cff9d9d9d0%|r"))
XP=200 see(30,"|cffffd100–|r XP/h") REST=455 see(30,"|cffffd1006 000|r XP/h") assert(has("Niv. 13 : |cffffd1008 min|r") and has("Repos |cff5aa9ff46%|r")) -- 100 en 60 s, reste 800
XP,XPM,lvl=50,2000,13 see(540,"|cffffd1005 700|r XP/h") assert(has("Niv. 14 : |cffffd10021 min|r")) -- niveau passé : 800 + 50 ; 950 en 600 s
XPM=2100 see(0,"|cffffd1005 700|r XP/h") -- maximum changé seul : pas un gain
local t=PixelHubDB.xp m.Disable() now=now+60 m.Enable() assert(PixelHubDB.xp==t and t.total==950) -- /reload
see(1200,"|cffffd1001 700|r XP/h") assert(t.total==850) assert(has("Niv. 14 : |cffffd1001 h 13|r")) -- le premier gain sort de la demi-heure
XP=2050 see(1,"|cffffd1005 700|r XP/h") XP,XPM=100,90000 see(1,"|cffffd1006 000|r XP/h") XP=20100 see(1,"|cffffd10046,0 k|r XP/h")
see(1900,"|cffffd100–|r XP/h") XP=20101 see(1,"|cffffd1002|r XP/h") assert(has("Niv. 14 : |cffffd100> 99 h|r"))
XP=secret see(1,"|cffffd1002|r XP/h") XP=20101
m.Disable() now=now+500 m.Enable() assert(PixelHubDB.xp~=t and PixelHubDB.xp.total==0) -- longue pause : on repart de zéro
CAPPED=true m.Changed() for _,f in ipairs(frames) do assert(not (f.shown and type(f.text)=="string" and f.text:find("XP/h"))) end CAPPED=false
XP,XPM,REST=100,1000,nil GetTime,UnitLevel=gt,ul m.Disable() PixelHubDB.xp=nil m.Enable() end
do -- boutons effacés au survol (mUI)
assert(db1.fadeOut and db1.parent~=Minimap) AL=nil db1.fadeOut:Play() assert(FADE=="stop" and AL==1) AL=nil db1:SetAlpha(0) assert(AL==1) end
do -- bouton de minicarte
local b=PixelHubMinimapButton assert(b.name:match("MinimapButton") and not b.name:match("%d$"),"nom attendu par MinimapButtonButton")
b.cx=80 b.sc.OnClick(b) b.sc.OnClick(b) end
do -- barre d'infos : largeur stable, vraies longueurs de texte
local M=getmetatable(frames[1]) local G=M.GetStringWidth M.GetStringWidth=function(s) return 6*#((s.text or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
local coin,money,rate,net=C_CurrencyInfo.GetCoinTextureString,GetMoney,GetFramerate,GetNetStats
C_CurrencyInfo.GetCoinTextureString=function(m) local g,s,c=math.floor(m/10000),math.floor(m/100)%100,m%100 return (g>0 and g.."g " or "")..(s>0 and s.."s " or "")..(c>0 and c.."c" or "") end
local B for _,f in ipairs(frames) do if f.sc.OnMouseUp and f.sc.OnUpdate and f.w==200 then B=f end end assert(B,"barre")
local W local function at(m,r,l) GetMoney=function() return m end GetFramerate=function() return r end GetNetStats=function() return 0,0,l,l end W=nil local old=B.SetWidth B.SetWidth=function(s,w) W=w end B.sc.OnUpdate(B,1) B.SetWidth=old return W end
at(123456,60,20) for _,v in ipairs{{120000,7,5},{990099,144,999},{100000,999,1500},{555555,30,80}} do assert(at(unpack(v))==nil,"la barre a bougé") end
assert(at(1000000,60,20)) 
M.GetStringWidth=G C_CurrencyInfo.GetCoinTextureString,GetMoney,GetFramerate,GetNetStats=coin,money,rate,net end
fire("MERCHANT_SHOW") assert(calls.rep==1 and calls.junk==1) shift=true fire("MERCHANT_SHOW") assert(calls.rep==1) shift=false
-- minicarte
assert(db1.parent~=Minimap and other.parent==Minimap and db1.strata=="DIALOG" and custom.parent==db1.parent and anon.parent==db1.parent and pin.parent==Minimap and pin2.parent==Minimap) custom:SetPoint("CENTER") flush() SlashCmdList.PIXELHUB("boutons") NS.SetEnabled(NS.byKey.minimap,false) assert(PixelHubMinimapButton.parent==Minimap) assert(db1.parent==Minimap) NS.SetEnabled(NS.byKey.minimap,true) assert(PixelHubMinimapButton.parent==db1.parent and db1.parent~=Minimap,"le tiroir doit le ranger")
-- pages + options
SlashCmdList.PIXELHUB("") assert(PixelHubFrame:IsShown())
-- à propos : les deux autres addons, un bouton pour celui qui est là, une adresse qui revient pour l'autre
do SlashCmdList.PIXELUI=function() SISTER=true end SlashCmdList.PIXELHUB("apropos") local b,u for _,f in ipairs(frames) do if f.w==148 and f.sc.OnClick then b=f end if f.ty=="EditBox" and f.text=="https://github.com/Vieuxpixels/pixel-cards-forever" then u=f end end
u.text="x" u.sc.OnTextChanged(u) assert(u.text:find("pixel%-cards")) b.sc.OnClick(b) assert(SISTER and not PixelHubFrame:IsShown()) SlashCmdList.PIXELUI=nil SlashCmdList.PIXELHUB("") assert(PixelHubFrame:IsShown()) end
for _,m in ipairs(NS.modules) do NS.Select(m) end
for _,f in ipairs(frames) do if f.w==400 and f.sc.OnClick then f.sc.OnClick(f) f.sc.OnClick(f) n400=(n400 or 0)+1 end end
assert(n400>=15,n400) -- fenetres
local h=MerchantFrame.TitleContainer h.sc.OnDragStart(h) h.sc.OnDragStop(h) assert(PixelHubDB.windows.MerchantFrame)
MerchantFrame:SetPoint("LEFT") assert(#MerchantFrame.pts==1 and MerchantFrame.pts[1][4]==12)
combat=true MerchantFrame:ClearAllPoints() MerchantFrame:SetPoint("LEFT") assert(MerchantFrame.pts[1][1]=="LEFT") combat=false
-- duels
do local n,hid=0 CancelDuel=function() n=n+1 end local H=StaticPopup_Hide StaticPopup_Hide=function(w) hid=w end
fire("DUEL_REQUESTED","Bob") flush() assert(n==0) NS.SetEnabled(NS.byKey.invites,true)
fire("DUEL_REQUESTED","Bob") flush() assert(n==1 and hid=="DUEL_REQUESTED")
fire("DUEL_TO_THE_DEATH_REQUESTED",secret) flush() assert(n==2 and hid=="DUEL_TO_THE_DEATH_REQUESTED")
PixelHubDB.modules.invites.duel=false fire("DUEL_REQUESTED","Bob") flush() assert(n==2) PixelHubDB.modules.invites.duel=true StaticPopup_Hide=H end
-- invitations
local function inv(n,g,role) fire("PARTY_INVITE_REQUEST",n,role,false,false,true,false,false,g) flush() end
NS.SetEnabled(NS.byKey.invites,true) inv("Bob","ami") inv("Bob","guilde") inv("Bob",secret) inv("Bob","x",true) assert(not calls.dec) PixelHubDB.modules.invites.group=false inv("Zoe","x") assert(not calls.dec) PixelHubDB.modules.invites.group=true
fire("CHAT_MSG_WHISPER_INFORM","yo","Zed-Royaume") inv("Zed","x") assert(not calls.dec) inv("Bob","x") assert(calls.dec==1)
fire("TIME_PLAYED_MSG",999,-0+7260) fire("PLAYER_LEVEL_UP",13,12,0,1,0,2,0,0,0,0) flush() assert(not calls.shot) local T for _,f in ipairs(frames) do if f.sparks then T=f end end assert(T.shown and T.strata=="FULLSCREEN_DIALOG" and T.spells[2].spell==6 and not T.spells[3].spell)
for i=1,40 do T.sc.OnUpdate(T,.1) end print(T.title.text,T.lines[1].label.text,T.lines[1].value.text,T.lines[2].value.text,T.footer.text) assert(not T.lines[3].shown)
MOUSE=true for i=1,200 do T.sc.OnUpdate(T,.1) end assert(T.shown) MOUSE=false for i=1,20 do if T.shown then T.sc.OnUpdate(T,.1) end end assert(not T.shown)
combat=true fire("PLAYER_LEVEL_UP",14,10,0,1,0,2,0,0,0,secret) flush() assert(not T.shown) combat=false fire("PLAYER_REGEN_ENABLED") assert(T.shown and T.spells[1].spell==2)
local function txt() return T.spellTitle.text,T.hint.text end print(txt())
fire("TRAINER_SHOW") flush() assert(FILT.unavailable==false and PixelHubDB.trainer.HUNTER[902].cost==300 and not PixelHubDB.trainer.HUNTER[904])
fire("PLAYER_LEVEL_UP",16,10,0,1,0,2,0,0,0,0) flush() print(txt()) assert(T.spells[2].spell==903 and not T.spells[3].spell)
-- personnage 3D de la carte : redemandé tant qu'il ne vient pas, laissé tranquille une fois là, redemandé si le jeu le vide, jamais plus de 15 fois
do local m,asked,file=T.model,0,nil m.SetUnit=function() asked=asked+1 end m.GetModelFileID=function() return file end
 local function pass(n) for i=1,n do T.age=1 T.sc.OnUpdate(T,.1) end end
 fire("PLAYER_LEVEL_UP",15,10,0,1,0,2,0,0,0,0) flush() assert(asked==1,asked) pass(12) assert(asked==3,asked)
 file=7 m.sc.OnModelLoaded(m) pass(30) assert(asked==3,asked) file=nil pass(6) assert(asked==4,asked) file=7 m.sc.OnModelLoaded(m) pass(30) assert(asked==4,asked)
 file=nil pass(300) assert(asked==15,asked) fire("PLAYER_LEVEL_UP",15,10,0,1,0,2,0,0,0,0) flush() assert(asked==16,asked) m.SetUnit,m.GetModelFileID=nil,nil end
fire("PLAYER_LEVEL_UP",15,10,0,1,0,2,0,0,0,0) flush() print(txt())
T:Hide() math.randomseed(3) for _,f in ipairs(frames) do if f.w==150 and f.sc.OnClick then f.sc.OnClick(f) if T.shown then break end SlashCmdList.PIXELHUB("") end end assert(T.shown) for i=1,150 do if T.shown then T.sc.OnUpdate(T,.1) end if i==50 then print("APERCU",T.lines[5].value.text,T.lines[7].value.text,T.footer.text) end end assert(not T.shown)
-- spoken
do local D=VoiceOver.DataModules assert(D:HasGossipFor({unitGUID="g1"})==true and D:HasGossipFor({unitGUID="g1"})==true and D:HasGossipFor({unitGUID="g2"})==false and D:HasGossipFor({unitGUID="g2"})==false) assert(SLOW==2 and CMP==0)
assert(VoiceOver.FuzzySearchBestKeys().similarity==1 and CMP==1) assert(not pcall(D.HasGossipFor,D,{name="boum"})) assert(VoiceOver.FuzzySearchBestKeys()) PixelHubDB.modules.diagnostic.spoken=false D:HasGossipFor({unitGUID="g1"}) assert(SLOW==4 and CMP==3) PixelHubDB.modules.diagnostic.spoken=true end
-- courrier
assert(not PixelHubDB.mail.alts.Arthus and PixelHubDB.mail.alts["Arthus Pixeltest"] and PixelHubDB.mail.favorites["Arthus Pixeltest"] and not PixelHubDB.mail.favorites.Arthus) PixelHubDB.mail.favorites={}
PixelHubDB.mail.alts.Bank={class="HUNTER",realm="R",faction="Horde"} PixelHubDB.mail.alts.Autre={class="HUNTER",realm="Z",faction="Horde"}
fire("MAIL_SHOW") local P for _,f in ipairs(frames) do if f.parent==MailFrame and f.sc.OnUpdate then P=f end end assert(P.shown)
local bt for _,f in ipairs(frames) do if f.parent==P and f.sc.OnClick then bt=bt or f end end bt.sc.OnClick(bt) for i=1,100 do P.sc.OnUpdate(P,.2) end flush()
assert(#BOX==2 and WALLET==620 and BOX[1].c==500 and BOX[2].it[1]==99)
local names={} for _,f in ipairs(frames) do if f.entry and f.shown then names[#names+1]=f.entry.header or f.entry.name end end print("LISTE",table.concat(names,",")) assert(table.concat(names,",")=="Mes rerolls,Bank")
SendMail("Ami") fire("MAIL_SEND_SUCCESS") for _,f in ipairs(frames) do if f.entry and f.entry.name=="Ami" then f.sc.OnClick(f,"RightButton") break end end
names={} for _,f in ipairs(frames) do if f.entry and f.shown then names[#names+1]=f.entry.header or f.entry.name end end print("LISTE",table.concat(names,",")) assert(table.concat(names,",")=="Favoris,Ami,Mes rerolls,Bank")
for _,f in ipairs(frames) do if f.entry and f.entry.name=="Bank" then f.sc.OnClick(f,"LeftButton") break end end assert(SendMailNameEditBox.text=="Bank")
SendMailFrame:Hide() SendMailFrame:Show() fire("BAG_UPDATE_DELAYED") local K={} for _,f in ipairs(frames) do if rawget(f,"group") and f.shown then K[#K+1]=f end end
assert(#K==3 and K[1].group.label=="sous5" and K[1].group.count==25 and K[2].group.count==4 and K[3].group.label=="classe0")
K[1].sc.OnClick(K[1],"LeftButton") assert(ATT[1].id==1 and ATT[2].id==2 and ATT[3].id==7) fire("MAIL_SEND_INFO_UPDATE") assert(K[1].group.count==1)
K[1].sc.OnClick(K[1],"RightButton") assert(not ATT[1]) for _,f in ipairs(frames) do if f.ty=="EditBox" then f.text=" Selwyne Modele " f.sc.OnEnterPressed(f) end end assert(PixelHubDB.mail.favorites["Selwyne Modele"])
-- chemin
local W,MI,DR for _,f in ipairs(frames) do if rawget(f,"beads") then if f.parent==Minimap then MI=f else W=f end end end
for _,f in ipairs(frames) do if f.sc.OnUpdate and f.parent==nil and f.shown and not rawget(f,"beads") then DR=DR or f end end
local function draw() for _,f in ipairs(frames) do if f.sc.OnUpdate and f.parent==nil and f.shown and not f.name then f.sc.OnUpdate(f,.06) end end end
draw() assert(W.used==0 and MI.used==0)
TQ=7 fire("SUPER_TRACKING_CHANGED") flush() draw() print("droite",W.used,MI.used) assert(W.used>=11 and W.used<=12 and MI.used>=4 and MI.used<=6)
local cb PixelHubTerrain={Has=function(c) return c==0 end,Walk=function(c,ax,ay,bx,by,roads,f) assert(c==0 and roads and math.abs(ax-380)<1 and math.abs(by-400)<1) cb=f return function() end end}
TICK[1]() cb({{x=380,y=549},{x=200,y=549},{x=200,y=400},{x=380,y=400}}) draw() print("trajet",W.used,MI.used) for _,f in ipairs(frames) do if type(f.text)=="string" and f.text:find(" m|r") then print("HUD",f.text) end end assert(W.used>=38 and W.used<=41)
PX=.595 TICK[1]() draw() assert(W.used==0) PX=.5 cb=nil GetTimeV=1 GetTime=function() return 200 end TICK[1]() assert(cb) cb(nil,"unreachable") PX=nil
-- trajet introuvable : de moins en moins d'essais, et tout de suite si on a bougé
do local g,now,n=GetTime,1000,0 GetTime=function() return now end local T=PixelHubTerrain PixelHubTerrain={Has=function() return true end,Walk=function(c,ax,ay,bx,by,r,f) n=n+1 f(nil,"unreachable") return function() end end} NS.byKey.path.Changed() for i=1,300 do now=now+1 TICK[1]() end assert(n>=6 and n<=11,n) local before=n PX=.9 TICK[1]() assert(n==before+1,"reprise") PX=nil TICK[1]() draw() assert(W.used==0 and MI.used==0,"fausse ligne droite") local vu for _,f in ipairs(frames) do if type(f.text)=="string" and f.text:find("vol d'oiseau") then vu=true end end assert(vu) PixelHubTerrain={Has=function() return true end,Walk=function(c,ax,ay,bx,by,r,f) f({{x=ax,y=ay},{x=bx+30,y=by}}) return function() end end} NS.byKey.path.Changed() draw() assert(W.used>0) for _,f in ipairs(frames) do if rawget(f,"info") and rawget(f,"arrow") then vu=tonumber(f.info.text:match("(%d+) m|r")) end end local _,hx,hy=NS.PlayerWorld() assert(math.abs(vu-(math.sqrt((380+30-hx)^2+(400-hy)^2)+30))<2,vu) PixelHubTerrain=T GetTime=g NS.byKey.path.Changed() end
-- quête cliquée après un guidage : elle le remplace ; une quête suivie toute seule par le jeu, non ; tes points attendent leur tour
do local g,now,PT=GetTime,5000,PixelHubTerrain PixelHubTerrain={Has=function() return true end,Walk=function() return function() end end} GetTime=function() return now end local function hud() draw() for _,f in ipairs(frames) do if rawget(f,"info") and rawget(f,"arrow") and f.shown then return f.title.text end end end local pts for _,v in pairs(PixelHubDB.points) do pts=v end wipe(pts)
TQ=7 NS.GuideTo("Breton",0,900,900) assert(#pts==1 and hud()=="Breton",hud())
fire("QUEST_ACCEPTED",7) C_SuperTrack.SetSuperTrackedQuestID(7) flush() assert(#pts==1 and hud()=="Breton","suivi automatique")
now=now+60 C_SuperTrack.SetSuperTrackedQuestID(7) flush() assert(#pts==0 and hud()=="Q",hud())
NS.GuideTo("Forge",0,900,900) assert(hud()=="Forge") pts[1].guide=nil C_SuperTrack.SetSuperTrackedQuestID(7) flush() assert(#pts==1 and hud()=="Q") TQ=0 TICK[1]() assert(hud()=="Forge")
TQ=7 local n,i=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo C_QuestLog.GetNumQuestLogEntries=function() return 2,1 end C_QuestLog.GetInfo=function(k) return k==1 and {isHeader=true} or {questID=7} end
local a,b={continent=0,wx=5000,wy=5000},{continent=0,wx=380,wy=400} assert(NS.QuestSpot({a,b})==b and NS.QuestSpot({a})==nil) C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo=n,i wipe(pts) TQ=7 GetTime=g PixelHubTerrain=PT PixelHubTerrain={Has=PT.Has,Walk=function() return function() end end} NS.byKey.path.Changed() PixelHubTerrain=PT end
-- esquisse sur la carte pendant le calcul, jamais sur la minicarte ; calcul rapide seulement tant qu'on attend
do local PT,fast,sk,wk=PixelHubTerrain PixelHubTerrain={Has=function() return true end,Hurry=function(v) fast=v end,Sketch=function(c,ax,ay,bx,by,r,f) sk=f return function() end end,Walk=function(c,ax,ay,bx,by,r,f) wk=f return function() end end}
local function info() for _,f in ipairs(frames) do if rawget(f,"info") and rawget(f,"arrow") and f.shown then return f.info.text end end end
HT=GetTime GetTime=function() return HT()+CLK end CLK=5
local nw,wx,wy=0 PixelHubTerrain.Walk=function(c,ax,ay,bx,by,r,f) nw,wx,wy,wk=nw+1,bx,by,f return function() end end
NS.GuideTo("Loin",0,380,-2400) draw() assert(fast==12 and W.used==0 and nw==0 and sk)
sk({{x=380,y=600},{x=380,y=0},{x=380,y=-900},{x=380,y=-1900},{x=380,y=-2400}}) CLK=6 draw() assert(MI.used==0,"esquisse") local h=info() assert(h and h:find("~ 3000 m"),h) assert(nw==1 and wy==0,"premier morceau")
wk({{x=380,y=600},{x=380,y=300},{x=380,y=0}}) CLK=7 draw() h=info() assert(MI.used>0 and h:find("~ 29%d%d m") and h:find("min"),h) assert(nw==2 and wy==-900 and fast==12)
wk({{x=380,y=0},{x=380,y=-900}}) assert(nw==3 and wy==-1900 and fast==5) wk(nil,"unreachable") assert(nw==4 and wy==-2400,"droit au but") wk({{x=380,y=-900},{x=380,y=-2400}}) CLK=8 draw() h=info() assert(h:find("29%d%d m") and not h:find("~") and fast==nil and nw==4,h)
for _,v in pairs(PixelHubDB.points) do wipe(v) end GetTime=HT
-- quête de donjon : l'entrée, d'après le titre du journal
local gi,gz,hi=C_QuestLog.GetInfo,GetRealZoneText,C_QuestLog.GetHeaderIndexForQuest C_QuestLog.GetHeaderIndexForQuest=function() return 1 end C_QuestLog.GetInfo=function() return {isHeader=true,title="Les Mortemines"} end GetRealZoneText=function(id) return id==36 and "Mortemines" or id and "Autre" or "Fossoyeuse" end
local seen; local tw=C_Map.GetWorldPosFromMapPos C_Map.GetWorldPosFromMapPos=function(m,p) if m==1436 then seen=p end return tw(m,p) end TQ=999999 TICK[1]() assert(seen,"entrée du donjon") C_QuestLog.GetInfo=function() return {isHeader=true,title="Durotar"} end seen=nil TICK[1]() assert(not seen)
C_Map.GetWorldPosFromMapPos=tw C_QuestLog.GetInfo,GetRealZoneText,C_QuestLog.GetHeaderIndexForQuest=gi,gz,hi or function() end PixelHubTerrain=PT end
-- autre continent : la meilleure traversée, puis on repart de l'autre côté ; quai hors d'atteinte : on en essaie un autre
do local PT,tw,ga,uf,co,X,Y=PixelHubTerrain,C_Map.GetWorldPosFromMapPos,C_Map.GetAreaInfo,UnitFactionGroup,0,-9443,60 C_Map.GetAreaInfo=function(i) return "Z"..i end UnitFactionGroup=function() return "Alliance" end
C_Map.GetWorldPosFromMapPos=function() return co,{GetXY=function() return X,Y end} end
local walks={} PixelHubTerrain={Has=function() return true end,Hurry=function() end,Sketch=function(c,ax,ay,bx,by,r,f) f({{x=ax,y=ay},{x=(ax+bx)/2,y=by},{x=bx,y=by}}) return function() end end,Walk=function(c,ax,ay,bx,by,r,f) walks[#walks+1]={c,bx,by,f} return function() end end}
local function title() draw() for _,f in ipairs(frames) do if rawget(f,"info") and rawget(f,"arrow") and f.shown then return f.title.text,f.info.text end end end
for _,v in pairs(PixelHubDB.points) do wipe(v) end NS.GuideTo("Mauren",1,1100,400) flush() flush() local t=title() assert(t=="Bateau : Z442" or t=="Boat: Z442",t) local w=walks[#walks] assert(w[1]==0)
X,Y=-8655,1340 TICK[1]() flush() TICK[1]() flush() local _,i=title() assert(i=="embarque ici" or i=="board here",i) co,X,Y=1,6548,942 TICK[1]() flush() assert(title()=="Mauren",title())
-- tram puis bateau : en passant par le monde du tram (369), sans relevé, on refait un plan à l'arrivée
do local has=PixelHubTerrain.Has PixelHubTerrain.Has=function(c) return c~=369 end for _,v in pairs(PixelHubDB.points) do wipe(v) end co,X,Y=0,-9443,60 NS.GuideTo("Theramore",1,-3700,-4400) flush() flush() assert(title()~="Theramore",title())
co,X,Y=369,0,0 TICK[1]() flush() TICK[1]() flush() co,X,Y=0,-4839,-1318 TICK[1]() flush() TICK[1]() flush() t=title() assert(t=="Bateau : Z513" or t=="Boat: Z513",t) PixelHubTerrain.Has=has co,X,Y=0,-9443,60 end
co,X,Y=0,-9443,60 TICK[1]() flush() TICK[1]() flush() local first=walks[#walks] for n=1,6 do walks[#walks][4](nil,"unreachable") TICK[1]() flush() TICK[1]() flush() end assert(walks[#walks][2]~=first[2] or walks[#walks][3]~=first[3],"autre quai")
-- même continent : le tram s'il est nettement plus court, sinon à pied
for _,v in pairs(PixelHubDB.points) do wipe(v) end X,Y=-9443,60 PixelHubTerrain.Sketch=function(c,ax,ay,bx,by,r,f) local far=by==-1700 and 10000 or math.sqrt((ax-bx)^2+(ay-by)^2)*1.2 f({{x=ax,y=ay},{x=ax,y=ay+far},{x=ax,y=ay+far}}) return function() end end NS.GuideTo("Paluns",0,-3900,-1700) flush() flush() t=title() assert(t=="Tram : Z1537" or t=="Tram: Z1537",t)
for _,v in pairs(PixelHubDB.points) do wipe(v) end NS.GuideTo("Ouest",0,-10500,1000) flush() flush() assert(title()=="Ouest",title())
for _,v in pairs(PixelHubDB.points) do wipe(v) end C_Map.GetWorldPosFromMapPos,C_Map.GetAreaInfo,UnitFactionGroup,PixelHubTerrain=tw,ga,uf,PT
-- quête sans lieu : ForeverDB
-- lieu caché par le jeu (femme de Mankrik) : repère au bout du tracé ; quête située par le jeu : aucun repère en plus
do local function pins() local n=0 for _,f in ipairs(frames) do if rawget(f,"number") and f.shown and f.pin~=false and f.parent and rawget(f.parent,"Bead") then n=n+1 end end return n end
-- plusieurs endroits possibles : le but ne change pas en chemin
do local q,old=NS.QUEST_SPOTS[9999],NS.PlayerWorld NS.QUEST_SPOTS[9999]="|999901=1413,100,100;1413,900,900/|" local px,py=select(2,NS.ToWorld(1413,.1,.1)) NS.PlayerWorld=function() return NS.ToWorld(1413,.1,.1) end local _,x1=NS.QuestSpotKnown(999901) NS.PlayerWorld=function() return NS.ToWorld(1413,.9,.9) end local _,x2=NS.QuestSpotKnown(999901) assert(x1==.1 and x2==.1,x2) NS.PlayerWorld,NS.QUEST_SPOTS[9999]=old,q end
local PT=PixelHubTerrain PixelHubTerrain={Has=function() return true end,Walk=function() return function() end end} TQ=4921 TICK[1]() draw() local a=pins() TQ=7 TICK[1]() draw() assert(a==1 and pins()==0,a.." "..pins()) PixelHubTerrain=PT TQ=0 TICK[1]() TQ=7 TICK[1]() end
local ic=C_QuestLog.IsComplete C_QuestLog.IsComplete=function() return false end local m,x=NS.QuestSpotKnown(79008) assert(m==1413 and math.abs(x-.464)<.003,m) assert(NS.QuestSpotKnown(176)==1429 and not NS.QuestSpotKnown(999999)) C_QuestLog.IsComplete=ic end
TQ=999999 TICK[1]() draw() assert(W.used==0) TQ=0 TICK[1]() NS.SetEnabled(NS.byKey.path,false) NS.SetEnabled(NS.byKey.path,true)
-- cibles de quête
do local on1=UnitName UnitName=function() return "Moi" end local plates={} for i=1,4 do plates["nameplate"..i]=CreateFrame("Frame") plates["nameplate"..i].UnitFrame=false plates["nameplate"..i].TargetIndicator=false plates["nameplate"..i].mUIPlate=false end local LT=Enum.TooltipDataLineType
local P1=plates.nameplate1 P1.UnitFrame=CreateFrame("Frame",nil,P1) for _,k in ipairs({"HealthBarsContainer","PlayerLevelDiffFrame","RaidTargetFrame"}) do P1.UnitFrame[k]=CreateFrame("Frame",nil,P1.UnitFrame) end P1.UnitFrame.RaidTargetFrame.shown=false for _,f in ipairs({P1,P1.UnitFrame,P1.UnitFrame.HealthBarsContainer,P1.UnitFrame.PlayerLevelDiffFrame,P1.UnitFrame.RaidTargetFrame}) do for _,k in ipairs({"GetPoint","GetWidth","GetHeight","GetSize","GetLeft","GetRight","GetTop","GetBottom","GetCenter","GetRect"}) do f[k]=function() error("mesure interdite sur une barre : "..k) end end end
C_NamePlate={GetNamePlateForUnit=function(u) return plates[u] end} local oa,op,on,oi=UnitCanAttack,UnitIsPlayer,C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo UnitCanAttack=function(_,u) return u~="nameplate4" end UnitIsPlayer=function() return false end
C_QuestLog.GetNumQuestLogEntries=function() return 1,1 end C_QuestLog.GetInfo=function() return {questID=5} end C_QuestLog.GetQuestObjectives=function() return {{text=MURLOC,type="item"},{text="1/8 Loup tué",type="monster"}} end MURLOC="2/10 Nageoire de murloc" fire("QUEST_LOG_UPDATE") flush()
local function o(t,d) return {type=LT.QuestObjective,leftText=t,completed=d} end local T={type=LT.QuestTitle,leftText="Q"} local function who(n) return {type=LT.QuestPlayer,leftText=n} end local me=UnitName("player")
local tips={nameplate1={T,o("- 2/10 Nageoire de murloc",false)},nameplate2={T,o("8/8 Loup tué",true)},nameplate3={T,who("Autre"),o("1/8 Loup tué",false),who(me),o("3/8 Loup tué",false)},nameplate4={T,o("1/8 Loup tué",false)}} C_TooltipInfo.GetUnit=function(u) return {lines=tips[u]} end
local made={} local CF=CreateFrame CreateFrame=function(...) local f=CF(...) made[#made+1]=f return f end for i=1,4 do fire("NAME_PLATE_UNIT_ADDED","nameplate"..i) end flush() CreateFrame=CF
assert(#made==2,#made) local by={} for _,m in ipairs(made) do by[m.kind]=m end assert(by.loot.left==8 and by.loot.shown and by.loot.count.text==8 and by.kill.left==5 and by.kill.parent==plates.nameplate3)
local TI={shown=true,left={shown=true}} for _,f in ipairs({TI,TI.left}) do f.IsShown=function(x) return x.shown end end for _,p in pairs(plates) do p.TargetIndicator=false end local side by.loot.SetPoint=function(_,_,to) side=to end P1.mUIPlate=CreateFrame("Frame",nil,P1) P1.mUIPlate.TargetIndicator=TI fire("PLAYER_TARGET_CHANGED") flush() assert(side==TI.left) TI.shown=false fire("PLAYER_TARGET_CHANGED") flush() assert(side==P1.UnitFrame.HealthBarsContainer) local gt,reads=C_TooltipInfo.GetUnit,0 C_TooltipInfo.GetUnit=function(u) reads=reads+1 return gt(u) end for i=1,20 do fire("QUEST_LOG_UPDATE") flush() flush() end fire("RAID_TARGET_UPDATE") flush() assert(reads==0,"journal inchangé : aucune barre relue") C_TooltipInfo.GetUnit=gt
tips.nameplate1[2]=o("- 10/10 Nageoire de murloc",true) MURLOC="10/10 Nageoire de murloc" fire("QUEST_LOG_UPDATE") flush() flush() assert(not by.loot.shown and by.kill.shown) NS.SetEnabled(NS.byKey.questmobs,false) assert(not by.kill.shown) fire("QUEST_LOG_UPDATE") flush() assert(not by.kill.shown) NS.SetEnabled(NS.byKey.questmobs,true) flush() assert(by.kill.shown)
fire("NAME_PLATE_UNIT_REMOVED","nameplate3") assert(not by.kill.shown) for i=1,4 do fire("NAME_PLATE_UNIT_REMOVED","nameplate"..i) end
do local seen,gp,gu=0,C_NamePlate.GetNamePlateForUnit,C_TooltipInfo.GetUnit C_NamePlate.GetNamePlateForUnit=function() return P1 end C_TooltipInfo.GetUnit=function() seen=seen+1 end for i=11,30 do fire("NAME_PLATE_UNIT_ADDED","nameplate"..i) end flush() assert(seen==8,seen) flush() assert(seen==16) flush() flush() assert(seen==20,seen) for i=11,30 do fire("NAME_PLATE_UNIT_REMOVED","nameplate"..i) end C_NamePlate.GetNamePlateForUnit,C_TooltipInfo.GetUnit=gp,gu end UnitCanAttack,UnitIsPlayer=oa,op C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo=on,oi UnitName=on1 end
-- balises
do local G=function(k) return "GameObject-0-1-2-3-"..k.."-00AA" end local plate=CreateFrame("Frame") plate.UnitFrame=CreateFrame("Frame",nil,plate) local cv={SoftTargetInteract="1",SoftTargetNameplateInteract="0"} local oc=C_CVar C_CVar={GetCVarDefault=function(n) return "d" end,GetCVar=function(n) return cv[n] end,SetCVar=function(n,v) cv[n]=v end}
local ug,un,ud,ul,gp,gi,cl,gu,np,rel,gs,on=UnitGUID,UnitName,UnitIsDead,UnitLevel,GetProfessions,GetProfessionInfo,CanLootUnit,C_TooltipInfo.GetUnit,C_NamePlate,C_QuestLog.UnitIsRelatedToActiveQuest,C_Spell.GetSpellName,ns_play
local guid,name,loot=nil,"",false UnitGUID=function() return guid end UnitName=function() return name end UnitIsDead=function() return true end UnitLevel=function() return 24 end GetProfessions=function() return 1,2,nil,nil,3 end GetProfessionInfo=function(i) return "m",1,({60,10,100})[i],300,0,0,({186,182,393})[i],0 end CanLootUnit=function() return loot,loot end
UNIT_SKINNABLE_LEATHER="Dépeçable" C_TooltipInfo.GetUnit=function() return {lines={{leftText="Dépeçable"}}} end C_NamePlate={GetNamePlateForUnit=function() return plate end} local quest=false C_QuestLog.UnitIsRelatedToActiveQuest=function() return quest end
NS.SetEnabled(NS.byKey.beacons,false) NS.SetEnabled(NS.byKey.beacons,true) assert(cv.SoftTargetInteract=="3" and NS.db.modules.beacons.kept.SoftTargetInteract=="1")
local B local CF=CreateFrame CreateFrame=function(...) local f=CF(...) if not B and select(3,...)==plate then B=f end return f end
local function at(g,n) guid,name=g,n fire("PLAYER_SOFT_INTERACT_CHANGED") return B and B.shown and B or nil end
local b=at(G(1731),"Filon de cuivre") assert(b and b.name.text=="Filon de cuivre" and cv.SoftTargetNameplateInteract=="1" and b.note.text=="") CreateFrame=CF
do
 local channel=UnitChannelInfo
 local opts=NS.db.modules.beacons
 UnitChannelInfo=function() return C_Spell.GetSpellName(7620) end
 local originalPlay, sounds = NS.Play, 0
 NS.Play=function(key) if key=="beacon" then sounds=sounds+1 end end
 opts.quietBobber=true
 assert(at(G(35591),"Bouchon de pêche") and sounds==0)
 UnitChannelInfo=function() return nil end
 fire("UNIT_SPELLCAST_CHANNEL_STOP","player")
 assert(not B.shown,"bouchon encore visible après la pêche")
 flush()
 opts.quietBobber=false
 UnitChannelInfo=function() return C_Spell.GetSpellName(7620) end
 assert(at(G(35591).."1","Bouchon de pêche") and sounds==1)
 NS.Play=originalPlay
 opts.bobber=false assert(not at(G(35591),"Bouchon de pêche"))
 opts.bobber=true UnitChannelInfo=function() return nil end
 assert(not at(G(35591),"Bouchon de pêche"))
 UnitChannelInfo=channel
 assert(at(G(999999),"Tonneau"))
 local prof,info=GetProfessions,GetProfessionInfo
 GetProfessions=function() return 1,2,nil,nil,3,4 end
 GetProfessionInfo=function(i) if i==4 then return "Fishing",1,100,300,0,0,356,0 end return info(i) end
 fire("SKILL_LINES_CHANGED")
 for _,id in ipairs({180712,180184,180582,180658,180657,180656,180661,180655}) do assert(at(G(id),"Banc")) end
 opts.pools=false assert(not at(G(180712),"Banc")) opts.pools=true
 GetProfessions,GetProfessionInfo=prof,info fire("SKILL_LINES_CHANGED")
end
assert(not at(G(1735),"Gisement de fer") and cv.SoftTargetNameplateInteract=="0") NS.db.modules.beacons.unable=false b=at(G(1735),"Gisement de fer") assert(b and b.note.text:find("125") and b.note.text:find("60")) NS.db.modules.beacons.unable=true
assert(not at(G(999999),"Chaise en bois")) assert(at(G(999999),"Coffre")) assert(at(G(999999),"Mailbox")) quest=true assert(at(G(999999),"Levier")) quest=false assert(at("Creature-0-1-2-3-77-00","Loup")==nil) -- compétence 100 : une bête de niveau 24 en demande 120
UnitLevel=function() return 19 end assert(at("Creature-0-1-2-3-77-00","Loup").note.text=="") loot=true assert(not at("Creature-0-1-2-3-77-00","Loup")) NS.db.modules.beacons.loot=true assert(at("Creature-0-1-2-3-77-00","Loup")) NS.db.modules.beacons.loot=false
local O=NS.db.modules.beacons local or_,od=UnitRace,date date=function() return DAY end DAY="0715" UnitRace=function() return "x",RACE end
do plate.UnitFrame=false assert(at(G(1731),"Filon de cuivre")) fire("NAME_PLATE_UNIT_REMOVED","nameplate9") assert(not B.shown,"barre sans cadre") plate.UnitFrame=CreateFrame("Frame",nil,plate)
local pw,mv,gt,best,mi=NS.PlayerWorld,NS.MiniView,GetTime,C_Map.GetBestMapForUnit,C_Map.GetMapInfo local now,asked,drawn,X=90000,0,0,500 GetTime=function() return now end NS.PlayerWorld=function() asked=asked+1 return 0,X,500 end NS.MiniView=function(...) drawn=drawn+1 return mv(...) end NS.db.nodes={[4242]={{1731,"Cuivre",0.5,0.5}}} C_Map.GetBestMapForUnit=function() return 4242 end C_Map.GetMapInfo=function() return {mapType=3,name="Z"} end NS.RefreshBeacons()
local dr for _,f in ipairs(frames) do if f.sc.OnUpdate then local i=1 while true do local k,v=debug.getupvalue(f.sc.OnUpdate,i) if not k then break end if k=="DrawSmall" then for j=1,20 do local a=debug.getupvalue(v,j) if a=="lastRadius" then dr=f end end end i=i+1 end end end local function tick(n) for i=1,n do now=now+0.04 dr.sc.OnUpdate(dr,0.06) end end
tick(1) assert(drawn==1,drawn) tick(20) assert(drawn==1,"immobile : rien n'est redessiné") X=510 tick(1) assert(drawn==2) fire("SKILL_LINES_CHANGED") now=now-0.001 tick(1) assert(drawn==2,"métiers inchangés")
do
 local frame=plate.UnitFrame
 local alpha=0.8
 frame.GetAlpha=function() return alpha end
 frame.SetAlpha=function(_,value) alpha=value end
 assert(at(G(1731),"Filon de cuivre") and alpha==0)
 alpha=1
 tick(1)
 assert(alpha==0,"barre redevenue visible")
 at(nil,"")
 assert(alpha==1,"opacité de la barre non restaurée")
end
NS.db.nodes={} NS.RefreshBeacons() now=now+1 tick(1) asked=0 tick(20) assert(asked==0,"rien autour : position jamais demandée") NS.db.nodes=nil NS.PlayerWorld,NS.MiniView,GetTime,C_Map.GetBestMapForUnit,C_Map.GetMapInfo=pw,mv,gt,best,mi NS.RefreshBeacons()
local fc=NS.db.fishing.cvars NS.db.fishing.cvars={SoftTargetInteract="3"} cv.SoftTargetInteract="3" NS.SetEnabled(NS.byKey.beacons,false) assert(NS.db.fishing.cvars.SoftTargetInteract=="1") cv.SoftTargetInteract="3" NS.SetEnabled(NS.byKey.beacons,true) assert(NS.db.modules.beacons.kept.SoftTargetInteract=="1" and NS.db.fishing.cvars.SoftTargetInteract=="3") NS.db.fishing.cvars=fc end
local O=NS.db.modules.beacons local od=date date=function() return DAY end
DAY="0715" local d,t,y=NS.BeaconTheme() assert(d[1]=="deco_signature" and t=="crystal" and y=="paint")
O.look="Scourge" O.tip="beam" O.style="ink" d,t,y=NS.BeaconTheme() assert(d[1]=="deco_signature" and t=="crystal" and y=="paint")
DAY="1223" d,t,y=NS.BeaconTheme() assert(d[1]=="deco_xmas" and t=="xmas" and y=="paint")
DAY="0101" assert(NS.BeaconTheme()[1]=="deco_xmas") DAY="0103" assert(NS.BeaconTheme()[1]=="deco_signature")
O.fest="never" DAY="1223" assert(NS.BeaconTheme()[1]=="deco_signature")
for _,k in ipairs({"xmas","hallow","dead","brew","fire","noble","love","lunar"}) do O.fest=k NS.byKey.beacons.Changed() end
O.look,O.fest,O.tip,O.style=nil,nil,nil,nil date=od at(nil,"") assert(not B.shown) NS.SetEnabled(NS.byKey.beacons,false) assert(cv.SoftTargetInteract=="1" and cv.SoftTargetNameplateInteract=="0" and NS.db.modules.beacons.kept==nil) cv.SoftTargetInteract="3" NS.SetEnabled(NS.byKey.beacons,true) NS.SetEnabled(NS.byKey.beacons,false) assert(cv.SoftTargetInteract=="d")
C_CVar=oc UnitGUID,UnitName,UnitIsDead,UnitLevel,GetProfessions,GetProfessionInfo,CanLootUnit,C_TooltipInfo.GetUnit,C_NamePlate,C_QuestLog.UnitIsRelatedToActiveQuest=ug,un,ud,ul,gp,gi,cl,gu,np,rel NS.SetEnabled(NS.byKey.beacons,true) end
-- album
do local A=NS.db.album or {} NS.db.album=nil local T0=1800000000 local ot,om,oi=time,C_Map.GetBestMapForUnit,C_Item.GetItemInfoInstant time=function() return T0 end C_Map.GetBestMapForUnit=function() return 1429 end
local G=function(k,n) return "GameObject-0-1-2-3-"..k.."-00"..n end local S={} GetNumLootItems=function() return #S end GetLootSlotLink=function(i) return S[i] and "item:"..S[i][1]..":" end GetLootSlotInfo=function(i) return 1,"x",S[i][2] end GetLootSourceInfo=function(i) return S[i][3],1 end local fishing=false IsFishingLoot=function() return fishing end
local function loot(t) S=t fire("LOOT_READY") fire("LOOT_READY") for i=1,#t do fire("LOOT_SLOT_CLEARED",i) end fire("LOOT_CLOSED") end
loot({{2770,3,G(1731,"a")},{774,1,G(1731,"a")}}) loot({{2770,2,G(1731,"a")}}) local D=NS.db.album assert(D.found.copper.n==1 and D.items[2770]==5 and D.items[774]==1 and D.found.copper.by[1429]==1)
T0=T0+100 loot({{2770,2,G(1731,"b")}}) assert(D.found.copper.n==2 and D.session.active==100) loot({{99,1,"Creature-0-1-2-3-7-00a"}}) assert(not D.items[99]) local gs=C_Spell.GetSpellName C_Spell.GetSpellName=function() return nil end
fishing=true loot({{21071,1,G(35591,"c")}}) loot({{6291,1,G(35591,"d")}}) fishing=false assert(D.found.fish_sage.n==1 and D.found.fish.n==1) C_Spell.GetSpellName=gs
FallenGlowDB={collection={["copper vein"]={n=420,z=1429,f=1700000000,c="ore"},["ooze covered gold vein"]={n=2,f=1,z=1}},stats={since=5,zones={[1436]={["copper vein"]=111,["coffre endommagé"]=4}}},session={items={[6291]={count=349},[6303]={count=3},[6359]={count=13},[2319]={count=27}}}} local old=PixelHubDB.album
local og,GO=NS.GuideTo NS.GuideTo=function(n) GO=n end SlashCmdList.PIXELHUB("album") local W=PixelHubAlbumFrame assert(W.shown) local c=W.cells for _,k in ipairs({"m","s","f","c","stats","h"}) do W.tabs[k].sc.OnClick(W.tabs[k]) end W.tabs.m.sc.OnClick(W.tabs.m) local n=0 for i=1,32 do if c[i].shown then n=n+1 if c[i].entry.art=="copper" then assert(c[i].count.text==2) c[i].sc.OnEnter(c[i]) c[i].sc.OnClick(c[i]) end end end assert(n==23,n) NS.GuideTo=og
W.tabs.stats.sc.OnClick(W.tabs.stats) assert(W.stats.sides[1].rows[1].shown and W.reset.shown and not c[1].shown) W.reset.sc.OnClick(W.reset) assert(not W.stats.sides[1].rows[1].shown and W.stats.sides[2].rows[1].shown) SlashCmdList.PIXELHUB("album") assert(not W.shown) NS.ShowModule("beacons") local go for _,f in ipairs(frames) do if (f.text=="Ouvrir l'album" or f.text=="Open the album") and f.parent and f.parent.sc and f.parent.sc.OnClick then go=f.parent end end assert(go) go.sc.OnClick(go) assert(W.shown) go.sc.OnClick(go) assert(not W.shown)
for _,p in ipairs(NS.MOMENTS) do assert(NS.TuneOf(p.key)) end time,C_Map.GetBestMapForUnit,C_Item.GetItemInfoInstant=ot,om,oi IMPORT=true end
-- tri des sacs
do local S,CI,CC,Q={},C_Item,C_Container,C_QuestLog local save={CI.GetItemInfo,CC.GetContainerItemInfo,CC.GetContainerNumSlots,CC.GetContainerItemQuestInfo,CC.UseContainerItem,Q.IsOnQuest,Q.IsQuestFlaggedCompleted,GetProfessions,GetProfessionInfo,UnitLevel,UnitClass,C_PlayerInfo.CanUseItem,C_TooltipInfo.GetBagItem,NS.GearJudge,NS.GearCan,NS.Camp,CI.RequestLoadItemDataByID}
-- id = { nom, qualité, niveau requis, emplacement, revente, classe, sous-classe }
local I={[1]={"Lin",1,0,"",13,7,5},[2]={"Dent",0,0,"",5,15,0},[3]={"Lettre",1,0,"",0,12,0},[4]={"Trophée",1,0,"",0,12,0},[5]={"Épée",2,20,"INVTYPE_WEAPON",500,2,7},[6]={"Casque",2,24,"INVTYPE_HEAD",400,4,2},[7]={"Pain",1,1,"",1,0,5},[8]={"Fil",1,0,"",25,7,5},[9]={"Cape",4,20,"INVTYPE_CLOAK",900,4,1},[10]={"Pierre",1,0,"",0,15,0},[11]={"Plan",2,0,"",100,9,4},[12]={"Coeur",1,0,"",40,7,8},[6948]={"Pierre de foyer",1,0,"",0,15,0},[13]={"Perdu",1,0,"",0,12,0},[14]={"Prime",1,0,"",30,7,8}}
local done,on,bound,used={},{},{},{}
CI.GetItemInfo=function(l) local id=tonumber(tostring(l):match("%d+")) local x=I[id] if x then return x[1],l,x[2],10,x[3],"","",20,x[4],1,x[5],x[6],x[7] end end
CC.GetContainerNumSlots=function(b) return b==0 and #S or 0 end CC.GetContainerItemInfo=function(b,s) local e=b==0 and S[s] if e then return {itemID=e[1],hyperlink="item:"..e[1]..":",stackCount=e[2] or 1,isBound=e[3] or false,quality=I[e[1]] and I[e[1]][2],hasLoot=e.loot,hasNoValue=false,isLocked=false,iconFileID=1} end end
CC.GetContainerItemQuestInfo=function() return {isQuestItem=false,isActive=false} end CC.UseContainerItem=function(b,s) used[#used+1]=S[s][1] S[s]=nil end CI.RequestLoadItemDataByID=function() ASKED=true end
Q.IsOnQuest=function(q) return on[q] or false end Q.IsQuestFlaggedCompleted=function(q) return done[q] or false end GetProfessions=function() return 1 end GetProfessionInfo=function() return "Couture",1,60,150,0,0,197,0 end UnitLevel=function() return 20 end UnitClass=function() return "Mage","MAGE",8 end C_PlayerInfo.CanUseItem=function() return false end C_TooltipInfo.GetBagItem=function() return {lines={}} end NS.Camp=function() return "Horde" end
NS.GearJudge=function(l) if l:find(":5:") then return {gain=-3,better=false} end if l:find(":6:") then return {gain=4,better=true} end end NS.GearCan=function(id) return id~=5 end
local real=PixelHubUses PixelHubUses={recipes={},items={[1]="q:50|r:197/1/75/9",[3]="q:51",[4]="s:52",[8]="r:197/100/200/3,164/1/50/1",[11]="r:164/20/100/1",[12]="q:53,54,55",[14]="q:56"},lost={[13]=true},quests={[50]="Lin;3;1;;0;;",[51]="Vieille;15;10;;0;;",[52]="Chasse;20;18;H;0;;",[53]="Allié;20;18;A;0;;",[54]="Guerrier;20;18;;1;;",[55]="Forge;20;18;;0;;164/10",[56]="Prime;20;10;;0;p;"}}
local M=NS.Market local w,cut=M.Worth,M.Cut M.Worth=function(id) return id==12 and 500 or id==5 and 90000 or id==2 and 5 or nil end
S={{1,20},{2,3},{3},{4},{5},{6},{7,5},{8,2},{9},{10},{11},{12,4},{6948},{13},{14},{404}}
done[51]=true NS.SortChanged() flush() flush() SlashCmdList.PIXELHUB("tri") local W=PixelHubSortFrame assert(W.shown)
local function got(tab) W.tabs[tab].sc.OnClick(W.tabs[tab]) local t={} for _,r in ipairs(W.rows) do if r.shown then t[r.item.id]=r.why.text end end return t end
local v,a,t,k,u=got("vendor"),got("auction"),got("toss"),got("keep"),got("unsure")
assert(v[2] and v[7],"dent et pain au marchand") assert(k[1] and k[1]:find("Couture"),k[1]) assert(k[8] and k[8]:find("100"),k[8]) assert(t[3] and t[3]:find("Vieille"),t[3]) assert(k[4] and k[4]:find("Chasse")) assert(a[5] and a[12] and a[11],"enchères") assert(k[6] and k[6]:find("24")) assert(k[6948] and u[10] and u[9] and t[13],"reste") assert(ASKED,"fiche demandée au jeu")
-- lié : jamais à l'hôtel des ventes ; quête en cours : passe avant tout ; ton choix : passe avant l'avis
S[12][3]=true on[52]=true NS.SortChanged() flush() flush() v,k=got("vendor"),got("keep") assert(v[12] and k[4]==nil)
on[53]=true NS.SortChanged() flush() flush() assert(got("keep")[12]:find("Allié")) on[53]=nil NS.SortChanged() flush() flush() got("vendor") for _,r in ipairs(W.rows) do if r.shown and r.item.id==2 then r.choice.sc.OnClick(r.choice) break end end assert(got("keep")[2]) got("keep") for _,r in ipairs(W.rows) do if r.shown and r.item.id==2 then r.choice.sc.OnClick(r.choice) break end end assert(got("vendor")[2])
-- vente : rien sans marchand, 12 au plus, le moins cher d'abord
MerchantFrame.shown=false W.sell.sc.OnClick(W.sell) assert(#used==0,"rien sans marchand") MerchantFrame.shown=true S={} for i=1,15 do S[i]={2,i} end S[16]={6948} W.Refresh() W.sell.sc.OnClick(W.sell) assert(#used==12,#used) for _,id in ipairs(used) do assert(id==2) end assert(S[16] and S[15] and S[14] and S[13] and not S[1])
-- composant inconnu des données, ou données absentes : jamais au marchand ; infobulle d'un autre addon avec un simple numéro
do local keep,la=PixelHubUses,C_AddOns.LoadAddOn PixelHubUses={recipes={},items={},quests=keep.quests,lost={}} local worth=M.Worth M.Worth=function() return 1 end S={{1,20}} NS.SortChanged() flush() flush() W:Hide() W.shown=true W.Refresh() assert(not got("vendor")[1] and got("unsure")[1],"composant inconnu")
PixelHubUses=nil C_AddOns.LoadAddOn=function() end NS.SortChanged() flush() flush() assert(not got("vendor")[1] and got("unsure")[1],"sans données") C_AddOns.LoadAddOn=la PixelHubUses=keep M.Worth=worth
local go=GameTooltip.GetOwner local odd=new("Button",nil,UIParent) odd.item=6948 odd.GetBagID=false odd.GetID=false GameTooltip.GetOwner=function() return odd end TIPF(GameTooltip,{id=6948}) GameTooltip.GetOwner=go end
-- fiches pas encore chargées par le jeu à l'ouverture : la fenêtre se complète toute seule
do local gi,mf=CI.GetItemInfo,MerchantFrame.shown MerchantFrame.shown=false W.shown=false S={{2,3},{69999}} I[69999]=nil CI.GetItemInfo=function() end NS.SortChanged() flush() flush() flush() W.shown=true W.sc.OnShow(W) assert(W.empty.text:find("regarde") or W.empty.text:find("Looking"),W.empty.text)
CI.GetItemInfo=gi S={{2,3}} flush() flush() assert(W.tabs.vendor.sub.text:find("1"),"fiche arrivée après coup : "..W.tabs.vendor.sub.text) MerchantFrame.shown=mf end
-- composant devenu gris : à vendre seulement si aucune recette connue ne s'en sert
do local gi,kr=GetProfessionInfo,NS.KnownRecipes GetProfessionInfo=function() return "Couture",1,100,150,0,0,197,0 end local known={} NS.KnownRecipes=function() return known end PixelHubUses.recipes={[197]="900/0/1/25/50/0/1*1;901/0/1/25/50/0/77*1"} S={{1,20}}
local function why() NS.SortChanged() flush() flush() return got("unsure")[1] end W.shown=true
local a=why() assert(a and a:find("ouvre ce métier"),a) known[901]=true assert(not why() and (got("vendor")[1] or got("auction")[1]),"aucune recette connue") known[900]=true a=why() assert(a and a:find("sert encore"),a)
GetProfessionInfo,NS.KnownRecipes=gi,kr PixelHubUses.recipes={} NS.SortChanged() flush() flush() end
-- infobulle, marques, module coupé
S={{2,3},{6948}} NS.SortChanged() flush() flush() local cell=new("Button",nil,UIParent) cell.GetBagID=function() return 0 end cell.GetID=function() return 1 end local lines={} local go,al=GameTooltip.GetOwner,GameTooltip.AddLine GameTooltip.GetOwner=function() return cell end GameTooltip.AddLine=function(_,x) lines[#lines+1]=x end TIPF(GameTooltip,{id=2}) assert(table.concat(lines):find("marchand"),"infobulle") GameTooltip.GetOwner,GameTooltip.AddLine=go,al
W:Hide() NS.SetEnabled(NS.byKey.sort,false) NS.SetEnabled(NS.byKey.sort,true) PixelHubUses=real M.Worth,M.Cut=w,cut
CI.GetItemInfo,CC.GetContainerItemInfo,CC.GetContainerNumSlots,CC.GetContainerItemQuestInfo,CC.UseContainerItem,Q.IsOnQuest,Q.IsQuestFlaggedCompleted,GetProfessions,GetProfessionInfo,UnitLevel,UnitClass,C_PlayerInfo.CanUseItem,C_TooltipInfo.GetBagItem,NS.GearJudge,NS.GearCan,NS.Camp,CI.RequestLoadItemDataByID=unpack(save,1,17) flush() flush() PixelHubDB.sort=nil end
-- secrets
do local Q,CI,camp,n1,tw=C_QuestLog,C_Item,NS.Camp,NS.GuideTo,NS.ToWorld local a,b,c=Q.IsQuestFlaggedCompleted,Q.IsOnQuest,CI.GetItemCount local done,on,bag={},{},{} Q.IsQuestFlaggedCompleted=function(q) return done[q] or false end Q.IsOnQuest=function(q) return on[q] or false end CI.GetItemCount=function(i) return bag[i] or 0 end NS.Camp=function() return "Horde" end local G,far NS.GuideTo=function(n) G=n end NS.ToWorld=function(m) if m~=2652 then return 1,2,3 end end
SlashCmdList.PIXELHUB("secrets") local W=PixelHubSecretsFrame assert(W.shown) local function rows() local t={} for i,r in ipairs(W.rows) do if r.shown then t[#t+1]=r end end return t end
local r=rows() assert(#r==7 and r[1].title.text:find("Les restes brûlés") and r[1].where.text:find("46.4"),"camp de la Horde") r[1].sc.OnClick(r[1]) assert(G=="Les restes brûlés") r[1].sc.OnEnter(r[1])
-- une étape reconnue valide les précédentes ; une étape cochée à la main se décoche
done[79192]=true W.Refresh() r=rows() for i=1,3 do assert(W.rows[i].entry.done and not W.rows[i].check.shown) end assert(not W.rows[4].entry.done and W.rows[4].check.shown) W.rows[4].check.sc.OnClick(W.rows[4].check) assert(W.rows[4].entry.done and W.rows[4].check.shown) W.rows[4].check.sc.OnClick(W.rows[4].check) assert(not W.rows[4].entry.done)
bag[211527]=1 W.Refresh() assert(W.tabs.bag.sub.text:find("Terminé"))
-- un objet vu une fois reste compté
W.tabs.dawn.sc.OnClick(W.tabs.dawn) assert(#rows()==7) bag[280612]=1 W.Refresh() bag[280612]=0 W.Refresh() W.sc.OnMouseWheel(W,20) assert(W.rows[1].entry.done and W.rows[1].entry.step.item[1]==280612) W.sc.OnMouseWheel(W,-8) G=nil for _,x in ipairs(W.rows) do if x.shown and x.entry.step.at and x.entry.step.at[1]==2652 then x.sc.OnClick(x) far=true end end assert(far and G==nil,"lieu inconnu du jeu") for _,k in ipairs({"mason","signs","bag"}) do W.tabs[k].sc.OnClick(W.tabs[k]) end
NS.Camp=function() return "Alliance" end W.Refresh() W:Hide() Q.IsQuestFlaggedCompleted,Q.IsOnQuest,CI.GetItemCount,NS.Camp,NS.GuideTo,NS.ToWorld=a,b,c,camp,n1,tw PixelHubDB.secrets=nil end
-- métiers
do local gp,gi,M,CI,sn=GetProfessions,GetProfessionInfo,NS.Market,C_Item,C_Spell.GetSpellName local ic,w,vb,vs,pr,us,nm,ns_=CI.GetItemCount,M.Worth,M.VendorBuy,M.VendorSell,M.Price,M.Usual,M.Name,NS.AuctionNeed local RK,MOSTR=1,75 GetProfessions=function() return 1,2 end GetProfessionInfo=function(i) if i==2 then return "Minage",1,300,300,0,0,186 end return "Couture",1,RK,MOSTR,0,0,197 end
local real=PixelHubUses PixelHubUses={items={},quests={},lost={},recipes={[186]="9/0/1/5/10/0/1*1",[197]="101/501/1/25/50/0/601*2;102/502/1/30/60/50/501*1+602*1;103/503/40/60/80//601*1;104/504/20/70/90/100/601*1;105/505/60/90/110/10/603*1"}} -- 103 : plan ; 104 : la moins chère une fois apprise
local P={[601]=10,[602]=5,[603]=500} M.Worth=function(id) return P[id] end M.Price=function() end M.Usual=function() end M.VendorBuy=function() end M.VendorSell=function(id) return id==501 and 3 or 0 end M.Name=function(id) return "Obj"..id end C_Spell.GetSpellName=function(id) return "Sort"..id end CI.GetItemCount=function(i) return i==601 and 5 or 0 end
SlashCmdList.PIXELHUB("metiers") local W=PixelHubCraftsFrame assert(W.shown) local function legs() local t={} for _,r in ipairs(W.rows) do if r.shown then t[#t+1]=r.leg end end return t end
do
 local db,place,zone,world,guide,camp,map=PixelHubResources,NS.RecipePlace,NS.RecipeZone,NS.RecipeWorld,NS.GuideTo,NS.Camp,C_Map.GetBestMapForUnit
 local area,destination=41,nil
 PixelHubResources={items={},lessons={[101]="A;197;1;0;T:1:0:1:0",[102]="B;197;1;0;V:2:0:1:0",[103]="C;197;1;0;V:3:0:1:0",[104]="D;197;1;0;T:4:0:1:0"}}
 NS.Camp=function() return "Alliance" end
 NS.RecipePlace=function(_,id) return {name="PNJ"..id,camp=id==3 and "H" or "A",maps={[id==4 and 42 or 41]={{0.2,0.3}}}} end
 NS.RecipeZone=function(id) return "Zone "..id end
 NS.RecipeWorld=function(id,x,y) return 1,id,12 end
 NS.GuideTo=function(name,c,x,y) destination={name,x} end
 C_Map.GetBestMapForUnit=function() return area end
 W.views.learn.sc.OnClick(W.views.learn)
 local page=W.learn
 page.zone.sc.OnClick(page.zone)
 assert(page.rows[1].entry.teacher=="PNJ1" and page.rows[2].entry.teacher=="PNJ2" and not page.rows[3].entry,"zone et faction")
 page.rows[2].sc.OnClick(page.rows[2])
 page.guide.sc.OnClick(page.guide)
 assert(destination[1]=="PNJ2" and destination[2]==41)
 area=42 fire("ZONE_CHANGED_NEW_AREA")
 assert(page.rows[1].entry.teacher=="PNJ4" and not page.rows[2].entry)
 page.zone.sc.OnClick(page.zone)
 assert(page.rows[3].entry and not page.rows[4].entry)
 PixelHubResources,NS.RecipePlace,NS.RecipeZone,NS.RecipeWorld,NS.GuideTo,NS.Camp,C_Map.GetBestMapForUnit=db,place,zone,world,guide,camp,map
 W.views.route.sc.OnClick(W.views.route)
end
local l=legs() assert(#l>=2 and l[1].from==1 and l[#l].to==75,"de 1 à 75") for i=2,#l do assert(l[i].from==l[i-1].to) end for _,x in ipairs(l) do assert(x.r and x.r.spell~=103,"plan inconnu écarté") if x.from<20 then assert(x.r.learn<=x.from) end end assert(l[#l].r.spell==104 and l[#l].lesson==100)
for _,r in ipairs(W.rows) do if r.shown then r.sc.OnEnter(r) end end
do local real,id,craft=NS.ResourceShow NS.ResourceShow=function(a,b) id,craft=a,b end W.rows[1].sc.OnClick(W.rows[1]) NS.ResourceShow=real assert(id and craft==true,"une recette ouvre Fabrication") end
local want={} NS.AuctionNeed=function(id,n) want[id]=n end W.buy.sc.OnClick(W.buy) assert(want[601] and want[601]>20 and not want[501],"composants manquants, sans ce qu'on fabrique")
C_TradeSkillUI.GetAllRecipeIDs=function() return {103} end C_TradeSkillUI.IsTradeSkillLinked=function() return false end C_TradeSkillUI.IsTradeSkillGuild=function() return false end P[601]=10 P[602]=5 fire("TRADE_SKILL_LIST_UPDATE") flush() for _,m in pairs(PixelHubDB.crafts) do assert(m[103]) end RK=45 W.Refresh() l=legs() assert(l[1].r.spell==103 or l[1].r.spell==104)
W.goals[150].sc.OnClick(W.goals[150]) l=legs() assert(l[#l].to==150 and not l[#l].r,"trou annoncé") assert(W.sub.text:find("75")) P[601]=nil W.Refresh() assert(W.sub.text:find("scan"),W.sub.text) W.tabs[2].sc.OnClick(W.tabs[2])
local other for _,tab in ipairs(W.tabs) do if tab.shown and tab.skill.id==186 then other=tab end end other.sc.OnClick(other) assert(#legs()==0 and W.scene.shown,"au maximum") W:Hide() PixelHubUses=real GetProfessions,GetProfessionInfo,CI.GetItemCount,M.Worth,M.VendorBuy,M.VendorSell,M.Price,M.Usual,M.Name,NS.AuctionNeed=gp,gi,ic,w,vb,vs,pr,us,nm,ns_ C_Spell.GetSpellName=sn PixelHubDB.crafts=nil PixelHubResources=nil end
-- composants demandés, achetés chez le marchand
do local CI,MF,M=C_Item,C_MerchantFrame,NS.Market local k={CI.GetItemCount,MF.GetItemInfo,GetMerchantNumItems,GetMerchantItemID,GetMoney,M.Name,GetTime,GetMerchantItemMaxStack,BuyMerchantItem}
local bag,gold,now,got,goods={},1000,5e5,{},{{2320,10,1,-1},{2321,100,5,-1},{2324,25,1,1}} CI.GetItemCount=function(id) return bag[id] or 0 end GetMoney=function() return gold end GetTime=function() return now end M.Name=function(id) return "Obj"..id end
GetMerchantNumItems=function() return #goods end GetMerchantItemID=function(i) return goods[i][1] end MF.GetItemInfo=function(i) local g=goods[i] return {price=g[2],stackCount=g[3],numAvailable=g[4],isPurchasable=true,hasExtendedCost=g[5] or false} end GetMerchantItemMaxStack=function() return 20 end
BuyMerchantItem=function(i,n) got[#got+1]=goods[i][1].."x"..n bag[goods[i][1]]=(bag[goods[i][1]] or 0)+n end
local list=M.Store().list for i=#list,1,-1 do list[i]=nil end local function buys() local t=table.concat(got," ") got={} return t end local function row(id) for _,w in ipairs(list) do if w.id==id then return w end end end
shift=false fire("MERCHANT_CLOSED") NS.AuctionNeed(2320,1,"Fil",7001) NS.AuctionNeed(2320,1,"Fil",7001) NS.AuctionNeed(2320,1,"Fil",7002) NS.AuctionNeed(2318,8,"Cuir",7001) NS.AuctionNeed(2321,40,"Fil fin") flush() assert(buys()=="" and NS.ShopHint()~="","rien loin du marchand")
fire("MERCHANT_SHOW") assert(NS.ShopHint()=="") flush() local b=buys() assert(b=="2320x2","deux objets, deux bobines ; le reste de la liste n'est pas acheté : "..b) fire("BAG_UPDATE_DELAYED") assert(not row(2320) and row(2318).order and row(2321))
bag[2320]=0 fire("MERCHANT_CLOSED") now=now+9 fire("MERCHANT_SHOW") flush() assert(buys()=="","une demande ne sert qu'une fois")
NS.AuctionNeed(2320,1,"Fil",7001) flush() assert(buys()=="2320x1","marchand déjà ouvert") NS.AuctionNeed(2320,1,"Fil",7001) flush() assert(buys()=="","pas deux fois avant la réponse") fire("BAG_UPDATE_DELAYED") fire("MERCHANT_CLOSED") now=now+9
NS.AuctionNeed(2321,7,"Fil fin",7003) shift=true fire("MERCHANT_SHOW") flush() assert(buys()=="","Maj") shift=false fire("MERCHANT_CLOSED") gold=150 fire("MERCHANT_SHOW") flush() assert(buys()=="" and row(2321).order,"pas assez d'or") fire("MERCHANT_CLOSED") gold=1000 fire("MERCHANT_SHOW") flush() b=buys() assert(b=="2321x10","par paquets de cinq : "..b) fire("BAG_UPDATE_DELAYED") assert(row(2321) and not row(2321).order and row(2321).need==40,"l'autre besoin reste") now=now+9
bag={} NS.AuctionNeed(2321,24,"Fil fin",7003) flush() b=buys() assert(b=="2321x20 2321x5","par piles : "..b) fire("BAG_UPDATE_DELAYED") now=now+9
NS.AuctionNeed(2324,3,"Rare",7004) flush() assert(buys()=="2324x1","stock limité") fire("BAG_UPDATE_DELAYED") assert(row(2324).order) now=now+9 goods[3][4]=-1 goods[3][5]=true fire("MERCHANT_SHOW") flush() assert(buys()=="","contre des jetons : jamais") goods[3][5]=nil
PixelHubDB.modules.auction.merchant=false fire("MERCHANT_SHOW") flush() assert(buys()=="") PixelHubDB.modules.auction.merchant=true fire("MERCHANT_SHOW") flush() b=buys() assert(b=="2324x2",b) fire("BAG_UPDATE_DELAYED") assert(not row(2324)) fire("MERCHANT_CLOSED")
for i=#list,1,-1 do list[i]=nil end CI.GetItemCount,MF.GetItemInfo,GetMerchantNumItems,GetMerchantItemID,GetMoney,M.Name,GetTime,GetMerchantItemMaxStack,BuyMerchantItem=unpack(k,1,9) end
-- métiers : équipement à fabriquer, et chances dans la fenêtre du jeu
do local T,CI,M,I=C_TradeSkillUI,C_Item,NS.Market,{} for _,k in ipairs({"GetItemInfo","GetItemInfoInstant","GetItemCount","IsEquippedItem","RequestLoadItemDataByID"}) do I[k]=CI[k] or false end
local keep={GetProfessions,GetProfessionInfo,PixelHubUses,PixelHubGear,M.Worth,M.VendorBuy,M.VendorSell,M.Name,NS.GearCan,NS.GearLabel,NS.AuctionNeed,T.IsTradeSkillLinked,T.IsTradeSkillGuild,T.GetBaseProfessionInfo,T.GetTradeSkillDisplayName,UnitLevel,PixelHubDB.crafts,NS.ResourceShow,T.GetRecipeInfo}
local RK,BONUS,LV=50,0,20 GetProfessions=function() return 1,2 end UnitLevel=function() return LV end
GetProfessionInfo=function(i) if i==2 then return "Cuisine",1,10,75,0,0,185,0 end return "Couture",1,RK,75,0,0,8197,BONUS end -- 8197 : numéro inconnu, le nom tranche
T.GetTradeSkillDisplayName=function(id) return id==165 and "Couture" or "autre" end
PixelHubUses={items={},quests={},lost={},recipes={[185]="50/900/1/40/90/0/601*1",[165]="201/801/1/40/80/0/601*4;202/802/45/60/90/100/601*2+602*1;203/803/30/60/90//602*3;204/804/70/90/110/0/602*3;205/805/1/60/90/0/602*1;206/806/1/60/90/0/601*1;207/602/1/30/60/0/601*2"}}
PixelHubGear={items={[801]="10;15;2;0",[802]="18;22;2;0",[803]="18;23;3;0",[804]="22;27;2;0",[805]="18;22;2;128",[806]="60;60;4;0"}} -- 805 : mage seulement ; 806 : niveau 60
PixelHubDB.crafts=nil for k,v in pairs(NS.KnownRecipes()) do NS.KnownRecipes()[k]=nil end NS.KnownRecipes()[201]=true
local PL={[801]="INVTYPE_CHEST",[802]="INVTYPE_HEAD",[803]="INVTYPE_CLOAK",[804]="INVTYPE_HEAD"} local loaded,asked={},0
CI.GetItemInfo=function(id) id=tonumber(tostring(id):match("%d+")) if PL[id] and loaded[id] then local n,p=PixelHubGear.items[id]:match("^(%d+);(%d+)") return "Objet"..id,"lien"..id,2,tonumber(p),tonumber(n) end end CI.GetItemInfoInstant=function(id) return id,nil,nil,PL[id] end
CI.RequestLoadItemDataByID=function(id) loaded[id]=true asked=asked+1 end local worn,bag={},{} CI.IsEquippedItem=function(id) return worn[id] or false end CI.GetItemCount=function(id) return bag[id] or 0 end
NS.GearCan=function(id) return PL[id]~=nil or id==805 or id==806 end local G={[801]=-5,[802]=8,[803]=20,[804]=30} NS.GearLabel=function(l,n,me) assert(me) local g=G[tonumber(l:match("%d+"))] return (g>0 and "+" or "")..g.." %",{better=g>0,gain=g,percent=g} end
M.Worth=function(id) return ({[601]=10,[602]=50})[id] end M.VendorBuy=function() end M.VendorSell=function() return 0 end M.Name=function(id) return "Obj"..id end local want={} NS.AuctionNeed=function(id,n) want[id]=n end
local W=PixelHubCraftsFrame local P=W.wear W:Show() assert(not P.shown and W.rows[1].shown,"le chemin d'abord")
W.views.wear.sc.OnClick(W.views.wear) assert(P.shown and not W.rows[1].shown and not W.buy.shown and not W.goals[75].shown)
local function run() for _=1,6 do P.sc.OnUpdate(P,1) end end local function ids() local t={} for _,r in ipairs(P.rows) do if r.shown then t[#t+1]=r.entry.id end end return table.concat(t," ") end
run() assert(asked==2 and ids()=="802 801",ids()) assert(W.tabs[1].shown and W.tabs[1].skill.id==165 and not W.tabs[2].shown,"la cuisine n'habille personne")
assert(P.rows[1].cost.text and P.rows[1].from.text:find("chez le maître") and P.rows[2].from.text:find("connue")) assert(not W.sub.text:find("Analyse") and W.sub.text:find("1 améliorations"),W.sub.text)
-- 602 se fabrique avec deux 601, moins cher : la liste d'achats demande donc 2 + 2 fois 601
P.rows[1].buy.sc.OnClick(P.rows[1].buy) assert(want[601]==4 and not want[602],"liste d'achats") want={} bag[602]=1 bag[601]=1 W.Refresh() P.rows[1].buy.sc.OnClick(P.rows[1].buy) assert(want[601]==2 and not want[602],"déjà en sac : le total à avoir") bag[601]=2 W.Refresh() assert(not P.rows[1].buy.shown and P.rows[1].cost.text:find("réunis")) assert(not P.rows[1].make.shown,"recette pas connue")
do local op,rd,cr,bi=T.OpenTradeSkill,T.IsTradeSkillReady,T.CraftRecipe,T.GetBaseProfessionInfo local opened,made,base=nil,nil,nil T.IsTradeSkillLinked=function() return false end T.IsTradeSkillGuild=function() return false end T.GetBaseProfessionInfo=function() return base end T.IsTradeSkillReady=function() return true end T.OpenTradeSkill=function(id) opened=id return true end T.CraftRecipe=function(id,n) made=id.."x"..n end
bag={[601]=3} W.Refresh() local b=P.rows[2].make assert(not b.shown and P.rows[2].buy.shown) bag={[601]=4} W.Refresh() assert(b.shown and not P.rows[2].buy.shown,"créer")
b.sc.OnClick(b) assert(opened==8197 and not made,"le métier s'ouvre d'abord, avec le numéro du jeu") base={professionID=8197,professionName="Couture"} b.sc.OnClick(b) assert(made=="201x1") made=nil bag={} b.sc.OnClick(b) assert(not made,"sans composants")
local r,s,ok=NS.CraftKnown(801) assert(r.spell==201 and s.id==165 and ok==false) assert(NS.CraftKnown(802)==nil) T.OpenTradeSkill,T.IsTradeSkillReady,T.CraftRecipe,T.GetBaseProfessionInfo=op,rd,cr,bi end bag={}
P.reach[2].sc.OnClick(P.reach[2]) run() assert(ids()=="803 802 801",ids()) P.reach[3].sc.OnClick(P.reach[3]) run() assert(ids()=="804 803 802 801",ids()) assert(P.rows[1].name.text:find("22") and P.rows[1].from.text:find("50"))
for _,b in pairs(P.slots) do if b.slot==1 then b.sc.OnClick(b) end end assert(ids()=="804 802",ids()) for _,b in pairs(P.slots) do if b.slot==18 then b.sc.OnClick(b) end end assert(ids()=="" and P.scene.shown) P.slots[0].sc.OnClick(P.slots[0])
for _,r in ipairs(P.rows) do if r.shown then r.sc.OnEnter(r) r.buy.sc.OnEnter(r.buy) end end local opened NS.ResourceShow=function(id,c) opened=c and id end P.rows[1].sc.OnClick(P.rows[1]) assert(opened==804)
W.tabs[1].sc.OnClick(W.tabs[1]) assert(W.only==165 and ids()=="804 803 802 801") W.tabs[1].sc.OnClick(W.tabs[1]) assert(W.only==nil) worn[801]=true RK=70 fire("SKILL_LINES_CHANGED") flush() run() assert(P.rows[4].gain.text:find("portes") and P.rows[1].from.text:find("maître"))
NS.SetEnabled(NS.byKey.gear,false) W.Again() assert(P.scene.shown and P.empty.text:find("Équipement"),P.empty.text) NS.SetEnabled(NS.byKey.gear,true) flush()
local g,la=PixelHubGear,C_AddOns.LoadAddOn C_AddOns.LoadAddOn=function() end PixelHubGear=nil W.Again() assert(P.scene.shown and P.empty.text:find("PixelHub_Gear"),P.empty.text) PixelHubGear=g C_AddOns.LoadAddOn=la W.sc.OnMouseWheel(W,-1) W.sc.OnMouseWheel(W,1) W.views.route.sc.OnClick(W.views.route) assert(W.rows[1].shown and not P.shown) W:Hide()
-- la fenêtre du jeu : ses lignes ne reçoivent aucun champ de notre part
RK=50 Enum.TradeskillRelativeDifficulty={Optimal=0,Medium=1,Easy=2,Trivial=3} local cb,tip KNOWN.GetUnboundedStringWidth=true local SU,ER=ScrollUtil,EventRegistry ScrollUtil={AddInitializedFrameCallback=function(_,f,o) cb=function(...) f(o,...) end end} EventRegistry={RegisterCallback=function(_,e,f,o) assert(e=="Professions.RecipeListOnEnter") tip=function(...) f(o,...) end end}
Professions={GetHighestLearnedRecipe=function() end} local link=false T.IsTradeSkillLinked=function() return link end T.IsTradeSkillGuild=function() return false end T.GetBaseProfessionInfo=function() return {professionID=8197,professionName="Couture"} end
local function line(id,hue,learned,grey,can) local made={} local row={LockedIcon={IsShown=function() return false end},Count={IsShown=function() return true end,GetStringWidth=function() return 20 end},Label={GetUnboundedStringWidth=function() return 400 end,SetWidth=function(_,w) made.width=w end},GetWidth=function() return 276 end}
row.CreateFontString=function() local t=new("FontString") made.text=t return t end setmetatable(row,{__newindex=function(_,k) error("champ écrit dans une ligne du jeu : "..k) end})
return row,{GetData=function() return {recipeInfo={recipeID=id,name="R"..id,relativeDifficulty=hue,learned=learned,maxTrivialLevel=grey or 0,canSkillUp=can~=false,numSkillUps=1}} end},made end
local L1,LL={},{} local function show(...) local row,node,made=line(...) L1[#L1+1]={row,node} cb(row,node) return made.text and made.text.shown and made.text.text,made,row,node end
local Box={ForEachFrame=function(_,f) for _,x in ipairs(L1) do f(x[1],x[2]) end end} ProfessionsFrame=new("Frame","ProfessionsFrame") ProfessionsFrame.ProfessionsOverviewTab=new("Frame") ProfessionsFrame.CraftingPage={RecipeList={ScrollBox=Box,IsVisible=function() return true end}} fire("TRADE_SKILL_SHOW") flush() assert(cb and tip)
local v,made=show(201,1,true) assert(v:find("75 %%") and v:find("ffff00"),v) assert(made.width and made.width<230 and made.width>20,"nom raccourci")
v=show(201,1,true,60) assert(v:find("50 %%"),"le gris du jeu l'emporte") assert(show(202,0,true):find("100 %%")) assert(show(201,3,true,nil,false):find("0 %%")) assert(show(204,nil,false):find("70"),"pas encore à ton niveau") assert(not show(999,1,true),"recette inconnue : rien") assert(show(999,0,true):find("100"))
assert(not show(206,1,true),"le jeu dit jaune, nos données orange : rien") BONUS=10 assert(show(201,1,true):find("50 %%"),"bonus de race") BONUS=0
for _,x in ipairs(L1) do tip(x[1],x[2]:GetData()) end RK=75 assert(show(201,1,true):find(" 0 %%") or show(201,1,true):find("|r"),"au maximum") tip(L1[1][1],L1[1][2]:GetData()) RK=50
link=true assert(not show(201,1,true),"métier d'un autre") link=false PixelHubDB.modules.crafts.chance=false assert(not show(201,1,true)) PixelHubDB.modules.crafts.chance=true NS.SetEnabled(NS.byKey.crafts,false) assert(not show(201,1,true)) NS.SetEnabled(NS.byKey.crafts,true) fire("BAG_UPDATE_DELAYED") flush()
local n=0 for _,f in ipairs(frames) do if f.parent==ProfessionsFrame and f.sc.OnClick then n=n+1 f.sc.OnClick(f) assert(W.shown and W.rows[1].shown) for _,d in ipairs(frames) do if d.parent==f and d.sc.OnClick then n=n+1 d.sc.OnClick(d) assert(P.shown and W.only==165) end end end end assert(n==2,"deux boutons") W.views.route.sc.OnClick(W.views.route) W:Hide()
-- toute première ouverture par « Équipement à fabriquer » : le métier affiché, pas tous
do local at for i=1,60 do if debug.getupvalue(NS.CraftsCommand,i)=="window" then at=i end end debug.setupvalue(NS.CraftsCommand,at,nil) for _,f in ipairs(frames) do if f.parent==ProfessionsFrame and f.sc.OnClick then for _,d in ipairs(frames) do if d.parent==f and d.sc.OnClick then d.sc.OnClick(d) end end end end local N=PixelHubCraftsFrame assert(N~=W and N.shown and N.wear.shown and N.only==165,"premier affichage : "..tostring(N.only)) N.views.route.sc.OnClick(N.views.route) N:Hide() debug.setupvalue(NS.CraftsCommand,at,W) PixelHubCraftsFrame=W end
ScrollUtil,EventRegistry,Professions=SU,ER,nil ProfessionsFrame=nil for k,f in pairs(I) do CI[k]=f or nil end GetProfessions,GetProfessionInfo,PixelHubUses,PixelHubGear,M.Worth,M.VendorBuy,M.VendorSell,M.Name,NS.GearCan,NS.GearLabel,NS.AuctionNeed,T.IsTradeSkillLinked,T.IsTradeSkillGuild,T.GetBaseProfessionInfo,T.GetTradeSkillDisplayName,UnitLevel,PixelHubDB.crafts,NS.ResourceShow,T.GetRecipeInfo=unpack(keep,1,19) T.GetBaseProfessionInfo=T.GetBaseProfessionInfo or function() end end
-- journal d'erreurs
do local D=PixelHubErrorsDB assert(NS.Active("errors") and #D.errors==1 and D.errors[1].addon=="Tot" and BLIZZ==1) HANDLER("Interface/AddOns/Blizzard_Y/z.lua:9: attempt (execution tainted by 'OpenMap')") HANDLER("boum") HANDLER("boum") flush()
assert(#D.errors==3 and D.errors[2].addon=="OpenMap" and D.errors[3].addon=="Fautif" and D.errors[3].count==2 and BLIZZ==4) HANDLER(secret) assert(#D.errors==3) local hid local H=StaticPopup_Hide StaticPopup_Hide=function(w) hid=w end fire("ADDON_ACTION_FORBIDDEN","Vilain","Truc()") flush() StaticPopup_Hide=H assert(D.errors[4].addon=="Vilain" and hid=="ADDON_ACTION_FORBIDDEN")
SlashCmdList.PIXELHUB("erreurs") local P for _,f in ipairs(frames) do if rawget(f,"scope") then P=f end end local r=P.rows assert(r[1].shown and r[1].addon.text=="Vilain" and r[4].message.text=="x.lua:3: raté" and not r[5].shown,r[4].message.text) r[2].sc.OnClick(r[2]) assert(PixelHubErrorReader.shown and PixelHubErrorReader.box.text:find("boum") and PixelHubErrorReader.box.text:find("Fautif"))
D.session=D.session+1 P.Refresh() assert(not r[1].shown) P.scope.sc.OnClick(P.scope) assert(r[4].shown) HANDLER("boum") assert(D.errors[4].message=="boum" and D.errors[4].count==1) NS.SetEnabled(NS.byKey.errors,false) HANDLER("rien") assert(#D.errors==4 and BLIZZ==7) NS.SetEnabled(NS.byKey.errors,true) end
-- tableau de bord
do NS.ShowModule("vendor") local T={} for _,f in ipairs(frames) do if rawget(f,"switch") and rawget(f,"status") then T[#T+1]=f end end assert(#T==24,#T)
local function tab(n) for _,f in ipairs(frames) do if rawget(f,"count") and rawget(f,"glow") and f.name.text==n then f.sc.OnClick(f) return f end end error(n) end local function names() local r={} for _,t in ipairs(T) do if t.shown and t.module then r[#r+1]=t.module.key end end return table.concat(r,",") end
assert(tab("Tous les modules").count.text==#NS.modules) assert(#NS.modules==28) assert(tab("Affichage").count.text==4 and names()=="infobar,minimap,windows,graphics",names().."/"..tostring(tab("Affichage").count.text))
local box for _,f in ipairs(frames) do if rawget(f,"search") then box=f.search end end box:SetText("PÊCHÉ") box.sc.OnTextChanged(box) assert(names()=="fishing,beacons,album",names()) box:SetText("zzz") box.sc.OnTextChanged(box) assert(names()=="") box:SetText("") box.sc.OnTextChanged(box)
local t=T[1] t.switch.sc.OnClick(t.switch) assert(not NS.Active("infobar") and t.status.text=="Coupé") t.switch.sc.OnClick(t.switch) assert(NS.Active("infobar") and t.status.text=="Actif") t.sc.OnClick(t) assert(names()=="infobar,minimap,windows,graphics") 
for i=1,6 do NS.NewModule({key="x"..i,name="X"..i,desc="",icon="a",group="Neuf"}) PixelHubDB.modules["x"..i]={} end tab("Tous les modules") local G=t.parent G.sc.OnMouseWheel(G,-1) assert(T[1].module.key==NS.modules[7].key) G.sc.OnMouseWheel(G,-50) assert(T[1].module==NS.modules[13]) G.sc.OnMouseWheel(G,50) assert(T[1].module==NS.modules[1]) for i=1,6 do NS.modules[#NS.modules]=nil NS.byKey["x"..i]=nil end
SlashCmdList.PIXELHUB("about") do local seen={} for _,f in ipairs(frames) do if type(f.text)=="string" then seen[f.text]=true end end assert(seen["Créé par Vieuxpixels"] and seen[NS.Date("2026-12-22")] and seen["Polestar  -  Fitz"]) assert(NS.Date("2026-12-22")==(NS.french and "22/12/2026" or "2026-12-22")) end tab("À propos") tab("Tous les modules") tab("Apparence") do local R=0 ReloadUI=function() R=R+1 end local function lang(t) for _,f in ipairs(frames) do if f.text==t and f.parent and rawget(f.parent,"Label") then f.parent.sc.OnClick(f.parent) end end end lang("English") assert(R==1 and PixelHubDB.language=="en") lang("English") assert(R==1) lang("Français") assert(R==2 and PixelHubDB.language=="fr") PixelHubDB.language=nil end NS.SetTheme("gold") local fs=NS.Text(UIParent,12) fs:SetText("|cffffd15cA|r") assert(fs.text=="|cffffd15bA|r" or fs.text:find("^|cffffd1")) NS.SetTheme("orange") assert(PixelHubDB.theme=="orange" and NS.C.gold[2]==.56 and fs.text=="|cffff8e28A|r",fs.text) NS.SetTheme("class") assert(NS.C.gold[1]==.6) NS.SetTheme("faction") assert(NS.C.gold[2]==.47) local uf=UnitFactionGroup UnitFactionGroup=function() return "Alliance" end NS.SetTheme("faction") assert(NS.C.gold[3]==1) UnitFactionGroup=uf assert(NS.Camp()=="Horde" and not NS.Alliance()) SlashCmdList.PIXELHUB("look alliance") assert(PixelHubDB.look=="Alliance") PixelHubDB.look=nil NS.SetTheme("gold") assert(NS.C.gold[2]==.82) tab("Tous les modules") end
-- quêtes inédites
do assert(NS.Active("newquests")) C_QuestLog.GetNumQuestLogEntries=function() return 3 end C_QuestLog.GetInfo=function(i) return ({{title="Zone",isHeader=true,questID=0},{title="Vieille",questID=100},{title="Neuve",questID=90001}})[i] end
local b1,b2=new("Button"),new("Button") b1.Text,b2.Text=new("FS"),new("FS") b1.questID,b2.questID=100,90001 QuestScrollFrame={titleFramePool={EnumerateActive=function() return pairs({[b1]=1,[b2]=1}) end}}
local function star(p) for _,f in ipairs(frames) do if f.parent==p and f.shown and f.w==13 then return true end end return false end QuestLogQuests_Update() assert(star(b2) and not star(b1))
local k=new("Frame") k.HeaderText=new("FS") QuestObjectiveTracker.usedBlocks={T={[90001]=k}} QuestObjectiveTracker:EndLayout() flush() assert(star(k)) QuestFrameDetailPanel=new("Frame") QuestFrameDetailPanel.Bg=new("Tex") function GetQuestID() return 90001 end fire("QUEST_DETAIL")
local a for _,f in ipairs(frames) do if f.parent==QuestFrameDetailPanel then a=f end end assert(a.shown) function GetQuestID() return 5 end fire("QUEST_DETAIL") assert(not a.shown) function GetQuestID() return 41 end fire("QUEST_DETAIL") assert(a.shown) NS.SetEnabled(NS.byKey.newquests,false) assert(not star(b2) and not star(k) and not a.shown) NS.SetEnabled(NS.byKey.newquests,true) assert(star(b2))
NS.ShowModule("newquests") local ok for _,f in ipairs(frames) do if type(f.text)=="string" and f.text:find("1 inédite sur 2") then ok=true end end assert(ok) end
-- graphismes
do local V=PixelHubDB.graphics.values assert(V.farclip=="7000" and V.volumeFog=="1" and V.waterDetail=="2" and V.Gamma==nil,"reprise de Panorama")
for k,v in pairs{farclip="1300",waterDetail="3",volumeFog="0",gxMultisample="4",Gamma="1",ResampleSharpness="0.2",shadowTextureSize="2048",test_cameraOverShoulder="0",CameraKeepCharacterCentered="1",Contrast="50",shadowLevel="1",SSAO="3"} do CV[k]=v end
NS.SetEnabled(NS.byKey.graphics,false) NS.SetEnabled(NS.byKey.graphics,true) flush() assert(CV.farclip=="7000" and CV.waterDetail=="2" and CV.volumeFog=="1")
SlashCmdList.PIXELHUB("image") local G=PixelHubGraphicsFrame assert(G.shown) local function row(c) for _,r in ipairs(G.rows) do if r.shown and r.item and r.item.cvar==c then return r end end end
local r=row("farclip") assert(r and r.value.text=="7000" and row("gxMultisample").value.text=="4x" and row("ResampleSharpness").value.text=="90 %")
local function slide(r,part) local s=r.slider s.GetLeft=function() return 0 end s.GetEffectiveScale=function() return 1 end local W=620-150-52-30 CX=5+part*(W-10) s.sc.OnMouseDown(s) s.sc.OnUpdate(s) local mid=CV[r.item.cvar] s.sc.OnMouseUp(s) return mid end
assert(slide(r,0)=="7000" and CV.farclip=="185" and V.farclip=="185") slide(row("ResampleSharpness"),1) assert(tonumber(CV.ResampleSharpness)==0) assert(slide(row("Contrast"),.7)=="70") slide(row("gxMultisample"),1) assert(CV.gxMultisample=="8" and G.restart.shown) ConsoleExec=function(c) GX=c=="gxRestart" end G.restart.sc.OnClick(G.restart) assert(GX and not G.restart.shown)
combat=true slide(row("Contrast"),.2) assert(CV.Contrast=="70" and V.Contrast=="20") combat=false fire("PLAYER_REGEN_ENABLED") assert(CV.Contrast=="20")
G.tabs[7].sc.OnClick(G.tabs[7]) slide(row("test_cameraOverShoulder"),.75) assert(CV.test_cameraOverShoulder=="2" and CV.CameraKeepCharacterCentered=="0",CV.test_cameraOverShoulder) local x=row("test_cameraOverShoulder").back C_CVar.GetCVarDefault=function() return "0" end x.sc.OnClick(x) assert(CV.CameraKeepCharacterCentered=="1" and V.test_cameraOverShoulder==nil)
G.tabs[4].sc.OnClick(G.tabs[4]) local f=row("volumeFog").switch f.sc.OnClick(f) assert(CV.volumeFog=="0" and V.volumeFog=="0") f.sc.OnClick(f) assert(CV.volumeFog=="1")
for _,b in ipairs(frames) do if b.parent==G and b.w==90 and b.sc.OnClick then b.sc.OnClick(b) end end assert(CV.farclip=="7000" and CV.waterDetail=="2" and CV.shadowLevel=="2") for _,b in ipairs(frames) do if b.parent==G and b.w==110 then b.sc.OnClick(b) end end assert(CV.shadowLevel=="1" and V.shadowLevel==nil and CV.Contrast=="50" and V.farclip=="7000")
for i=1,#G.tabs do G.tabs[i].sc.OnClick(G.tabs[i]) G.sc.OnMouseWheel(G,-3) end G.sc.OnUpdate(G,1) assert(G.fps.text=="60 FPS") SlashCmdList.PIXELHUB("image") assert(not G.shown) C_CVar.GetCVarDefault=function() return "2" end end
-- mode Édition
do local B,O for _,f in ipairs(frames) do if rawget(f,"system") and f.system.GetSystemName():find("Barre") then O=f B=f.parent end end assert(O and not O.shown) EVR["EditMode.Enter"]() assert(NS.editing and O.shown and not O.sel)
UIParent.w=1000 local u=UIParent UIParent.GetHeight=function() return 800 end B.rc={300,300,200,28} O.sc.OnMouseDown(O) assert(O.sel) EditModeManagerFrame:SelectSystem() assert(not O.sel)
local V=new("Frame","Voisin",UIParent) V.GetScaledSelectionSides=function() return 600,700,400,450 end EditModeMagnetismManager.magneticFrames[V]=true
local function drag(x,y) CX,CY=310,310 O.sc.OnDragStart(O) CX,CY=310+x-300,310+y-300 O.sc.OnUpdate(O) local l,b=O.l,O.b O.sc.OnDragStop(O) assert(not O.sc.OnUpdate) return l,b end
EditModeManagerFrame.snapEnabled=false local l,b=drag(396,455) assert(l==396 and b==455)
EditModeManagerFrame.snapEnabled=true l,b=drag(405,447) assert(l==400 and b==450,"collé au voisin") l,b=drag(5,3) assert(l==0 and b==0) local p=PixelHubDB.positions.infobar assert(p[1]=="BOTTOMLEFT" and p[3]==0)
l,b=drag(5,204) assert(b==204) EditModeMagnetismManager.magneticGridLines={vertical={a=520},horizontal={a=200}} l,b=drag(515,204) assert(l==520 and b==200,"grille") l,b=drag(5000,5000) assert(l==800 and b==772) p=PixelHubDB.positions.infobar assert(p[1]=="TOPRIGHT" and p[3]==0 and p[4]==0)
l,b=drag(397,600) p=PixelHubDB.positions.infobar assert(l==400 and p[1]=="TOP" and p[3]==0 and p[4]==-172) local H for _,f in ipairs(frames) do if rawget(f,"arrow") then H=f end end draw() assert(H.shown and H.title.text=="Ta destination") EVR["EditMode.Exit"]() draw() assert(not H.shown and not O.shown) UIParent.GetHeight=nil UIParent.w=nil end
-- points de passage
do PixelHubTerrain={Has=function() return false end} local W for _,f in ipairs(frames) do if rawget(f,"beads") and f.parent~=Minimap then W=f end end
C_Map.GetMapInfo=function() return {name="Zone"} end C_Map.GetMapInfoAtPosition=function() end
local said={} local P0=print print=function(...) said[#said+1]=table.concat({...}," ") end
assert(CLICK,"clic de carte non branché") assert(CLICK(WorldMapFrame,"RightButton",.6,.62)==false) shift=true assert(CLICK(WorldMapFrame,"LeftButton",.6,.62)==false)
assert(CLICK(WorldMapFrame,"RightButton",.6,.62)==true) CLICK(WorldMapFrame,"RightButton",.8,.3) local L=PixelHubDB.points["Arthus Pixeltest"] assert(#L==2 and math.abs(L[1].wx-380)<.01 and L[1].title=="Zone 60.0, 62.0")
draw() assert(W.used>=11) local nm=0 for _,f in ipairs(frames) do if rawget(f,"number") and f.shown then nm=nm+1 end end assert(nm==2)
TQ=8 TICK[1]() draw() assert(W.used>=11,"le point passe avant la quête") PX=.595 draw() assert(#L==1,"arrivée") draw() assert(#L==1) PX=nil
CLICK(WorldMapFrame,"RightButton",.8,.29) assert(#L==0,"un second clic enlève le point") shift=false
SlashCmdList.PIXELHUB("point 45,2 61,8 Forge du Coin") assert(#L==1 and L[1].title=="Forge du Coin" and math.abs(L[1].wy-548)<.01) SlashCmdList.PIXELHUB("point 45.2, 61.8") assert(#L==2) SlashCmdList.PIXELHUB("point 45,61") assert(#L==3 and math.abs(L[3].wy-550)<.01)
SlashCmdList.PIXELHUB("point bla") assert(#L==3) SlashCmdList.PIXELHUBWAY("#2 10 20 Loin") assert(L[4].continent==9) SlashCmdList.PIXELHUB("point stop") assert(#L==0) TQ=0 TICK[1]() print=P0 end
-- sorts
do SPN={[1]={"Eclair","Rang 1"},[2]={"Eclair","Rang 2"},[3]={"Eclair","Rang 3"},[901]={"Trait","Rang 1"},[902]={"Trait","Rang 2"},[903]={"Trait","Rang 3"}}
BOOK={{spellID=1,name="Eclair",itemType=1},{spellID=2,name="Eclair",itemType=1}} BAR={[3]=2,[7]=1,[200]=2} local old={C_SpellBook.GetSpellBookSkillLineInfo,C_SpellBook.GetSpellBookItemInfo}
C_SpellBook.GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=#BOOK} end C_SpellBook.GetSpellBookItemInfo=function(s) return BOOK[s] end C_SpellBook.IsSpellKnownOrInSpellBook=function(id) return id==901 end
function GetActionInfo(s) assert(s<=250) if BAR[s] then return "spell",BAR[s] end end local HELD C_SpellBook.PickupSpellBookItem=function(s) HELD=BOOK[s].spellID end local gc=GetCursorInfo GetCursorInfo=function() return HELD and "spell" end local cc=ClearCursor ClearCursor=function() HELD=nil end function PlaceAction(s) BAR[s]=HELD end
fire("SPELLS_CHANGED") flush() assert(BAR[3]==2) combat=true BOOK[3]={spellID=3,name="Eclair",itemType=1} fire("LEARNED_SPELL_IN_SKILL_LINE") fire("SPELLS_CHANGED") flush() assert(BAR[3]==2) combat=false fire("PLAYER_REGEN_ENABLED") flush()
assert(BAR[3]==3 and BAR[200]==3 and BAR[7]==1,"rang bas gardé exprès") NS.ShowModule("spells") local rows={} for _,f in ipairs(frames) do if rawget(f,"icons") and f.shown then rows[#rows+1]=f.label.text..f.cost.text end end print("SORTS",table.concat(rows," | ")) assert(#rows==1 and rows[1]=="Niveau 16500c")
for _,f in ipairs(frames) do if f.w==230 and f.sc.OnClick then f.sc.OnClick(f) end end assert(BAR[7]==3) GetCursorInfo=gc ClearCursor=cc C_SpellBook.GetSpellBookSkillLineInfo,C_SpellBook.GetSpellBookItemInfo=old[1],old[2] end
-- pêche
do assert(NS.Active("fishing")) local set=PixelHubDB.modules.fishing assert(set.key=="PAGEDOWN" and set.lure==false and set.boost==true and PixelHubDB.fishing.bites==775 and PixelHubDB.fishing.zones.Fossoyeuse.caught==9,"reprise de Forever Angler")
local GI,GF=C_Item.GetItemInfoInstant,C_Container.GetContainerItemID C_Item.GetItemInfoInstant=function(id) if id==6256 then return id,"","","INVTYPE_2HWEAPON",7,2,20 elseif id==900 then return id,"","","INVTYPE_HAND",7,4,1 end return id,"","","",7,15,0 end
C_Item.GetItemInfo=function(id) return "Objet"..id,nil,1,1,nil,nil,nil,nil,nil,nil,7 end local LU=0 C_Item.GetItemCount=function(id) return id==6529 and LU or 0 end local ENCH={} C_Item.GetWeaponEnchantInfo=function() return ENCH end
local slots=C_Container.GetContainerNumSlots C_Container.GetContainerNumSlots=function(b) return b==0 and 3 or 0 end C_Container.GetContainerItemID=function(b,s) return ({6256,900,50})[s] end
C_TooltipInfo.GetBagItem=function(b,s) return {lines={{leftText="Requiert Pêche (50)"},{leftText=s==2 and "Équipé : Pêche augmentée de 5." or "Utilise : Pêche 99"}}} end C_TooltipInfo.GetInventoryItem=function() return {lines={}} end
C_Item.EquipItemByName=function(id,s) INV[s]=id if id==6256 then INV[17]=nil end end ITEM_SPELL_TRIGGER_ONUSE="Utilise :" ITEM_MIN_SKILL="%1$s (%2$d) requis"
fire("PLAYER_EQUIPMENT_CHANGED",16) flush() assert(BOUND==nil and CV.Sound_MusicVolume=="0.1") INV[10]=33
SlashCmdList.PIXELHUB("peche") assert(INV[16]==6256) fire("PLAYER_EQUIPMENT_CHANGED",16) flush() flush() assert(BOUND=="PAGEDOWN:PixelHubFishingCast" and CV.Sound_MusicVolume=="0" and CV.SoftTargetInteract=="3" and INV[10]==900)
SPN[7620]={"Pêche",""} local T0=GetTime local now=1000 GetTime=function() return now end fire("UNIT_SPELLCAST_CHANNEL_START","player","g",7620) assert(BOUND=="PAGEDOWN:INTERACTTARGET") now=1012 fire("UNIT_SPELLCAST_CHANNEL_STOP","player","g",7620) assert(BOUND=="PAGEDOWN:INTERACTTARGET")
local took=0 function IsFishingLoot() return true end function GetNumLootItems() return 1 end function GetLootSlotLink() return "|Hitem:6291:0|h" end function GetLootSlotInfo() return 1,"x",2 end function LootSlot() took=took+1 end fire("LOOT_READY") fire("LOOT_READY") fire("LOOT_SLOT_CLEARED",1) flush() assert(took==1 and BOUND=="PAGEDOWN:PixelHubFishingCast")
local Z=PixelHubDB.fishing.zones.Fossoyeuse assert(Z.caught==10 and Z.fish[6291]==2 and PixelHubDB.fishing.bites==776 and Z.wait==32) fire("LOOT_CLOSED") fire("UNIT_SPELLCAST_CHANNEL_START","player","g",7620) fire("UI_ERROR_MESSAGE",1,"Perdu !") assert(Z.escaped==1) fire("UNIT_SPELLCAST_CHANNEL_STOP","player","g",7620) flush()
set.lure=true LU=3 fire("BAG_UPDATE_DELAYED") flush() assert(BOUND=="PAGEDOWN:PixelHubFishingLure" and PixelHubFishingLure.at.macrotext=="/use item:6529\n/use 16") ENCH={{hasEnchant=true,timeLeft=600000}} fire("BAG_UPDATE_DELAYED") flush() assert(BOUND=="PAGEDOWN:PixelHubFishingCast")
local W for _,f in ipairs(frames) do if rawget(f,"toggles") then W=f end end assert(W.shown) W.sc.OnUpdate(W,1) print("PECHE",W.skill.text,W.stats[1].text,W.stats[2].text,W.stats[3].text,W.value.text,W.here.text,W.bites.text,W.lureTime.text,W.line.text.text)
do
 local oldPrint,oldSound=NS.Print,PlaySound
 local messages,pings=0,0
 NS.Print=function() messages=messages+1 end
 PlaySound=function() pings=pings+1 end
 do
  local db=PixelHubDB.fishing.zones
  local capture=GameTooltip.AddDoubleLine
  local seen={}
  GameTooltip.AddDoubleLine=function(_,z,n) if z:sub(1,2)=="  " then table.insert(seen,z..n) end end
  PixelHubDB.fishing.zones={A={fish={[6291]=4}},B={fish={[6291]=8}},C={fish={[6289]=2}}}
  SlashCmdList.PIXELHUB("album")
  local album=PixelHubAlbumFrame
  album.tabs.f.sc.OnClick(album.tabs.f)
  local cell=album.cells[1]
  assert(cell.entry.art=="fish")
  cell.sc.OnEnter(cell)
  cell.sc.OnClick(cell,"RightButton")
  assert(seen[1]=="  C2" and seen[2]=="  B8" and seen[3]=="  A4","espèces et zones de pêche")
  cell.sc.OnLeave(cell)
  album:Hide()
  GameTooltip.AddDoubleLine=capture
  PixelHubDB.fishing.zones=db
 end
 local label=W.goal.Label
 local progress
 W.goal.Label=function(v) progress=v label(v) end
 W.fish[1].sc.OnClick(W.fish[1],"RightButton")
 W.editor.quantity.GetText=function() return "12" end
 W.editor.confirm.sc.OnClick(W.editor.confirm)
 assert(W.goal.shown and progress:find("2/12"))
 local oldItems=PixelHubDB.album.items
 PixelHubDB.album.items=CopyTable(oldItems)
 local oldZones,oldCatches=PixelHubDB.fishing.zones,PixelHubDB.fishing.catches
 PixelHubDB.fishing.zones,PixelHubDB.fishing.catches={Fossoyeuse={fish={[6291]=2},caught=1,escaped=0}},CopyTable(oldCatches)
 local oldLink,oldZone=GetLootSlotLink,GetRealZoneText
 local function catch(id,full)
  GetLootSlotLink=function() return "|Hitem:"..id..":0|h" end
  fire("UNIT_SPELLCAST_CHANNEL_START","player","g",7620)
  now=now+10
  fire("UNIT_SPELLCAST_CHANNEL_STOP","player","g",7620)
  fire("LOOT_READY") fire("LOOT_READY")
  if not full then fire("LOOT_SLOT_CLEARED",1) fire("LOOT_SLOT_CLEARED",1) end
  fire("LOOT_CLOSED")
 end
 catch(6291,true) assert(progress:find("2/12") and PixelHubDB.fishing.zones.Fossoyeuse.fish[6291]==2 and messages==0)
 for id=99000,99008 do catch(id) end
 assert(W.fish[1].id==6291 and W.fish[2].id==99008 and W.fish[8].id==99002)
 catch(6291) catch(6291)
 assert(progress:find("6/12") and progress:find("~"))
 GetRealZoneText=function() return "Autre" end fire("ZONE_CHANGED_NEW_AREA")
 assert(not progress:find("~") and progress:find("6/12"))
 GetRealZoneText=oldZone fire("ZONE_CHANGED_NEW_AREA")
 assert(progress:find("~"))
 catch(6291) catch(6291) catch(6291)
 assert(progress:find("12/12") and messages==1 and not progress:find("~"))
 catch(6291) assert(messages==1)
 PixelHubDB.album.items=oldItems
 PixelHubDB.fishing.zones,PixelHubDB.fishing.catches=oldZones,oldCatches
 GetLootSlotLink=oldLink
 W.goal.sc.OnClick(W.goal) assert(not W.goal.shown) W.goal.Label=label
 local timer
 for _,f in ipairs(frames) do if f.sc.OnUpdate then
  for j=1,10 do local k=debug.getupvalue(f.sc.OnUpdate,j) if k=="elapsedLure" then timer=f end end
 end end
 assert(timer and timer.shown)
 set.lureAlert=true
 ENCH[1].timeLeft=30000
 timer.sc.OnUpdate(timer,1) timer.sc.OnUpdate(timer,1)
 assert(pings==1 and messages==2)
 ENCH[1].timeLeft=600000 timer.sc.OnUpdate(timer,1)
 set.lureAlert=false ENCH[1].timeLeft=29000 timer.sc.OnUpdate(timer,1)
 assert(pings==1 and messages==2)
 set.lureAlert=true ENCH[1].timeLeft=600000
 NS.Print,PlaySound=oldPrint,oldSound
end
W.lure.sc.OnClick(W.lure,"RightButton",false) W.toggles[1].sc.OnClick(W.toggles[1]) assert(CV.Sound_MusicVolume=="0.1" and CV.SoftTargetInteract=="3") W.toggles[1].sc.OnClick(W.toggles[1]) assert(CV.Sound_MusicVolume=="0")
W.key.sc.OnClick(W.key) for _,f in ipairs(frames) do if f.sc.OnKeyDown then f.sc.OnKeyDown(f,"LSHIFT") f.sc.OnKeyDown(f,"G") end end assert(BOUND=="G:PixelHubFishingCast")
fire("PLAYER_REGEN_DISABLED") combat=true assert(BOUND==nil and INV[16]==2493) fire("PLAYER_EQUIPMENT_CHANGED",16) flush() flush() assert(INV[17]==77 and CV.Sound_MusicVolume=="0") combat=false fire("PLAYER_REGEN_ENABLED") flush()
assert(CV.Sound_MusicVolume=="0.1" and CV.Sound_SFXVolume=="0.3" and CV.SoftTargetInteract=="3" and INV[10]==33 and not W.shown and next(PixelHubDB.fishing.cvars)==nil)
GetTime=T0 C_Item.GetItemInfoInstant=GI C_Container.GetContainerItemID=GF C_Container.GetContainerNumSlots=slots end
-- ressources
WorldMapFrame.SetMapID=function(_,m) OPENED=m end
PixelHubCraftsFrame:Hide() PixelHubResources=nil -- le bouton du module Métiers, cliqué plus haut, l'a chargé
do assert(NS.Active("resources") and not PixelHubResources,"chargé à la demande") local names={[1411]="Durotar",[1413]="Tarides",[1420]="Tirisfal",[1]="Ici"} local gi,gb=C_Map.GetMapInfo,C_Map.GetBestMapForUnit
C_Map.GetMapInfo=function(m) return {name=names[m] or "Carte"..m} end C_Map.GetBestMapForUnit=function() return 1411 end
local gw=C_Map.GetWorldPosFromMapPos C_Map.GetWorldPosFromMapPos=function(m,v) if m==1411 or m==1 then return gw(1,v) end return m,CreateVector2D(0-v.y*1000,0-v.x*1000) end local gm=C_Map.GetMapPosFromWorldPos C_Map.GetMapPosFromWorldPos=function(c,v,m) if c==0 then return gm(c,v,m) end end
local gii=C_Item.GetItemInfoInstant C_Item.GetItemInfoInstant=function(id) return id,"","","",1,(id==6 or id==5) and 4 or 7,1 end HandleModifiedItemClick("|Hitem:783:0|h") assert(not PixelHubResourcesFrame) local ctrl,B=IsControlKeyDown,"RightButton" GetMouseButtonClicked=function() return B end IsControlKeyDown=function() return true end HandleModifiedItemClick("|Hitem:783:0|h") assert(not PixelHubResourcesFrame,"clic droit = GearMatic") B="LeftButton" HandleModifiedItemClick("|Hitem:5:0|h") assert(not PixelHubResourcesFrame,"un équipement garde son essayage")
HandleModifiedItemClick("|Hitem:783:0|h") local F=PixelHubResourcesFrame assert(F.shown and F.title.text=="Peau légère" and PixelHubDB.resources.tracked==783)
local function dump(t) print("RES",t,F.sub.text) for _,r in ipairs(F.rows) do if r.shown then print("-",r.name.text,"/",r.info.text,"/",r.value.text) end end end dump("783")
SlashCmdList.PIXELHUB("trouver cuir lég") F.search.sc.OnTextChanged(F.search) dump("recherche") assert(F.rows[1].name.text=="Cuir léger") F.rows[1].sc.OnClick(F.rows[1]) assert(F.title.text=="Cuir léger") F.search.sc.OnTextChanged(F.search) dump("zone")
F.tabs.world.sc.OnClick(F.tabs.world) dump("monde") F.sc.OnMouseWheel(F,-3) F.rows[2].sc.OnClick(F.rows[2]) dump("autre zone") F.tabs.zone.sc.OnClick(F.tabs.zone) assert(F.sub.text=="Durotar")
draw() draw() local dots=0 for _,f in ipairs(frames) do if rawget(f,"dots") then for _,d in ipairs(f.dots) do if d.shown then dots=dots+1 end end end end print("POINTS",dots) assert(dots>50)
SlashCmdList.PIXELHUB("point stop") F.rows[1].sc.OnClick(F.rows[1]) local L=PixelHubDB.points["Arthus Pixeltest"] assert(#L==1 and L[1].title==F.rows[1].name.text) SlashCmdList.PIXELHUB("point stop")
WorldMapFrame.shown=false F.map.sc.OnClick(F.map) assert(OPENED==1411)
for _,id in ipairs({2589,3371,2770,2840,4238,5083,6291,6358,6522,10940,11083,6308}) do HandleModifiedItemClick("|Hitem:"..id..":0|h") F.sc.OnShow(F) dump(id) end assert(F.title.text=="Poisson-chat moustachu cru")
HandleModifiedItemClick("|Hitem:4238:0|h") F.sc.OnShow(F) assert(F.tabs.craft and F.sub.text=="Fabrication") F.rows[2].sc.OnClick(F.rows[2]) assert(F.back.shown) dump("composant") F.back.sc.OnClick(F.back) assert(F.title.text=="Sac en lin" and not F.back.shown)
do local known,make,ready,made=NS.CraftKnown,NS.CraftMake,false,nil assert(not F.make.shown,"recette inconnue") NS.CraftKnown=function(id) assert(id==4238) return "recette","metier",ready end NS.CraftMake=function(r,s) made=r..s end
F.sc.OnShow(F) assert(F.make.shown and not F.clear.shown and not F.map.shown) ready=true fire("BAG_UPDATE_DELAYED") F.make.sc.OnClick(F.make) assert(made=="recettemetier","créer depuis la fiche") F.tabs.world.sc.OnClick(F.tabs.world) assert(not F.make.shown) F.tabs.craft.sc.OnClick(F.tabs.craft) NS.CraftKnown,NS.CraftMake=known,make F.sc.OnShow(F) end
for id in pairs(PixelHubResources.items) do HandleModifiedItemClick("|Hitem:"..id..":0|h") F.tabs.craft.sc.OnClick(F.tabs.craft) F.tabs.world.sc.OnClick(F.tabs.world) end
local n=0 for id in pairs(PixelHubResources.items) do HandleModifiedItemClick("|Hitem:"..id..":0|h") n=n+1 if F.title.text=="?" then error(id) end end print("ITEMS",n)
F.clear.sc.OnClick(F.clear) assert(PixelHubDB.resources==nil) draw() draw() for _,f in ipairs(frames) do if rawget(f,"dots") then for _,d in ipairs(f.dots) do assert(not d.shown) end end end
local add=0 GameTooltip.AddLine=function() add=add+1 end TIPF(GameTooltip,{id=2}) TIPF(GameTooltip,{id=6}) TIPF(GameTooltip,{id=5}) assert(add==1,add) C_Item.GetItemInfoInstant=gii GameTooltip.AddLine=nil SlashCmdList.PIXELHUB("trouver") assert(not F.shown)
IsControlKeyDown=ctrl C_Map.GetMapInfo,C_Map.GetBestMapForUnit,C_Map.GetWorldPosFromMapPos,C_Map.GetMapPosFromWorldPos=gi,gb,gw,gm WorldMapFrame.shown=true end
-- hôtel des ventes
do local MK=NS.Market assert(MK.Price(2589)==60 and MK.Usual(2589)==55,"reprise de Super Market") PixelHubDB.auction.markets["R-Horde"].items[2589]=nil MK.Changed()
local gp,gpi,gii,gi=GetProfessions,GetProfessionInfo,C_Item.GetItemInfoInstant,C_Item.GetItemInfo
GetProfessions=function() return 1,2,nil,nil,3 end GetProfessionInfo=function(i) return "m",1,100,150,0,0,({197,393,185})[i] end
C_Item.GetItemInfoInstant=function(id) local r=PixelHubResources and PixelHubResources.items[id] local c=r and tonumber(r:match("^.-;(%d+)")) or id==777 and 4 or 7 return id,"","","",1,c,1 end
C_Item.GetItemInfo=function(id) return "Objet"..id,"|Hitem:"..id.."|h",1,1,1,"","",20,"",1,id==777 and 1000 or 0 end
WALLET=100000 local T0,PC0=time,debugprofilestop NOW=1797960000 time=function() return NOW end local PCC=0 debugprofilestop=function() PCC=PCC+3 return PCC end
SlashCmdList.PIXELHUB("hv") local F=PixelHubAuctionFrame assert(F.shown) F.sc.OnShow(F) SlashCmdList.PIXELHUB("hv") assert(not F.shown)
AuctionHouseFrame=new("Frame","AuctionHouseFrame",UIParent) function AuctionHouseFrame:SetScale(v) self.scale=v end
OPENAH=true fire("AUCTION_HOUSE_SHOW") flush() assert(F.shown and AuctionHouseFrame.scale==0.01)
flush() assert(AHLOG[#AHLOG][1]=="replicate") assert(MK.state=="waiting")
-- lin : 5 annonces ; cuir bradé ; équipement sous le prix marchand ; laine ; fil ; étoffe roulée
REP={} local function rep(id,n,p) REP[#REP+1]={id,n,p*n} end for i=1,20 do rep(2589,20,100+i) end rep(2589,5,20) for i=1,6 do rep(2318,10,150) end rep(2318,3,1) rep(777,1,300) for i=1,6 do rep(2592,20,400) end rep(2996,10,900) rep(2320,4,500) rep(2840,1,0)
fire("REPLICATE_ITEM_LIST_UPDATE") for i=1,60 do flush() end assert(MK.state=="idle",MK.state) assert(MK.Price(2589)==20 and MK.Usual(2589)==106,MK.Usual(2589)) assert(MK.Price(2318)==1 and MK.Usual(2318)==150 and not MK.Price(2840))
local deals=MK.Gold("deals") local by={} for _,d in ipairs(deals) do by[d.id]=d end assert(by[777].kind=="vendor" and by[777].profit==700 and by[2589] and by[2589].count==5) print("AFFAIRES",#deals)
assert(MK.Wait()>0) MK.Scan() assert(MK.state=="idle")
local function click(f) f.sc.OnClick(f,"LeftButton") end local function show() F.sc.OnShow(F) end
local G,S for _,f in ipairs(frames) do if rawget(f,"heads") then G=f end if rawget(f,"lots") then S=f end end
local function rows(t) print("HV "..t,F.sub.text) for _,r in ipairs(G.rows) do if r.shown then print("-",r.name.text,"/",r.sub.text,"/",r.cells[1].text,"/",r.cells[2].text,"/",r.cells[3].text) end end print("-","pied:",G.foot.text,G.empty.text) end
click(F.tabs[4]) for i=1,30 do flush() end show() rows("à farmer") assert(#G.list>0 and G.list[1].id==2318 and G.list[1].gold.price==150,G.list[1].gold.price)
for i=2,4 do click(F.gains[i]) show() rows(F.gains[i].name.text) end click(F.gains[1]) flush()
local e=G.rows[1] click(e) assert(AHLOG[#AHLOG][1]=="search") rows("farm choisi")
-- catégories
click(F.tabs[1])
AuctionCategories={{name="Armes",filters={{classID=2}},subCategories={{name="À une main",filters={{classID=2,subClassID=0}},subCategories={{name="Haches",filters={{classID=2,subClassID=0}}}}}}},{name="Consommables",filters={{classID=0}},subCategories={{name="Potions",filters={{classID=0,subClassID=1}}}}},{name="Jeton"}}
do local q C_AuctionHouse.SendBrowseQuery=function(x) q=x AHLOG[#AHLOG+1]={"browse",x.searchString} end F.search:SetText("") F.back.sc.OnClick(F.back) assert(F.kind.shown) click(F.kind) local M1=F.menu assert(M1.shown) local L=M1.lines assert(L[1][3].name.text=="Consommables" and not L[1][4].shown,"sans le jeton")
L[1][2].sc.OnEnter(L[1][2]) assert(L[2][2].name.text=="À une main") L[2][2].sc.OnEnter(L[2][2]) assert(L[3][2].name.text=="Haches" and L[3][2].shown) L[1][3].sc.OnEnter(L[1][3]) assert(L[2][2].name.text=="Potions" and not L[3][1].shown and not L[2][3].shown)
click(L[2][2]) assert(not M1.shown and q.searchString=="" and q.itemClassFilters[1].subClassID==1 and #q.filters==0 and F.kind.name.text=="Potions") M1.usable.sc.OnClick(M1.usable) assert(q.filters[1]==2) F.search:SetText("soin") click(F.go) assert(q.searchString=="soin" and q.itemClassFilters[1].classID==0) M1.usable.sc.OnClick(M1.usable)
click(F.kind) click(L[1][1]) assert(#q.itemClassFilters==0 and F.kind.name.text=="Toutes catégories") fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") local full=C_AuctionHouse.HasFullBrowseResults C_AuctionHouse.HasFullBrowseResults=function() return false end local more=0 C_AuctionHouse.RequestMoreBrowseResults=function() more=more+1 end
local B0=BROWSE BROWSE={} for i=1,200 do BROWSE[i]={itemKey=C_AuctionHouse.MakeItemKey(2589),minPrice=i,totalQuantity=1} end F.wait=true fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") assert(more==0) for i=1,90 do G.sc.OnMouseWheel(G,-1) end assert(more==1) BROWSE=B0 C_AuctionHouse.HasFullBrowseResults=full F.wait=false F.search:SetText("") F.back.sc.OnClick(F.back) end
-- achat en gros
click(F.tabs[1])
click(F.tabs[1]) F.search:SetText("lin") F.go.sc.OnClick(F.go) assert(AHLOG[#AHLOG][1]=="browse") BROWSE={{itemKey=C_AuctionHouse.MakeItemKey(2589),minPrice=20,totalQuantity=405},{itemKey=C_AuctionHouse.MakeItemKey(777),minPrice=300,totalQuantity=1}} fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") rows("recherche") assert(#G.list==2)
do -- colonne « Pour toi »
local gc,gj,seen=NS.GearCan,NS.GearJudge,{} local GAINS={["v5"]={gain=9,percent=92.4,better=true},["v6"]={gain=4,percent=40},["item:778"]={gain=-3,percent=-30},["v7"]={gain=1,percent=100,empty=true}} NS.GearCan=function(id) return id>=777 end NS.GearJudge=function(l) seen[l]=(seen[l] or 0)+1 return GAINS[l] end
C_AuctionHouse.GetItemKeySampleLink=function(k) return k.itemSuffix==5 and "v5" or nil end C_AuctionHouse.GetItemKeyRequiredLevel=function() return 1 end C_TooltipInfo.GetItemKey=function(i,l,x) return {hyperlink="v"..x} end local function K(id,x) local k=C_AuctionHouse.MakeItemKey(id) k.itemSuffix=x or 0 return k end local B1=BROWSE
BROWSE={{itemKey=K(777,6),minPrice=10,totalQuantity=1},{itemKey=K(777,5),minPrice=20,totalQuantity=3},{itemKey=K(778),minPrice=30,totalQuantity=1},{itemKey=K(779,7),minPrice=5,totalQuantity=1},{itemKey=K(2589),minPrice=5,totalQuantity=9}} fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
local function col() local r={} for _,x in ipairs(G.rows) do if x.shown then r[#r+1]=(x.cells[1].text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end end return table.concat(r," ") end G.heads[1].sc.OnClick(G.heads[1]) assert(col()=="+92 % +40 % vide -30 % -",col()) assert(G.rows[1].sub.text=="3 en vente",G.rows[1].sub.text) G.heads[1].sc.OnClick(G.heads[1]) assert(col():find("^%-"),col())
C_AuctionHouse.GetItemKeySampleLink=nil NS.GearCan,NS.GearJudge=gc,gj BROWSE=B1 fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") G.heads[2].sc.OnClick(G.heads[2]) end
READY=false click(G.rows[1]) local n=#AHLOG assert(S.name.text:find("Obj2589")) READY=true fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY") assert(#AHLOG==n+1 and AHLOG[#AHLOG][2]==2589)
LOTSC[2589]={{unitPrice=20,quantity=5,auctionID=1,numOwnerItems=0},{unitPrice=30,quantity=10,auctionID=2,numOwnerItems=10},{unitPrice=101,quantity=20,auctionID=3,numOwnerItems=0}} fire("COMMODITY_SEARCH_RESULTS_UPDATED",2589)
S.count:SetText("8") S.count.sc.OnTextChanged(S.count,true) click(S.act) local a=AHLOG[#AHLOG] assert(a[1]=="start" and a[2]==2589 and a[3]==8) click(S.act) assert(AHLOG[#AHLOG][1]=="start","pas de confirmation avant le prix") fire("COMMODITY_PRICE_UPDATED",50,403) click(S.act) a=AHLOG[#AHLOG] assert(a[1]=="confirm" and a[3]==8) fire("COMMODITY_PURCHASE_SUCCEEDED") assert(S.note.text:find("Acheté"))
click(S.act) fire("COMMODITY_PRICE_UPDATED",50,403) click(G.rows[2]) assert(AHLOG[#AHLOG][1]=="search" and AHLOG[#AHLOG-1][1]=="cancelbuy")
-- achat à l'unité
LOTSI[777]={{buyoutAmount=300,quantity=1,auctionID=55},{buyoutAmount=400,quantity=1,auctionID=56}} fire("ITEM_SEARCH_RESULTS_UPDATED",C_AuctionHouse.MakeItemKey(777)) click(S.lots[2]) click(S.act) assert(AHLOG[#AHLOG][1]~="bid") click(S.act) a=AHLOG[#AHLOG] assert(a[1]=="bid" and a[2]==56 and a[3]==400) fire("AUCTION_HOUSE_PURCHASE_COMPLETED",56)
WALLET=100 click(S.lots[1]) click(S.act) assert(S.note.text:find("Pas assez")) WALLET=100000
-- liste d'achats
click(S.list) assert(PixelHubDB.auction.list[1].id==777) NS.AuctionNeed(2592,12) F.back.sc.OnClick(F.back) rows("liste") assert(#G.list==2) click(F.check) assert(MK.Left()==2) fire("ITEM_SEARCH_RESULTS_UPDATED",C_AuctionHouse.MakeItemKey(777)) flush() assert(AHLOG[#AHLOG][2]==2592) for i=1,6 do flush() end G.rows[1].sc.OnClick(G.rows[1],"RightButton") assert(#PixelHubDB.auction.list==1)
-- tri et niveaux
do local gi=C_Item.GetItemInfo C_Item.GetItemInfo=function(id) return "Objet"..id,"|Hitem:"..id.."|h",1,1,({[2589]=5,[777]=30,[2318]=12})[id] or 1,"","",20,"",1,0 end F.search:SetText("") click(F.go) local function ids() local r={} for _,e in ipairs(G.list) do r[#r+1]=e.id end return table.concat(r,",") end
click(G.heads[4]) assert(ids():find("2589,2318,777$"),ids()) assert(G.heads[4].arrow.shown and G.rows[#G.list].cells[4].text:find("30") and G.rows[#G.list].cells[4].text:find("cff")) click(G.heads[4]) assert(ids():find("^777,2318,2589"),ids()) click(G.heads[5]) assert(G.list[1].id==2318,ids()) click(G.heads[2]) assert(G.list[1].id==2318 or G.list[1].id==2589,ids())
click(F.kind) F.menu.low:SetText("10") F.menu.low.sc.OnTextChanged(F.menu.low,true) F.menu.high:SetText("20") F.menu.high.sc.OnTextChanged(F.menu.high,true) F.menu.low.sc.OnEnterPressed(F.menu.low) assert(ids()=="2318" and F.kind.name.text:find("10%-20"),ids()) F.menu.low:SetText("") F.menu.low.sc.OnTextChanged(F.menu.low,true) F.menu.high:SetText("") F.menu.high.sc.OnTextChanged(F.menu.high,true) assert(#PixelHubDB.auction.log>3) C_Item.GetItemInfo=gi click(F.tabs[1]) F.back.sc.OnClick(F.back) end
-- « ça trouve rien »
do local function n(k) local c=0 for _,a in ipairs(AHLOG) do if a[1]==k then c=c+1 end end return c end local B0=BROWSE local b=n("browse")
F.search:SetText("") click(F.go) assert(#G.list>0 and G.foot.text:find("dernier scan") and n("browse")==b+1,"recherche vide = tout, tout de suite")
BROWSE={} fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") assert(#G.list>0) flush() assert(n("browse")==b+2,"réponse vide : on redemande") BROWSE=B0 fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") assert(#G.list==#B0 and not F.wait)
READY=false click(F.go) assert(n("browse")==b+2) READY=true flush() assert(n("browse")>=b+3 and AHLOG[#AHLOG][1]=="browse","signal du jeu manqué") fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") for i=1,4 do flush() end
F.back.sc.OnClick(F.back) assert(#G.list==1 and G.list[1].listed) end
-- vente
local BAG0=BAG BAG={{id=2589,q=1,c=7,s=5,n=20},{id=2589,q=1,c=7,s=5,n=3},{id=777,q=2,c=4,s=1,n=1},{id=5,q=2,c=4,s=1,n=1,b=true}} local gci=C_Container.GetContainerItemInfo C_Container.GetContainerItemInfo=function(b,s) local x=BAG[s] return x and {itemID=x.id,itemName="Obj"..x.id,stackCount=x.n,isBound=x.b,hyperlink="l"..x.id} end
click(F.tabs[2]) rows("vendre") assert(#G.list==2) local r for _,x in ipairs(G.rows) do if x.shown and x.entry.id==2589 then r=x end end click(r) fire("COMMODITY_SEARCH_RESULTS_UPDATED",2589) print("VENTE",S.note.text,S.total.text,S.gold.text,S.silver.text,S.copper.text) assert(S.count.text=="23" and S.copper.text=="97" and S.note.text:find("bradée"))
-- un prix tapé, ou repris d'une annonce, reste quand les annonces se rafraîchissent ; rechoisir l'objet redonne le conseil
local function again() for _,x in ipairs(G.rows) do if x.shown and x.entry.id==2589 then return click(x) end end error("lin absent") end S.silver:SetText("7") S.silver.sc.OnTextChanged(S.silver,true) fire("COMMODITY_SEARCH_RESULTS_UPDATED",2589) assert(S.silver.text=="7","prix tapé gardé") again() fire("COMMODITY_SEARCH_RESULTS_UPDATED",2589) assert(S.silver.text=="0","conseil revenu : "..S.silver.text.."/"..S.copper.text) click(S.lots[1]) local kept=S.copper.text assert(kept=="20",kept) fire("COMMODITY_SEARCH_RESULTS_UPDATED",2589) assert(S.copper.text==kept,"prix d'une annonce gardé") again() fire("COMMODITY_SEARCH_RESULTS_UPDATED",2589)
S.copper:SetText("5") S.silver:SetText("0") click(S.act) assert(AHLOG[#AHLOG][1]=="search" and S.note.text:find("Très en dessous")) S.silver:SetText("1") NEEDC=true click(S.act) a=AHLOG[#AHLOG] assert(a[1]=="post" and a[4]==23 and a[5]==105 and a[3]==2) click(S.act) assert(AHLOG[#AHLOG][1]=="postok") NEEDC=false table.remove(BAG,1) table.remove(BAG,1) fire("AUCTION_HOUSE_AUCTION_CREATED",9) flush() assert(S.name.text:find("Obj777"))
fire("ITEM_SEARCH_RESULTS_UPDATED",C_AuctionHouse.MakeItemKey(777)) assert(S.note.text:find("marchand")) click(S.act) a=AHLOG[#AHLOG] assert(a[1]=="postitem" and a[5]==299) fire("AUCTION_HOUSE_AUCTION_CREATED",10) flush()
COPPER=false for _,x in ipairs(G.rows) do if x.shown and x.entry.id==777 then r=x end end click(r) fire("ITEM_SEARCH_RESULTS_UPDATED",C_AuctionHouse.MakeItemKey(777)) assert(S.silver.text=="3" and S.copper.text=="0") COPPER=true
-- mes ventes
OWN={{auctionID=70,itemKey=C_AuctionHouse.MakeItemKey(2589),status=0,quantity=23,buyoutAmount=105},{auctionID=71,itemKey=C_AuctionHouse.MakeItemKey(777),status=1,quantity=1,buyoutAmount=299},{auctionID=72,itemKey=C_AuctionHouse.MakeItemKey(2592),status=0,quantity=1,buyoutAmount=390}}
click(F.tabs[3]) assert(AHLOG[#AHLOG][1]=="owned") fire("OWNED_AUCTIONS_UPDATED") rows("mes ventes") assert(G.rows[1].cells[3].text:find("dépassée") and G.rows[2].cells[3].text:find("vendu") and G.rows[3].cells[3].text:find("moins chère"))
click(G.rows[1]) click(S.act) assert(AHLOG[#AHLOG][1]~="cancel") click(S.act) a=AHLOG[#AHLOG] assert(a[1]=="cancel" and a[2]==70) fire("AUCTION_CANCELED",70) assert(AHLOG[#AHLOG][1]=="owned")
-- infobulle, fenêtre du jeu, fermeture
click(F.toGame) assert(OPENAH and not F.shown and AuctionHouseFrame.scale==1) for _,f in ipairs(frames) do if f.parent==AuctionHouseFrame then click(f) end end assert(F.shown and AuctionHouseFrame.scale==0.01) F:Hide() F.sc.OnHide(F) assert(not OPENAH and AuctionHouseFrame.scale==1)
SlashCmdList.PIXELHUB("hv Objet2589") show() rows("loin") assert(#G.list==1) click(G.rows[1]) SlashCmdList.PIXELHUB("hv")
for i=1,3 do NOW=NOW+86400 PixelHubDB.auction.lastFull=0 OPENAH=true fire("AUCTION_HOUSE_SHOW") flush() flush() fire("REPLICATE_ITEM_LIST_UPDATE") for k=1,60 do flush() end OPENAH=false fire("AUCTION_HOUSE_CLOSED") end assert(#MK.History(2589)==4 and select(2,MK.Usual(2589))==4) print("HIST",PixelHubDB.auction.markets["R-Horde"].items[2589].h)
-- corrections de la 0.36.3
do local function n(k) local c=0 for _,x in ipairs(AHLOG) do if x[1]==k then c=c+1 end end return c end local function open(map) OPENAH=true fire("AUCTION_HOUSE_SHOW") flush() flush() end local function shut() OPENAH=false fire("AUCTION_HOUSE_CLOSED") flush() end
-- achat en attente, puis un autre bouton de « Faire de l'or » : achat annulé, plus d'erreur
open() click(F.tabs[4]) click(F.gains[1]) for i=1,30 do flush() end local r for _,x in ipairs(G.rows) do if x.shown and x.entry.id==2318 then r=x end end click(r) LOTSC[2318]={{unitPrice=150,quantity=60,auctionID=8,numOwnerItems=0}} fire("COMMODITY_SEARCH_RESULTS_UPDATED",2318) click(S.act) fire("COMMODITY_PRICE_UPDATED",150,150) local c=n("cancelbuy") click(F.gains[2]) assert(n("cancelbuy")==c+1,"achat en attente annulé") click(F.tabs[1])
-- à l'unité : un clic de trop pendant l'envoi ne redemande rien, et l'achat est bien noté
F.search:SetText("obj") click(F.go) BROWSE={{itemKey=C_AuctionHouse.MakeItemKey(777),minPrice=300,totalQuantity=1}} fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") for _,x in ipairs(G.rows) do if x.shown and x.entry.id==777 then r=x end end click(r) LOTSI[777]={{buyoutAmount=300,quantity=1,auctionID=91}} fire("ITEM_SEARCH_RESULTS_UPDATED",C_AuctionHouse.MakeItemKey(777)) local b=n("bid") for i=1,4 do click(S.act) end assert(n("bid")==b+1,"un seul achat envoyé") fire("AUCTION_HOUSE_PURCHASE_COMPLETED",91) assert(S.note.text:find("Acheté"),S.note.text)
-- recherche coupée par la fermeture, puis filtres du joueur après une recherche ouverte pour un objet précis
click(F.go) assert(F.wait) F.goto=905 shut() assert(not F.wait and not F.goto,"recherche oubliée à la fermeture") open() local q local sb=C_AuctionHouse.SendBrowseQuery C_AuctionHouse.SendBrowseQuery=function(x) q=x end PixelHubDB.auction.usable=true F.goto=905 click(F.go) assert(#q.filters==1 and not F.goto,"les filtres du joueur comptent") PixelHubDB.auction.usable=nil C_AuctionHouse.SendBrowseQuery=sb shut()
-- hôtel neutre fermé pendant la lecture : ses prix restent chez lui
local bm=C_Map.GetBestMapForUnit C_Map.GetBestMapForUnit=function() return 1446 end local mk=PixelHubDB.auction.markets local was,seen=mk["R-Horde"].items[2589].h,mk["R-Horde"].scan REP={} for i=1,400 do REP[i]={2589,1,7000} end REP[401]={777,1,2^45} NOW=NOW+3600 PixelHubDB.auction.lastFull=0 open() if MK.state=="idle" then MK.Scan() end fire("REPLICATE_ITEM_LIST_UPDATE") assert(MK.state=="reading","lecture en plusieurs fois") shut() for i=1,60 do flush() end assert(MK.state=="idle") local K="R-"..NS.L["Neutre"] local N=mk[K] assert(mk["R-Horde"].items[2589].h==was and mk["R-Horde"].scan==seen,"prix neutres notés chez la Horde") assert(N and N.items[2589].p==7000 and N.scan==NOW) assert(N.items[777].p==2147483647 and N.items[777].h:find(":2147483647:2147483647:1$"),"prix absurde plafonné") mk[K]=nil C_Map.GetBestMapForUnit=bm MK.Changed() end
PixelHubDB.auction.list={} BAG=BAG0 C_Container.GetContainerItemInfo=gci time,debugprofilestop=T0,PC0 GetProfessions,GetProfessionInfo,C_Item.GetItemInfoInstant,C_Item.GetItemInfo=gp,gpi,gii,gi end
-- hôtel des ventes : heures, partage en guilde, or par heure
do local MK,F=NS.Market,PixelHubAuctionFrame PixelHubDB.modules.auction.guild=false local S,G for _,f in ipairs(frames) do if rawget(f,"heads") then G=f end if rawget(f,"lots") then S=f end end local function click(f) f.sc.OnClick(f,"LeftButton") end
local T0,D0,GT,GM,GII,GI,PC0,BM,RND=time,date,GetTime,GetMoney,C_Item.GetItemInfoInstant,C_Item.GetItemInfo,debugprofilestop,C_Map.GetBestMapForUnit,math.random local markets=PixelHubDB.auction.markets PixelHubDB.auction.markets={}
local HOUR=0 NOW=1800000000 time=function() return NOW end date=function(f,t) if f=="%H" then return ("%02d"):format(math.floor((t or NOW)/3600)%24) end return "x" end debugprofilestop=function() return 0 end math.random=function(a) return a end
C_Item.GetItemInfoInstant=function(id) if id==999999 then return end return id,"","","",1,id==777 and 4 or 7,1 end local BIND={[50]=1} C_Item.GetItemInfo=function(id) return "Objet"..id,"|Hitem:"..id.."|h",1,1,1,"","",20,"",1,id==50 and 30 or id==777 and 40 or 2,7,1,BIND[id] or 0 end Enum.ItemBind={None=0,OnAcquire=1,Quest=4}
Enum.SendAddonMessageResult={Success=0,AddonMessageThrottle=3,ChannelThrottle=8,NotInGuild=10,AddOnMessageLockdown=11} local SENT,ANS,GUILD,LOCK,REG={},0,true,false,nil IsInGuild=function() return GUILD end local CC,IG=C_ChatInfo,IsInGuild C_ChatInfo={RegisterAddonMessagePrefix=function(p) assert(#p<=16) REG=p end,InChatMessagingLockdown=function() return LOCK end,SendAddonMessage=function(p,m,c) assert(p==REG and c=="GUILD" and #m<=255 and not m:find("[%z|]"),#m) if ANS==0 then SENT[#SENT+1]=m end return ANS end}
-- un scan : prix de base x facteur, 60 objets
local function scan(k,n) REP={} for i=1,n or 60 do for j=1,5 do REP[#REP+1]={1000+i,10,math.floor((100+i)*k)*10} end end PixelHubDB.auction.lastFull=0 OPENAH=true fire("AUCTION_HOUSE_SHOW") flush() flush() if MK.state=="idle" then MK.Scan() end assert(MK.state=="waiting") fire("REPLICATE_ITEM_LIST_UPDATE") for i=1,10 do flush() end assert(MK.state=="idle") end
local function shut() OPENAH=false fire("AUCTION_HOUSE_CLOSED") end
local day=math.floor(NOW/86400)*86400 for d=0,5 do for _,h in ipairs({{10,1},{16,1},{19,1.3}}) do NOW=day+d*86400+h[1]*3600 scan(h[2]) shut() end end
assert(#SENT==0 and not REG,"rien ne part sans l'accord du joueur")
local H=MK.Hours(1005) assert(H.known==3 and H.best==7 and H.gain>0.1,tostring(H.best).." "..tostring(H.gain)) local A=MK.Hours() assert(A.best==7 and A.known==3) assert(#PixelHubDB.auction.markets["R-Horde"].items[1005].s<60) assert(not MK.Hours(4242).best) print("HEURES",MK.When(H.best),H.gain,A.gain)
-- fiche : bascule jours / heures
SlashCmdList.PIXELHUB("hv Objet1005") F.sc.OnShow(F) for _,r in ipairs(G.rows) do if r.shown and r.entry.id==1005 then click(r) break end end assert(S.bars[1].shown and not S.slots[1].shown) click(S.flip) assert(S.slots[7].shown and not S.bars[1].shown and S.slots[7].percent>105 and S.chartText.text:find("18"),S.chartText.text) S.slots[7].sc.OnEnter(S.slots[7]) S.slots[1].sc.OnEnter(S.slots[1]) click(S.flip) assert(S.bars[1].shown) SlashCmdList.PIXELHUB("hv")
-- partage : seulement après accord, au ralenti, une fois par demi-heure
local page=NS.byKey.auction PixelHubDB.modules.auction.guild=true page.Changed() assert(REG=="PixelHubHV") NOW=NOW+7200 scan(1) for i=1,30 do flush() end assert(#SENT==4,#SENT) shut() local mine=SENT SENT={} NOW=NOW+1000 scan(1) for i=1,30 do flush() end assert(#SENT==0,"un envoi par demi-heure") shut()
NOW=NOW+2000 ANS=3 scan(1) for i=1,12 do flush() end assert(#SENT==0) ANS=0 for i=1,12 do flush() end assert(#SENT==4,"le jeu a demandé d'attendre : rien de perdu") shut() SENT={} NOW=NOW+2000 LOCK=true scan(1) for i=1,12 do flush() end assert(#SENT==0) LOCK=false for i=1,12 do flush() end assert(#SENT==4) shut() SENT={} NOW=NOW+2000 ANS=10 scan(1) for i=1,12 do flush() end ANS=0 for i=1,12 do flush() end assert(#SENT==0,"refus définitif") shut()
NOW=NOW+2000 GUILD=false scan(1) for i=1,12 do flush() end assert(#SENT==0) GUILD=true shut() NOW=NOW+2000 scan(1) shut() for i=1,12 do flush() end assert(#SENT==0 or #SENT==4) SENT={}
NOW=NOW+4000 scan(1.1,3500) for i=1,400 do flush() end assert(#SENT==177,#SENT) shut() local big=SENT SENT={}
-- réception par un autre joueur : sans scan, puis avec ses propres prix
local function hear(l,ch) for _,m in ipairs(l) do fire("CHAT_MSG_ADDON","PixelHubHV",m,ch or "GUILD","Bob") end for i=1,3 do flush() end end local mk=PixelHubDB.auction.markets PixelHubDB.auction.markets={} MK.Changed()
hear(big,"WHISPER") assert(not MK.Price(1005)) hear(big) local p,t,q=MK.Price(4010) assert(p==3421 and q==50 and t==NOW and MK.FromGuild(4010),tostring(p)) local n=0 for _ in pairs(MK.Items()) do n=n+1 end assert(n==3000,n) assert(not MK.Price(1001),"les moins échangés restent à la maison")
local tip={} local AD=GameTooltip.AddDoubleLine GameTooltip.AddDoubleLine=function(_,a) tip[#tip+1]=a end TIPF(GameTooltip,{id=4010}) GameTooltip.AddDoubleLine=AD assert(tip[1]:find("guilde") or tip[1]:find("guild"),tip[1])
PixelHubDB.auction.markets={} MK.Changed() for _,bad in ipairs({"","1","2"..big[1]:sub(2),"1###"..big[1]:sub(5),big[1]:sub(1,4).."X"..big[1]:sub(6),big[1]:sub(1,5).."#####"..big[1]:sub(11),big[1]:sub(1,20),big[1]:sub(1,10)..("|"):rep(28)}) do hear({bad}) end hear({secret}) assert(not next((MK.Items())),"messages abîmés ignorés")
-- un prix absurde est refusé, un scan à nous l'emporte
PixelHubDB.auction.markets=mk MK.Changed() local was=MK.Price(4010) hear(big) assert(MK.Price(4010)==was and not MK.FromGuild(4010),"notre propre écho") mk["R-Horde"].scan=0 for _,r in pairs(mk["R-Horde"].items) do r.t=0 end for k,r in pairs(mk["R-Horde"].items) do if k==4490 then r.h="1:1:1:1;2:1:1:1;3:1:1:1" end end MK.Changed() hear(big) assert(not MK.FromGuild(4490) and MK.FromGuild(4491),"prix absurde")
PixelHubDB.modules.auction.guild=false mk["R-Horde"].items[4491]=nil hear(big) assert(not MK.Price(4491),"option coupée : rien n'est lu") C_ChatInfo,IsInGuild=CC,IG
-- or par heure
NOW=NOW+60 local CLK,AFK,W0=9000,false,1000 GetTime=function() return CLK end UnitIsAFK=function() return AFK end GetMoney=function() return W0 end C_Map.GetBestMapForUnit=function() return 1429 end local gmi=C_Map.GetMapInfo C_Map.GetMapInfo=function(m) return {name="Zone"..m,mapID=m} end LOOT_ITEM_SELF="Vous recevez le butin : %s" local TK local nt=C_Timer.NewTicker C_Timer.NewTicker=function(s,f) TK=f return {Cancel=function() TK=nil end} end
PixelHubDB.auction.markets={["R-Horde"]={items={[60]={p=100,t=NOW,q=5,h=math.floor(NOW/86400)..":100:100:5"},[777]={p=9000,t=NOW,q=1,h=math.floor(NOW/86400)..":9000:9000:1"},[50]={p=9000,t=NOW,q=1}}}} MK.Changed()
NS.SetEnabled(NS.byKey.loot,false) SlashCmdList.PIXELHUB("hv séance") local P=S.hunt assert(F.shown and P.shown and not S.hello.shown and P.none.shown and not P.stop.shown and P.rate.text=="-") click(P.go) assert(MK.Hunt().run and TK and P.stop.shown)
local function pass(s) for i=1,s/5 do CLK=CLK+5 if TK then TK() end end end local function money(n) W0=W0+n fire("PLAYER_MONEY") end local function loot(id,n) fire("CHAT_MSG_LOOT",LOOT_ITEM_SELF:format("|cffffffff|Hitem:"..id..":0|h[Objet x7]|h|r"..(n and " x"..n or ""))) end
pass(300) money(500) money(-200) loot(60,4) loot(60) loot(50) loot(777) fire("CHAT_MSG_LOOT","Bob reçoit le butin : |Hitem:60:0|h[x]|h|r") fire("CHAT_MSG_LOOT",secret)
fire("MERCHANT_SHOW") money(9999) fire("MERCHANT_CLOSED") money(9999) CLK=CLK+3 pass(300) local s=MK.Hunt() assert(s.coins==500 and s.items[60]==5,s.coins) local t,c,w,r=MK.HuntTotal() assert(math.abs(t-603)<4 and w==5*95+30+40,w) assert(math.abs(r-(500+545)/t*3600)<1,r)
AFK=true pass(600) assert(MK.HuntTotal()==t,"absent : le temps s'arrête") AFK=false assert(P.zones[1].shown and P.zones[1].name.text=="Zone1429" and G.list[1].id==60 and #G.list==3 and not P.none.shown)
click(P.go) assert(not s.run and not TK) money(700) assert(s.coins==500,"en pause") click(P.go) money(100) assert(s.coins==600) fire("PLAYER_ENTERING_WORLD",false,true) assert(s.run and TK,"un /reload ne coupe rien") fire("PLAYER_ENTERING_WORLD",false,false) assert(s.run) fire("PLAYER_ENTERING_WORLD",true,false) assert(not s.run,"nouvelle connexion : en pause")
INST="Mortemines" click(P.go) pass(1000) assert(not s.run,"un quart d'heure sans rien : pause") assert(s.zones["Mortemines"].t>880) INST=nil click(P.stop) assert(not MK.Hunt() and P.zones[2].shown and P.zones[2].name.text=="Mortemines" and P.none.shown==false) assert(#G.list==0) click(F.gains[1]) assert(not P.shown and S.hello.shown)
MK.HuntRun(true) NS.SetEnabled(NS.byKey.auction,false) assert(not TK and not MK.Hunt().run) NS.SetEnabled(NS.byKey.auction,true) NS.SetEnabled(NS.byKey.loot,true) F:Hide()
CLK=-9e6 fire("MERCHANT_SHOW") fire("MERCHANT_CLOSED") C_Timer.NewTicker,C_Map.GetMapInfo=nt,gmi PixelHubDB.auction.markets,PixelHubDB.auction.hunts=markets,nil time,date,GetTime,GetMoney,C_Item.GetItemInfoInstant,C_Item.GetItemInfo,debugprofilestop,C_Map.GetBestMapForUnit,math.random=T0,D0,GT,GM,GII,GI,PC0,BM,RND MK.Changed() REP={} end
-- livres
do local B0,M0,Q0,L0,S0=C_Item.GetItemCount,C_Map.GetMapInfo,C_QuestLog.IsQuestFlaggedCompleted,UnitLevel,WorldMapFrame.shown
local HAVE,RENDU={},{} C_Item.GetItemCount=function(id) return HAVE[id] or 0 end
assert(NS.Active("books") and PixelHubDB.books["Arthus Pixeltest"][215683]==true,"reprise de Forever Books")
SlashCmdList.PIXELHUB("livres") local W=PixelHubBooksFrame assert(W.shown)
local function tab(k) W.tabs[k].sc.OnClick(W.tabs[k]) end local function shown() local n=0 for _,r in ipairs(W.rows) do if r.shown then n=n+1 end end return n end
assert(W.tabs.missing.name.text=="À trouver (39)" and W.tabs.bags.name.text=="À rendre (1)" and W.tabs.done.name.text=="Rendus (0)",W.tabs.missing.name.text)
assert(shown()==10 and W.sub.text=="1 trouvé sur 40") print("LIVRE",W.rows[1].name.text,W.rows[1].info.text,W.rows[1].value.text)
for i=1,8 do W.sc.OnMouseWheel(W,-10) end assert(W.offset==29 and shown()==10) assert(W.rows[10].entry.book.doubt,"le livre douteux en dernier") W.offset=0 W.Refresh()
-- à portée d'abord : niveau 12, palier 20 et pas de zone ennemie en tête
do local last=-1 for i=1,30 do W.offset=i-1 W.Refresh() local e=W.rows[1].entry assert(e.rank>=last) last=e.rank end W.offset=0 W.Refresh() end
assert(W.rows[1].entry.rank==0 and W.rows[1].info.text:find("|cff5ad973") and not W.rows[1].info.text:find("Palier")) do local L=UnitLevel UnitLevel=function() return 6 end W.Refresh() for i=1,10 do local m=W.rows[i].entry.spot.map assert(m~=1422 and m~=1423 and m~=1416,"zone trop haute en tête") print("NIV6",W.rows[i].name.text,W.rows[i].info.text) end UnitLevel=L W.Refresh() end
-- trouvé dans les sacs, puis rendu
SND={} HAVE[208800]=1 fire("BAG_UPDATE_DELAYED") flush() assert(SND.UI_RUNECARVING_UPGRADE_COMPLETE,"son du livre") SND={} fire("BAG_UPDATE_DELAYED") flush() assert(not SND.UI_RUNECARVING_UPGRADE_COMPLETE) assert(W.tabs.bags.name.text=="À rendre (2)") HAVE[208800]=nil fire("BAG_UPDATE_DELAYED") flush() assert(W.tabs.bags.name.text=="À rendre (2)")
RENDU[79097]=true C_QuestLog.IsQuestFlaggedCompleted=function(q) return RENDU[q]==true end fire("QUEST_TURNED_IN",79097) flush() assert(W.tabs.done.name.text=="Rendus (1)" and W.tabs.bags.name.text=="À rendre (1)")
-- guidage, clic droit
PixelHubDB.points={} local e=W.rows[1].entry W.rows[1].sc.OnClick(W.rows[1],"LeftButton") assert(PixelHubDB.points["Arthus Pixeltest"][1].title==e.book.title)
W.rows[1].sc.OnClick(W.rows[1],"RightButton") assert(PixelHubDB.books["Arthus Pixeltest"][e.book.item]==true) tab("bags") assert(shown()==2) W.rows[1].sc.OnClick(W.rows[1],"LeftButton") assert(PixelHubDB.points["Arthus Pixeltest"][1].title=="Owen Thadd")
W.rows[1].sc.OnEnter(W.rows[1]) W.rows[2].sc.OnClick(W.rows[2],"RightButton") assert(shown()==1) tab("done") assert(shown()==1 and not W.go.shown) tab("missing")
-- une destination remplace l'autre, les points à la main restent
do local L=PixelHubDB.points["Arthus Pixeltest"] L[#L+1]={title="à moi",continent=0,wx=-500,wy=-500} local e1,e2=W.rows[1],W.rows[1] tab("missing") W.rows[1].sc.OnClick(W.rows[1],"LeftButton") W.rows[2].sc.OnClick(W.rows[2],"LeftButton") W.rows[1].sc.OnClick(W.rows[1],"LeftButton") assert(#L==2 and L[1].title==W.rows[1].entry.book.title and L[2].title=="à moi",#L)
for _,r in ipairs(W.rows) do local m=r.entry.spot.map assert(m~=1432 and m~=1436 and m~=1439 and m~=1429,"zone de l'Alliance en tête") end end
-- palier 60 seul : l'autre personne
do local mine=PixelHubDB.books["Arthus Pixeltest"] local keep={} for k,v in pairs(mine) do keep[k]=v mine[k]=nil end mine[228136]=true tab("bags") W.go.sc.OnClick(W.go) assert(PixelHubDB.points["Arthus Pixeltest"][1].title=="Oran Snakewrithe") wipe(mine) W.Refresh() assert(W.scene.shown) for k,v in pairs(keep) do mine[k]=v end tab("missing") end
-- carte : points, survol, clic, option « cacher »
local D for _,f in ipairs(frames) do if f.pins and f.parent==CANV then D=f end end WorldMapFrame.shown=true
for _,f in ipairs(frames) do if f.sc.OnUpdate and f.parent==nil and f.shown then f.sc.OnUpdate(f,1) end end for _,f in ipairs(frames) do if f.pins and f.parent==CANV then D=f end end assert(D and #D.shown>30,D and #D.shown)
local n=#D.shown local p=D.shown[1] CX,CY=p.x,p.y MOUSE=true GameTooltip.shown=false for _,f in ipairs(frames) do if f.sc.OnUpdate and f.parent==nil and f.shown then f.sc.OnUpdate(f,1) end end
PixelHubDB.points={} assert(CLICKS and CLICKS[105](WorldMapFrame,"LeftButton",.5,.5)==true and PixelHubDB.points["Arthus Pixeltest"][1].title) assert(CLICKS[105](WorldMapFrame,"RightButton",.5,.5)==false)
MOUSE=false CX,CY=0,0 PixelHubDB.modules.books.hide=false NS.byKey.books.Changed() for _,f in ipairs(frames) do if f.sc.OnUpdate and f.parent==nil and f.shown then f.sc.OnUpdate(f,1) end end assert(#D.shown>n) assert(CLICKS[105](WorldMapFrame,"LeftButton",.5,.5)==false) PixelHubDB.modules.books.hide=true
NS.SetEnabled(NS.byKey.books,false) for _,q in ipairs(D.pins) do assert(not q.art.shown) end assert(not W.shown) NS.SetEnabled(NS.byKey.books,true) for _,f in ipairs(frames) do if f.sc.OnUpdate and f.parent==nil and f.shown then f.sc.OnUpdate(f,1) end end assert(D.pins[1].art.shown) SlashCmdList.PIXELHUB("livres") SlashCmdList.PIXELHUB("livres") assert(not W.shown)
PixelHubDB.points={} C_Item.GetItemCount,C_QuestLog.IsQuestFlaggedCompleted,WorldMapFrame.shown=B0,Q0,S0 end
-- butin
do local L="|HlootHistory:%d|h[Butin]|h\194\160: " LOOT_ROLL_NEED_SELF=L.."Vous avez choisi Besoin pour\194\160: %s" LOOT_ROLL_NEED=L.."%s a choisi Besoin pour\194\160: %s" LOOT_ROLL_GREED=L.."%s a choisi Cupidité pour\194\160: %s" LOOT_ROLL_PASSED=L.."%s a passé sur\194\160: %s" LOOT_ROLL_ROLLED_NEED=L.."Jet de Besoin - %d pour %s par %s" LOOT_ROLL_ROLLED_GREED=L.."Jet de Cupidité - %1$d pour %3$s, %2$s" LOOT_ROLL_WON=L.."%s a gagné\194\160: %s" LOOT_ROLL_YOU_WON=L.."Vous avez gagné\194\160: %s" LOOT_ROLL_ALL_PASSED=L.."Tout le monde a passé sur\194\160: %s"
local function item(id,n) return "|cff0070dd|Hitem:"..id..":0:0:0|h["..n.."]|h|r" end local ROLLS={[1]=item(500,"Hache"),[2]=item(501,"Anneau")}
GetLootRollItemInfo=function(r) return 135,r==1 and "Hache" or "Anneau",1,3 end GetLootRollItemLink=function(r) return ROLLS[r] end HandleModifiedItemClick=HandleModifiedItemClick
local gi,gt,IC=C_Item.GetItemInfo,GetTime,ITEM_QUALITY_COLORS local NOW=5000 GetTime=function() return NOW end C_Item.GetItemInfo=function() end
function KN() end local store INST="Les Mortemines" fire("PLAYER_ENTERING_WORLD") store=PixelHubDB.loot assert(store.run==1 and store.place=="Les Mortemines")
local P for _,f in ipairs(frames) do if f.cards then P=f end end assert(P)
-- par l'historique du jeu
fire("START_LOOT_ROLL",1,60000) assert(P.shown and P.cards[1].shown and P.cards[1].name.text:find("Hache") and P.cards[1].sub.text=="En attente des choix...")
local function r(n,c,s,roll,me,w) return {playerName=n,playerClass=c,state=s,roll=roll,isSelf=me or false,isWinner=w or false,playerGUID="g"} end
LH={[7]={lootListKey=7,itemHyperlink=ROLLS[1],allPassed=false,startTime=4000,duration=60000,rollInfos={r("Arthus Pixeltest","HUNTER",3,nil,true),r("Bob","HUNTER",0),r("Zoe","HUNTER",4),r("Paul","HUNTER",5)}}}
fire("LOOT_HISTORY_UPDATE_DROP",9,7) local c=P.cards[1] assert(not P.cards[2].shown,"un seul objet") assert(c.sub.text=="3 sur 4 ont choisi",c.sub.text) assert(c.lines[1].name.text:find("Bob") and c.lines[2].name.text:find("Toi") and not c.lines[3].shown and c.more.text=="1 a passé") assert(c.drop.boss=="Edwin VanCleef")
fire("CHAT_MSG_LOOT",L:format(3).."Bob a passé sur\194\160: "..ROLLS[1]) assert(c.lines[1].name.text:find("Bob"),"le chat ne corrige pas l'historique")
local D=LH[7] D.rollInfos={r("Arthus Pixeltest","HUNTER",3,88,true),r("Bob","HUNTER",0,12,false,true),r("Zoe","HUNTER",3,99),r("Paul","HUNTER",5)} D.winner=D.rollInfos[2] fire("LOOT_HISTORY_UPDATE_DROP",9,7)
assert(c.sub.text:find("Gagné par") and c.sub.text:find("12") and c.lines[1].roll.text==12 and c.lines[2].name.text:find("Zoe")) assert(#store.log==1 and #store.log[1].rolls==4 and store.log[1].rolls[1].won and store.log[1].boss=="Edwin VanCleef") fire("LOOT_HISTORY_UPDATE_DROP",9,7) assert(#store.log==1)
-- par le chat (créatures ordinaires)
fire("START_LOOT_ROLL",2,60000) local function say(t) fire("CHAT_MSG_LOOT",(L:format(4)..t)) end assert(P.cards[1].name.text:find("Anneau") and P.cards[2].name.text:find("Hache"))
say("Bob a choisi Cupidité pour\194\160: "..ROLLS[2]) say("Vous avez choisi Besoin pour\194\160: "..ROLLS[2]) say("Bob a gagné un truc") say("Jet de Besoin - 43 pour "..ROLLS[2].." par Arthus Pixeltest") say("Jet de Cupidité - 71 pour Bob, "..ROLLS[2]) SND={} say("Vous avez gagné\194\160: "..ROLLS[2])
c=P.cards[1] assert(c.sub.text:find("Tu as gagné") and c.sub.text:find("43") and SND.UI_LEGENDARY_LOOT_TOAST) assert(c.lines[2].name.text:find("Bob") and c.lines[2].roll.text==71) assert(#store.log==2 and store.log[2].rolls[1].me)
fire("CHAT_MSG_LOOT",secret) fire("CHAT_MSG_LOOT","Vous recevez le butin : "..ROLLS[2]) assert(#store.log==2)
c.sc.OnEnter(c) SlashCmdList.PIXELHUB("butin") local W=PixelHubLootFrame assert(W.shown and W.rows[2].shown and not W.rows[3].shown and W.rows[1].name.text:find("Anneau") and W.sub.text=="Les Mortemines") for _,k in ipairs{"who","all","run"} do W.tabs[k].sc.OnClick(W.tabs[k]) for i=1,2 do W.rows[i].sc.OnEnter(W.rows[i]) W.rows[i].sc.OnClick(W.rows[i]) end print("BUTIN",k,W.rows[1].name.text,W.rows[1].info.text,W.rows[1].value.text,W.rows[1].detail.text) end
-- expiration, puis /reload qui renvoie un vieux résultat, puis tout le monde passe
MOUSE=false NOW=NOW+16 P.sc.OnUpdate(P,1) assert(not P.shown) fire("LOOT_HISTORY_UPDATE_DROP",9,7) assert(not P.shown and #store.log==2)
LH[8]={lootListKey=8,itemHyperlink=ROLLS[2],allPassed=true,startTime=1,duration=60000,rollInfos={}} fire("LOOT_HISTORY_UPDATE_DROP",9,8) assert(P.cards[1].sub.text=="Tout le monde a passé" and #store.log==3) W.Refresh() assert(W.rows[1].value.text:find("personne"))
-- le chat donne le gagnant avant l'historique : une seule carte ; croix pour fermer
wipe(LH) NOW=NOW+16 P.sc.OnUpdate(P,1) say("Zoe a gagné\194\160: "..ROLLS[1]) assert(P.cards[1].lines[1].pick.text=="Gagnant") LH[9]={lootListKey=9,itemHyperlink=ROLLS[1],allPassed=false,startTime=2,duration=60000,rollInfos={r("Zoe","HUNTER",0,50,false,true)}} LH[9].winner=LH[9].rollInfos[1] fire("LOOT_HISTORY_UPDATE_DROP",9,9) assert(not P.cards[2].shown and #store.log==4 and store.log[4].rolls[1].pick==1)
for _,f in ipairs(frames) do if f.parent==P.cards[1] and f.sc.OnClick then f.sc.OnClick(f) end end assert(not P.shown)
-- valeurs secrètes
LH[10]={lootListKey=10,itemHyperlink=ROLLS[1],allPassed=secret,startTime=secret,duration=secret,rollInfos={r(secret,secret,secret,secret)}} fire("LOOT_HISTORY_UPDATE_DROP",9,10) assert(P.shown) NOW=NOW+400 P.sc.OnUpdate(P,1) assert(not P.shown and #store.log==4)
-- nouvelle série seulement dans un autre donjon ; dehors, série 0
fire("PLAYER_ENTERING_WORLD") assert(store.run==1) INST=nil fire("PLAYER_ENTERING_WORLD") assert(store.run==1)
-- exemple, mode Édition, vidage
SlashCmdList.PIXELHUB("butin test") assert(P.shown) flush() assert(P.cards[1].sub.text:find("Mirelle") and #store.log==4) NOW=NOW+60 P.sc.OnUpdate(P,1) assert(not P.shown) EVR["EditMode.Enter"]() assert(P.shown) EVR["EditMode.Exit"]() flush() assert(not P.shown)
W.clear.sc.OnClick(W.clear) assert(#store.log==4) W.clear.sc.OnClick(W.clear) assert(#store.log==0 and W.scene.shown) flush() W:Hide()
NS.SetEnabled(NS.byKey.loot,false) fire("START_LOOT_ROLL",1,60000) assert(not P.shown) NS.SetEnabled(NS.byKey.loot,true) C_Item.GetItemInfo,GetTime=gi,gt end
-- infobulle de l'hôtel des ventes : la variante exacte
do local meta=getmetatable(GameTooltip) local last meta.SetItemKey=function(_,i,l,x) last="key"..i.."/"..x end local o1,o2=meta.SetItemByID,meta.SetHyperlink meta.SetItemByID=function(_,i) last="id"..i end meta.SetHyperlink=function(_,l) last=l end
local R for _,f in ipairs(frames) do if rawget(f,"cells") and f.sc.OnEnter then R=R or f end end assert(R,"ligne") local e=R.entry R.entry={id=5} R.sc.OnEnter(R) assert(last=="id5") R.entry={id=5,key={itemID=5,itemLevel=0,itemSuffix=0}} R.sc.OnEnter(R) assert(last=="id5")
C_AuctionHouse.GetItemKeyRequiredLevel=function() return 1 end R.entry={id=5,key={itemID=5,itemLevel=9,itemSuffix=77}} R.sc.OnEnter(R) assert(last=="key5/77",last) C_AuctionHouse.GetItemKeySampleLink=function() return "lien77" end R.sc.OnEnter(R) assert(last=="lien77") C_AuctionHouse.GetItemKeySampleLink=nil R.entry=e meta.SetItemByID,meta.SetHyperlink=o1,o2 end
-- équipement
do C_Item.EquipItemByName=function(l,s) EQ={l,s} end local K=IsControlKeyDown local gi,gii,ci,ns_,ic=C_Item.GetItemInfo,C_Item.GetItemInfoInstant,C_Container.GetContainerItemInfo,C_Container.GetContainerNumSlots,UnitNameUnmodified local TK=GameTooltip.AddDoubleLine
local function item(id,place,class,sub,lvl,st) local l="|Hitem:"..id.."|h[O"..id.."]|h" IT=IT or {} IT[l]={id=id,p=place,c=class,s=sub,l=lvl,st=st} return l end
C_Item.GetItemInfoInstant=function(l) local x=IT[l] if x then return x.id,"","",x.p,1,x.c,x.s end end C_Item.GetItemInfo=function(l) local x=IT[l] if x then return "O"..x.id,l,2,x.l,x.l,"","",1,x.p,1,0,x.c,x.s,x.bind or 2 end end
local S,A,D,ST="ITEM_MOD_STRENGTH_SHORT","ITEM_MOD_AGILITY_SHORT","ITEM_MOD_DAMAGE_PER_SECOND_SHORT","ITEM_MOD_STAMINA_SHORT"
local old=item(1,"INVTYPE_CHEST",4,2,5,{[A]=4,RESISTANCE0_NAME=50}) local good=item(2,"INVTYPE_CHEST",4,2,8,{[A]=8,RESISTANCE0_NAME=60}) local bad=item(3,"INVTYPE_CHEST",4,1,5,{[S]=9}) local mail=item(4,"INVTYPE_CHEST",4,3,5,{[A]=50}) local late=item(5,"INVTYPE_CHEST",4,2,30,{[A]=30})
local ring1,ring2,ring3=item(6,"INVTYPE_FINGER",4,0,1,{[A]=1}),item(7,"INVTYPE_FINGER",4,0,1,{[A]=5}),item(8,"INVTYPE_FINGER",4,0,1,{[A]=3})
local bow=item(9,"INVTYPE_RANGED",2,2,1,{[D]=5}) local bow2=item(10,"INVTYPE_RANGED",2,2,1,{[D]=8}) local two=item(11,"INVTYPE_2HWEAPON",2,10,1,{[A]=6,[D]=5}) local one=item(12,"INVTYPE_WEAPON",2,7,1,{[A]=2,[D]=6}) local held=item(13,"INVTYPE_HOLDABLE",4,0,1,{[A]=9}) local rod=item(14,"INVTYPE_2HWEAPON",2,20,1,{[D]=1}) local cape=item(15,"INVTYPE_CLOAK",4,1,1,{[ST]=2})
WORN={player={[5]=old,[11]=ring1,[12]=ring2,[18]=bow,[16]=one}} BAGL={} C_Container.GetContainerNumSlots=function(b) return b==0 and #BAGL or 0 end C_Container.GetContainerItemInfo=function(b,s) local l=BAGL[s] return l and {hyperlink=l,isBound=BOUNDL==l,iconFileID=1,itemID=IT[l].id,stackCount=1} end
UnitClass=function(u) if u=="party1" then return "Guerrier","WARRIOR" end return "Chasseur","HUNTER" end
fire("PLAYER_EQUIPMENT_CHANGED") flush()
local function L(l,n,m) return NS.GearLabel(l,n,m) end local function my(l) return (select(2,L(l,nil,true))) end
assert(my(good).better and my(good).slot==5 and L(good,nil,true):find("|cff5ad973%+%d+ %%")) assert(not my(bad).better and L(bad,nil,true):find("|cffff6a50%-")) assert(my(mail)==nil,"maille avant 40") assert(my(ring3).slot==11 and my(ring3).better) assert(my(bow2).better and my(bow2).slot==18) assert(my(cape).empty and L(cape,nil,true):find("emplacement vide")) assert(my(old).gain==0)
print("STUFF",L(good,nil,true),L(bad,nil,true),L(ring3,nil,true),L(bow2,nil,true),L(two,nil,true))
-- armes : deux mains contre une main + main gauche ; canne à pêche
assert(my(two).slot==16 and math.abs(my(two).old-(2*2.9+6*0.5))<0.35) WORN.player[17]=held fire("PLAYER_EQUIPMENT_CHANGED") flush() assert(not my(two).better) WORN.player[16],WORN.player[17]=two,nil fire("PLAYER_EQUIPMENT_CHANGED") flush() assert(my(held)==nil and my(one)) WORN.player[16]=rod fire("PLAYER_EQUIPMENT_CHANGED") flush() assert(my(one)==nil and my(two)==nil) WORN.player[16]=one fire("PLAYER_EQUIPMENT_CHANGED") flush()
-- scores et pourcentages : le texte affiché fait foi, sans compter deux fois ; les effets passagers ne comptent pas ; palier de niveau
do local CR="ITEM_MOD_CRIT_RATING_SHORT" local lv=UnitLevel local tip=C_TooltipInfo.GetHyperlink local function at(n) UnitLevel=function() return n end fire("PLAYER_EQUIPMENT_CHANGED") flush() end at(60) local function val(l) local r=my(l) return r.gain+r.old end
local function W(k,n) local i=0 for v in NS.GearWeights["HUNTER/beastmastery"][k]:gmatch("%S+") do i=i+1 if i==n then return tonumber(v) end end end
local c1=item(31,"INVTYPE_CHEST",4,2,1,{[CR]=14}) assert(math.abs(val(c1)-14*W("crit",7))<.01,val(c1))
local TXT={} C_TooltipInfo.GetHyperlink=function(l) return {lines=TXT[l] or {}} end local c3=item(33,"INVTYPE_CHEST",4,2,1,{[A]=1}) TXT[c3]={{leftText="Titre 5%"},{leftText="|cff00ff00Equipé : Augmente de 2% vos chances de toucher.|r"},{leftText="Équipé : 5% de chances de coup critique pendant 10 sec."},{leftText="(2) Ensemble : +1% critique"},{leftText=secret}} assert(math.abs(val(c3)-(W("agi",7)+20*W("hit",7)))<.01,val(c3))
local c4=item(34,"INVTYPE_CHEST",4,2,1,{[CR]=14}) TXT[c4]={{leftText="Equipé : Augmente vos chances d'infliger un coup critique de 1%."}} assert(math.abs(val(c4)-14*W("crit",7))<.01,"pas compté deux fois")
at(10) assert(math.abs(val(c4)-14*W("crit",1))<.01) at(11) assert(math.abs(val(c4)-14*W("crit",2))<.01) at(59) assert(math.abs(val(c4)-14*W("crit",6))<.01) UnitLevel=lv C_TooltipInfo.GetHyperlink=tip fire("PLAYER_EQUIPMENT_CHANGED") flush()
local names,n={str=1,agi=1,sta=1,int=1,spi=1,ap=1,rap=1,sp=1,sd=1,heal=1,mp5=1,arm=1,def=1,block=1,crit=1,hit=1,haste=1,exp=1,dodge=1,parry=1,blockr=1,dps=1,odps=1,rdps=1},0 for k,s in pairs(NS.GearWeights) do n=n+1 for stat,list in pairs(s) do assert(names[stat],stat) local c=0 for v in list:gmatch("%S+") do c=c+1 assert(tonumber(v) and tonumber(v)>=0) end assert(c==7,k..stat) end end assert(n==28,n) end
-- objet pas encore chargé
local ghost=item(16,"INVTYPE_CHEST",4,2,1,nil) assert(my(ghost)==nil) IT[ghost].st={[A]=20} assert(my(ghost).better)
-- infobulle
local said GameTooltip.AddDoubleLine=function(_,a,b) said=(said or "")..a.."/"..b.."\n" end TIPLINK=late TIPF(GameTooltip,{id=5}) assert(said:find("au niveau 30") and said:find("Maîtrise des bêtes (dégâts), ton rôle/|cff5ad973+",1,true) and said:find("Précision (dégâts)/",1,true) and said:find("Survie (dégâts)/",1,true),said) said=nil TIPLINK=old TIPF(GameTooltip,{id=1}) assert(said==nil,"objet porté") TIPLINK=nil
-- sacs : flèches, proposition, « plus tard », équiper
NS.SetEnabled(NS.byKey.sort,false) -- ses marques à lui fausseraient le compte
SND={} BAGL={bad,late,ring3,good} local function btn(i) local b=new("Button") b.GetBagID=function() return 0 end b.GetID=function() return i end return b end CCB.btn={btn(1),btn(2),btn(3),btn(4)} CCB.shown=true
fire("BAG_UPDATE_DELAYED") flush() local N={} for i,b in ipairs(CCB.btn) do for _,f in ipairs(frames) do if f.parent==b and f.shown then N[#N+1]=i end end end assert(table.concat(N,",")=="3,4",table.concat(N,",")) assert(SND.UI_WARFORGED_ITEM_LOOT_TOAST,"son de la carte") SND={} fire("BAG_UPDATE_DELAYED") flush() assert(not SND.UI_WARFORGED_ITEM_LOOT_TOAST)
local Q for _,f in ipairs(frames) do if rawget(f,"wear") and rawget(f,"found") then Q=f end end assert(Q and Q.shown and Q.found.link==good and Q.name.text:find("se liera")) Q.wear.sc.OnClick(Q.wear) assert(EQ[1]==good and EQ[2]==5 and not Q.shown) fire("BAG_UPDATE_DELAYED") flush() assert(Q.shown)
for _,f in ipairs(frames) do if f.parent==Q and f.sc.OnClick and f~=Q.wear then f.sc.OnClick(f) end end assert(not Q.shown) fire("BAG_UPDATE_DELAYED") flush() assert(Q.shown and Q.found.link==ring3) combat=true EQ=nil Q.wear.sc.OnClick(Q.wear) assert(EQ==nil) fire("PLAYER_REGEN_DISABLED") combat=false
-- un objet ordinaire ne se lie pas
IT[ring3].bind=0 fire("BAG_UPDATE_DELAYED") flush() assert(Q.shown and Q.found.link==ring3 and not Q.name.text:find("liera") and Q.title.text:find("Mieux")) IT[ring3].bind=2
-- équipement automatique : objets liés seulement, une seule fois
PixelHubDB.modules.gear.auto=true SlashCmdList.PIXELHUB("stuff") assert(EQ==nil and Q.shown and Q.found.link==good) BOUNDL=good fire("BAG_UPDATE_DELAYED") flush() assert(EQ[1]==good) EQ=nil fire("BAG_UPDATE_DELAYED") flush() assert(EQ==nil) PixelHubDB.modules.gear.auto=false
-- récompenses de quête au choix : flèche sur le meilleur objet, pièce sur le mieux revendu ; les deux pages du jeu, et le journal
do local RF,QL,SEL,PRICE,CNT,LOG=new("Frame"),{},7,{},{},nil RF.RewardButtons={} QuestInfoFrame.rewardsFrame=RF local gi2,sel=C_Item.GetItemInfo,C_QuestLog.GetSelectedQuest
 C_Item.GetItemInfo=function(l) local r={gi2(l)} if not r[1] or PRICE[l]==nil then return end r[11]=PRICE[l] return unpack(r,1,14) end C_QuestLog.GetSelectedQuest=function() return SEL end
 GetQuestItemLink=function(t,i) assert(t=="choice" and not LOG) return QL[i] end GetQuestLogItemLink=function(t,i) assert(t=="choice" and LOG) return QL[i] end GetQuestItemInfo=function(t,i) return "n",1,CNT[i] or 1 end GetQuestLogChoiceInfo=function(i) return "n",1,CNT[i] or 1 end
 local function offer(list,fixed) QL=list for i=1,math.max(#list+(fixed or 0),#RF.RewardButtons) do local b=RF.RewardButtons[i] or new("Button",nil,RF) RF.RewardButtons[i]=b if not rawget(b,"Icon") then b.Icon=new("Texture",nil,b) end b.id=i b.GetID=function(s) return s.id end b.type=i<=#list and "choice" or "reward" b.objectType="item" b.questID=7 b.shown=i<=#list+(fixed or 0) end end
 local tex=getmetatable(RF).SetAtlas getmetatable(RF).SetAtlas=function(o,a) rawset(o,"atlas",a) end
 local function marks() local a,c="","" for i,b in ipairs(RF.RewardButtons) do for _,f in ipairs(frames) do if f.parent==b and f~=rawget(b,"Icon") and f.shown then local at=rawget(f,"atlas") if at=="coin-gold" then c=c..i elseif at=="bags-greenarrow" then a=a..i elseif at then error("texture "..tostring(at)) end end end end return a.."/"..c end
 local function see(want,show) (show or QuestInfo_Display)() assert(marks()==want,marks().." au lieu de "..want) end
 for _,l in ipairs({good,bad,mail,late,ring3,cape,two}) do PRICE[l]=10 end PRICE[mail]=90 RF.shown=true
 offer({bad,good,mail}) see("2/3") see("2/3",QuestInfo_ShowRewards)
 PRICE[mail]=10 see("2/") PRICE[good]=50 see("2/2") CNT[1]=20 see("2/1") CNT={}             -- même prix partout : pas de pièce ; un lot compte en entier
 offer({good}) see("/") offer({bad,mail},2) see("/") offer({bad,good},1) see("2/2")            -- un seul objet, rien de mieux, récompenses fixes
 offer({late,ring3}) see("2/") offer({late,bad}) see("1/")                                    -- mettable tout de suite d'abord, sinon l'objet d'un niveau à venir
 PRICE[good]=nil offer({bad,good}) see("/") PRICE[good]=50 flush() assert(marks()=="2/2",marks()) -- objet chargé un peu après
 PRICE[good]=nil see("/") for i=1,40 do flush() end PRICE[good]=50 flush() assert(marks()=="/","les essais s'arrêtent") -- le jeu ne répond pas
 LOG=true QuestInfoFrame.questLog=true see("2/2") SEL=8 see("/") SEL=7 see("2/2") LOG=nil QuestInfoFrame.questLog=nil -- journal : seulement la quête sélectionnée
 PixelHubDB.modules.gear.reward=false see("/") PixelHubDB.modules.gear.reward=true see("2/2") NS.SetEnabled(NS.byKey.gear,false) assert(marks()=="/") NS.SetEnabled(NS.byKey.gear,true) flush() assert(marks()=="2/2",marks())
 RF.shown=false see("/") QuestInfoFrame.rewardsFrame=nil QuestInfo_Display() C_Item.GetItemInfo,C_QuestLog.GetSelectedQuest=gi2,sel getmetatable(RF).SetAtlas=tex end
-- annonce à l'écran : l'objet mis, ce qu'il remplace et le gain
do local gt,NOW,wp,ss=GetTime,5000,WORN.player,_G.ITEM_MOD_AGILITY_SHORT GetTime=function() return NOW end ITEM_MOD_AGILITY_SHORT="Agilité" RESISTANCE0_NAME="Armure" EQ=nil
 local n=60 local function mk(place,class,sub,st) n=n+1 return item(n,place,class,sub,1,st) end
 local function wear(s,l) NOW=NOW+2 WORN.player[s]=l fire("PLAYER_EQUIPMENT_CHANGED",s,l==nil) end
 local a1,a2,a3=mk("INVTYPE_CHEST",4,2,{[A]=4,RESISTANCE0_NAME=10}),mk("INVTYPE_CHEST",4,2,{[A]=10,RESISTANCE0_NAME=6}),mk("INVTYPE_CHEST",4,2,{[A]=1})
 WORN.player={[5]=a1} fire("PLAYER_EQUIPMENT_CHANGED") flush()
 wear(5,a2) local K for _,f in ipairs(frames) do if rawget(f,"rows") and rawget(f,"waiting") and rawget(f,"host") then K=f end end assert(K and K.shown)
 local function live() local r={} for _,x in ipairs(K.rows) do if x.shown then r[#r+1]=x end end return r end local function pass(s) for i=1,s*10 do if K.shown then K.sc.OnUpdate(K,.1) end end end
 local r=live() assert(#r==1 and r[1].name.text:find("O62") and r[1].title.text:find("O61"),r[1].title.text) assert(r[1].gain.text:find("%+%d+ %%") and r[1].stats.text:find("+6|r Agilité",1,true) and r[1].stats.text:find("-4|r Armure",1,true),r[1].stats.text)
 pass(8) assert(not K.shown,"partie d'elle-même")
 wear(5,a3) assert(not K.shown,"moins bien : rien") wear(5,a2) assert(not K.shown,"remis après l'avoir retiré : rien")
 -- emplacement vide, puis cinq objets d'affilée : trois à la fois, les autres ensuite
 local L6={} for i,p in ipairs({"INVTYPE_HEAD","INVTYPE_LEGS","INVTYPE_FEET","INVTYPE_WAIST","INVTYPE_HAND"}) do L6[i]=mk(p,4,2,{[A]=i}) end
 for i,s in ipairs({1,7,8,6,10}) do wear(s,L6[i]) end r=live() assert(#r==3 and #K.waiting==2 and r[1].title.text:find("vide") and r[1].gain.text=="",#r) assert(r[1].name.text:find("O64") and r[3].name.text:find("O66")) pass(7) r=live() assert(#r==2 and #K.waiting==0 and r[2].name.text:find("O68")) pass(8) assert(not K.shown)
 -- place : le coin en haut à gauche, sous le portrait du joueur s'il y est ; une place choisie à la main ne bouge pas
 do local pf,db,at=PlayerFrame,PixelHubDB.positions.gearToast,nil PixelHubDB.positions.gearToast=nil K.SetPoint=function(_,p,_,_,x,y) at={p,x,y} end local H=UIParent:GetHeight()
 local P=new("Frame") PlayerFrame=P P.GetEffectiveScale=function() return UIParent:GetEffectiveScale() end P.GetLeft=function() return 5 end P.GetBottom=function() return H-100 end local see=false P.IsVisible=function() return see end
 local function go(a) at=nil wear(1,mk("INVTYPE_HEAD",4,2,{[A]=a})) assert(K.shown) pass(8) return at end
 local t=go(20) assert(t[1]=="TOPLEFT" and t[2]==20 and t[3]==-20) see=true t=go(30) assert(t[3]==-108,t[3]) P.GetBottom=function() return 60 end t=go(40) assert(t[3]==-20) PixelHubDB.positions.gearToast={"TOP","TOP",0,-50} assert(go(50)==nil)
 PixelHubDB.positions.gearToast,PlayerFrame,K.SetPoint=db,pf,nil end
 -- deux mains contre une main et sa main gauche, dans les deux ordres du jeu : même gain, les deux objets cités
 local m1,o1,big=mk("INVTYPE_WEAPON",2,7,{[A]=2}),mk("INVTYPE_HOLDABLE",4,0,{[A]=9}),nil local seen={} for turn=1,2 do big=mk("INVTYPE_2HWEAPON",2,10,{[A]=40}) WORN.player[16],WORN.player[17]=m1,o1 fire("PLAYER_EQUIPMENT_CHANGED") flush() NOW=NOW+2 WORN.player[16],WORN.player[17]=big,nil
  if turn==1 then fire("PLAYER_EQUIPMENT_CHANGED",16,false) fire("PLAYER_EQUIPMENT_CHANGED",17,true) else fire("PLAYER_EQUIPMENT_CHANGED",17,true) fire("PLAYER_EQUIPMENT_CHANGED",16,false) end r=live() assert(#r==1 and r[1].title.text:find("+",1,true),r[1] and r[1].title.text) seen[turn]=r[1].gain.text pass(8) end assert(seen[1]==seen[2],seen[1]..seen[2])
 -- bague : l'emplacement où elle est vraiment allée
 WORN.player[11],WORN.player[12]=mk("INVTYPE_FINGER",4,0,{[A]=1}),mk("INVTYPE_FINGER",4,0,{[A]=5}) fire("PLAYER_EQUIPMENT_CHANGED") flush() wear(12,mk("INVTYPE_FINGER",4,0,{[A]=10})) r=live() assert(r[1].gain.text:find("+100 %",1,true),r[1].gain.text) pass(8)
 -- option coupée, mode Édition, aperçu
 PixelHubDB.modules.gear.toast=false wear(5,mk("INVTYPE_CHEST",4,2,{[A]=99})) assert(not K.shown) PixelHubDB.modules.gear.toast=true
 NS.SetEnabled(NS.byKey.gear,false) wear(5,mk("INVTYPE_CHEST",4,2,{[A]=120})) assert(not K.shown) NS.SetEnabled(NS.byKey.gear,true)
 GetTime,WORN.player,ITEM_MOD_AGILITY_SHORT=gt,wp,ss fire("PLAYER_EQUIPMENT_CHANGED") flush() flush() end
-- spécialisation : talents, puis choix
assert(my(good).gain>0) SPENT={1,0,9} UnitClass=function(u) if u=="party1" then return "Guerrier","WARRIOR" end return "Druide","DRUID" end fire("TRAIT_CONFIG_UPDATED") flush() TIPLINK=ring3 TIPF(GameTooltip,{id=1}) assert(said:find("Restauration (soin), ton rôle",1,true),said) said=nil SPENT={0,8,1} fire("TRAIT_CONFIG_UPDATED") flush() TIPF(GameTooltip,{id=1}) assert(said:find("Farouche (dégâts), ton rôle/",1,true) and said:find("Farouche (tank)/",1,true) and said:find("Équilibre (dégâts)/",1,true) and said:find("Restauration (soin)/",1,true),said)
-- recette chez un maître : le sort mène à l'objet, par le jeu puis par nos données ; sort ordinaire, option coupée, emplacement vide
do local ts=C_TradeSkillUI C_TradeSkillUI=ts or {} local gs,uses,tr=C_TradeSkillUI.GetRecipeSchematic,PixelHubUses,ClassTrainerFrame local n8=item(90,"INVTYPE_FEET",4,2,1,{[A]=4,ITEM_MOD_STAMINA_SHORT=4,RESISTANCE0_NAME=53}) local worn=item(91,"INVTYPE_FEET",4,2,1,{[ST]=2,RESISTANCE0_NAME=20}) IT["item:90"]=IT[n8] IT[90]=IT[n8]
 local function hover(id) said=nil SPELLF(GameTooltip,{id=id}) return said end WORN.player[8]=nil fire("PLAYER_EQUIPMENT_CHANGED") flush()
 C_TradeSkillUI.GetRecipeSchematic=function(i) return {outputItemID=i==777 and 90 or nil} end PixelHubUses=nil ClassTrainerFrame=nil assert(hover(777):find("emplacement vide, +",1,true),said) assert(hover(778)==nil)
 WORN.player[8]=worn fire("PLAYER_EQUIPMENT_CHANGED") flush() assert(hover(777):find("Farouche (dégâts), ton rôle/|cff5ad973+",1,true) and not said:find("vide"),said) print("BOTTES",said) local cat,bear=said:match("Farouche %(dégâts%), ton rôle/|cff5ad973%+(%d+)"),said:match("Farouche %(tank%)/|cff5ad973%+(%d+)") assert(cat and bear and cat~=bear)

 -- pas fait pour le rôle : du moins en rouge, jamais de vert, même face à un objet très faible ou un emplacement vide
 for _,n in ipairs({"Équilibre (dégâts)","Restauration (soin)"}) do assert(said:find(n.."/|cffff6a50pas pour ce rôle, |r|cffff6a50-",1,true),n..said) end
 do local function row(n) return said:match(n:gsub("[()]","%%%0").."[^/]*/([^\n]*)") or "" end local function put(id,st) local l=item(id,"INVTYPE_FEET",4,2,1,st) IT[id]=IT[l] IT["item:"..id]=IT[l] C_TradeSkillUI.GetRecipeSchematic=function() return {outputItemID=id} end hover(id) end
  local I_="ITEM_MOD_INTELLECT_SHORT" put(92,{[I_]=8,ITEM_MOD_SPIRIT_SHORT=3}) print("INTEL",said) assert(row("Restauration (soin)"):find("+",1,true) and row("Équilibre (dégâts)"):find("+",1,true) and row("Farouche (dégâts)"):find("pas pour",1,true) and row("Farouche (tank)"):find("pas pour",1,true),said)
  put(93,{ITEM_MOD_STAMINA_SHORT=6}) assert(not said:find("pas pour"),"endurance seule : neutre "..said) put(94,{[A]=1,ITEM_MOD_STAMINA_SHORT=9}) assert(not said:find("pas pour"),"presque tout en endurance "..said)
  put(95,{ITEM_MOD_CRIT_RATING_SHORT=14}) assert(not row("Farouche (dégâts)"):find("pas pour"),said) put(96,{RESISTANCE0_NAME=80}) assert(not said:find("pas pour"),said)
  WORN.player[8]=nil fire("PLAYER_EQUIPMENT_CHANGED") flush() put(92,{[I_]=8}) local r=NS.GearJudge("item:92") assert(row("Farouche (dégâts)"):find("|cffff6a50-",1,true),said) WORN.player[8]=worn fire("PLAYER_EQUIPMENT_CHANGED") flush()
  C_TradeSkillUI.GetRecipeSchematic=function(i) return {outputItemID=i==777 and 90 or nil} end end
 PixelHubDB.modules.gear.roles=false hover(777) assert(said:find("ton rôle") and not said:find("(tank)",1,true)) PixelHubDB.modules.gear.roles=true PixelHubDB.modules.gear.tip=false assert(hover(777)==nil) PixelHubDB.modules.gear.tip=true
 C_TradeSkillUI.GetRecipeSchematic=function() error("sans réponse") end PixelHubUses={recipes={[165]="779/90/1/40/80/50/2318*24"}} assert(hover(779):find("ton rôle") and hover(780)==nil) WORN.player[8]="item:90" fire("PLAYER_EQUIPMENT_CHANGED") flush() assert(hover(779)==nil,"déjà portée")
 WORN.player[8]=nil C_TradeSkillUI.GetRecipeSchematic,PixelHubUses,ClassTrainerFrame=gs,uses,tr C_TradeSkillUI=ts end
do local n=0 for k in pairs(NS.GearWeights) do if k=="DRUID/bear" then n=1 end end assert(n==1) end SPENT={0,0,0} UnitClass=function(u) if u=="party1" then return "Guerrier","WARRIOR" end return "Chasseur","HUNTER" end fire("TRAIT_CONFIG_UPDATED") flush()
-- son en mettant mieux, pas en mettant moins bien, en retirant, ni en rangeant la canne
do local gt=GetTime local NOW=20000 GetTime=function() return NOW end local U="UI_ITEM_UPGRADE_UI_ITEM_UPGRADED" local function put(s,l) NOW=NOW+5 SND={} WORN.player[s]=l fire("PLAYER_EQUIPMENT_CHANGED",s,l==nil) local r=SND[U] flush() return r or false end
assert(put(5,good)) assert(not put(5,old)) assert(not put(5,nil)) assert(put(5,old)) assert(put(11,ring3)) assert(not put(12,ring1),"5 -> 1") assert(put(12,ring2)) assert(not put(16,rod)) assert(not put(16,one)) assert(put(16,two)) assert(not put(16,one)) put(11,ring1)
PixelHubDB.tunes.gear="none" assert(not put(5,good)) put(5,old) PixelHubDB.tunes.gear="legend" SND={} NOW=NOW+5 WORN.player[5]=good fire("PLAYER_EQUIPMENT_CHANGED",5,false) flush() assert(SND.UI_LEGENDARY_LOOT_TOAST) PixelHubDB.tunes.gear=nil put(5,old) GetTime=gt end
-- groupe : inspection et panneau Butin
PARTY={party1=1} GetNumGroupMembers=function() return 1 end UnitNameUnmodified=function(u) if u=="party1" then return "Bob","Dur" end return "Arthus","Pixeltest" end WORN.party1={[5]=bad} local gt=GetTime local NOW=9000 GetTime=function() return NOW end
for _,t in ipairs(ALLT) do t() end assert(INSP=="party1") fire("INSPECT_READY","g") flush() assert(INSP==nil) assert(L(good,"Bob Dur"):find("%-")) assert(L(good,"Inconnu")==nil) INSP=nil NOW=NOW+60 for _,t in ipairs(ALLT) do t() end assert(INSP==nil,"encore frais") NOW=NOW+700 combat=true for _,t in ipairs(ALLT) do t() end assert(INSP==nil) combat=false for _,t in ipairs(ALLT) do t() end assert(INSP=="party1") WORN.party1={} fire("INSPECT_READY","g") flush() assert(L(good,"Bob Dur"),"une réponse vide n'efface rien")
do local g1,g2=GetLootRollItemInfo,GetLootRollItemLink GetLootRollItemInfo=function() return 1,"O2",1,2 end GetLootRollItemLink=function() return good end fire("START_LOOT_ROLL",77,60000) local P for _,f in ipairs(frames) do if f.cards then P=f end end assert(P.cards[1].sub.text:find("Pour toi : ") and P.cards[1].sub.text:find("%+"),P.cards[1].sub.text)
fire("CHAT_MSG_LOOT",LOOT_ROLL_NEED:format(1,"Bob Dur",good)) assert(P.cards[1].lines[1].gain.text:find("%-"),"intérêt de Bob") print("JET",P.cards[1].sub.text,P.cards[1].lines[1].name.text,P.cards[1].lines[1].gain.text) fire("CHAT_MSG_LOOT",LOOT_ROLL_NEED_SELF:format(1,good)) assert(not P.cards[1].sub.text:find("Pour toi")) NOW=NOW+999 P.sc.OnUpdate(P,1) GetLootRollItemInfo,GetLootRollItemLink=g1,g2 end
-- mes prochains objets
do local save={} for _,k in ipairs({"GetItemInfoInstant","GetItemInfo","GetItemStats","RequestLoadItemDataByID"}) do save[k]=C_Item[k] end local qd,pw,tw,gt=C_QuestLog.IsQuestFlaggedCompleted,NS.PlayerWorld,NS.ToWorld,NS.GuideTo local DONE,MONEY={},GetMoney
local function I(l) return tonumber(l) or tonumber(tostring(l):match("item:(%d+)")) end
local X={[901]={"INVTYPE_CHEST",4,2,6},[902]={"INVTYPE_CHEST",4,2,9},[903]={"INVTYPE_CHEST",4,3,50},[904]={"INVTYPE_FEET",4,2,4},[905]={"INVTYPE_CHEST",4,2,7},[906]={"INVTYPE_CHEST",4,2,8},[907]={"INVTYPE_CLOAK",4,1,3},[908]={"INVTYPE_CHEST",4,2,1}} local LOADED={}
C_Item.GetItemInfoInstant=function(l) local id=I(l) local x=X[id] if x then return id,"","",x[1],1,x[2],x[3] end return save.GetItemInfoInstant(l) end C_Item.GetItemInfo=function(l) local id=I(l) if X[id] then if not LOADED[id] then return end return "O"..id,"item:"..id,2,X[id][6] or 5,X[id][5] or 5 end return save.GetItemInfo(l) end C_Item.GetItemStats=function(l) local id=I(l) if X[id] then return LOADED[id] and {[A]=X[id][4]} or nil end return save.GetItemStats(l) end C_Item.RequestLoadItemDataByID=function(id) ASKS=(ASKS or 0)+1 if id~=906 then LOADED[id]=true end end
if PixelHubUpgradesFrame then PixelHubUpgradesFrame:Hide() end SlashCmdList.PIXELHUB("objets") local F=PixelHubUpgradesFrame assert(F.shown and PixelHubGear and PixelHubGear.build) local n=0 for _ in pairs(PixelHubGear.items) do n=n+1 end assert(n>10000,n) for i=1,40 do F.sc.OnUpdate(F,1) end F:Hide()
local real=PixelHubGear PixelHubGear={build="t",instances={[36]="1436;0.38;0.77"},items={[901]="0;8;2;0|Q:9001,9002,9003",[902]="8;12;2;0|V500:71,72|D:73=250",[903]="5;8;2;0|V1:71",[904]="5;10;2;2|V1:71",[905]="8;12;2;0|B:36=172=Edwin=12",[906]="8;12;2;0|V1:71",[907]="60;60;2;0|V1:71",[908]="5;5;2;0|V1:71"},
npcs={c71="Bob;5;5;0;H|1:100,100",c72="Alli;5;5;0;A|1:110,110",c73="Loup;9;10;1;|1:200,200,210,210",c74="Donneur;5;5;0;H|1:300,300",o75="Coffre;0;0;0;|2:1,1"},quests={[9001]="Vieille;5;3;A;0;;c74;",[9003]="Trop dure;27;5;H;0;;c74;",[9002]="La bonne;6;4;H;0;8999;c74;"}}
C_QuestLog.IsQuestFlaggedCompleted=function(q) return DONE[q] or false end NS.PlayerWorld=function() return 0,0,0 end NS.ToWorld=function(m,x,y) return m==1436 and 1 or 0,x*1000,y*1000 end local WENT NS.GuideTo=function(t,c,x) WENT=t..c.."/"..math.floor(x+.5) end GetMoney=function() return 100 end
local wp=WORN.player[5] WORN.player[5]=item(41,"INVTYPE_CHEST",4,2,1,{[A]=2}) fire("PLAYER_EQUIPMENT_CHANGED") flush() ASKS=0 SlashCmdList.PIXELHUB("objets") for i=1,60 do F.sc.OnUpdate(F,1) end
local function rows() local r={} for _,x in ipairs(F.rows) do if x.shown then r[#r+1]=x.entry.id end end return table.concat(r,",") end assert(rows()=="902,901,905",rows()) F.kinds.Q.sc.OnClick(F.kinds.Q) assert(rows()=="901") F.kinds[""].sc.OnClick(F.kinds[""]) assert(ASKS>=12,"l'objet qui ne vient jamais est abandonné") assert(F.sub.text:find("3 améliorations"),F.sub.text)
local function from(id) for _,x in ipairs(F.rows) do if x.shown and x.entry.id==id then return x.from.text,x end end return "absent" end assert(from(902):find("Créature : Loup %(niv. 10 élite%), 25 %%") and from(902):find("%+1"),from(902)) assert(from(905):find("Donjon : ") and from(905):find("Edwin, 17 %%"),from(905)) assert(from(901):find("Quête : ") and from(901):find("suite de quêtes") and not from(901):find("%(%+"),from(901))
local function go(id) local _,x=from(id) x.sc.OnClick(x) end go(902) assert(WENT=="Loup0/200",WENT) go(905) assert(WENT:find("1/380"),WENT) go(901) assert(WENT=="Donneur0/300",WENT) F.rows[1].sc.OnEnter(F.rows[1])
GetMoney=function() return 900 end DONE[8999]=true fire("QUEST_TURNED_IN",1,0,0) flush() for i=1,60 do F.sc.OnUpdate(F,1) end assert(from(902):find("Marchand : Bob, 500c") and not from(902):find("trop cher"),from(902)) assert(not from(901):find("suite de")) assert(rows()=="902,901,905",rows()) DONE[9002]=true fire("PLAYER_LEVEL_UP",13) flush() for i=1,60 do F.sc.OnUpdate(F,1) end assert(rows()=="902,905",rows())
F.kinds.D.sc.OnClick(F.kinds.D) assert(rows()=="902" and from(902):find("Créature")) F.kinds.B.sc.OnClick(F.kinds.B) assert(rows()=="905") F.kinds.F.sc.OnClick(F.kinds.F) assert(rows()=="" and F.scene.shown) F.kinds[""].sc.OnClick(F.kinds[""]) assert(rows()=="902,905") F.slots[1].sc.OnClick(F.slots[1]) assert(rows()=="") F.slots[5].sc.OnClick(F.slots[5]) assert(rows()=="902,905") F.slots[0].sc.OnClick(F.slots[0]) F.levels[5].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end
-- à l'hôtel des ventes
local _,mk=NS.Market.Items() local was=mk.scan mk.scan=time() local P=NS.Market.Price NS.Market.Price=function(id) if id==905 then return 50,time(),1 end end F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end assert(from(905):find("Hôtel des ventes : 50c"),from(905))
-- un scan plus récent ne l'a pas revu : il disparaît, sans rouvrir la fenêtre
mk.scan=time()+60 NS.Market.Changed() flush() for i=1,60 do F.sc.OnUpdate(F,1) end assert(not from(905):find("Hôtel des ventes"),from(905)) mk.scan=time() NS.Market.Changed() flush() for i=1,60 do F.sc.OnUpdate(F,1) end assert(from(905):find("Hôtel des ventes"),from(905))
-- un clic lance la recherche, trié sur « Pour toi » ; une seule variante : ouverte d'office
do local A=PixelHubAuctionFrame local B0,op=BROWSE,NS.Market.open NS.Market.open=true AHLOG={} go(905) flush() flush() assert(A.shown and A.search:GetText()=="O905" and A.goto==905) local seen for _,l in ipairs(AHLOG) do if l[1]=="browse" and l[2]=="O905" then seen=true end end assert(seen)
BROWSE={{itemKey=C_AuctionHouse.MakeItemKey(905),minPrice=50,totalQuantity=1},{itemKey=C_AuctionHouse.MakeItemKey(902),minPrice=60,totalQuantity=1}} AHLOG={} fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") flush() flush() assert(A.goto==nil) local hit for _,l in ipairs(AHLOG) do if l[1]=="search" and l[2]==905 then hit=true end end assert(hit,"annonce ouverte")
NS.Market.open=op BROWSE=B0 A.search:SetText("") A.back.sc.OnClick(A.back) A:Hide() end
mk.scan=was NS.Market.Price=P
-- quête en cours et proche avant un gros gain au loin ; une seule récompense par quête et par emplacement
PixelHubGear.items={[901]="0;8;2;0|Q:9005",[902]="0;8;2;0|Q:9005",[909]="0;8;2;0|Q:9006"} X[909]={"INVTYPE_CHEST",4,2,45} PixelHubGear.npcs.c76="Lointain;5;5;0;H|1436:300,300" PixelHubGear.quests[9005]="Ici;6;4;H;0;;c74;" PixelHubGear.quests[9006]="Ailleurs;6;4;H;0;;c76;" local onq=C_QuestLog.IsOnQuest C_QuestLog.IsOnQuest=function(q) return q==9005 end
F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end assert(rows()=="902,909",rows()) assert(from(902):find("en cours") and from(909):find("loin d'ici"),from(909))
-- fiche vide dans les données : le jeu a le dernier mot ; donjon sans niveau : celui de son butin
X[910]={"INVTYPE_CHEST",4,2,60,60,70} X[911]={"INVTYPE_CHEST",4,2,61} X[912]={"INVTYPE_CHEST",4,2,62} PixelHubGear.items={[902]="0;8;2;0|Q:9005",[910]="0;0;0;0|Q:9005",[911]="0;8;2;0|B:77=500=Vieux=0",[912]="0;8;2;0|B:78=500=Jeune=0",[913]="60;70;4;0|B:77=1=Vieux=0",[914]="5;10;2;0|B:78=1=Jeune=0"} PixelHubGear={build="t2",items=PixelHubGear.items,npcs=PixelHubGear.npcs,quests=PixelHubGear.quests,instances={[77]="1436;0.1;0.1",[78]="1436;0.1;0.1"}}
F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end assert(rows()=="912,902" or rows()=="902,912",rows())
-- réputation exigée, raid, lieu inconnu
local rp,lb=C_Reputation,FACTION_STANDING_LABEL6 local REACT=4 C_Reputation={GetFactionDataByID=function(f) assert(f==576) return {name="Grumegueules",reaction=REACT} end} FACTION_STANDING_LABEL6="Honoré"
X[915]={"INVTYPE_CHEST",4,2,63} X[916]={"INVTYPE_CHEST",4,2,64} X[917]={"INVTYPE_CHEST",4,2,65}
PixelHubGear={build="t3",items={[915]="0;8;2;0|V1:71|R:576=6",[916]="0;8;2;0|B:79=500=Gros=9",[917]="0;8;2;0|Q:9007"},npcs={c71="Bob;5;5;0;H|1:100,100",c77="Perdu;5;5;0;H"},quests={[9007]="Où;6;4;H;0;;c77;"},instances={[79]="0;0;0;r"}}
F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end assert(rows()=="917,916,915",rows()) assert(from(915):find("Honoré : Grumegueules"),from(915)) assert(from(916):find("Raid : ") and from(916):find("lieu inconnu"),from(916)) assert(from(917):find("lieu inconnu"),from(917)) WENT=nil go(916) go(917) assert(not WENT) go(915) assert(WENT)
REACT=6 F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end assert(rows()=="915,917,916" and not from(915):find("Honoré"),rows()) C_Reputation,FACTION_STANDING_LABEL6=rp,lb C_QuestLog.IsOnQuest=onq
-- des prix arrivent pendant qu'on lit la suite de la liste : on garde sa place
do local t={} for i=1,25 do X[950+i]={"INVTYPE_CHEST",4,2,20+i} t[950+i]="0;8;2;0|Q:9005" end PixelHubGear={build="t4",items=t,npcs={c74="Donneur;5;5;0;H|1:300,300"},quests={},instances={}} for i=1,25 do PixelHubGear.quests[9100+i]="Q"..i..";6;4;H;0;;c74;" t[950+i]="0;8;2;0|Q:"..(9100+i) end F.levels[0].sc.OnClick() for i=1,60 do F.sc.OnUpdate(F,1) end F.slots[5].sc.OnClick(F.slots[5]) assert(F.rows[10].shown) for i=1,3 do F.sc.OnMouseWheel(F,-1) end local first=rows() NS.Market.Changed() flush() for i=1,60 do F.sc.OnUpdate(F,1) end assert(rows()==first,"place perdue : "..first.." / "..rows()) F.slots[0].sc.OnClick(F.slots[0]) end
F:Hide() PixelHubGear=real WORN.player[5]=wp for k,v in pairs(save) do C_Item[k]=v end C_Item.RequestLoadItemDataByID=save.RequestLoadItemDataByID C_QuestLog.IsQuestFlaggedCompleted,NS.PlayerWorld,NS.ToWorld,NS.GuideTo,GetMoney=qd,pw,tw,gt,MONEY fire("PLAYER_EQUIPMENT_CHANGED") flush() end
-- page de réglage et arrêt
NS.ShowModule("gear") local function press(t) for _,f in ipairs(frames) do if f.text==t and f.parent and rawget(f.parent,"Label") then f.parent.sc.OnClick(f.parent) return end end error("bouton "..t) end press("Survie") assert(PixelHubDB.gear["Arthus Pixeltest"]==3) TIPLINK=ring3 TIPF(GameTooltip,{id=1}) assert(said:find("Survie")) press("Automatique") assert(PixelHubDB.gear["Arthus Pixeltest"]==nil) flush() TIPLINK=nil
NS.SetEnabled(NS.byKey.gear,false) for i,b in ipairs(CCB.btn) do for _,f in ipairs(frames) do if f.parent==b then assert(not f.shown) end end end assert(L(good,nil,true)==nil) NS.SetEnabled(NS.byKey.gear,true) flush()
C_Item.GetItemInfo,C_Item.GetItemInfoInstant,C_Container.GetContainerItemInfo,C_Container.GetContainerNumSlots,UnitNameUnmodified,GetTime,GameTooltip.AddDoubleLine=gi,gii,ci,ns_,ic,gt,TK CCB.shown=false WORN,PARTY=nil,nil GetNumGroupMembers=function() return 0 end UnitClass=function() return 'Chasseur','HUNTER' end end
-- page des sons
SND={} fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION",2,"x",1) assert(not SND.LOOT_WINDOW_COIN_SOUND) fire("AUCTION_HOUSE_SHOW_FORMATTED_NOTIFICATION",4,"x",1) assert(SND.LOOT_WINDOW_COIN_SOUND)
do local function press(t) for _,f in ipairs(frames) do if f.text==t and f.parent and rawget(f.parent,"Label") and f.parent.parent and f.parent.parent.tunes then f.parent.sc.OnClick(f.parent) return end end error("bouton "..t) end
NS.ShowSounds("loot") local N for _,f in ipairs(frames) do if rawget(f,"tunes") then N=f end end assert(PixelHubFrame.shown and N.shown and N.moment=="loot") local P=PlaySound local last PlaySound=function(i) last=i P(i) end
for _,t in ipairs(NS.TUNES) do last=nil press(t[2]) assert(PixelHubDB.tunes.loot==t[1] and (last~=nil)==(t[3]~=nil),t[2]) end press("Légendaire") assert(N.moments.loot.sub.text=="Légendaire") press("Mettre ce son partout") for _,m in ipairs(NS.MOMENTS) do assert(PixelHubDB.tunes[m.key]=="legend") end N.moments.arrive.sc.OnClick(N.moments.arrive) press("Quête finie") assert(PixelHubDB.tunes.arrive=="quest" and PixelHubDB.tunes.go=="legend") press("Remettre les sons d'origine") assert(next(PixelHubDB.tunes)==nil and NS.TuneOf("arrive")[1]=="world") PixelHubDB.tunes.go="disparu" assert(NS.TuneOf("go")[1]=="ping") PixelHubDB.tunes.go=nil PlaySound=P
NS.ShowModule("gear") assert(not N.shown) NS.ShowModule("path") PixelHubFrame:Hide() end
-- bilan
for _,n in ipairs({"AuctionHouseFrame","ProfessionsFrame","ClassTrainerFrame","InspectFrame","GossipFrame","QuestFrame"}) do if type(_G[n])=="table" and rawget(_G[n],"TitleContainer")==nil then _G[n].TitleContainer=false end end
do local R=NS.Report local W=GetMoney flush() assert(NS.Active("report")) for _,t in ipairs(T or {}) do end
assert(R.Number("--")==0 and R.Number("493 (Kalimdor)")==493 and R.Number("1 234")==1234 and R.Number("1\194\1602 34")==1234 and R.Number(secret)==nil and R.Number("")==nil)
assert(R.Number("1 234|TInterface\\MoneyFrame\\UI-GoldIcon:0|t 27|TInterface\\MoneyFrame\\UI-SilverIcon:0|t 5|TInterface\\MoneyFrame\\UI-CopperIcon:0|t",true)==12342705)
assert(R.Number("7|A:coin-silver:0|a",true)==700)
PixelHubDB.report=nil for k in pairs(PixelHubDB) do end
-- compteurs et progrès
local TM=time NOW=864000 time=function() return NOW end STAT[107]="100" STAT[98]="10"
R.Store() local c=R.Mine() c.values={} c.marks={} c.gold={} c.life={} c.best={} c.seen=nil local store=R.Store() store.chars={["Player-1-A"]=c} store.runs={} PixelHubDB.report=store
R.Capture() assert(c.values.kills==100 and R.Gain(c,"kills",0)==0) STAT[107]="130" R.Capture() assert(R.Gain(c,"kills",0)==30 and #c.marks==1) NOW=NOW+86400 STAT[107]="150" R.Capture() assert(R.Gain(c,"kills",0)==0 and R.Gain(c,"kills",6)==50,R.Gain(c,"kills",6)) STAT[107]=secret R.Capture() assert(c.values.kills==150) STAT[107]="150"
-- or
local M=1000 local gt=GetTime local clock=5000 GetTime=function() return clock end GetMoney=function() return M end local function pay(d) M=M+d fire("PLAYER_MONEY") end
fire("PLAYER_ENTERING_WORLD") local g=function() return R.Gold(c,0) end
pay(30) assert(g().plus.loot==30) fire("QUEST_TURNED_IN",1,0,30) assert(g().plus.loot==0 and g().plus.quest==30) clock=clock+9 fire("QUEST_TURNED_IN",1,0,40) pay(45) assert(g().plus.quest==70 and g().plus.loot==5)
clock=clock+9 fire("MERCHANT_CLOSED") clock=clock+9 fire("TAXIMAP_OPENED") fire("TAXIMAP_CLOSED") pay(-20) assert(g().minus.fly==20) clock=clock+9 pay(-3) assert(g().minus.other==3)
local sh=shift shift=true fire("MERCHANT_SHOW") shift=sh pay(12) pay(-7) RepairAllItems() pay(-100) assert(g().plus.sell==12 and g().minus.buy==7 and g().minus.repair==100,g().minus.repair) RepairAllItems() pay(-60) assert(g().minus.repair==200 and g().plus.sell==52) fire("MERCHANT_CLOSED") clock=clock+9
fire("MAIL_SHOW") INVOICE="seller" local B=BOX BOX={{m=80,c=0,it={}}} local w=WALLET TakeInboxMoney(1) BOX=B WALLET=w INVOICE=nil
fire("MAIL_CLOSED") clock=clock+9
assert(g().gained-g().spent==M-1000,g().gained-g().spent)
-- combats : hors donjon, puis donjon
DM[0]={[0]={SRC("Arthus","HUNTER",500,true),SRC("Brak","WARRIOR",300)}} DM[1]=DM[0] assert(R.Pump()) assert(c.life.damage==500 and c.best.damage==50 and #store.runs==0) assert(R.Pump() and c.life.damage==500)
INST="Mortemines" STAT[63570]="0" fire("PLAYER_ENTERING_WORLD") flush() fire("DAMAGE_METER_RESET")
DM[0]={[0]={SRC("Arthus","HUNTER",200,true),SRC("Brak","WARRIOR",900)},[9]={SRC("Brak","WARRIOR",0),SRC("Brak","WARRIOR",0)},[2]={SRC("Sel","PRIEST",400)}} fire("PLAYER_REGEN_ENABLED") combat=true flush() assert(c.life.damage==500) combat=false fire("PLAYER_REGEN_ENABLED") flush()
local run=store.runs[#store.runs] assert(run.place=="Mortemines" and run.players.Brak.damage==900 and run.players.Brak.dead==2 and c.life.damage==700 and R.People(run)==3 and run.time==60,run.time)
DM[0][0][1]=SRC("Arthus","HUNTER",250,true) DM[0][0][2]=SRC("x","WARRIOR",950) DM[0][0][2].name=secret assert(not R.Pump()) DM[0][0][2]=SRC("Brak","WARRIOR",950) assert(R.Pump() and run.players.Arthus.damage==250 and run.players.Brak.damage==950)
C_AddOns.IsAddOnLoaded=function(n) return n~="Podium" end local P,played=PlaySound PlaySound=function(i) played=i return P(i) end fire("ENCOUNTER_END",1,"Edwin",1,5,1) STAT[63570]="1" flush() flush() assert(run.done and run.bosses==1 and run.shown and PixelHubPodiumFrame.shown) local PS for _,x in ipairs(frames) do if x.sc.OnUpdate and x.parent and x.parent.parent==PixelHubPodiumFrame then PS=x end end PS.sc.OnUpdate(PS,1) assert(not played) for i=1,200 do PS.sc.OnUpdate(PS,.1) end assert(played) do local asked=0 local n0=0 local meta=getmetatable(PS) local old=meta.SetCreature meta.SetCreature=function(m,id) assert(id) asked=asked+1 end local C0=NS.Alliance SlashCmdList.PIXELHUB("bilan test") assert(asked==4,asked) flush() assert(asked==8,asked) for _,x in ipairs(frames) do if x.ty=="PlayerModel" and x.sc.OnAnimFinished then x.sc.OnModelLoaded(x) end end flush() flush() assert(asked==8,asked) meta.SetCreature=old end for _,x in ipairs(frames) do if x.ty=="PlayerModel" and x.sc.OnAnimFinished then x.sc.OnModelLoaded(x) for i=1,5 do x.sc.OnAnimFinished(x) end end end
DM[0][0][2]=SRC("Brak","WARRIOR",990) R.Pump() assert(#store.runs==1 and run.players.Brak.damage==990) INST=nil fire("PLAYER_ENTERING_WORLD") flush() INST="Mortemines" fire("PLAYER_ENTERING_WORLD") flush() assert(#store.runs==2) assert(R.Order(run,"damage")[1].name=="Brak") INST=nil PlaySound=P
-- fenêtre : toutes les pages
SlashCmdList.PIXELHUB("bilan") assert(PixelHubReportFrame.shown) for _,w in ipairs({"or","combats","donjons","héros"}) do SlashCmdList.PIXELHUB("bilan "..w) assert(PixelHubReportFrame.shown) end SlashCmdList.PIXELHUB("bilan or")
local function hit(n) for _,f in ipairs(frames) do if f.ty=="Button" and f.sc.OnClick then for _,x in ipairs(frames) do if x.parent==f and x.text==n then return f.sc.OnClick(f,"LeftButton") end end end end error(n) end
hit("30 jours") SlashCmdList.PIXELHUB("bilan combats") combat=true R.Changed() combat=false hit("Depuis la remise à zéro") SlashCmdList.PIXELHUB("bilan donjons") hit("Boss de fin") hit("Mes passages") SlashCmdList.PIXELHUB("bilan test") C_CVar.SetCVar("damageMeterEnabled","0") SlashCmdList.PIXELHUB("bilan combats") C_CVar.SetCVar("damageMeterEnabled","1") 
-- champs de bataille : compteurs du jeu, puis parties notées une à une
do local GI,CT=GetInstanceInfo,C_PvP local WIN,OVER,INFO,ASK=nil,false,nil,0 local function go(map) GetInstanceInfo=map and function() return "Goulet","pvp",1,"",10,0,false,map end or GI OVER=false INFO=nil WIN=nil fire("PLAYER_ENTERING_WORLD") end
C_PvP=setmetatable({IsMatchComplete=function() return OVER end,GetActiveMatchWinner=function() return WIN end,GetActiveMatchDuration=function() return 0 end,GetScoreInfoByPlayerGuid=function(g) assert(g=="Player-1-A") return INFO end},{__index=CT}) GetBattlefieldArenaFaction=function() return 0 end RequestBattlefieldScoreData=function() ASK=ASK+1 end
C_MajorFactions={GetMajorFactionProgressionInfo=function(id) assert(id==2800) return {renownLevel=3} end} PVP_RANK_7_0="Sergent"
STAT[52]="10" STAT[105]="6" STAT[839]="12" STAT[840]="7" STAT[395]="4" R.Capture() assert(c.values.played489==10 and c.values.won489==6 and c.values.goal395==4 and c.rank==3)
local M=store.matches or R.Store().matches assert(#M==0) local score={killingBlows=5,honorableKills=20,deaths=2,damageDone=9000,healingDone=100,honorGained=250,stats={{name="Drapeaux",pvpStatValue=2},{name="Autre",pvpStatValue=0}}}
-- victoire : scores cachés au début, puis lisibles ; un rechargement ne compte pas deux fois
go(489) assert(c.match and #M==0) fire("PLAYER_ENTERING_WORLD") assert(#M==0) OVER=true INFO=secret fire("PVP_MATCH_COMPLETE",0,700) assert(#M==0 and ASK==1) INFO=score flush() assert(#M==1 and M[1].result=="won" and M[1].time==700 and M[1].blows==5 and #M[1].goals==1 and M[1].honor==250) fire("PLAYER_ENTERING_WORLD") flush() assert(#M==1) go() flush() assert(#M==1 and not c.match)
-- défaite, scores jamais lisibles
go(529) OVER=true fire("PVP_MATCH_COMPLETE",1,600) for i=1,9 do flush() end assert(#M==2 and M[2].result=="lost" and not M[2].blows) go()
-- sorti avant l'arrivée des scores : le résultat reste ; abandon ; nul ; arrivé après la fin ; résultat illisible
go(489) OVER=true fire("PVP_MATCH_COMPLETE",0,500) go() assert(#M==3 and M[3].result=="won" and M[3].time==500) flush() assert(#M==3)
go(30) go() assert(#M==4 and M[4].result=="left") go(30) OVER=true INFO=score fire("PVP_MATCH_COMPLETE",255,900) assert(#M==5 and M[5].result=="draw") go()
GetInstanceInfo=function() return "Goulet","pvp",1,"",10,0,false,489 end OVER=true WIN=1 fire("PLAYER_ENTERING_WORLD") assert(#M==5 and not c.match) go() go(30) OVER=true WIN=nil fire("PVP_MATCH_COMPLETE",secret,900) for i=1,9 do flush() end go() assert(#M==5)
local s=R.Sum(M) assert(s.won==2 and s.lost==1 and s.left==1 and s.draw==1 and s.total==5 and s.rate==2/3 and s.scored==2 and s.top.damage==9000 and s.streak==1 and s.best==1,s.streak)
local function has(t) for _,f in ipairs(frames) do if f.text==t then return true end end return false end local function last(n) local r for _,f in ipairs(frames) do if f.ty=="Button" and f.sc.OnClick then for _,x in ipairs(frames) do if x.parent==f and x.text==n then r=f end end end end r.sc.OnClick(r,"LeftButton") end
SlashCmdList.PIXELHUB("jcj") assert(PixelHubReportFrame.shown and has("60 %") and has("58 %")) hit("Mes parties") assert(has("67 %") and has("Quittée")) hit("Arathi") assert(has("0 %")) hit("Sombrelance") assert(has("Aucune partie avec ce filtre.")) hit("7 jours") hit("Tout") last("Voir un exemple") assert(has("Fermer l'exemple")) hit("Par champ de bataille") hit("Mes parties") hit("Fermer l'exemple") hit("Tous") hit("Tous mes personnages") hit("Ce personnage") hit("Par champ de bataille") assert(#M==5)
C_PvP=CT GetInstanceInfo=GI end
-- un autre joueur
local ue=UnitExists UnitExists=function() return true end CMPS[107]="77" SlashCmdList.PIXELHUB("bilan cible") assert(ASKED=="target") fire("INSPECT_ACHIEVEMENT_READY","autre") assert(ASKED) fire("INSPECT_ACHIEVEMENT_READY","Player-1-B") assert(not ASKED and store.chars["Player-1-B"].values.kills==77 and not store.chars["Player-1-B"].own) hit("Revenir à moi") UnitExists=ue flush()
SlashCmdList.PIXELHUB("bilan héros") hit("Joueurs regardés")
-- retirer un personnage supprimé du jeu : deux clics, jamais celui qu'on joue
hit("Mes personnages") store.chars["Player-1-Old"]={name="Ancien",class="MAGE",level=60,own=true,money=5,values={}} R.Changed()
do local function row(g) for _,f in ipairs(frames) do if f.drop and f.guid==g and f.shown~=false then return f end end end
local r=row("Player-1-Old") assert(r and r.drop.shown~=false) assert(row("Player-1-A").drop.shown==false)
r.drop.sc.OnClick(r.drop,"LeftButton") assert(store.chars["Player-1-Old"]) flush() r.drop.sc.OnClick(r.drop,"LeftButton") assert(store.chars["Player-1-Old"],"la confirmation expire") r.drop.sc.OnClick(r.drop,"LeftButton") assert(not store.chars["Player-1-Old"])
r=row("Player-1-A") r.sc.OnClick(r,"RightButton") r.sc.OnClick(r,"RightButton") assert(store.chars["Player-1-A"]==c) flush() end
PixelHubReportFrame:Hide() PixelHubPodiumFrame:Hide() store.imported=nil ForeverIRSDB={characters={["Player-1-Z"]={snapshots={{name="Lok",classFile="HUNTER",level=13,own=true,at=5,values={kills={number=487}}}}},["Player-1-A"]={snapshots={{values={kills={number=1}}}}}}} R.Start() assert(store.chars["Player-1-Z"].values.kills==487 and c.values.kills==150) flush()
time=TM GetTime=gt GetMoney=W end
-- diagnostic
function clockadd() end VoiceOver={DM={Slow=function(self,a) VoiceOver.Leaf() return a,nil,3 end},Leaf=function() end,_G=_G} OLD=VoiceOver.DM.Slow SlashCmdList.PIXELHUB("rec") assert(VoiceOver.DM.Slow~=OLD) local r1,r2,r3=VoiceOver.DM:Slow(7) assert(r1==7 and r2==nil and r3==3) local rec for _,f in ipairs(frames) do if f.sc.OnUpdate and f.shown and not f.name and f.parent==nil then rec=rec or f end end
rec.sc.OnUpdate(rec,.01) fire("GOSSIP_SHOW") for i=1,1300 do if not rec.shown then break end spike=(i==301) and 400 or 1 rec.sc.OnUpdate(rec,i==300 and 0.45 or 1/60) end
assert(not rec.shown) local ok for _,f in ipairs(frames) do if type(f.text)=="string" and f.text:find("en cause") then ok=f.text end end print(ok) assert(ok) local L=PixelHubDB.lastRecording print("REC",L.worst,L.addons[1],L.spikes[1],L.marks[1]) print(L.functions[1],L.functions[2]) assert(VoiceOver.DM.Slow==OLD and #L.functions==2) assert(L.worst:find("dont 400") and #L.spikes==1 and L.marks[1]:find("dialogue ouvert"))
-- /ph conso
UpdateAddOnMemoryUsage=function() end GetAddOnMemoryUsage=function(n) return n=="PixelHub" and 3000 or 500 end GetFramerate=GetFramerate or function() return 100 end SlashCmdList.PIXELHUB("conso") assert(PixelHubDB.usage and PixelHubDB.usage.version==NS.version and PixelHubDB.usage.average:find("ms"),"conso")
do local PANEL_THEME=NS.db.theme assert(#PIECES>=8) NS.SetTheme("faction") for _,t in ipairs(PIECES) do assert(t.grey and t.rgb and t.rgb[1]>.95 and t.rgb[3]<.4) end NS.SetTheme("blue") assert(PIECES[1].rgb[3]>.95 and PIECES[1].rgb[1]<.6) NS.SetTheme("faction") NS.SetTheme(PANEL_THEME or "faction") end
SlashCmdList.PIXELHUB("reset")
''')
# conflits + réglages conservés
lua.execute('ADDONS[#ADDONS+1]={"MBB","|cff00ff00MinimapButtonButton|r"} ADDONS[#ADDONS+1]={"FMove","Forever Move"} ADDONS[#ADDONS+1]={"NeededThings","Needed Things"}  for i=#frames,1,-1 do if frames[i].sc.OnEvent then table.remove(frames,i) end end')
lua.execute('PixelHubDB.tunes=nil PixelHubDB.modules.gear.tune="Forgé" PixelHubDB.modules.loot.sound=false')
boot()
lua.execute('PixelHubDB.album.found.fish=nil do local real=C_Item.GetItemInfoInstant C_Item.GetItemInfoInstant=function(id) if id==6291 or id==6303 or id==6359 or id==2319 then return id,"","","",1,Enum.ItemClass.Tradegoods,5 end return real(id) end end')
lua.execute('fire("PLAYER_LOGIN") assert(PixelHubDB.tunes.gear=="forged" and PixelHubDB.tunes.loot=="none" and PixelHubDB.modules.loot.sound==nil) assert(not NS.Active("minimap") and not NS.Active("windows") and NS.Active("invites") and NS.Active("loot")) local F=PixelHubDB.album.found assert(F.copper.n==422 and F.ooze_gold.n==2 and F.chest.n==4 and F.copper.by[1436]==111 and PixelHubDB.album.since==1,F.copper.n) assert(F.fish.n==355 and F.fish_fire.n==13 and F.leather_medium.n==27 and not F.eel and not F.fish.first and PixelHubDB.album.caught) for _,m in ipairs(NS.modules) do NS.ShowModule(m.key) end print("TOUT OK")')
