local addon, ns = ...
local frame = CreateFrame("Frame")
local db, session, pending, lastKey
local paused = false
local active = false
local generation = 0
local missing = {}
local MAX = 2000
local VERSION = "0.3.1-prototype"
local indexes = {}
local cached = {}
local dirty = true
local itemDirty = true
local skillDirty = true
local registered = {}
local function pack(...) return { n = select("#", ...), ... } end
local function probe(name, ...)
    if missing[name] then return nil end
    local fn = _G[name]
    if type(fn) ~= "function" then missing[name]=true; if session then session.capabilities[name]="missing" end; return nil end
    local r = pack(pcall(fn, ...))
    if not r[1] then return {status="error"} end
    local out = {status="ok", n=r.n-1, values={}}
    for i=2,r.n do
        local v = r[i]
        if type(issecretvalue)=="function" and issecretvalue(v) then
            out.values[i-1]={status="restricted"}
        elseif type(v)=="number" or type(v)=="string" or type(v)=="boolean" then
            out.values[i-1]=v
        else
            out.values[i-1]={status=type(v)}
        end
    end
    return out
end
local function key(v)
    if type(v)~="table" then
        local value = type(v)=="number" and string.format("%.17g",v) or tostring(v)
        return type(v)..":"..#value..":"..value
    end
    local ks={}
    for k in pairs(v) do ks[#ks+1]=k end
    table.sort(ks,function(a,b) return tostring(a)<tostring(b) end)
    local s={}
    for _,k in ipairs(ks) do s[#s+1]=key(k).."="..key(v[k]) end
    return "{"..table.concat(s,";").."}"
end
local unitAPIs={"UnitLevel","UnitRace","UnitClass","UnitArmor","UnitAttackPower","UnitRangedAttackPower","UnitDamage","UnitRangedDamage","UnitAttackSpeed","UnitHealthMax","UnitPowerMax","UnitPowerType","UnitHPPerStamina"}
local scalarAPIs={"GetCritChance","GetRangedCritChance","GetDodgeChance","GetParryChance","GetBlockChance","GetShieldBlock","GetHitModifier","GetSpellHitModifier","GetSpellBonusHealing","GetManaRegen","GetPowerRegen","GetShapeshiftForm"}
-- Capture stable, readable aura fields only; never persist secret values.
local function auraValue(value)
    if type(issecretvalue)=="function" and issecretvalue(value) then
        return {status="restricted"}
    end
    local kind=type(value)
    if kind=="number" or kind=="string" or kind=="boolean" then return value end
    return {status=kind}
end
local function collectAuras(unit)
    local result={}
    local fn=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for _,filter in ipairs({"HELPFUL","HARMFUL"}) do
        local group={status="ok",entries={}}
        result[filter]=group
        if type(fn)~="function" then
            group.status="missing"
        else
            for i=1,256 do
                local ok,aura=pcall(fn,unit,i,filter)
                if not ok then group.status="error"; break end
                if type(issecretvalue)=="function" and issecretvalue(aura) then
                    group.status="restricted"; break
                end
                if aura==nil then break end
                local readable,entry=pcall(function()
                    local record={}
                    for _,field in ipairs({"spellId","name","applications","sourceUnit","dispelName","isFromPlayerOrPlayerPet","charges"}) do
                        record[field]=auraValue(aura[field])
                    end
                    return record
                end)
                if not readable then group.status="error"; break end
                group.entries[#group.entries+1]=entry
                if i==256 then group.status="limit" end
            end
            table.sort(group.entries,function(a,b) return key(a)<key(b) end)
        end
    end
    return result
end
local function collect()
    local s={stats={},equipment={},talents={},auras={},skills={}}
    local a=s.stats
    for _,n in ipairs(unitAPIs) do a[n]=probe(n,"player") end
    for _,n in ipairs(scalarAPIs) do a[n]=probe(n) end
    a.UnitDefenseSkill=probe("UnitDefenseSkill","player")
    a.GetHealthRegen=probe("GetHealthRegen")
    a.GetExpertise=probe("GetExpertise")
    for i=1,5 do
        a["UnitStat:"..i]=probe("UnitStat","player",i)
    end
    for i=1,7 do
        a["GetSpellBonusDamage:"..i]=probe("GetSpellBonusDamage",i)
        a["GetSpellCritChance:"..i]=probe("GetSpellCritChance",i)
        if i<=6 then a["UnitResistance:"..i]=probe("UnitResistance","player",i) end
    end
    if itemDirty or not cached.equipment then
    for i=1,19 do
        s.equipment[i]={id=probe("GetInventoryItemID","player",i),link=probe("GetInventoryItemLink","player",i)}
    end
    for _,item in ipairs(s.equipment) do
        item.properties=ns.Item(item.link and item.link.values and item.link.values[1])
    end
    cached.equipment=s.equipment
    itemDirty=false
    session.metrics.equipmentScans=session.metrics.equipmentScans+1
    end
    if dirty or not cached.talents then
        cached.talents=ns.Talents()
        cached.passives=ns.Passives()
        dirty=false
        session.metrics.configurationScans=session.metrics.configurationScans+1
    end
    if skillDirty or not cached.skills then
        cached.skills=ns.Skills()
        skillDirty=false
    end
    s.equipment=cached.equipment
    s.talents=cached.talents
    s.passives=cached.passives
    s.skills=cached.skills
    s.pet=ns.Pet()
    if s.pet.status=="present" then s.pet.auras=collectAuras("pet") end
    s.auraAPI="C_UnitAuras.GetAuraDataByIndex"
    s.auras=collectAuras("player")
    return s
end
-- Intern complete immutable payloads; old inline snapshots remain readable.
local lastIntern={}
local function intern(kind, value)
    local previous=lastIntern[kind]
    if previous and previous.value==value then return previous.id end
    local pool=db.definitions[kind]
    local index=indexes[kind]
    local fingerprint=key(value)
    local id=index[fingerprint]
    if not id then
        id=#pool+1
        pool[id]=value
        index[fingerprint]=id
    end
    lastIntern[kind]={value=value,id=id}
    return id
end
local function now() return time() end
local function status()
    return paused and "disabled" or (IsInGroup() and "group suspended" or "recording")
end
local function recordStatus()
    local state=status()
    local entries=session.transitions
    if #entries==0 or entries[#entries].state~=state then
        entries[#entries+1]={time=now(),state=state}
    end
end
local function archiveSpellbooks()
    session.spellbooks=session.spellbooks or {}
    local pet=probe("UnitGUID","pet")
    local petID=pet and pet.values and pet.values[1]
    local function archive(bank, identity)
        local id=key({bank,identity})
        if session.spellbooks[id] then return end
        local book=ns.Spellbook(bank)
        local ref=intern("spellbooks",book)
        session.spellbooks[id]={time=now(),bank=bank,identity=identity,ref=ref,status=book.status}
    end
    archive("Player","player")
    if type(petID)=="string" then archive("Pet",petID) end
end
local function capture(reason,force)
    if not session or not active or IsInGroup() or InCombatLockdown() then return end
    if #session.snapshots>=MAX then
        if not session.full then print("StatLabPlus: session limit reached; /slp new to continue.") end
        session.full=true
        return
    end
    local started=debugprofilestop and debugprofilestop()
    session.metrics.attempts=session.metrics.attempts+1
    archiveSpellbooks()
    local s=collect()
    s.petRef=intern("pets",s.pet)
    s.pet=nil
    s.talentRef=intern("talents",s.talents)
    s.passiveRef=intern("passives",s.passives)
    s.skillRef=intern("skills",s.skills)
    s.talents=nil
    s.passives=nil
    s.skills=nil
    s.equipmentRef=intern("equipment",s.equipment)
    s.auraRef=intern("auras",s.auras)
    s.equipment=nil
    s.auras=nil
    local k=key(s)
    if started then session.metrics.totalMs=session.metrics.totalMs+debugprofilestop()-started end
    if not force and k==lastKey then session.metrics.duplicates=session.metrics.duplicates+1; return end
    lastKey=k
    s.time=now()
    s.reason=reason
    if not session.baseline then session.baseline={time=s.time,snapshot=1} end
    session.snapshots[#session.snapshots+1]=s
    session.lastTime=s.time
end
local function start()
    session={version=VERSION,capabilities={},metrics={attempts=0,duplicates=0,totalMs=0,equipmentScans=0,configurationScans=0},snapshotSchema=3,transitions={},started=now(),build=probe("GetBuildInfo"),character=probe("UnitName","player"),realm=probe("GetRealmName"),snapshots={}}
    db.sessions[#db.sessions+1]=session
    lastKey=nil
    missing={}
    cached={}
    dirty=true
    itemDirty=true
    skillDirty=true
    recordStatus()
    capture("session_start",true)
end
local collectionEvents={"PLAYER_EQUIPMENT_CHANGED","PLAYER_LEVEL_UP","PLAYER_TALENT_UPDATE","CHARACTER_POINTS_CHANGED","SKILL_LINES_CHANGED","UPDATE_SHAPESHIFT_FORM","PLAYER_REGEN_ENABLED","UNIT_PET","TRAIT_CONFIG_UPDATED","SPELLS_CHANGED","GET_ITEM_INFO_RECEIVED"}
local function cancel()
    generation=generation+1
    pending=nil
end
local function queue(event,arg)
    if event=="GET_ITEM_INFO_RECEIVED" and cached.equipment then
        local relevant=false
        for _,item in ipairs(cached.equipment) do
            if item.id and item.id.values and item.id.values[1]==arg then relevant=true; break end
        end
        if not relevant then return end
    end
    if not active or not session then return end
    if event=="PLAYER_EQUIPMENT_CHANGED" or event=="GET_ITEM_INFO_RECEIVED" then itemDirty=true end
    if event=="PLAYER_LEVEL_UP" or event=="SPELLS_CHANGED" or event=="TRAIT_CONFIG_UPDATED" or event=="PLAYER_TALENT_UPDATE" or event=="CHARACTER_POINTS_CHANGED" then dirty=true end
    if event=="SKILL_LINES_CHANGED" or event=="PLAYER_LEVEL_UP" or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_EQUIPMENT_CHANGED" then skillDirty=true end
    if InCombatLockdown() then return end
    if pending then pending[event]=true; return end
    pending={[event]=true}
    local token=generation
    C_Timer.After(0.5,function()
        if token~=generation or not pending then return end
        local reasons={}
        for reason in pairs(pending) do reasons[#reasons+1]=reason end
        pending=nil
        table.sort(reasons)
        capture(table.concat(reasons,","))
    end)
end
local function refresh()
    local eligible=not paused and not IsInGroup()
    recordStatus()
    if eligible==active then return end
    active=eligible
    cancel()
    for _,event in ipairs(collectionEvents) do
        if active then
            local ok=pcall(frame.RegisterEvent,frame,event)
            registered[event]=ok
            if not ok then session.capabilities["event:"..event]="unavailable" end
        elseif registered[event] then frame:UnregisterEvent(event); registered[event]=nil end
    end
    if active then dirty=true; itemDirty=true; skillDirty=true; queue("resume") end
end
frame:SetScript("OnEvent",function(_,event,arg)
    if event=="ADDON_LOADED" and arg==addon then
        StatLabPlusDB=StatLabPlusDB or {schema=1,sessions={}}
        db=StatLabPlusDB
        db.definitions=db.definitions or {}
        for _,kind in ipairs({"equipment","auras","talents","passives","skills","pets","spellbooks"}) do
            local pool=db.definitions[kind] or {}
            db.definitions[kind]=pool
            indexes[kind]={}
            for id,value in ipairs(pool) do indexes[kind][key(value)]=id end
        end
        db.schema=3
        paused=db.paused==true
    elseif event=="PLAYER_LOGIN" and db then
        start()
        refresh()
    elseif event=="PLAYER_LOGOUT" and session then
        session.ended=now()
    elseif event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
        if db and session then refresh() end
    elseif event=="UNIT_PET" and arg~="player" then
        return
    else queue(event,arg) end
end)
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_LOGOUT","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD"}) do
    frame:RegisterEvent(event)
end
SLASH_STATLABPLUS1="/slp"
SlashCmdList.STATLABPLUS=function(msg)
    msg=msg:lower():match("^%s*(.-)%s*$")
    if not session then return end
    if msg=="snap" or msg=="scan" then dirty=true; itemDirty=true; skillDirty=true; capture(msg,true)
    elseif msg=="pause" then paused=not paused; db.paused=paused; refresh()
    elseif msg=="new" then session.ended=now(); cancel(); start()
    elseif msg=="export" then print("StatLabPlus: /reload then upload WTF/Account/<account>/SavedVariables/StatLabPlus.lua")
    end
    print("StatLabPlus "..VERSION..": "..status().."; "..#session.snapshots.." snapshots; "..#db.sessions.." sessions. Commands: snap, scan, pause, new, export.")
end
