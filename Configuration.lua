local _, ns = ...
local function secret(v)
    return type(issecretvalue) == "function" and issecretvalue(v)
end
-- Copy only plain data; bounded traversal, no secret-value coercion.
local function plain(v, depth)
    if secret(v) then return {status="restricted"} end
    local t=type(v)
    if t=="number" or t=="boolean" or t=="string" then return v end
    if t~="table" or depth==0 then return {status=t} end
    local out={}
    for k,x in pairs(v) do
        if not secret(k) and (type(k)=="number" or type(k)=="string") then
            out[k]=plain(x,depth-1)
        end
    end
    return out
end
local function pack(...) return {n=select("#",...),...} end
local function read(fn,...)
    if type(fn)~="function" then return {status="missing"} end
    local args=pack(...)
    local ok,result=pcall(function()
        local raw=pack(fn(unpack(args,1,args.n)))
        return plain(raw,6)
    end)
    if not ok then return {status="error"} end
    return {status="ok",values=result}
end
local function value(r)
    return r.values and r.values[1]
end
local function numeric(v) return type(v)=="number" end
function ns.Item(link)
    if type(link)~="string" then return {status="empty_or_unavailable"} end
    return {
        info=read((C_Item and C_Item.GetItemInfo) or GetItemInfo,link),
        stats=read((C_Item and C_Item.GetItemStats) or GetItemStats,link),
        detailedLevel=read(C_Item and C_Item.GetDetailedItemLevelInfo,link),
    }
end
function ns.Talents()
    local out={status="unavailable",nodes={}}
    if not C_Traits then return out end
    local group=value(read((C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup) or GetActiveSpecGroup))
    local config=value(read(C_ClassTalents and C_ClassTalents.GetActiveConfigID))
    if not numeric(config) and numeric(group) then
        config=value(read(C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup,group))
    end
    if not numeric(config) then return out end
    out.configID=config
    local info=value(read(C_Traits.GetConfigInfo,config))
    if type(info)~="table" or type(info.treeIDs)~="table" then return out end
    out.status="ok"
    for _,tree in ipairs(info.treeIDs) do
        local nodes=value(read(C_Traits.GetTreeNodes,tree))
        if type(nodes)~="table" or nodes.status then out.status="partial"
        else
            for _,id in ipairs(nodes) do
                local node=value(read(C_Traits.GetNodeInfo,config,id))
                if type(node)~="table" or not numeric(node.activeRank) then out.status="partial"
                elseif node.activeRank>0 then
                    local entry=node.activeEntry
                    local record={treeID=tree,nodeID=id,rank=node.activeRank,entry=entry}
                    if type(entry)=="table" and numeric(entry.entryID) then
                        local e=value(read(C_Traits.GetEntryInfo,config,entry.entryID))
                        if type(e)=="table" and numeric(e.definitionID) then
                            record.definition=value(read(C_Traits.GetDefinitionInfo,e.definitionID))
                        end
                    end
                    out.nodes[#out.nodes+1]=record
                end
            end
        end
    end
    return out
end
function ns.Skills()
    local out={status="unavailable",entries={},defense=read(UnitDefenseSkill,"player")}
    if not C_SkillInfo then return out end
    local count=value(read(C_SkillInfo.GetNumSkillLines))
    if not numeric(count) then return out end
    out.status="ok"
    for i=1,math.min(count,500) do
        local line=value(read(C_SkillInfo.GetSkillLineInfo,i))
        if type(line)~="table" or line.status then out.status="partial"
        elseif line.isHeader==true and line.skillID==6 and line.isCollapsed==true then out.status="partial"
        elseif line.skillLineCategoryID==6 then out.entries[#out.entries+1]=line end
    end
    if count>500 then out.status="partial" end
    return out
end
function ns.Passives()
    local out={status="unavailable",entries={}}
    if not C_SpellBook or not Enum or not Enum.SpellBookSpellBank then return out end
    local bank=Enum.SpellBookSpellBank.Player
    local count=value(read(C_SpellBook.GetNumSpellBookSkillLines))
    if not numeric(count) then return out end
    out.status="ok"
    for i=1,math.min(count,100) do
        local line=value(read(C_SpellBook.GetSpellBookSkillLineInfo,i))
        if type(line)=="table" and numeric(line.itemIndexOffset) and numeric(line.numSpellBookItems) then
            for j=1,math.min(line.numSpellBookItems,500) do
                local slot=line.itemIndexOffset+j
                local passive=value(read(C_SpellBook.IsSpellBookItemPassive,slot,bank))
                if passive==true then
                    out.entries[#out.entries+1]=read(C_SpellBook.GetSpellBookItemInfo,slot,bank)
                elseif type(passive)~="boolean" then out.status="partial" end
            end
        else out.status="partial" end
    end
    return out
end

function ns.Pet()
    local exists=value(read(UnitExists,"pet"))
    if exists~=true then return {status=exists==false and "absent" or "unavailable"} end
    local out={status="present",stats={}}
    for _,name in ipairs({"UnitName","UnitGUID","UnitCreatureFamily","UnitLevel","UnitHealthMax","UnitPowerMax","UnitPowerType","UnitArmor","UnitAttackPower","UnitDamage","UnitAttackSpeed","UnitHPPerStamina"}) do
        out.stats[name]=read(_G[name],"pet")
    end
    for i=1,5 do out.stats["UnitStat:"..i]=read(UnitStat,"pet",i) end
    for i=1,6 do out.stats["UnitResistance:"..i]=read(UnitResistance,"pet",i) end
    return out
end

-- Archive readable spell metadata, not remaining cooldowns or current charges.
function ns.Spellbook(bank)
    local out={status="unavailable",entries={}}
    if not C_SpellBook or not Enum or not Enum.SpellBookSpellBank then return out end
    local book=Enum.SpellBookSpellBank[bank]
    if book==nil then return out end
    local function add(slot)
        local info=value(read(C_SpellBook.GetSpellBookItemInfo,slot,book))
        if type(info)~="table" or info.status then out.status="partial"; return end
        local entry={slot=slot,info=info}
        local id=info.spellID
        if numeric(id) and C_Spell then
            entry.description=read(C_Spell.GetSpellDescription,id)
            entry.spellInfo=read(C_Spell.GetSpellInfo,id)
            entry.cost=read(C_Spell.GetSpellPowerCost,id)
            entry.baseCooldown=read(GetSpellBaseCooldown,id)
        end
        out.entries[#out.entries+1]=entry
    end
    if bank=="Pet" then
        local count=value(read(C_SpellBook.HasPetSpells))
        if not numeric(count) then return out end
        out.status=count>500 and "partial" or "ok"
        for slot=1,math.min(count,500) do add(slot) end
    else
        local count=value(read(C_SpellBook.GetNumSpellBookSkillLines))
        if not numeric(count) then return out end
        out.status=count>100 and "partial" or "ok"
        for i=1,math.min(count,100) do
            local line=value(read(C_SpellBook.GetSpellBookSkillLineInfo,i))
            if type(line)=="table" and numeric(line.itemIndexOffset) and numeric(line.numSpellBookItems) then
                if line.numSpellBookItems>500 then out.status="partial" end
                for j=1,math.min(line.numSpellBookItems,500) do add(line.itemIndexOffset+j) end
            else out.status="partial" end
        end
    end
    return out
end
