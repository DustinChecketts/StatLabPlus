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
        info=read(C_Item and C_Item.GetItemInfo,link),
        stats=read(C_Item and C_Item.GetItemStats,link),
        detailedLevel=read(C_Item and C_Item.GetDetailedItemLevelInfo,link),
    }
end
function ns.Talents()
    local out={status="unavailable",nodes={}}
    if not C_Traits or not C_SpecializationInfo then return out end
    local group=value(read(C_SpecializationInfo.GetActiveSpecGroup))
    if not numeric(group) then return out end
    local config=value(read(C_SpecializationInfo.GetCombatConfigIDForSpecGroup,group))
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
