--!load: src/utils/NPCFarmIdentity.lua, src/scripts/NPCFavorSystem.lua, src/scripts/NPCFavorLoan.lua, src/scripts/NPCFavorRecovery.lua
-- NPC-E1: a favor's reward is its own copy. The player-initiated 15 percent bonus must not
-- change the shared favor type table that every later favor of that type is built from.
-- Entry: the real NPCFavorSystem:generateFavorForNPC(npc, true) (the dialog's "offer help").

T.ok("E1 A0 NPCFavorSystem loaded", type(NPCFavorSystem) == "table")
if type(NPCFavorSystem) ~= "table" then T.summary() return end

TimeHelper = { getGameTimeMs = function() return 1000 end }
math.random = function() return 0.99 end   -- no personality decline, picks the last weighted slot

local function newSystem(onlyTypeId)
    local npcSystem = { activeNPCs = {}, settings = { favorFrequency = 3 }, playerPosition = nil }
    local sys = NPCFavorSystem.new(npcSystem)
    -- Keep ONE type so the pick is fixed; the table stays the real shared one.
    for _, ft in ipairs(sys.favorTypes) do
        if ft.id == onlyTypeId then sys.favorTypes = { ft } break end
    end
    sys.checkFavorRequirements = function() return true end
    sys.isFavorLoadReady = function() return true end
    sys.isPersonActionable = function() return true end
    return sys
end
local function npc(id)
    return { id = id, name = id, isActive = true, personality = "friendly", role = "farmer", relationship = 90,
             homePosition = { x = 0, y = 0, z = 0 }, favorCooldown = 0 }
end

local sys = newSystem("borrow_tractor")
local shared = sys.favorTypes[1].reward
local base = { relationship = shared.relationship, money = shared.money, xp = shared.xp }

-- A: one player-initiated offer gets the 15 percent bonus, the type table does not move.
local f1 = sys:generateFavorForNPC(npc("a"), true)
T.ok("E1 A1 a favor was made", type(f1) == "table")
T.eq("E1 A2 bonus money", f1 and f1.reward.money, math.ceil(base.money * 1.15))
T.eq("E1 A3 bonus relationship", f1 and f1.reward.relationship, math.ceil(base.relationship * 1.15))
T.eq("E1 A4 type table money unchanged", shared.money, base.money)
T.eq("E1 A5 type table relationship unchanged", shared.relationship, base.relationship)
T.ok("E1 A6 favor reward is not the type table", f1 and f1.reward ~= shared)

-- B: a second offer for another person gets one bonus, not a compounded one.
local f2 = sys:generateFavorForNPC(npc("b"), true)
T.eq("E1 B1 second offer money is one bonus", f2 and f2.reward.money, math.ceil(base.money * 1.15))
T.eq("E1 B2 second offer relationship is one bonus", f2 and f2.reward.relationship, math.ceil(base.relationship * 1.15))

-- C: an ordinary (not player-initiated) favor of the same type pays the base reward.
local f3 = sys:generateFavorForNPC(npc("c"), false)
T.eq("E1 C1 ordinary favor money is the base", f3 and f3.reward.money, base.money)
T.eq("E1 C2 ordinary favor relationship is the base", f3 and f3.reward.relationship, base.relationship)
T.eq("E1 C3 ordinary favor xp is the base", f3 and f3.reward.xp, base.xp)

-- D: the bonus keeps xp as is; a third offer is still one bonus.
local f4 = sys:generateFavorForNPC(npc("d"), true)
T.eq("E1 D1 xp has no bonus", f4 and f4.reward.xp, base.xp)
T.eq("E1 D2 third offer money is one bonus", f4 and f4.reward.money, math.ceil(base.money * 1.15))

-- E: another system built fresh is unaffected (the table is per system here, a copy in each favor).
local f1money = f1.reward.money
f1.reward.money = 1
T.eq("E1 E1 editing a favor's reward leaves the type table alone", shared.money, base.money)
T.ok("E1 E2 editing one favor leaves another", f2.reward.money ~= 1 and f1money == math.ceil(base.money * 1.15))

-- F: a restored favor (NPCFavorSystem.restoreFavor, the load path) owns its reward table too.
do
    local w = NPCFavorSystem.new({ activeNPCs = { { id = 11, name = "Mara", homePosition = { x = 0, y = 0, z = 0 } } },
        settings = { enableFavors = false } })
    local typeReward = { relationship = 1, money = 10 }
    w.favorTypes = { { id = "help_harvest", name = "Help harvest", description = "Harvest", difficulty = 1,
        category = "fieldwork", requirements = {}, reward = typeReward, penalty = { relationship = -1 } } }
    w.generateFavorSteps = function() return { { id = 1, description = "Harvest", completed = false, location = { x = 0, y = 0, z = 0 } } } end
    local row = { npcId = 11, npcName = "Mara", type = "help_harvest", description = "Harvest", timeRemaining = 60000,
        progress = 0, awaitingConfirmation = false, ownerFarmId = nil, rewardPaid = false, repaymentCollected = false,
        loanAmountDeducted = false }
    local rec = NPCFavorSystem.restoreFavor(w, row)
    T.ok("E1 F1 a favor was restored", type(rec) == "table" and type(rec.reward) == "table")
    T.ok("E1 F2 the restored reward is not the type table", rec ~= nil and rec.reward ~= typeReward)
    T.eq("E1 F3 and holds the same values", rec and rec.reward.money, 10)
    if rec then rec.reward.money = 99 end
    T.eq("E1 F4 editing it leaves the type table alone", typeReward.money, 10)
end
