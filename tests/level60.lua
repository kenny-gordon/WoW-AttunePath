-- Plays the Onyxia, Tier 0.5 and raid prep guides, alone and together, for every class. Part: Alliance or Horde.
local dir,S=arg[1],arg[2]
local DB=dofile(S.."/data/items.lua") local RAW={} for i,q in pairs(dofile(S.."/data/quests.lua")) do RAW[i]={any=q[4],all=q[3],race=q[2],bad=q.bad} end local PAGES=dofile(S.."/data/enchants.lua")
local BIT={WARRIOR=1,PALADIN=2,HUNTER=4,ROGUE=8,PRIEST=16,SHAMAN=64,MAGE=128,WARLOCK=256,DRUID=1024}
DB[8996].items={} -- the Brazier is already carried
local fails,checks=0,0
PLAN={}
local function check(c,m) checks=checks+1 if not c then fails=fails+1 if fails<25 then print("FAIL",m) end end return c end
local function L(q) if q==nil then return {} end return type(q)=="table" and q or {q} end
-- the route as one guide, before the split
local function slurp(p) local h=assert(io.open(p)) local s=h:read("a") h:close() return s end
local function old(faction,class) AttunePath={} local n={} for _,f in ipairs{"Data","Route"} do assert(load(slurp(S.."/data/before-split/"..f..".lua"),"@old"..f))("x",n) end AttunePath=nil
  local r={} for _,s in ipairs(n.BuildRoute(faction,class)) do for _,p in ipairs(s.steps) do r[#r+1]=p.text end end return r end
local function run(faction,class,mode,specid)
  local who=faction.."/"..class.."/"..mode.."/"..tostring(specid)
  local log,flag,rdy,bag={}, {}, {}, {}
  local wayCalls,shown=0,{}
  local W={} ; W.__index=function(t,k) local v=rawget(W,k) if v then return v end
     if type(k)=="string" and k:match("^%u") then return function() end end end
  function W:GetStringWidth() return 40 end function W:GetStringHeight() return 12 end function W:SetHeight(h) self.h=h end function W:GetHeight() return self.h or 400 end function W:SetVerticalScroll(v) assert(type(v)=="number" and v>=0) SCROLL=v end function W:AddLine(x) self.line=x end function W:SetText(x) self.text=x end
  function W:IsShown() return self.shown~=false end function W:Hide() self.shown=false end function W:Show() self.shown=true end
  function W:SetShown(v) self.shown=v and true or false end
  function W:SetScript(k,f) self["s_"..k]=f end
  function W:GetPoint() return "LEFT",nil,"LEFT",1,2 end
  local function widget() return setmetatable({},W) end
  function W:CreateFontString() return widget() end W.CreateTexture=W.CreateFontString
  local timers={}
  local env={} env.GetMoney=function() return 5000000 end env.UnitLevel=function() return 60 end
  for k,v in pairs({ipairs=ipairs,pairs=pairs,type=type,table=table,math=math,string=string,tostring=tostring,pcall=pcall,setmetatable=setmetatable,select=select}) do env[k]=v end
  env.tinsert=table.insert env.print=function() end env.UISpecialFrames={} env.SlashCmdList={}
  env.Enum={TooltipDataType={Item=0}} local tip env.TooltipDataProcessor={AddTooltipPostCall=function(_,f) tip=f end} env.tonumber=tonumber env.UIParent=widget() env.GameTooltip=widget()
  local frames={}
  env.CreateFrame=function(_,n) local w=widget() frames[#frames+1]=w return w end
  env.GetInventoryItemLink=function() end env.UnitResistance=function() return 0,30,30,0 end env.GetNumSavedInstances=function() return 0 end env.RequestRaidInfo=function() end env.IsShiftKeyDown=function() return SHIFT end env.UnitClass=function() return class,class end env.UnitFactionGroup=function() return faction end
  env.C_Timer={After=function(_,f) timers[#timers+1]=f end,NewTicker=function(_,f) local t={f=f} env.TICK=t t.Cancel=function() env.TICK=nil end return t end}
  env.NOW=1000 env.GetTime=function() return env.NOW end env.GetServerTime=function() return 1800000000+env.NOW end env.AURA={} env.C_UnitAuras={GetPlayerAuraBySpellID=function(i) assert(not env.FIGHT,"secret aura") return env.AURA[i] end}
  env.C_QuestLog={IsQuestFlaggedCompleted=function(q) assert(type(q)=="number") return flag[q] or false end,IsOnQuest=function(q) return log[q] or false end,
    IsComplete=function(q) return rdy[q] or false end,GetQuestObjectives=function() return {{text="x: 0/1",finished=false}} end}
  env.C_Item={GetItemCount=function(i) return bag[i] or 0 end,GetItemNameByID=function() end,RequestLoadItemDataByID=function() end,GetItemInfo=function() end,IsEquippedItem=function() return false end}
  local rep,inst,dead=0,nil,false env.UnitIsDeadOrGhost=function() return dead end
  env.GetInstanceInfo=function() if inst then return "Strat","party",0,0,0,0,0,329 end return "World","none",0,0,0,0,0,0 end
  env.C_Map={GetBestMapForUnit=function() return 1452 end,CanSetUserWaypointOnMap=function() return true end,SetUserWaypoint=function() wayCalls=wayCalls+1 end}
  env.C_SuperTrack={SetSuperTrackedUserWaypoint=function() end} env.UiMapPoint={CreateFromCoordinates=function(m,x,y) assert(m and x<1 and y<1) return {} end}
  env.C_Reputation={GetFactionDataByID=function() return {reaction=rep>=9000 and 6 or rep>=3000 and 5 or 4,currentStanding=rep} end}
  env.IsModifiedClick=function() return false end
  -- quest item buttons: protected in combat, like the game's own
  env._G=env env.FIGHT=false env.InCombatLockdown=function() return env.FIGHT end env.SPECIAL={} env.C_Container={GetItemCooldown=function() return 0,0,1 end} env.C_Item.GetItemIconByID=function(i) return i end
  env.RegisterStateDriver=function(b,_,v) assert(not env.FIGHT) b.driver=v end env.UnregisterStateDriver=function(b) assert(not env.FIGHT) b.driver=nil end
  env.C_QuestLog.GetLogIndexForQuestID=function(q) return log[q] and q or nil end
  env.GetQuestLogSpecialItemInfo=function(i) assert(log[i]) local s=env.SPECIAL[i] if s then return "|Hitem:"..s.."::|h[x]|h",1,0,false end end
  do local make=env.CreateFrame env.CreateFrame=function(k,n,...) local w=make(k,n,...) if n then env[n]=w end if n=="AttunePathTracker" then w.GetLeft=function() return 300 end w.GetRight=function() return 600 end w.GetTop=function() return 700 end w.GetScale=function() return 1 end end
    if n and n:find("^AttunePathItem") then w.at={} w.shown=false for _,m in ipairs{"SetAttribute","ClearAllPoints","SetPoint","Show","Hide","SetScale"} do local old=w[m] w[m]=function(self,a,b,...) assert(not env.FIGHT,m.." in combat") if m=="SetAttribute" then self.at[a]=b end return old(self,a,b,...) end end end return w end end
  setmetatable(env,{__index=function(_,k) if k=="TomTom" or k=="Questie" or k=="Auctionator" or k:find("^NeedRoll_") or k=="issecretvalue" or k=="AttunePathDB" then return nil end error("unknown global "..k) end})

  local reps,worn={},{} local clock=0 env.GetMoney=function() return 5000000 end
  env.C_Reputation={GetFactionDataByID=function(f) local v=reps[f] if v==nil then if f==529 then v=0 else return nil end end return {reaction=v>=9000 and 6 or v>=3000 and 5 or 4,currentStanding=v} end}
  env.GetInventoryItemLink=function(u,s) assert(u=="player") local w=worn[s] return w and ("|cffa335ee|Hitem:1234:"..(w.e or "").."::::|h[x]|h|r") or nil end
  env.C_Item.GetItemInfoInstant=function(l) return 1,"","",worn.two and "INVTYPE_2HWEAPON" or "INVTYPE_WEAPON" end
  local tree=nil
  env.C_ClassTalents={GetActiveConfigID=function() return tree and 5 or nil end} env.C_Traits={GetConfigInfo=function() return {treeIDs={9}} end,GetGroupDisplayInfoByTreeID=function() return {{groupID=33,orderIndex=3},{groupID=11,orderIndex=1},{groupID=22,orderIndex=2}} end,GetTreeNodes=function() return {1,2,3} end,GetNodeInfo=function(c,n) return {groupIDs={n*11},ranksPurchased=n==tree and 31 or 10} end}
  env.UnitResistance=function() return 0,42,42,0 end env.GetNumSavedInstances=function() return 1 end env.GetSavedInstanceInfo=function() return "Hyjal Summit",1,200000,1,true end
  -- other addons: 1 none, 2 all there, 3 all there but failing
  WITH=(WITH or 0)%3+1 local with=WITH local Q={focus=nil,set=0} local NR={} SHIFT=false
  if with>1 then
    env.Questie={db={char={}},API={isReady=false,SetFocusQuest=function(q) if with==3 then error("x") end assert(type(q)=="number" and log[q],"focus off log") Q.set=Q.set+1 env.Questie.db.char.TrackerFocus=q return true end,ClearFocusQuest=function() env.Questie.db.char.TrackerFocus=nil return true end}}
    for _,k in ipairs{"Item","Quest","Loot","Faction"} do env["NeedRoll_Show"..k]=function(a) assert(a~=nil) if with==3 then error("x") end NR[k]=a return true end end
    env.Auctionator={API={v1={GetAuctionPriceByItemID=function(who,id) assert(who=="AttunePath" and type(id)=="number") if with==3 then error("x") end return id%2==0 and 12345 or nil end}}}
  end
  local ns,packns,loaded={},{},{}
  local PK={"AttunePath","AttunePath_Onyxia","AttunePath_Tier05","AttunePath_RaidPrep"}
  local function slurp(p) local h=assert(io.open(p)) local s=h:read("a") h:close() return s end
  local function files(d,n) for f in slurp(dir.."/"..d.."/"..d..".toc"):gmatch("\n(%w+%.lua)") do assert(load(slurp(dir.."/"..d.."/"..f),"@"..d.."/"..f,"t",env))(d,n) end end
  local function meta(i,k) local d=PK[i] if not d then return "" end return slurp(dir.."/"..d.."/"..d..".toc"):match("\n## "..k:gsub("%-","%%-")..": ([^\r\n]+)") end
  local unticked={} env.UnitName=function() return "Me" end
  env.C_AddOns={GetAddOnEnableState=function(d,who) assert(type(d)=="string" and who=="Me") return unticked[d] and 0 or 2 end,GetNumAddOns=function() return #PK end,GetAddOnMetadata=meta,GetAddOnInfo=function(i) return PK[i] end,
    LoadAddOn=function(d) if not loaded[d] then loaded[d]=true packns[d]={} files(d,packns[d]) end return true end}
  files("AttunePath",ns)

  local ev for _,f in ipairs(frames) do if f.s_OnEvent and not ev then ev=f end end
  local start={ony={chains="ony"},t05={chains="t05"},both={guide="attune",filter={attune="both"},off={raid=true},skip={}},all={guide="attune",filter={}},raid={guide="raid"}}
  env.AttunePathDB=start[mode] env.AttunePathDB.spec=specid
  ev.s_OnEvent(ev,"ADDON_LOADED","AttunePath")
  ev.s_OnEvent(ev,"PLAYER_LOGIN")
  local function flush() while #timers>0 do table.remove(timers,1)() end end flush()
  local core,T5,RP=ns,packns.AttunePath_Tier05,packns.AttunePath_RaidPrep
  local isT,isO,isR=mode~="ony" and mode~="raid",mode~="t05" and mode~="raid",mode=="all" or mode=="raid"
  if not check(core.guide and core.guide.id==((mode=="both" or mode=="all") and "together" or mode) and core.db.filter==nil and core.db.chains==nil,who.." opens the right guide") then return end
  check((T5~=nil)==isT and (packns.AttunePath_Onyxia~=nil)==isO and (RP~=nil)==isR,who.." loads only what is needed")
  for a=1,#core.route-1 do local x,y=core.route[a].order,core.route[a+1].order check(x<y,who.." order "..tostring(x).." "..tostring(y)) end
  if mode=="both" then local o,r=old(faction,class),{} for _,s in ipairs(core.route) do for _,p in ipairs(s.steps) do r[#r+1]=p.text end end check(#o==#r,who.." length "..#o.." "..#r) for i=1,#o do local was=o[i]:gsub("see the Rep tab","see the Reputation guide") if was:find("^Undead side: kill Baron Rivendare within 45") then was="Undead side: kill Baron Rivendare within 45 minutes of opening the Gauntlet Gate. The clock is beside the tracker" elseif was:find("^Talk to Ysida in the Baron") then was="Free Ysida (+150 Argent Dawn), then talk to her before you leave: turn in (+400), accept Proof of Life" end check(was==r[i],who.." differs at "..i..": "..o[i]:sub(1,50).." / "..(r[i] or ""):sub(1,50)) end end
  do local rowOf=function(n) for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find(n,1,true) then return f end end end  if isT then reps[529]=4000 core.ShowTab("overview") flush() local r=rowOf("Argent Dawn:") check(r and r.label.text:find("5,000 to Honored",1,true),who.." reputation line") r.s_OnClick(r,"LeftButton") flush() check(core.guide.id~="rep",who.." no reputation guide here") reps[529]=9000 core.ShowTab("overview") flush() check(not rowOf("Argent Dawn:"),who.." line gone") reps[529]=nil core.ShowTab("route") core.Refresh() flush() core.ToggleWindow() end end
  SCROLL=nil env.SlashCmdList.ATTUNEPATH("") flush() check(SCROLL,who.." scroll") env.SlashCmdList.ATTUNEPATH("")
  if isT then for _,m in ipairs(T5.materials) do bag[m[1]]=m[2] end for _,g in ipairs(T5.tier0[class]) do bag[g[2]]=1 end end
  if isT then env.GameTooltip.line=nil tip(env.GameTooltip,{id=T5.tier0[class][8][2]}) check(env.GameTooltip.line,who.." tooltip") end
  for _,s in ipairs{1,2,3,5,7,8,9,10,15,16,17,18} do worn[s]={} end worn.two=false
  if isR then -- the lists against the pages they came from
    check(RP.spec.id==specid,who.." spec") local page=check(PAGES[RP.spec.page],who.." page") and PAGES[RP.spec.page]
    local arc={rap={"i18329"},foc={"i18330","s22844"},vstr={"i11645"},vsta={"i11646"},vagi={"i11647"},vspi={"i11649","s15406"},con={"i11642"}}
    local kit={s1249019="i249496",s20025="i16253",s20023="i16245",s1219587="i273604",s1248640="i273623",s20010="i16246",s1220624="i274401",s1328948="i289560"}
    for _,l in ipairs(RP.spec.enchants) do check(l.slot,who.." slot "..l.name) for _,k in ipairs(l) do local ok=page[k] or page[kit[k] or ""] for _,a in ipairs(arc[k] or {}) do ok=ok or page[a] end check(ok,who.." enchant not on page "..k) end end
    for _,l in ipairs(RP.spec.use) do for _,k in ipairs(l) do check(type(k)=="number" and page["i"..k],who.." item not on page "..k) end end
    local h=RP.EnchantCount() check(h==0,who.." nothing enchanted") end
  if mode~="ony" then local list,by=core.Needs() check(#list>=5,who.." needs") core.ShowTab("shopping") flush()
    local sum={} if isT then for _,m in ipairs(T5.materials) do sum[m[1]]=(sum[m[1]] or 0)+m[2] end end
    if isR then for _,p in ipairs(RP.plan) do local k=p.missing() check(k==#p.slots,who.." missing arcanums") sum[p.arcanum.libram]=(sum[p.arcanum.libram] or 0)+k for _,m in ipairs(p.arcanum.mats) do sum[m[1]]=(sum[m[1]] or 0)+k*m[2] end end sum[12360]=(sum[12360] or 0)+2 sum[16203]=(sum[16203] or 0)+1 sum[277153]=1 end
    local c=0 for id,v in pairs(sum) do c=c+1 check(by[id] and by[id].need==v,who.." need "..id) end check(c==#list,who.." need count")
    if mode=="all" then check(by[16203].need==5 and #by[16203].notes==2,who.." essence for two guides") end
    local seen do local r,p,b for _,f in ipairs(frames) do if f.shown~=false and f.data and f.data.item then r=r or f if f.label.text:find("1g 23s each",1,true) then p=true end end if f.label and f.shown~=false and tostring(f.label.text):find("Buying what is missing",1,true) then b=true end end
      env.GameTooltip.line=nil r.s_OnEnter(r) check((env.GameTooltip.line~=nil)==(with>1),who.." item tip") r.s_OnClick(r,"RightButton") check((NR.Item==r.data.item)==(with==2),who.." item in NeedRoll")
      if mode=="raid" then check((b==true)==(with==2) and (p==true)==(with==2),who.." prices") else check(with==2 or not (b or p),who.." no prices") end end
    for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find("Still to pay",1,true) then seen=f.label.text end end check(seen and tonumber(seen:match("(%d+)g"))>=200,who.." gold "..tostring(seen)) end
  if isR then local b=RP.BuyFirst() check(#b>3 and b[1][2]=="Food",who.." buy first") end
  local money,holds,brings=0,0,0 env.GetMoney=function() return money end
  if isT then for _,m in ipairs(T5.materials) do bag[m[1]]=0 end for _,g in ipairs(T5.tier0[class]) do bag[g[2]]=0 end end
  if isT then local g=T5.tier0[class][1][2] local s={t=1,g={items={}},need={items={{g,1},{16203,4}},gold=20}} local n,q=env.C_Item.GetItemCount,env.C_Item.IsEquippedItem
    env.C_Item.GetItemCount=function(i,b) return i==16203 and (b and 3 or 1) or 0 end money=50000 local l=core.Missing(s) check(#l==3 and l[2][1]:find("^3 ") and l[2][1]:find("(2 in your bank)",1,true) and l[3][1]=="20g (you have 5g)",who.." missing list")
    env.C_Item.IsEquippedItem=function(i) return i==g end check(#core.Missing(s)==2,who.." worn piece counts") env.C_Item.GetItemCount,env.C_Item.IsEquippedItem=n,q money=0 end
  local function supply(cur) holds=holds+1
    for _,v in ipairs(core.state.stops) do for _,r in ipairs(v.steps) do check(r.step.opt or not r.can,who.." held step current although this can be done: "..r.step.text) end end
    for _,m in ipairs(cur.missing) do check(type(m[1])=="string" and #m[1]>2,who.." missing text")
      if m.item then bag[m.item]=m.amount elseif m.gold then money=m.gold*10000 elseif m.rep then reps[m.rep[1]]=m.rep[2] else check(false,who.." missing kind") end end
    local SAID env.print=function(t) if tostring(t):find("you have everything for",1,true) then SAID=true end end
    core.Refresh() flush() env.print=function() end check(core.state.current.step==cur.step and core.state.current.can,who.." released: "..cur.step.text) check(SAID or cur.step.opt,who.." says it is ready") money=0 end
  local function accept(qs) local why
    for _,q in ipairs(qs) do local d,w=DB[q],RAW[q] if d or w then local s
      if d then s=d.single==nil for _,p in ipairs(d.single or {}) do if flag[p] then s=true end end for _,p in ipairs(d.group or {}) do if not flag[p] then s=false end end if d.cls~=0 and d.cls&BIT[class]==0 then s=false end
      else s=#w.any==0 for _,p in ipairs(w.any) do s=s or flag[p] end for _,p in ipairs(w.all) do s=s and flag[p] end s=s and not w.bad end
      local race=(d or w).race local r=race==0 or ((race==4294967373)==(faction=="Alliance"))
      if s and r and not flag[q] then log[q]=true rdy[q]=nil return end end why=q end
    check(false,who.." accept "..tostring(why)) end
  local function act(s) local k,a,b=s.key:match("^(%a+):(%w+):?(%w*)$") a,b=tonumber(a) or a,tonumber(b)
    if k=="need" then bag[a]=(bag[a] or 0)+tonumber(s.count():match("/(%d+)")) elseif k=="make" then bag[a]=(bag[a] or 0)+2
    elseif k=="wear" then for _,p in ipairs(RP.ArcanumPlan(RP.spec)) do if p.arcanum.item==a then for _,x in ipairs(p.slots) do worn[x]={e=2} end end end bag[a]=0
    elseif s.key=="check:enchants" then for x,w in pairs(worn) do local arc for _,p in ipairs(RP.plan) do for _,y in ipairs(p.slots) do arc=arc or x==y end end if type(w)=="table" and not arc then w.e=9 end end
    elseif s.key=="check:consumables" then for _,l in ipairs(RP.spec.use) do for _,i in ipairs(l) do bag[i]=5 end end
    elseif k=="rep" then reps[a]=3000 elseif a=="amulet" then bag[16309]=1 elseif a=="firepot" then bag[13457]=3 else check(false,who.." unknown step "..s.key) end end
  local n,wander,last=0,0,nil if with>1 then env.Questie.API.isReady=true core.SetFollowQuestie(true) flush() end
  while true do
    core.Refresh() flush() if n%9==0 then core.ShowTab(({"route","rep","enchants","consumables","resist","raids","gear","shopping","guides"})[n//9%9+1]) flush() end
    local cur=core.state.current if cur and cur.missing then local seen for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find("(missing: ",1,true) then seen=true end end check(seen,who.." missing shown") supply(cur) cur=core.state.current end if cur and cur.bring then brings=brings+1 end local extra=false if not cur and isR then for i,v in ipairs(core.state.stops) do check((v.extra or false)==(i>core.state.main),who.." optional part last") if v.extra then for _,r in ipairs(v.steps) do check(r.step.opt,who.." optional marked") if not r.done and not extra then cur,extra=r,true end end end end end if extra and not EXTRA then core.ShowTab("route") flush() local seen={} for _,f in ipairs(frames) do if f.label and f.shown~=false then for _,h in ipairs{"Main steps","Optional steps","optional steps left"} do if tostring(f.label.text):find(h,1,true) then seen[h]=true end end end end check(seen["Main steps"] and seen["Optional steps"] and seen["optional steps left"],who.." headings") end if extra and cur.missing then for _,m in ipairs(cur.missing) do check(m.gold,who.." only gold is missing: "..m[1]) end money=600000 core.Refresh() flush() for _,v in ipairs(core.state.stops) do for _,r in ipairs(v.steps) do if r.step==cur.step then cur=r end end end money=0 end if not cur then break end if not extra then check(not cur.step.opt,who.." optional step is current") end EXTRA=extra
    n=n+1 if n>400 then check(false,who.." stuck at "..cur.step.text) break end
    local s=cur.step check(s.tab or core.Place(s),who.." place "..tostring(s.at)) do local k for _,f in ipairs(frames) do if f.label and f.shown~=false and f.kind=="now" and tostring(f.label.text):find(s.text,1,true) then k=true end end check(k or extra,who.." step not in tracker: "..s.text) end
    if s.t==96265 and not log[96265] then log[96265]=true core.Refresh() flush() cur=core.state.current s=cur.step end -- starts from the gemstone
    check(cur.can,who.." not doable: "..s.text) if cur.view.stop~=last then wander=wander+1 last=cur.view.stop end
    if s.done then act(s)
    elseif s.i then check(log[s.q] or s.par,who.." item before quest: "..s.text) bag[s.i[1]]=(bag[s.i[1]] or 0)+s.i[2]
    elseif s.o then local hit for _,q in ipairs(L(s.o)) do if log[q] then hit=q end end check(hit,who.." obj not on log "..s.text) if hit then rdy[hit]=true for _,it in ipairs(DB[hit] and DB[hit].items or {}) do bag[it]=(bag[it] or 0)+99 end end
    else
      if s.t then local hit for _,q in ipairs(L(s.t)) do if log[q] then hit=q end end
        if hit then for _,it in ipairs(DB[hit] and DB[hit].items or {}) do check((bag[it] or 0)>0,who.." turn in "..hit.." lacks item "..it) bag[it]=0 end
          log[hit]=nil flag[hit]=true rdy[hit]=nil ev.s_OnEvent(ev,"QUEST_TURNED_IN",hit)
        else local d for _,q in ipairs(L(s.t)) do d=d or flag[q] end check(d,who.." turn-in not on log "..s.text) end end
      if s.a then accept(L(s.a)) end
    end
    if fails>20 then return end
  end
  local st=core.state if isT then check(holds>=9,who.." holds "..holds) check(brings==2,who.." brings "..brings) end
  local function rowOf(n) for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find(n,1,true) then return f end end end
  if with==2 then check(Q.set>0,who.." followed in Questie") check(not env.Questie.db.char.TrackerFocus and not core.db.focus,who.." focus dropped at the end") end
  core.ShowTab("options") flush() check((rowOf("Follow my step in Questie")~=nil)==(with>1) and (rowOf("NeedRoll: not loaded")~=nil)==(with==1),who.." options list addons")
  if isR then core.ShowTab("raids") flush() local r=rowOf("Loot in NeedRoll") check((r~=nil)==(with>1),who.." loot line") if r then r.s_OnEnter(r) r.s_OnClick(r,"LeftButton") check(with==3 or NR.Loot=="Onyxia's Lair",who.." loot opens") end end
  if mode~="raid" then core.ShowTab("route") flush() local r for _,s in ipairs(core.state.stops) do core.open[s.stop]=true end core.UpdateUI() r=nil for _,f in ipairs(frames) do if f.shown~=false and f.data and f.data.tip and f.data.tip:find("Left%-click: waypoint") then r=f break end end
    check(r~=nil and (r.data.tip:find("NeedRoll")~=nil)==(with>1),who.." step tip") SHIFT=true r.s_OnClick(r,"LeftButton") SHIFT=false check((NR.Quest~=nil)==(with==2),who.." step in NeedRoll") end
  if mode~="ony" then for _,i in ipairs((core.Needs())) do check(i.need==0,who.." still needs "..i.id) end end
  if isR then check(#RP.BuyFirst()==0,who.." nothing left to buy") local line for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find("Raids open to you",1,true) then line=f.label.text end end check(line and line:find("Onyxia") and line:find("Barrow") and not line:find("Hyjal Summit"),who.." raid line "..tostring(line)) end
  if isO then check(flag[faction=="Horde" and 6602 or 6502],who.." attuned") end
  if isT then check(flag[T5.classQuests[faction][class][4]],who.." t05 complete") check((bag[22014] or 0)>0 or flag[8961],who.." brazier") end
  do local function total() local n=0 for _,t in pairs(core.state.total) do n=n+t end return n end
    local function pick(g,id,list,all) local before,seen=total(),{} for _,v in ipairs(list) do core.SetGoal(g,id,v) flush() seen[#seen+1]=total() check(core.state.current==nil,who.." goal "..v.." done") core.ShowTab("overview") flush() core.ShowTab("shopping") flush() end check(seen[#seen]==before,who.." goal all") for i=1,#seen-1 do check(seen[i]<before,who.." goal hides "..list[i]) end end
    if isT then pick("t05","stage",{1,2,3,4}) end if isR then pick("raid","raid",{"onyxia","barrow","hyjal","all"}) end
    -- open every choice on the page and pick each option
    local function rows(pat) local l={} for _,f in ipairs(frames) do if f.label and f.shown~=false and f.data and f.data.click and tostring(f.label.text):find(pat) then l[#l+1]=f end end return l end
    core.ShowTab("overview") flush() local n=#rows("^Goal:")+#rows("^Spec:") check(n==(isT and 1 or 0)+(isR and 2 or 0),who.." goals shown "..n)
    for i=1,n do local l=rows("^Goal:") for _,f in ipairs(rows("^Spec:")) do l[#l+1]=f end l[i].s_OnClick(l[i],"LeftButton") flush() local k=0 for _,f in ipairs(frames) do if f.shown~=false and f.data and f.data.tip=="Click to pick this" then k=k+1 end end check(k>=3,who.." options "..k) l=rows("^Goal:") for _,f in ipairs(rows("^Spec:")) do l[#l+1]=f end l[i].s_OnClick(l[i],"LeftButton") flush() end end
  if isR then check(flag[96266] and flag[99602] and flag[93848] and flag[99670],who.." raid quests") local a,b=RP.EnchantCount() check(a==b and b>5,who.." enchants "..a.."/"..b) worn.two=true a,b=RP.EnchantCount() check(a==b and b>5,who.." with a two-hander") worn[5]={} a,b=RP.EnchantCount() check(b-a==1,who.." one missing") a,b=RP.ConsumableCount() check(a==b,who.." consumables") end
  for c,t in pairs(st.total) do check(st.done[c]==t and t>10,who.." total "..c.." "..st.done[c].."/"..t) end
  local function pew() ev.s_OnEvent(ev,"PLAYER_ENTERING_WORLD") flush() end
  if isR then -- spec from talents, and picking one by hand
    core.db.spec=nil core.Activate(core.guide.id) flush() check(RP.spec.id==RP.specs[class][1][1] and RP.spec.unknown,who.." unknown spec") tree=2 core.Refresh() flush() check(not RP.spec.unknown and RP.spec.guessed,who.." talents read") for _,s in ipairs(RP.specs[class]) do if s[3]==2 then check(RP.spec.id==s[1],who.." tree 2") break end end
    tree=3 pew() check(RP.spec.id==RP.specs[class][#RP.specs[class]][1],who.." respec") end
  if isT then core.ShowTab("gear") flush() local id=T5.tier0[class][8][2] local n=env.C_Item.GetItemNameByID env.C_Item.GetItemNameByID=function(i) if i==id then return "Late Name" end end ev.s_OnEvent(ev,"ITEM_DATA_LOAD_RESULT",id,true) flush() local seen for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find("Late Name",1,true) then seen=true end end check(seen,who.." late name drawn") env.C_Item.GetItemNameByID=n end
  -- every tab, button and command
  for _,tab in ipairs{"overview","route","shopping","gear","rep","enchants","consumables","resist","raids","guides"} do core.ShowTab(tab) flush() for _,f in ipairs(frames) do local x=f.label and f.shown~=false and tostring(f.label.text):match("item %d+") if x then check(false,who.." bare "..x.." on "..tab) end end 
    local rows={} for _,f in ipairs(frames) do if f.data and f.shown~=false then rows[#rows+1]=f end end
    for _,f in ipairs(rows) do if f.data.click then f.s_OnEnter(f) f.s_OnClick(f,"LeftButton") flush() end end if mode~="both" or tab~="guides" then core.ShowTab(tab) flush() end end
  if mode=="all" then local seen={} for i=1,8 do seen[core.guide.id]=true local b for _,f in ipairs(frames) do if f.caption and tostring(f.caption and f.caption.text):find("^Show: ") then b=f end end check(b and b.shown,who.." switch button") b.s_OnClick(b) flush() end check(seen.together and seen.ony and seen.t05 and seen.raid,who.." switch cycles") end
  do local function click(n,mouse) core.ShowTab("options") flush() for _,f in ipairs(frames) do if f.label and f.shown~=false and f.label.text and tostring(f.label.text):find(n,1,true) and f.data and f.data.click then f.s_OnEnter(f) f.s_OnClick(f,mouse or "LeftButton") flush() return true end end check(false,who.." option "..n) end
    local db=core.db for _,o in ipairs{{"Show the tracker","hud"},{"Short tracker","small"},{"Lock the tracker","lock"},{"waypoints auto","auto"},{"in combat","calm"},{"Hide in battlegrounds","inBG"},{"Hide finished steps","hideDone"}} do local v=db[o[2]] and true or false click(o[1]) check((db[o[2]] and true or false)~=v,who.." toggles "..o[2]) click(o[1]) check((db[o[2]] and true or false)==v,who.." back "..o[2]) end
    for _,o in ipairs{{"Tracker size","scale"},{"Window size","windowScale"}} do local n,k=o[1],o[2] db[k]=nil click(n) check(db[k]==1.1,who.." larger "..k) for i=1,12 do click(n) end check(db[k]==2,who.." max") for i=1,20 do click(n,"RightButton") end check(db[k]==0.5,who.." min") end
    for i=1,3 do click("Tracker background") end check(db.alpha==1,who.." solid") for i=1,7 do click("Tracker background","RightButton") end check(db.alpha==0,who.." clear")
    local H,WN for _,f in ipairs(frames) do if f.guide and f.way then H=f elseif f.filter then WN=f end end
    -- dragging: measured from the top left, and resizing keeps the place on screen
    H.GetLeft=function() return 100 end H.GetTop=function() return 400 end db.scale=1 H.s_OnDragStop(H) check(db.point[1]=="TOPLEFT" and db.point[3]==100,who.." drag") core.SetScale(2) check(db.point[3]==50 and db.point[4]==200,who.." stays when resized") H.GetLeft=nil H.GetTop=nil
    WN.s_OnDragStop(WN) check(db.window,who.." window place") click("tracker and window back") check(not db.window and not db.windowScale and not db.alpha and not db.point,who.." all back")
    -- the - and + buttons, and the size of the pages
    do core.ShowTab("options") flush() local hit=0 for _,f in ipairs(frames) do if f.label and f.shown~=false and f.change and f.more then hit=hit+1 f.more.GetParent=function() return f end f.less.GetParent=f.more.GetParent f.more.s_OnClick(f.more) flush() f.less.s_OnClick(f.less) flush() end end check(hit==3,who.." size buttons "..hit) db.scale,db.alpha,db.windowScale=nil,nil,nil end
    -- combat
    db.calm=true core.UpdateUI() ev.s_OnEvent(ev,"PLAYER_REGEN_DISABLED") check(H.shown==false,who.." hidden in combat") ev.s_OnEvent(ev,"PLAYER_REGEN_ENABLED") check(H.shown,who.." back after combat") db.calm=nil ev.s_OnEvent(ev,"PLAYER_REGEN_DISABLED") check(H.shown,who.." stays in combat") ev.s_OnEvent(ev,"PLAYER_REGEN_ENABLED")
    -- battlegrounds: away by default, back outside, the key brings it back for one battleground and leaves the setting alone
    do local real=env.GetInstanceInfo local function zone(kind) env.GetInstanceInfo=kind and function() return "Zone",kind,0,0,0,0,0,489 end or real pew() end
      for _,kind in ipairs{"pvp","arena"} do for _,hud in ipairs{true,false} do local w=who.." "..kind.." "..tostring(hud) db.hud=hud zone() check(H.shown==hud,w.." outside") core.ShowTab("route") flush()
        zone(kind) check(H.shown==false,w.." hidden") check(WN.shown==false,w.." window closed") env.AttunePath_OnKey("window") flush() check(WN.shown,w.." window opens by hand")
        env.AttunePath_OnKey("tracker") flush() check(H.shown and db.hud==hud,w.." shown by key") env.AttunePath_OnCompartmentClick("x","RightButton") flush() check(H.shown==false and db.hud==hud,w.." hidden again")
        env.SlashCmdList.ATTUNEPATH("hud") flush() check(H.shown and db.hud==hud,w.." shown by command") zone(kind) check(H.shown==false,w.." next one hidden") env.AttunePath_OnKey("tracker") zone() check(H.shown==hud,w.." back outside") end end
      db.hud=true zone("pvp") click("Hide in battlegrounds") check(H.shown and db.inBG,who.." stays when switched off") core.ShowTab("route") zone("pvp") check(H.shown and WN.shown,who.." stays in the next") env.AttunePath_OnKey("tracker") flush() check(H.shown==false and not db.hud,who.." key is the setting then") db.hud=true click("Hide in battlegrounds") check(H.shown==false and not db.inBG,who.." switched on inside")
      for _,kind in ipairs{"party","raid","none"} do zone(kind) check(H.shown,who.." stays in "..kind) end zone() end
    -- hiding finished steps
    local function count() core.ShowTab("route") flush() local k=0 for _,f in ipairs(frames) do if f.label and f.shown~=false and f.kind=="done" then k=k+1 end end return k end
    for _,v in ipairs(core.state.stops) do core.open[v.stop]=true end local a=count() db.hideDone=true local b=count() db.hideDone=nil check(a>10 and b<=2,who.." hides finished "..a.." "..b)
    -- keys and the minimap button
    local h=db.hud env.AttunePath_OnKey("tracker") flush() check(db.hud~=h,who.." key") env.AttunePath_OnCompartmentClick("x","RightButton") flush() check(db.hud==h,who.." right-click") env.AttunePath_OnCompartmentClick("x",{buttonName="LeftButton"}) env.AttunePath_OnKey("window") env.AttunePath_OnKey("waypoint") env.GameTooltip.line=nil env.AttunePath_OnCompartmentEnter("x",H) check(env.GameTooltip.line,who.." minimap tooltip") env.AttunePath_OnCompartmentLeave() check(db.welcomed,who.." welcomed")
    db.lock=true db.point={"LEFT","LEFT",1,2} click("Put the tracker and") check(not db.scale and not db.lock and not db.point,who.." tracker reset")
    db.skip={a=true,b=true} click("ticked by hand") check(db.skip.a,who.." asks first") core.UpdateUI() for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find("Click again to clear 2",1,true) then f.s_OnClick(f,"LeftButton") flush() break end end check(next(db.skip)==nil,who.." ticks cleared")
    db.skip={a=true} click("ticked by hand") core.ShowTab("guides") flush() core.ShowTab("options") flush() local again for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find("Click again",1,true) then again=true end end check(not again,who.." forgets the question") db.skip={} check(db.auto and db.hud,who.." settings kept") click("Choose guides") end
  for _,c in ipairs{"options","","hud","hud","way","auto","auto","ony","t05","both","raid","reset","help"} do env.SlashCmdList.ATTUNEPATH(c) flush() end
  check(wayCalls>5,who.." waypoints "..wayCalls)
  return n,#core.route,wander
end
local SPECS={DRUID={"balance","feral","bear","resto"},HUNTER={"bm","mm","sv"},MAGE={"arcane","fire","frost"},PALADIN={"holy","prot","ret"},PRIEST={"disc","holy","shadow"},ROGUE={"assa","combat","sub"},SHAMAN={"ele","enh","resto"},WARLOCK={"affli","demo","destro"},WARRIOR={"arms","fury","prot"}}
for _,f in ipairs{arg[3]} do for c in pairs(BIT) do
  for _,m in ipairs{"both","ony","t05"} do local n,s,w=run(f,c,m) if c=="WARRIOR" then print(f,m,"steps",n,"stops",s,"stops visited",w) end end
  for _,m in ipairs{"all","raid"} do for i,sp in ipairs(SPECS[c]) do if fails<20 then local n,s,w=run(f,c,m,sp) if c=="WARRIOR" then print(f,m,sp,"steps",n,"stops",s,"stops visited",w) end end end end
end end
print(checks.." checks, "..fails.." failures") os.exit(true,true)
