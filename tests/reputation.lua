-- Plays the reputation guide, alone and with the others. Part: RA1-RA4 (Alliance), RH1-RH4 (Horde).
local dir,S=arg[1],arg[2] local RAW=dofile(S.."/data/quests.lua")
local fails,checks=0,0
local function check(c,m) checks=checks+1 if not c then fails=fails+1 if fails<25 then print("FAIL",m) end end return c end
local function L(q) return type(q)=="table" and q or {q} end
local function run(faction,guide,fac,target,start,level)
  local who=table.concat({faction,guide,tostring(fac),tostring(target),start,level},"/")
  local class="WARRIOR" local P={level=level} local clock=0 local worn={}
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

  env.GetMoney=function() return 5000000 end local reps={[fac=="auto" and 529 or fac]=start}
  env.C_Reputation={GetFactionDataByID=function(f) local v=reps[f] if v==nil then return nil end return {reaction=4,currentStanding=v} end}
  env.GetInventoryItemLink=function(u,s) assert(u=="player") local w=worn[s] return w and ("|cffa335ee|Hitem:1234:"..(w.e or "").."::::|h[x]|h|r") or nil end
  env.C_Item.GetItemInfoInstant=function(l) return 1,"","",worn.two and "INVTYPE_2HWEAPON" or "INVTYPE_WEAPON" end
  local tree=nil
  env.C_ClassTalents={GetActiveConfigID=function() return tree and 5 or nil end} env.C_Traits={GetConfigInfo=function() return {treeIDs={9}} end,GetGroupDisplayInfoByTreeID=function() return {{groupID=33,orderIndex=3},{groupID=11,orderIndex=1},{groupID=22,orderIndex=2}} end,GetTreeNodes=function() return {1,2,3} end,GetNodeInfo=function(c,n) return {groupIDs={n*11},ranksPurchased=n==tree and 31 or 10} end}
  env.UnitResistance=function() return 0,42,42,0 end env.GetNumSavedInstances=function() return 1 end env.GetSavedInstanceInfo=function() return "Hyjal Summit",1,200000,1,true end
  env.GetNumSavedInstances=function() return 0 end
  local ns,packns,loaded={},{},{}
  local PK={"AttunePath","AttunePath_Onyxia","AttunePath_Tier05","AttunePath_RaidPrep","AttunePath_Reputation"}
  local function slurp(p) local h=assert(io.open(p)) local s=h:read("a") h:close() return s end
  local function files(d,n) for f in slurp(dir.."/"..d.."/"..d..".toc"):gmatch("\n(%w+%.lua)") do assert(load(slurp(dir.."/"..d.."/"..f),"@"..d.."/"..f,"t",env))(d,n) end end
  local function meta(i,k) local d=PK[i] if not d then return "" end return slurp(dir.."/"..d.."/"..d..".toc"):match("\n## "..k:gsub("%-","%%-")..": ([^\r\n]+)") end
  local unticked={} env.UnitName=function() return "Me" end
  env.C_AddOns={GetAddOnEnableState=function(d,who) assert(type(d)=="string" and who=="Me") return unticked[d] and 0 or 2 end,GetNumAddOns=function() return #PK end,GetAddOnMetadata=meta,GetAddOnInfo=function(i) return PK[i] end,
    LoadAddOn=function(d) if not loaded[d] then loaded[d]=true packns[d]={} files(d,packns[d]) end return true end}
  files("AttunePath",ns)

  local ev for _,f in ipairs(frames) do if f.s_OnEvent and not ev then ev=f end end
  env.AttunePathDB={guide=guide,goals={rep={faction=fac,["to"..tostring(fac)]=target},t05=guide=="rep" and {stage=4} or nil}} ev.s_OnEvent(ev,"ADDON_LOADED","AttunePath") ev.s_OnEvent(ev,"PLAYER_LOGIN")
  local function flush() local n=0 while #timers>0 do n=n+1 assert(n<60,"refresh loop") table.remove(timers,1)() end end flush()
  local core,R=ns,packns.AttunePath_Reputation if not check(R and core.guide.id==guide,who.." opens") then return end
  local id=fac=="auto" and 529 or fac local goal=target or R.faction_by[id].best
  local function rowOf(x) for _,f in ipairs(frames) do if f.label and f.shown~=false and tostring(f.label.text):find(x,1,true) then return f end end end
  local function pages() for _,tab in ipairs{"overview","standings","repways","rewards","route","shopping"} do core.ShowTab(tab) flush() for _,f in ipairs(frames) do local x=f.label and f.shown~=false and tostring(f.label.text):match("item %d+") if x then check(false,who.." bare "..x.." on "..tab) end end end end
  pages()
  local function allowed(q) local w=RAW[q] if not w then return false,"unknown" end if w[1]>level then return false,"level" end
    if w[2]~=0 and w[2]~=8589934770 and w[2]~=4294967373 or w[2]==(faction=="Horde" and 4294967373 or 8589934770) then return false,"side" end
    local ok=#w[4]==0 for _,p in ipairs(w[4]) do ok=ok or flag[p] end for _,p in ipairs(w[3]) do ok=ok and flag[p] end if not ok then return false,"prereq" end
    if w[7] and w[7][1]==id and (reps[id] or 0)<w[7][2] then return false,"standing" end return not flag[q],"done" end
  -- the plan adds up
  local p=R.plan if check(p,who.." plan") and level>=R.faction_by[id].level then local sum=p.bags+p.quests for _,f in ipairs(p.fill) do sum=sum+f[2] end check(sum>=p.left-1,who.." covers "..sum.."/"..p.left) check(p.left==math.max(0,goal-start),who.." left") if p.gap>0 then check(math.abs(sum-p.left)<1,who.." exact "..sum) end end
  if guide=="rep" then
    local n,done,filled=0,0,0
    while true do core.Refresh() flush() local cur=core.state.current if not cur then break end if fac=="auto" then id=R.plan.faction.id goal=R.target p=R.plan end
      n=n+1 if n>330 then check(false,who.." stuck "..cur.step.text) break end local s=cur.step
      if not check(cur.can,who.." not doable: "..s.text) then break end check(core.Place(s),who.." place "..s.text)
      if n%13==0 then core.ShowTab(({"overview","route","repways"})[n//13%3+1]) flush() end
      if s.fill then filled=filled+1 check((reps[id] or 0)>=s.fill[1] or filled>1 or p.gap>0,who.." fill early") reps[id]=math.min(s.fill[2],goal)
      elseif s.reach then check((reps[id] or 0)<s.reach,who.." reach early") reps[id]=s.reach
      elseif s.o then check(log[s.o],who.." objective without quest "..s.text) rdy[s.o]=true
      else if s.t then local t for _,q in ipairs(L(s.t)) do t=t or log[q] and q end if not check(t,who.." hand-in without quest "..s.text) then break end log[t]=nil rdy[t]=nil flag[t]=true done=done+1 reps[id]=(reps[id] or 0)+(RAW[t][5][id] or 0) check(R.Worth(t)==(RAW[t][5][id] or 0),who.." worth "..t) end
        if s.a then for i,q in ipairs(L(s.a)) do if i==1 then local ok,why=allowed(q) check(ok,who.." may not accept "..q.." "..tostring(why)) log[q]=true end end end end end
    check((reps[id] or 0)>=goal or level<R.faction_by[id].level or level<60,who.." ended at "..tostring(reps[id])) check(core.state.main==0 or core.state.current==nil,who.." finished")
    core.ShowTab("overview") flush() check(rowOf("reached.") or level<60,who.." says reached")
    -- giving a farther goal starts it again
    if R.faction_by[id].max and level==60 then core.PlanReputation(id,42000) flush() check(R.target==9000,who..' stops at Honored') elseif goal<42000 and level==60 then core.PlanReputation(id,42000) flush() check(core.state.current~=nil,who.." goes on to Exalted") check(#R.plan.fill>0,who.." fill to Exalted") end
    -- every item a step names gets a button; none may be touched in combat
    if g_items==nil then g_items={} end local key=faction..id if level==60 and not g_items[key] then g_items[key]=true
      for q in pairs(flag) do flag[q]=nil end reps[id]=start core.PlanReputation(id,R.faction_by[id].max or 42000) flush()
      local guard=0 while core.state.current and guard<200 do guard=guard+1 local row=core.state.current local s=row.step
        local use=type(s.use)=="table" and s.use[1] or s.use local special=not use and s.o if use then bag[use]=1 end if special then env.SPECIAL[s.o]=77 bag[77]=2 end
        core.Refresh() flush() if core.state.current.step==s and (use or special) then local b=rawget(env,"AttunePathItem1") check(b and b.shown~=false and b.at.item1=="item:"..(use or 77),who.." button "..s.text)
          env.FIGHT=true core.SetFighting(true) flush() env.FIGHT=false core.SetFighting(false) flush() check(b.shown~=false,who.." button after the fight")
          core.db.calm=true core.Refresh() flush() check(b.driver=="[combat] hide; show",who.." calm") core.db.calm=nil core.SetOption("noItems",true) flush() check(b.shown==false,who.." buttons off") core.SetOption("noItems",nil) flush() check(b.shown~=false,who.." buttons on")
          local real=env.GetInstanceInfo env.GetInstanceInfo=function() return "WSG","pvp",0,0,0,0,0,489 end core.EnterWorld() check(b.shown==false,who.." button in a battleground") core.ToggleTracker() check(b.shown~=false,who.." button with the key")
          env.FIGHT=true core.ToggleTracker() env.FIGHT=false core.UpdateUI() check(b.shown==false,who.." button after a fight there") env.GetInstanceInfo=real core.EnterWorld() check(b.shown~=false,who.." button back") BUT=(BUT or 0)+1 end
        if use then bag[use]=nil end bag[77]=nil env.SPECIAL={} 
        if s.fill then break elseif s.reach then reps[id]=s.reach elseif s.o then rdy[s.o]=true else for _,q in ipairs(L(s.t)) do log[q]=nil rdy[q]=nil flag[q]=true end if s.a then log[L(s.a)[1]]=true end end core.Refresh() flush() end end
    OUT=OUT or {} OUT[#OUT+1]=("%-46s steps %3d quests %2d"):format(who,n,done)
  else local n,seen,rep=0,{},0 for _,v in ipairs(core.state.stops) do for _,r in ipairs(v.steps) do n=n+1 local s=r.step if s.a or s.t or s.o then local k=tostring(L(s.t or 0)[1])..":"..tostring(L(s.a or 0)[1])..":"..tostring(L(s.o or 0)[1]) check(not seen[k],who.." twice: "..s.text) seen[k]=true end if s.c=="rep" then rep=rep+1 end end end
    check(#core.members==4,who.." members "..#core.members) check((rep>0)==(R.plan.left>0),who.." rep steps "..rep) check(core.state.total.t05>30 and core.state.total.raid>20,who.." others stay")
    local a=core.route for i=1,#a-1 do check(a[i].order<a[i+1].order,who.." order") end
    if fac=="auto" then check(R.plan.faction.id==529,who.." picks Argent Dawn") reps[529]=9000 core.Refresh() flush() check(R.plan and R.plan.faction.id==2819,who.." then the Watchers") reps[2819]=9000 core.Refresh() flush() check(R.plan==nil and core.state.total.rep==0,who.." then nothing") pages() reps[529]=100 core.Refresh() flush() check(R.plan and R.plan.faction.id==529,who.." back") end end
  -- hand-ins, run measuring, clicking everything
  if id==529 then reps[529]=1000 core.PlanReputation(529,9000) flush() bag[12841]=25 bag[12840]=19 bag[12843]=2 bag[12844]=1 bag[13920]=1 core.Refresh() flush() check(R.plan.bags==275,who.." bags "..R.plan.bags)
    local function pew() ev.s_OnEvent(ev,"PLAYER_ENTERING_WORLD") flush() end reps[529]=1000 inst=true pew() reps[529]=1200 inst=nil dead=true pew() dead=false inst=true pew() reps[529]=1500 inst=nil pew()
    check(core.db.runs and core.db.runs[529][1].rep==500 and not core.db.run,who.." run tracking") core.ShowTab("overview") flush() check(level<50 or rowOf("runs like your last"),who.." counts runs")
    -- from beta1 and beta2, runs that fell apart, one-time quests, runs before Revered
    core.db.runs=nil core.db.lastRun={name="Old",rep=775} pew() check(core.db.lastRun==nil and core.LastRun(529).rep==775,who.." run from beta1")
    core.db.runs=nil core.db.run={id=329,name="x",rep=5} pew() check(core.db.run==nil and core.LastRun(529)==nil,who.." old run dropped")
    local function go(n,q) inst=true pew() if q then ev.s_OnEvent(ev,"QUEST_TURNED_IN",8945) end reps[529]=reps[529]+n inst=nil pew() end reps[529]=0
    go(976) go(1418,true) go(30) go(916) go(886) local l,u,c=core.LastRun(529) check(l.rep==886 and u==916 and c==5,who.." usual run "..tostring(u)) check(core.db.runs[529][4].rep==1018,who.." one-time quest left out") go(900) check(#core.db.runs[529]==5,who.." keeps five")
    check(core.LastRun(529,true)==nil,who.." none at Revered") reps[529]=21000 go(300) check(core.LastRun(529,true).rep==300,who.." Revered run") reps[529]=1500
    -- the Baron's clock
    local function fire(e,...) for _,f in ipairs(frames) do if f.s_OnEvent and f~=ev then f.s_OnEvent(f,e,...) end end ev.s_OnEvent(ev,e,...) flush() end
    local function T() local f=rawget(env,"AttunePathTimer") return f and f.shown~=false and f.time.text or nil end
    local db=core.db env.AURA={[27861]={expirationTime=env.NOW+2700}} fire("UNIT_AURA","player") check(db.baron==nil,who.." no clock outside")
    inst=true fire("PLAYER_ENTERING_WORLD") check(T() and T():find("45:00"),who.." clock starts "..tostring(T())) check(env.TICK,who.." ticks")
    env.NOW=env.NOW+2150 env.TICK.f() check(T():find("ff9040") and T():find("9:10"),who.." ten minutes "..T()) env.NOW=env.NOW+300 env.TICK.f() check(T():find("ff4040") and T():find("4:10"),who.." five minutes")
    env.FIGHT=true fire("UNIT_AURA","player") env.FIGHT=false check(T():find("4:10"),who.." combat hides the effect only") env.AURA={} fire("UNIT_AURA","player") check(T(),who.." goes on after a death")
    inst=nil dead=true fire("PLAYER_ENTERING_WORLD") check(T(),who.." runs for a ghost") dead=false fire("PLAYER_ENTERING_WORLD") check(not T() and db.baron,who.." hidden outside") inst=true fire("PLAYER_ENTERING_WORLD") check(T(),who.." back inside")
    core.SetOption("noClock",true) flush() check(not T(),who.." clock off") core.SetOption("noClock",nil) flush() check(T(),who.." clock on")
    env.AURA={[27861]={expirationTime=env.NOW+250}} fire("ENCOUNTER_END",483,"x",1,5,1) check(db.baron,who.." other boss") fire("ENCOUNTER_END",484,"x",1,5,0) check(db.baron,who.." wipe") fire("ENCOUNTER_END",484,"x",1,5,1) check(not db.baron and not T() and not rawget(env,"TICK"),who.." Baron down")
    fire("UNIT_AURA","player") check(not db.baron,who.." does not start again after the kill") env.AURA={[27861]={}} fire("PLAYER_REGEN_ENABLED") check(not db.baron,who.." nor without a time")
    env.AURA={[27861]={expirationTime=env.NOW+2700}} fire("UNIT_AURA","player") check(db.baron,who.." next run") env.AURA={} env.NOW=env.NOW+2710 env.TICK.f() check(T():find("0:00"),who.." too late") env.NOW=env.NOW+100 env.TICK.f() check(not db.baron and not T(),who.." clears")
    env.SlashCmdList.ATTUNEPATH("baron") check(T() and T():find("45:00"),who.." by hand") env.SlashCmdList.ATTUNEPATH("baron") check(not db.baron,who.." stopped by hand") inst=nil fire("PLAYER_ENTERING_WORLD") reps[529]=1500 core.db.runs=nil db.baronDone=nil CLOCK=(CLOCK or 0)+1
    core.Refresh() flush() env.GameTooltip.line=nil tip(env.GameTooltip,{id=12841}) check(env.GameTooltip.line,who.." tooltip") end
  if R.faction_by[id].writs and level==60 and guide=="rep" then for q in pairs(log) do log[q]=nil end for _,q in ipairs{98247,98248,100360,100361,100362,100363} do flag[q]=true end reps[id]=9000 core.PlanReputation(id,42000) flush() local function at() return core.Place(core.state.current.step)[4] end
    check(at():find("Kum'isha"),who.." writ stop "..at()) log[94262]=true core.Refresh() flush() check(at():find("Spek"),who.." writ held "..at()) log[94319]=true rdy[94319]=true core.Refresh() flush() check(at():find("Hastings"),who.." writ ready "..at()) log[94262]=nil log[94319]=nil rdy[94319]=nil core.Refresh() flush() end
  for _,f in ipairs(R.factions) do core.ShowTab("standings") flush() local r=rowOf(f.name) check(r,who.." row "..f.name) r.s_OnClick(r,"LeftButton") flush() check(R.plan and R.plan.faction==f,who.." picked "..f.name) pages() end
  for _,tab in ipairs{"overview","standings","repways","rewards"} do core.ShowTab(tab) flush() local rows={} for _,f in ipairs(frames) do if f.data and f.shown~=false then rows[#rows+1]=f end end for _,f in ipairs(rows) do if f.data.click then f.s_OnEnter(f) f.s_OnClick(f,"LeftButton") flush() end end end
  for _,c in ipairs{"rep","reputation","reps","repways","rewards","standings","together"} do env.SlashCmdList.ATTUNEPATH(c) flush() end check(core.guide.id=="together",who.." commands")
end
local side=arg[3]:find("^RA") and "Alliance" or "Horde" local half=arg[3]:sub(3)
local SETS={["1"]={529,2819},["2"]={576,59,2765},["3"]={side=="Alliance" and 2586 or 2587,2747},["4"]={2758,side=="Alliance" and 2740 or nil}}
for _,f in ipairs(SETS[half]) do for _,g in ipairs(f==2740 and {false,3000,9000} or {false,3000,21000,42000}) do for _,st in ipairs{f==576 and -6500 or f==2747 and -3400 or 0,2900,8000} do for _,lv in ipairs{60,47,55} do if lv==60 or not g then run(side,"rep",f,g or nil,st,lv) end end end end end
for _,f in ipairs(half=="1" and {"auto",2819,529} or SETS[half]) do run(side,"together",f,nil,0,60) end run(side,"rep","auto",nil,0,60)
if arg[4] then for _,l in ipairs(OUT) do print(l) end end
print((BUT or 0).." item buttons") print(checks.." checks, "..fails.." failures") os.exit(true,true)
