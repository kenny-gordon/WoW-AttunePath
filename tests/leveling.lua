-- Plays the leveling route to 60. Part 0-24: race, starting level and how much is earned from kills.
-- Part start: which guide a character opens on, new or with settings of an older version. Parts class1-3: the class quests of every class.
local dir,S=arg[1],arg[2]
math.randomseed(1) -- the same every time
local RAW={} for i,q in pairs(dofile(S.."/data/quests.lua")) do RAW[i]={req=q[1],race=q[2],all=q[3],any=q[4],class=q[6],l=q.l,xp=q.xp,ex=q.ex or {},bad=(q.bad or q.hidden)} end
local NEED={400,900,1400,2100,2800,3600,4500,5400,6500,7600,8800,10100,11400,12900,14400,16000,17700,19400,21300,23200,25200,27300,29400,31700,34000,36400,38900,41400,44300,47400,50800,54500,58600,62800,67100,71600,76100,80800,85700,90700,95800,101000,106300,111800,117500,123200,129100,135100,141200,147500,153900,160400,167100,173900,180800,187900,195000,202300,209800}
local fails,checks=0,0
local function check(c,m) checks=checks+1 if not c then fails=fails+1 if fails<25 then print("FAIL",m) end end return c end
local BIT={[1]=1,[2]=2,[3]=4,[4]=8,[5]=16,[6]=32,[7]=64,[8]=128,[95]=1<<32,[96]=1<<33,[44]=2}
local function run(race,faction,start,killf,saved,probe,klass)
  local who=race.."/"..faction.."/from"..start.."/kills"..killf
  local class=klass or "WARRIOR" local P={level=start,xp=0,map=1429} local part={} local q0 local clock=0
  local function OBJ(id) local r={} for i,o in ipairs(q0[id] and q0[id][7] or {}) do local f=part[id.."."..i] or false r[i]={text=(o[2] or "thing").." slain: "..(f and "3/3" or "1/3"),finished=f} end return r end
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
    IsComplete=function(q) return rdy[q] or false end,GetQuestObjectives=function(q) return OBJ(q) end}
  env.C_Item={GetItemCount=function(i) return bag[i] or 0 end,GetItemNameByID=function() end,RequestLoadItemDataByID=function() end,GetItemInfo=function() end,IsEquippedItem=function() return false end}
  local rep,inst,dead=0,nil,false env.UnitIsDeadOrGhost=function() return dead end
  env.GetInstanceInfo=function() if inst then return "Strat","party",0,0,0,0,0,329 end return "World","none",0,0,0,0,0,0 end
  env.C_Map={GetBestMapForUnit=function() return P.map end,GetMapInfo=function(m) assert(m>1400) return {name="Zone"..m} end,CanSetUserWaypointOnMap=function() return true end,SetUserWaypoint=function() wayCalls=wayCalls+1 end}
  env.C_SuperTrack={SetSuperTrackedUserWaypoint=function() end,SetSuperTrackedQuestID=function(q) assert(log[q]) end} env.UiMapPoint={CreateFromCoordinates=function(m,x,y) assert(m and x<1 and y<1) return {} end}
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

  env.UnitRace=function() return "x","y",race end env.UnitXP=function() return P.xp end env.UnitXPMax=function() return NEED[P.level] or 0 end env.GetTime=function() clock=clock+400 return clock end env.GetXPExhaustion=function() return nil end
  local function idx() local l={} for q in pairs(log) do l[#l+1]=q end table.sort(l) return l end
  env.C_QuestLog.GetNumQuestLogEntries=function() return #idx()+1 end env.C_QuestLog.GetInfo=function(i) if i==1 then return {isHeader=true} end return {questID=idx()[i-1]} end
  local ns,packns,loaded={},{},{}
  local PK={"AttunePath","AttunePath_Onyxia","AttunePath_Leveling","AttunePath_Tier05","AttunePath_RaidPrep"}
  local function slurp(p) local h=assert(io.open(p)) local s=h:read("a") h:close() return s end
  local function files(d,n) for f in slurp(dir.."/"..d.."/"..d..".toc"):gmatch("\n(%w+%.lua)") do assert(load(slurp(dir.."/"..d.."/"..f),"@"..d.."/"..f,"t",env))(d,n) end end
  local function meta(i,k) local d=PK[i] if not d then return "" end return slurp(dir.."/"..d.."/"..d..".toc"):match("\n## "..k:gsub("%-","%%-")..": ([^\r\n]+)") end
  local unticked={} env.UnitName=function() return "Me" end
  env.C_AddOns={GetAddOnEnableState=function(d,who) assert(type(d)=="string" and who=="Me") return unticked[d] and 0 or 2 end,GetNumAddOns=function() return #PK end,GetAddOnMetadata=meta,GetAddOnInfo=function(i) return PK[i] end,
    LoadAddOn=function(d) if not loaded[d] then loaded[d]=true packns[d]={} files(d,packns[d]) end return true end}
  files("AttunePath",ns)

  local ev for _,f in ipairs(frames) do if f.s_OnEvent and not ev then ev=f end end
  env.AttunePathDB=saved ev.s_OnEvent(ev,"ADDON_LOADED","AttunePath")
  -- quest table for the objective stub
  q0={} ev.s_OnEvent(ev,"PLAYER_LOGIN")
  if probe then while #timers>0 do table.remove(timers,1)() end probe(ns,env,who,frames,function() while #timers>0 do table.remove(timers,1)() end end) return end
  local core=ns ns=packns.AttunePath_Leveling
  if not check(ns and core.guide.id=="level",who.." leveling is the default") then return end
  q0=(faction=="Horde" and ns.dataHorde or ns.dataAlliance)().quests
  local function flush() while #timers>0 do table.remove(timers,1)() end end flush()
  local function gain(x) P.xp=P.xp+x local up while P.level<60 and P.xp>=NEED[P.level] do P.xp=P.xp-NEED[P.level] P.level=P.level+1 up=true end ev.s_OnEvent(ev,"PLAYER_XP_UPDATE") if up then ev.s_OnEvent(ev,"PLAYER_LEVEL_UP") end end
  local n,done,wait,grind,maxlog,offs,qxp=0,0,0,0,0,0,0
  if start==35 then core.SetGoal("level","level",30) flush() check(core.state.current==nil,who.." goal reached") core.SetGoal("level","level",40) flush() check(core.state.current~=nil,who.." goal 40") for _,v in ipairs(core.state.stops) do check(v.extra or v.stop.from<40,who.." stop past the goal") end core.SetGoal("level","level",60) flush() end
  while true do
    core.Refresh() flush() if n%25==0 then core.ShowTab(({"route","dungeons","tips","guides"})[n//25%4+1]) flush() end
    local cur=core.state.current if not cur then break end
    n=n+1 if n>3000 then check(false,who.." stuck at "..cur.step.text.." level "..P.level) break end
    local s=cur.step check(core.Place(s),who.." place")
    if s.at[1]>1400 then P.map=s.at[1] end
    if cur.wait then wait=wait+1 check(s.a and P.level<RAW[s.a].req,who.." bad wait") grind=grind+NEED[P.level]-P.xp gain(NEED[P.level]-P.xp)
    elseif not check(cur.can,who.." not doable: "..s.text) then break
    elseif s.lvl then grind=grind+NEED[P.level]-P.xp gain(NEED[P.level]-P.xp)
    elseif s.a then local r=RAW[s.a] check(not r.bad and r.class==0,who.." unavailable quest "..s.a) check(P.level>=r.req,who.." level for "..s.a)
      check(r.race==0 or r.race&BIT[race]~=0,who.." race for "..s.a) check(not flag[s.a] and not log[s.a],who.." repeat "..s.a)
      local ok=#r.any==0 for _,p in ipairs(r.any) do ok=ok or flag[p] end for _,p in ipairs(r.all) do ok=ok and flag[p] end check(ok,who.." prereq for "..s.a)
      for _,e in ipairs(r.ex) do check(not flag[e] and not log[e],who.." exclusive "..s.a) end
      log[s.a]=true if #q0[s.a][7]==0 then rdy[s.a]=true end local c=#idx() if c>maxlog then maxlog=c end
    elseif s.o then check(log[s.o],who.." objective without quest") part[s.key]=true local all=true for i in ipairs(q0[s.o][7]) do all=all and part[s.o.."."..i] end
      if not s.part or all then rdy[s.o]=true end gain(math.floor((NEED[P.level] or 0)*killf*math.random()))
    else check(log[s.t] and rdy[s.t],who.." hand in not ready "..s.t) log[s.t]=nil rdy[s.t]=nil flag[s.t]=true done=done+1
      local r=RAW[s.t] local x=math.floor(r.xp*math.min(10,math.max(5,2*(r.l-P.level)+20))/10) check(ns.XPFor(s.t)==x,who.." xp") if P.level-r.l>5 then offs=offs+1 end
      qxp=qxp+x ev.s_OnEvent(ev,"QUEST_TURNED_IN",s.t) if P.level<60 then gain(x) end end
  end
  check(P.level==60,who.." ended at "..P.level) check(next(log)==nil,who.." quests left on log")
  do -- turning guides off
    env.SlashCmdList.ATTUNEPATH("guides") flush()
    local function row(t) for _,f in ipairs(frames) do if f.label and f.shown~=false and f.label.text and f.label.text:find(t,1,true) and f.label.text:find("9dlevel") then return f end end end
    local function off(n) core.UpdateUI() row(n).data.click("RightButton") flush() end
    off("Leveling 1-60") check(core.guide.id=="together" and #core.members==3 and core.IsOff("level"),who.." off switches guide")
    off("Raid prep") check(core.guide.id=="together" and #core.members==2,who.." together without raid")
    off("Tier 0.5") check(core.guide.id=="ony",who.." one shared left") off("Onyxia att") check(core.guide==nil and core.state==nil,who.." all off")
    core.Refresh() flush() core.ToggleWindow() core.ToggleWindow() flush() for _,c in ipairs{"way","hud","hud","tips2","auto","auto","both","options","","","guides"} do env.SlashCmdList.ATTUNEPATH(c) flush() end check(core.guide==nil,who.." both with none on") ev.s_OnEvent(ev,"QUEST_LOG_UPDATE") flush()
    row("Leveling 1-60").data.click("LeftButton") flush() check(core.guide.id=="level" and not core.IsOff("level"),who.." on again")
    core.packs=nil unticked.AttunePath_Onyxia=true check(#core.Packs()==3,who.." unticked hidden") core.packs=nil unticked={} check(#core.Packs()==4,who.." ticked shown") core.db.off={} end
  local t=os.clock() for i=1,20 do core.Evaluate() end t=(os.clock()-t)/20*1000
  -- interface: skip, other guide and back, all buttons
  core.ShowTab("route") flush()
  for _,f in ipairs(frames) do if f.data and f.data.click and f.shown~=false then f.s_OnEnter(f) f.s_OnClick(f,"LeftButton") flush() end end
  for _,c in ipairs{"attune","rep","level","tips","dungeons","guides","guide attune","ony","both","gear","raid","enchants","resist","raids","level","way","hud","hud","nonsense","reset"} do env.SlashCmdList.ATTUNEPATH(c) flush() end
  check(core.guide.id=="level" and core.db.guide=="level",who.." switched back")
  print(("%-28s steps %4d quests %3d gaps %3d waits %3d maxlog %2d quest xp %d%% late %d eval %.1fms"):format(who,n,done,grind//1000,wait,maxlog,100*qxp//4084700,offs,t))
end
local R={{1,"Alliance"},{3,"Alliance"},{4,"Alliance"},{7,"Alliance"},{95,"Alliance"},{2,"Horde"},{5,"Horde"},{6,"Horde"},{8,"Horde"},{96,"Horde"}}
local pick=arg[3] for i,r in ipairs(R) do if true then
 for j,c in ipairs{{1,0.03},{1,0.10},{1,0},{23,0.03},{35,0.03},{47,0.03}} do if ((i-1)*6+j)%24==tonumber(pick) and fails<25 then run(r[1],r[2],c[1],c[2]) end end end end
if pick=="start" then
  -- the dungeon list: versions of one quest are one line, and doing one of them finishes the dungeon
  for f,race in pairs{Horde=2,Alliance=1} do for _,d in ipairs{{"Gnomeregan",30,"The Sparklematic 5200!",{2951,2952,4601,4602,4605,4606},4602},{"Alcaz Prison",48,"State Secrets",{96376,96377,96379},96379}} do
    run(race,f,d[2],0,nil,function(ns,env,who,frames,flush)
      local open={} for _,q in ipairs(d[4]) do open[q]=true end open[d[5]]=nil
      env.C_QuestLog.IsQuestFlaggedCompleted=function(q) return not open[q] end
      ns.Activate("level") flush() ns.ShowTab("dungeons") flush()
      local lines,done=0,false for _,w in ipairs(frames) do local t=w.label and w.shown~=false and tostring(w.label.text) or ""
        if t:find(d[3],1,true) then lines=lines+1 end if t:find("ff6f9f6f"..d[1],1,true) then done=true end end
      check(lines==1,who.." "..d[3].." on "..lines.." lines") check(done,who.." "..d[1].." finished") end) end end
  -- Upper Blackrock Spire is needed until Lord Valthalak is done
  run(2,"Horde",60,0,nil,function(ns,env,who,_,flush) local flags={[8961]=true} env.C_QuestLog.IsQuestFlaggedCompleted=function(q) return flags[q] or false end
    ns.Activate("t05") flush() local function seal() for _,l in ipairs(ns.guides.t05.also()) do if l[2]:find("Seal of Ascension") then return l[1] end end end
    check(seal()==false,who.." seal still needed") flags[8995]=true check(seal()==true,who.." seal done") end)
  local function opens(level,saved,want,label) local db
    run(5,"Horde",level,0,saved,function(ns,env,who) db=ns.db check(ns.guide and ns.guide.id==want,label.." at "..level.." opens "..tostring(ns.guide and ns.guide.id).." instead of "..want) end) return db end
  for _,l in ipairs{1,30,54,55,60} do local low=l<55 and "level" or "together"
    opens(l,nil,low,"new character") opens(l,{chains="both"},low,"first version") opens(l,{guide="attune",filter={}},low,"second version") opens(l,{guide="together"},low,"never picked")
    opens(l,{chains="ony"},"ony","Onyxia picked in the first version") opens(l,{guide="t05"},"t05","Tier 0.5 picked") opens(l,{guide="together",picked=true},"together","picked together")
    opens(l,{guide="together",off={level=true}},"together","leveling turned off")
    -- a pick in the game stays, also after the next login
    local db run(5,"Horde",l,0,{chains="both"},function(ns,env) env.SlashCmdList.ATTUNEPATH("together") if l<55 then check(ns.db.picked,"pick is kept at "..l) end db=ns.db end)
    opens(l,db,"together","picked by command")
    -- the Guides tab greys out what is above your level, and it still opens
    run(5,"Horde",l,0,nil,function(ns,env,who,frames,flush) ns.Activate("level") ns.ShowTab("guides") flush()
      local function card(x) for _,f in ipairs(frames) do if f.data and f.data.click and f.label and f.shown~=false and tostring(f.label.text):find(x,1,true) then return f end end end
      for x,from in pairs{Together=55,["Onyxia attunement"]=55,["Tier 0.5 set"]=55,["Raid prep"]=58} do local c=card(x) check(c,"card "..x)
        check((tostring(c.label.text):find("7f7f7f")~=nil)==(l<from),x.." grey at "..l) check((c.data.tip:find("Meant for level "..from)~=nil)==(l<from),x.." tip at "..l)
        check((tostring(c.right.text):find("from level "..from)~=nil)==(l<from),x.." label at "..l) end
      check(not tostring(card("Leveling 1-60").label.text):find("7f7f7f"),"Leveling is not grey at "..l)
      card("Onyxia attunement").s_OnClick(card("Onyxia attunement"),"LeftButton") flush() check(ns.guide.id=="ony","opens anyway at "..l)
      ns.ShowTab("guides") flush() check(not tostring(card("Onyxia attunement").label.text):find("7f7f7f"),"showing now is not grey at "..l) end)
    db=opens(l,{chains="both"},low,"twice") opens(l,db,low,"second login")
  end
end
local third=tonumber(pick:match("^class(%d)$"))
if third then
  local CLASS={WARRIOR=1,PALADIN=2,HUNTER=4,ROGUE=8,PRIEST=16,SHAMAN=64,MAGE=128,WARLOCK=256,DRUID=1024}
  local SPOTS=dofile(S.."/data/places.lua")
  -- places the database has in another zone or not at all: inside a dungeon, a tome in your bags, a spirit you call yourself
  local OWN={[79946]=true,[79963]=true,[79970]=true,[94503]=true,[94505]=true}
  -- a character with a quest log of its own: go(level) does every class quest step that can be done and gives what was done
  local function player(ns,env,flags,flush) local me={log={},rdy={},level=1,order={}}
    env.C_QuestLog.IsQuestFlaggedCompleted=function(q) return flags[q] or false end env.C_QuestLog.IsOnQuest=function(q) return me.log[q] or false end
    env.C_QuestLog.IsComplete=function(q) return me.rdy[q] or false end env.C_QuestLog.GetQuestObjectives=function() return {} end env.UnitLevel=function() return me.level end
    function me.rows(open) local r={} ns.Refresh() flush() for _,v in ipairs(ns.state.stops) do if v.stop.class then for _,row in ipairs(v.steps) do if not open or not row.done then r[#r+1]=row end end end end return r end
    function me.titles() local t={} for _,row in ipairs(me.rows(true)) do t[row.view.stop.class]=true end return t end
    return me end
  local met,quests={},0
  for i,r in ipairs(R) do if i%3+1==third then for class,bit in pairs(CLASS) do run(r[1],r[2],1,0,nil,function(ns,env,who,_,flush)
    who=class.." "..who ns.Activate("level") flush() local flags={} local me=player(ns,env,flags,flush) local got={}
    for _,level in ipairs{1,4,5,10,12,14,15,16,18,20,22,26,30,31,35,40} do me.level=level local n=0
      while true do local now for _,row in ipairs(me.rows()) do check(row.step.opt and row.view.extra,who.." class quests are optional") if row.can and not now then now=row end end
        if not now then break end n=n+1 if n>200 then check(false,who.." stuck at "..now.step.text) break end
        local s=now.step local id=s.quest local raw=RAW[id] check(#s.text>5 and not s.text:find("nil") and s.at[4],who.." text "..id)
        if s.a then quests=quests+1 met[id]=true check(raw and not raw.bad,who.." not in this game "..id) check(raw.class==bit,who.." class of "..id) check(raw.race==0 or raw.race&BIT[r[1]]~=0,who.." race of "..id)
          check(level>=raw.req,who.." level of "..id) if type(s.a)=="number" then local ok=#raw.any==0 for _,p in ipairs(raw.any) do ok=ok or flags[p] end for _,p in ipairs(raw.all) do ok=ok and flags[p] end check(ok,who.." needs another quest before "..id)
            for _,e in ipairs(raw.ex) do check(not flags[e] and not me.log[e],who.." exclusive "..id) end end
          check(not flags[id] and not me.log[id],who.." twice "..id) me.log[id]=true local more=false for _,x in ipairs(now.view.stop.steps) do more=more or x.o==id end if not more then me.rdy[id]=true end
        elseif s.o then check(me.log[id],who.." objective without quest") me.rdy[id]=true
        else check(me.rdy[id],who.." hand in not ready "..id) me.log[id],me.rdy[id]=nil,nil flags[id]=true got[now.view.stop.class]=true end
        if not s.o and not OWN[id] and not s.at[4]:find("in your bags") then local spots=SPOTS[id] and SPOTS[id][s.a and "a" or "t"] or {} local ok=false
          for i=1,#spots,3 do ok=ok or spots[i]==s.at[1] and math.abs(spots[i+1]-s.at[2])<.1 and math.abs(spots[i+2]-s.at[3])<.1 end check(ok,who.." place of "..id.." "..s.text) end
      end end
    check(next(me.log)==nil,who.." quests left on log")
    for _,row in ipairs(me.rows(true)) do check(false,who.." never done: "..row.step.text) break end
    for _,chain in ipairs(ns.guides.level and ns.route or {}) do if chain.class then check(got[chain.class],who.." has "..chain.class) end end end,class) end end end
  local all=0 for id in pairs(met) do all=all+1 end print(all.." class quests, "..quests.." times accepted")
  -- characters in the middle of it: race, side, class, level, quests done, what is still open, what is not
  if third==1 then for _,c in ipairs{
    {2,"Horde","HUNTER",19,{6062,6083,6082,6081},{},{"Your pet"}}, {2,"Horde","HUNTER",19,{6081},{},{"Your pet"}}, {2,"Horde","HUNTER",19,{},{"Your pet"},{}},
    {5,"Horde","PRIEST",30,{},{"Touch of Weakness","Dark Sacrifice"},{"A robe","Hex of Weakness"}}, {5,"Horde","PRIEST",30,{5663,5646},{},{"Touch of Weakness","Dark Sacrifice"}},
    {5,"Horde","PALADIN",25,{},{"Redemption","Wolfsbane","The Moonsilver Blade","Riding and your warhorse"},{"Cloak of the Divine Storm"}},
    {1,"Alliance","PALADIN",25,{1788},{"Sense Undead and Verigan's Fist","Cloak of the Divine Storm"},{"Redemption","Wolfsbane"}}, {5,"Horde","PALADIN",45,{},{"Redemption"},{"Wolfsbane","The Moonsilver Blade"}},
    {8,"Horde","SHAMAN",22,{1518,1527},{"Water totem","Air totem"},{"Earth totem","Fire totem"}}, {3,"Alliance","SHAMAN",60,{},{"Earth totem","Fire totem","Water totem","Air totem"},{}},
    {4,"Alliance","DRUID",20,{6001},{"Cat Form","Aquatic Form"},{"Bear Form"}}, {2,"Horde","WARRIOR",60,{},{"Berserker Stance"},{"Whirlwind weapon","Brutal Armor"}}} do
    run(c[1],c[2],c[4],0,nil,function(ns,env,who,frames,flush) who=c[3].." "..who ns.Activate("level") flush() local flags={} for _,q in ipairs(c[5]) do flags[q]=true end
      local me=player(ns,env,flags,flush) me.level=c[4] local open=me.titles()
      for _,t in ipairs(c[6]) do check(open[t],who.." shows "..t) end for _,t in ipairs(c[7]) do check(not open[t],who.." still shows "..t) end
      if #c[6]==0 then check(next(open)==nil,who.." has nothing left") end
      -- skipping one takes the rest of its chain away; the tracker says what is ready
      local first for _,row in ipairs(me.rows(true)) do if row.can and not row.view.stop.gear then first=first or row end end
      local function line() ns.UpdateUI() for _,f in ipairs(frames) do local t=f.label and f.shown~=false and tostring(f.label.text) or "" if t:find("Class quest:|r",1,true) then return true end end return false end
      local own=ns.state.current~=nil and first~=nil if own then check(line(),who.." tracker line") end if not first then check(not line(),who.." no tracker line") end
      if first then ns.ToggleSkip(first.step) flush() for _,row in ipairs(me.rows(true)) do check(row.view.stop.class~=first.view.stop.class,who.." skipped chain goes") end end
    end,c[3]) end end
end
if pick=="24" then run(44,"Horde",1,0.03) end
print(checks.." checks, "..fails.." failures") os.exit(true,true)
