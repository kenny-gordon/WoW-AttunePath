-- Plays the seasonal events and gold guides on many dates and levels, and checks where quests are picked up.
local dir,S=arg[1],arg[2]
local RAW={} for i,q in pairs(dofile(S.."/data/quests.lua")) do RAW[i]={q[1],q[2],q[6]} RAW[i].all,RAW[i].any,RAW[i].ex,RAW[i].hidden=q[3],q[4],q.ex,q.hidden end
local fails,checks=0,0
local function check(c,m) checks=checks+1 if not c then fails=fails+1 if fails<25 then print("FAIL",m) end end return c end
local OUT={}
local function run(faction,class,level,T,guide,pickid)
  local who=faction.."/"..class.."/"..level.."/"..guide.."/"..table.concat(T,"-").."/"..tostring(pickid)
  local P={level=level} local clock=0 local gold=level<50 and 500000 or 5000000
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
  local env={} env.GetMoney=function() return 5000000 end env.UnitLevel=function() return P.level end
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
  env.C_Map={GetBestMapForUnit=function() return 1452 end,GetMapInfo=function(m) return {name="Zone"..m} end,CanSetUserWaypointOnMap=function() return true end,SetUserWaypoint=function() wayCalls=wayCalls+1 end}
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

  local secret={} env.GetServerTime=function() return 1800000000+math.floor(clock) end env.GetTime=function() return clock end env.GetMoney=function() return gold end
  local known={} env.IsPlayerSpell=function(s) assert(type(s)=="number") return known[s] or false end
  env.C_DateAndTime={GetCurrentCalendarTime=function() return {year=T[1],month=T[2],monthDay=T[3],hour=T[4] or 12,minute=0,weekday=1} end,GetSecondsUntilWeeklyReset=function() return 200000-math.floor(clock)%200000 end}
  env.tonumber=tonumber env.UnitRace=function() return "x","y",faction=="Horde" and 2 or 1 end env.UnitXP=function() return 0 end env.UnitXPMax=function() return 1000 end env.GetXPExhaustion=function() end env.C_QuestLog.GetNumQuestLogEntries=function() return 0 end env.C_QuestLog.GetInfo=function() end
  local ns,packns,loaded={},{},{}
  local PK={"AttunePath","AttunePath_Onyxia","AttunePath_Leveling","AttunePath_Tier05","AttunePath_RaidPrep","AttunePath_Gold","AttunePath_Events","AttunePath_Reputation"}
  local function slurp(p) local h=assert(io.open(p)) local s=h:read("a") h:close() return s end
  local function files(d,n) for f in slurp(dir.."/"..d.."/"..d..".toc"):gmatch("\n(%w+%.lua)") do assert(load(slurp(dir.."/"..d.."/"..f),"@"..d.."/"..f,"t",env))(d,n) end end
  local function meta(i,k) local d=PK[i] if not d then return "" end return slurp(dir.."/"..d.."/"..d..".toc"):match("\n## "..k:gsub("%-","%%-")..": ([^\r\n]+)") end
  local unticked={} env.UnitName=function() return "Me" end
  env.C_AddOns={GetAddOnEnableState=function(d,who) assert(type(d)=="string" and who=="Me") return unticked[d] and 0 or 2 end,GetNumAddOns=function() return #PK end,GetAddOnMetadata=meta,GetAddOnInfo=function(i) return PK[i] end,
    LoadAddOn=function(d) if not loaded[d] then loaded[d]=true packns[d]={} files(d,packns[d]) end return true end}
  files("AttunePath",ns)

  local ev for _,f in ipairs(frames) do if f.s_OnEvent and not ev then ev=f end end
  env.AttunePathDB={guide=guide} ev.s_OnEvent(ev,"ADDON_LOADED","AttunePath") ev.s_OnEvent(ev,"PLAYER_LOGIN")
  local function flush() local n=0 while #timers>0 do n=n+1 assert(n<50,"refresh loop") table.remove(timers,1)() end end flush()
  local core,ns=ns,packns[guide=="gold" and "AttunePath_Gold" or "AttunePath_Events"]
  if not check(ns and core.guide.id==guide,who.." opens") then return end
  local function upd() ev.s_OnEvent(ev,"QUEST_LOG_UPDATE") flush() core.Evaluate() end
  if pickid then for _,o in ipairs(ns.Upcoming(ns.Now())) do if o.event.id==pickid then core.db.event={id=pickid,to=o.to} end end upd() end
  local function rows() local r={} for _,f in ipairs(frames) do if f.label and f.shown~=false and f.label.text then r[#r+1]=f end end return r end
  local function find(x) for _,f in ipairs(rows()) do if tostring(f.label.text):find(x,1,true) then return f end end end
  local function L(q) return type(q)=="table" and q or {q} end
  if guide=="events" then
    local e=core.state and core.state.current local o=ns.PickEvent(ns.Now()) local ev1,on=o.event.id,o.on
    OUT[who]=ev1..(on and " on" or " soon")..": "..(e and e.step.text or "finished")
    local mask=faction=="Alliance" and 4294967373 or 8589934770
    local n=0 local stuck
    while core.state.current do local s=core.state.current.step local cur=core.state.current n=n+1 if n>150 then stuck=true break end
      if not on and s.key then break end
      if not check(cur.can,who.." not doable "..s.text) then break end
      check(s.tab or core.Place(s),who.." place "..s.text)
      if s.a or s.t then local hit for _,q in ipairs(L(s.a or s.t)) do check(RAW[q],who.." no quest "..q) if RAW[q] and (RAW[q][2]==0 or RAW[q][2]==mask) and RAW[q][1]<=level then hit=hit or q end end
        check(hit,who.." nobody can take "..s.text)
        local p=core.Place(s) if p and p[2] then PLACES[#PLACES+1]=(s.a and "a" or "t").."|"..table.concat(L(s.a or s.t),",").."|"..p[1].."|"..p[2].."|"..p[3] end
        if s.a then log[hit]=true if ev1=="fishing" or s.text:find("Open ") or s.text:find("Talk to") then log[hit]=nil flag[hit]=true end else local h2 for _,q in ipairs(L(s.t)) do if log[q] then h2=q end end check(h2,who.." t without quest "..s.text) if h2 then log[h2]=nil flag[h2]=true end end
      elseif s.o then check(log[s.o],who.." o") rdy[s.o]=true elseif s.i then bag[s.i[1]]=s.i[2]
      elseif s.key=="fishing:wait" then T[4]=14 on=true
      else check(false,who.." unknown "..s.text) break end
      upd() if ns.PickEvent(ns.Now()).event.id~=ev1 then break end end
    check(not stuck,who.." stuck") if on then check(core.state.current==nil,who.." not finished: "..(core.state.current and core.state.current.step.text or "")) end
    STEPS=(STEPS or "").." "..ev1..n
    core.ShowTab("route") flush() check(find("until ") or find("starts "),who.." tracker line")
    local function step(field,q) for _,v in ipairs(core.state.stops) do for _,r in ipairs(v.steps) do for _,x in ipairs(L(r.step[field] or 0)) do if x==q then return r end end end end end
    -- the New Year quest giver is on your side of the world
    if ev1=="winter" then local r=step("a",faction=="Horde" and 8861 or 8860) local p=r and core.Place(r.step) check(p and p[1]==(faction=="Horde" and 1411 or 1426),who.." New Year place") end
    if ev1=="faire" then
      if level>=30 then bag[4363]=9 bag[7945]=2 check(ns.TicketsReady()==25,who.." tickets "..ns.TicketsReady()) bag[4363]=nil bag[7945]=nil end -- 5 modulators for 1, a mace for 12
      -- a deck: using it starts its quest, and the hand-in stays until Paleo has it
      upd() check(not step("a",7907) and not step("t",7907),who.." no deck, no step")
      bag[19228]=1 upd() check(step("a",7907) and step("a",7907).can==on and not step("t",7907).can,who.." deck to use")
      if on then log[7907]=true rdy[7907]=true upd() check(step("a",7907).done and step("t",7907).can and not step("t",7907).done,who.." deck to hand in") log[7907]=nil rdy[7907]=nil end
      bag[19228]=nil upd() check(not step("t",7907),who.." deck gone")
    end
  else
    core.ShowTab("route") flush() check(find("Gold:"),who.." tracker")
    if level==60 then
      local c=core.state.current check(c.step.a and c.step.a[1]==96087,who.." weekly first "..c.step.text)
      for _,w in ipairs(ns.weekly) do log[w[1]]=true upd() local k=0 for i=1,3 do local s=core.state.current.step check(s.i and s.i[1]==w[2+1][i][1],who.." item "..s.text) bag[s.i[1]]=1 rdy[w[1]]=i==3 upd() end
        check(core.state.current.step.t,who.." turn in "..core.state.current.step.text) core.ShowTab("golddungeons") flush() check(find(w[3][1][2]),who.." weekly list") log[w[1]]=nil rdy[w[1]]=nil flag[w[1]]=true upd() check(not core.state.current.step.a,who.." weekly done") flag[w[1]]=nil for i=1,3 do bag[w[3][i][1]]=0 end end
      upd() core.ToggleSkip(core.state.current.step) flush() check(core.state.current.step.key=="gold:farm",who.." skipped week") clock=clock+700000 upd() check(core.state.current.step.a,who.." tick expired") core.ToggleSkip(core.state.current.step) flush()
    end
    if level==60 then -- handed in this session: done at once, open again after the weekly reset
      flag[96087]=nil ev.s_OnEvent(ev,"QUEST_TURNED_IN",96087) upd() check(core.QuestDone(96087),who.." weekly just handed in")
      clock=clock+700000 upd() check(not core.QuestDone(96087) and core.state.current.step.a,who.." weekly open after the reset") end
    flag[96087]=level==60 or nil upd() check(core.state.current.step.key=="gold:farm",who.." farm "..core.state.current.step.text)
    known[17187]=true upd() check(core.state.current.step.key=="gold:transmute",who.." transmute shows")
    local gf for _,f in ipairs(frames) do if f~=ev and f.s_OnEvent then gf=f end end gf.s_OnEvent(gf,"UNIT_SPELLCAST_SUCCEEDED","player","x",17187) flush() check(core.state.current.step.key=="gold:farm",who.." cooldown runs")
    gf.s_OnEvent(gf,"UNIT_SPELLCAST_SUCCEEDED","player","x",133) core.ShowTab("cooldowns") flush() check(find("ready in 47 hours"),who.." 47 hours")
    clock=clock+48*3600 upd() check(core.state.current.step.key=="gold:transmute",who.." ready again") core.ToggleSkip(core.state.current.step) flush()
    env.Auctionator={API={v1={GetAuctionPriceByItemID=function(_,i) return i==12360 and 1000000 or 100000 end}}} core.ShowTab("cooldowns") flush() check(find("+75g"),who.." profit") check(find("a loss of"),who.." loss")
    bag[12363]=3 core.ShowTab("selling") flush() check(find("Worth about |cffffd10030g"),who.." worth") env.Auctionator=nil
    gold=gold+100000 gf.s_OnEvent(gf,"PLAYER_MONEY") flush() check(find("earned 10g"),who.." earned")
    do local function same(a,b) a,b=a or {},b or {} if #a~=#b then return false end for i,x in ipairs(a) do if x~=b[i] then return false end end return true end local n,seen=0,{}
      for _,q in ipairs(ns.quests) do local r=RAW[q[1]] local w=who.." gold quest "..q[1].." " n=n+1 check(r and not r.hidden,w.."hidden") check(r and r[1]==q[3] and (r[3] or 0)==0,w.."level, class") check(r and same(q[8],r.any) and same(q[9],r.all) and same(q[10],r.ex),w.."before")
        local key=q[1]..(q[11] or "") check(not seen[key] and not (q[11] and seen[q[1]..""]),w.."twice") seen[key]=true for _,f in ipairs(q[8] or {}) do check(RAW[f],w.."unknown "..f) end check(q[5]>0 and q[5]<100 and q[6]>0 and q[6]<100,w.."place") end check(n>550,who.." gold quests "..n) end
    core.ShowTab("quests") flush() check((find("to take now")~=nil),who.." quests")
    local goal=level<50 and 100 or 1000 check(find("of "..goal),who.." goal") gold=goal*10000 upd() check(core.state.current==nil,who.." goal reached")
    core.ShowTab("farms") flush() local g=find("Goal: ") g.s_OnClick(g,"LeftButton") flush() check(core.state.current,who.." next goal") gold=goal*5000 upd()
  end
  for _,tab in ipairs(guide=="gold" and {"overview","farms","quests","cooldowns","selling","golddungeons","route","guides","options"} or {"overview","calendar","tickets","route","guides"}) do
    core.Activate(guide) core.ShowTab(tab) flush() for _,f in ipairs(frames) do local x=f.label and f.shown~=false and tostring(f.label.text):match("item %d+") if x then check(false,who.." bare "..x.." on "..tab) end end check(#rows()>3,who.." "..tab.." empty")
    for _,f in ipairs(rows()) do if f.data and f.shown~=false and f.data.click then f.s_OnEnter(f) f.s_OnClick(f,"LeftButton") flush() if core.guide.id~=guide then core.Activate(guide) flush() end core.ShowTab(tab) flush() end end end
  for _,i in ipairs{249426,3240,5134} do tip(env.GameTooltip,{id=i}) end
  for _,c in ipairs{guide,"calendar","tickets","farms","quests","cooldowns","selling","golddungeons","events","gold","reset","together"} do env.SlashCmdList.ATTUNEPATH(c) flush() end check(core.guide.id=="together",who.." back to together")
end
PLACES={}
-- the calendar against known dates
for _,f in ipairs{"Alliance","Horde"} do
  for _,l in ipairs{1,12,35,60} do
    for _,t in ipairs{{2026,12,15},{2026,12,29},{2026,12,31},{2027,1,1},{2027,1,2,5},{2027,1,2,7},{2027,1,3,14},{2027,1,4},{2027,1,10,23},{2027,1,11},{2027,2,3},{2027,2,9},{2027,5,20},{2027,12,14},{2028,2,29}} do run(f,"WARRIOR",l,{table.unpack(t)},"events") end
    for _,p in ipairs{"fishing","lunar","winter","faire"} do run(f,"MAGE",l,{2026,12,29},"events",p) run(f,"MAGE",l,{2027,1,3,15},"events",p) end end
  for _,c in ipairs{"WARRIOR","PALADIN"} do for _,l in ipairs{40,52,58,60} do run(f,c,l,{2026,12,29},"gold") end end end
local k={} for w,t in pairs(OUT) do if w:find("Horde/WARRIOR/60") or w:find("Alliance/MAGE/60") then k[#k+1]=w.."  "..t end end table.sort(k) print(table.concat(k,"\n"))
-- every pick-up and hand-in is where the quest data says it is (a step with one version of a quest per city: any of them)
local SPOTS,seen=dofile(S.."/data/places.lua"),{}
for _,l in ipairs(PLACES) do if not seen[l] then seen[l]=true
  local k,q,m,x,y=l:match("^(%a)|([%d,]+)|(%d+)|([%d.]+)|([%d.]+)$") local ok=false
  for id in q:gmatch("%d+") do local spot=SPOTS[tonumber(id)] local c=spot and spot[k] or {}
    for i=1,#c,3 do ok=ok or c[i]==0 or c[i]==tonumber(m) and math.sqrt((c[i+1]-x)^2+(c[i+2]-y)^2)<1 end end
  check(ok,"wrong place "..l) end end
print(checks.." checks, "..fails.." failures") os.exit(true,true)
