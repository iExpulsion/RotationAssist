local _, NS = ...
local RA = NS.RA

-- Smart Picks: the macro's /run lines call these at press time. RAPick asks the Rotation Button's prediction
-- (triggers included) which action to cast; RAGate clears the target before another GCD line that could get in
-- its way, so that line's [exists] condition fails, and the line after it retargets. In combat the client logs
-- each ClearTarget from here as blocked (and prints "Interface action failed" once) but still clears the target.
local Smart = {}
RA.Smart = Smart
Smart.open = {}

local NONE_SOLO = {}

local function currentMode()
	local compiled = RA.Engine.compiled
	return compiled and compiled.modes[RA.Engine.ModeIndex()]
end

local function currentCasts()
	local mode = currentMode()
	return mode and mode.casts or {}
end

-- With no target, only casts on another unit ([@player]) can go, through their solo buttons.
local unitCasts = {}
local function castsOnUnits(casts)
	for k in pairs(unitCasts) do unitCasts[k] = nil end
	for _, cast in ipairs(casts) do
		if cast.unit then unitCasts[#unitCasts + 1] = cast end
	end
	return unitCasts
end

-- Out of combat only: the picked solo cast goes on its button and the rest are blanked. A secure button can't be
-- changed in combat, so there the solo buttons stay blank and a press with no target does nothing.
local function fillSolo(pickIndex)
	local mode = currentMode()
	for _, solo in ipairs(mode and mode.solo or NONE_SOLO) do
		local button = _G[RA.Compiler.STEP_BUTTON .. solo.button]
		if button then
			button:SetAttribute("count", 1)
			button:SetAttribute("s1", solo.index == pickIndex and solo.line or "")
		end
	end
end

-- Every clear flickers the target frames, so a line keeps the target unless it could cast or stop the press.
-- Before the pick, a spell that would only fail quietly can keep it. After the pick has cast, the global cooldown
-- stops the rest, so only a ready spell whose trigger isn't met needs clearing, in case the pick failed.
local function mustClear(cast, pickIndex)
	local RB, T = RA.RotationButton, RA.Triggers
	local after = cast.index > pickIndex
	local clear = not after
	if cast.kind == "spell" then
		if after then
			clear = T.Has(cast.trigger) and not T.Holds(cast.trigger) and RB.LooksReady(cast)
		else
			-- a refused self-cast (Power Word: Shield under Weakened Soul) still stops the press, unusable or not
			clear = cast.unit ~= nil or not RB.FailsQuietly(cast)
		end
	end
	return clear
end

-- Heroic Strike, Cleave, Maul and Raptor Strike wait for the next swing. Clearing the target stops the attack and
-- drops the queued swing on the server.
Smart.NEXT_SWING = { 78, 845, 6807, 2973 }

local function swingQueued()
	for _, id in ipairs(Smart.NEXT_SWING) do
		local name = GetSpellInfo(id)
		if name and IsCurrentSpell(name) then return true end
	end
	return false
end

-- Which lines' gates clear the target, reused from press to press.
local clears, NONE = {}, {}

-- With macro flags a line is shut by its own flag, which touches nothing else, so every line but the pick stays shut,
-- and after it only a spell whose trigger isn't met or that the game just refused (the lines after the pick are there
-- in case it fails). With no pick the press is a plain list with those held back.
local open = Smart.open
local function opens(other, cast, place, waiting)
	local T = RA.Triggers
	local unmet = other.kind == "spell" and T.Has(other.trigger) and not T.Holds(other.trigger)
	local allowed
	if other.kind == "next" then
		allowed = Smart.next == other.index
	elseif other.offGcd then
		allowed = not unmet
	elseif waiting or other == RA.RotationButton.waiter or RA.RotationButton.HeldBack(other) then
		-- a spell waiting for its runes or power isn't tried either: it would fail "not ready" and end the press
		allowed = false
	elseif cast == nil or other.index > place then
		allowed = not unmet and not (other.kind == "spell" and RA.RotationButton.Refused(other))
	else
		allowed = other == cast
	end
	return allowed
end

-- With every enemy in reach done, a mashed key would switch targets many times a second.
Smart.SWITCH_GAP = 0.25
local switchedAt

-- The pick, and which lines' gates clear the target, all decided before the first gate runs.
local function pick()
	local casts = currentCasts()
	local targeted = UnitExists("target")
	local cast = RA.RotationButton.Predict(targeted and casts or castsOnUnits(casts))
	-- with the hold on, nothing is tried during the global cooldown: the cast could only fail, and a failed cast
	-- plays the spell's fizzle sound on every press
	local onGcd = RA.RotationButton.OnGlobalCooldown(casts)
	local waiting = RA:HoldsDuringGcd() and onGcd
	if not InCombatLockdown() then fillSolo(not targeted and not waiting and cast and cast.index) end
	for k in pairs(clears) do clears[k] = nil end
	local refused, T = RA.RotationButton.Refused, RA.Triggers
	-- Next Enemy's line runs after every GCD line, so each of those is before it. It casts nothing, so it can go
	-- during the global cooldown
	local switch = cast ~= nil and cast.kind == "next"
	local place = switch and math.huge or cast and cast.index
	if switch and (switchedAt == nil or GetTime() - switchedAt >= Smart.SWITCH_GAP) then
		switchedAt = GetTime()
		Smart.next = cast.index
	end
	local mode = currentMode()
	if mode and mode.flags then
		for k in pairs(open) do open[k] = nil end
		for _, other in ipairs(casts) do
			open[other.index] = opens(other, cast, place, waiting)
			SetMacroFlag(other.index, open[other.index])
		end
		return cast and cast.index, NONE
	end
	-- with a swing queued, every clear drops it, so the press runs as a plain list with only a ready spell whose trigger
	-- isn't met held back (Battle Shout over its own buff, 2026-12-14); the strike's line queues it again after the gates
	local swinging = swingQueued()
	local gated = false
	for _, other in ipairs(casts) do
		if other.kind == "next" or other.offGcd then
			clears[other.index] = nil
		elseif waiting and not swinging then
			clears[other.index] = true
		elseif onGcd then
			-- with the hold off, nothing can cast during the global cooldown either, and the first GCD line to fail only
			-- stops the GCD lines, so off-GCD lines still run: clearing for every line above the pick, twenty target
			-- changes a press, disconnected a Warrior
			clears[other.index] = nil
		elseif other == RA.RotationButton.waiter or RA.RotationButton.HeldBack(other) then
			-- a spell waiting for its runes or power holds back the lines that would take them, and isn't tried itself
			clears[other.index] = true
		elseif swinging or cast == nil then
			-- with no pick the press runs as a plain list, and only a ready spell whose trigger isn't met is held back.
			-- Lines that will fail anyway keep the target: out of rage, every line was gated, and twenty target changes
			-- in one press (each stopping and restarting auto-attack) disconnected a Warrior.
			local unmet = other.kind == "spell" and T.Has(other.trigger) and not T.Holds(other.trigger)
			clears[other.index] = (unmet and RA.RotationButton.LooksReady(other)) or nil
		elseif other ~= cast then
			-- a spell the game just refused would end the press again, so it's held back
			clears[other.index] = (other.kind == "spell" and refused(other)) or mustClear(other, place)
		end
		gated = gated or clears[other.index] == true
	end
	-- off-GCD lines run after every gate; a ready one whose trigger isn't met must not cast, and clearing the target
	-- also drops it if it was queued on the next swing (Heroic Strike below the rage it should keep). With a swing
	-- queued and no gate clearing, they keep the target so the swing stays.
	for _, other in ipairs(casts) do
		if other.offGcd and other.kind ~= "next" and (gated or not swinging) then
			local unmet = other.kind == "spell" and T.Has(other.trigger) and not T.Holds(other.trigger)
			clears[other.index] = unmet and other.unit == nil and not RA.RotationButton.FailsQuietly(other)
		end
	end
	return cast and cast.index, clears
end

-- An error here would run the error handler inside the macro, and the game blocks the rest of the press ("Interface
-- action failed because of an AddOn"), so a failed pick falls back to the plain list instead.
function RAPick()
	Smart.next = nil
	local ok, index, picked = pcall(pick)
	Smart.pick = ok and index or nil
	Smart.clears = ok and picked or NONE
	if not ok then Smart.failed, Smart.next = index, nil end
end

-- the error still gets reported, on the next frame, once the macro is done
local reporter = CreateFrame("Frame")
reporter:SetScript("OnUpdate", function()
	local failed = Smart.failed
	if failed then
		Smart.failed = nil
		geterrorhandler()(failed)
	end
end)

-- Combat lockdown starts right after this event, so a solo cast picked before the pull doesn't keep firing.
local blanker = CreateFrame("Frame")
blanker:RegisterEvent("PLAYER_REGEN_DISABLED")
blanker:SetScript("OnEvent", function()
	local compiled = RA.Engine.compiled
	for _, mode in ipairs(compiled and compiled.modes or NONE_SOLO) do
		for _, solo in ipairs(mode.solo or NONE_SOLO) do
			local button = _G[RA.Compiler.STEP_BUTTON .. solo.button]
			if button then button:SetAttribute("s1", "") end
		end
	end
end)

-- With nothing looking ready, only lines the game just refused or whose trigger isn't met are gated, and the rest of
-- the press works like a plain list.
function RAGate(index)
	if Smart.clears and Smart.clears[index] then ClearTarget() end
end

-- Next Enemy's gate works the other way round: it stays shut unless this press picked it, so a failed pick can't
-- switch targets.
function RANext(index)
	if Smart.next ~= index then ClearTarget() end
end
