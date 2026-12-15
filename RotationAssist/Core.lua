local ADDON, NS = ...

local RA = { version = GetAddOnMetadata and GetAddOnMetadata(ADDON, "Version") or "dev" }
NS.RA = RA
_G.RotationAssist = RA

-- Server modules hook in through the Set* and Add* functions below (and AddRuneCosts and AddFinishers); see
-- docs/MODULES.md.
local classProvider, specNameProvider
local pairNames = {}
local gcdHoldDefault = true

-- fn() returns the character's classes in pick order, as class keys, for servers where a character has several.
function RA:SetClassProvider(fn)
	classProvider = fn
end

-- fn(group) returns a name for talent group `group`, or nil for none.
function RA:SetSpecNameProvider(fn)
	specNameProvider = fn
end

-- names = { Lich = { "DEATHKNIGHT", "MAGE" }, ... }: one name to show for a two-class pair.
function RA:AddClassNames(names)
	for name, pair in pairs(names) do
		pairNames[pair[1] .. "/" .. pair[2]] = name
		pairNames[pair[2] .. "/" .. pair[1]] = name
	end
end

-- Whether Smart Picks holds every line back on presses during the global cooldown when the player hasn't chosen.
function RA:SetGcdHoldDefault(on)
	gcdHoldDefault = on and true or false
end

-- A client with macro flags: Smart Picks skips lines with [flag:n] (SetMacroFlag) instead of clearing the target.
function RA:HasMacroFlags()
	return type(SetMacroFlag) == "function"
end

local waitNeedsFlags, clearWarning = false, nil

-- For servers that disconnect players for bursts of target changes: Wait for It holds lines back only with macro
-- flags, and acts like Jump Ahead without them.
function RA:SetWaitNeedsFlags(on)
	waitNeedsFlags = on and true or false
end

function RA:WaitAllowed()
	return not waitNeedsFlags or RA:HasMacroFlags()
end

-- For the same servers: a warning shown beside settings that clear the target while the client has no macro flags.
function RA:SetClearWarning(text)
	clearWarning = text
end

-- The warning to show now, or nil: only without macro flags, and only when a module set one.
function RA:ClearWarning()
	return not RA:HasMacroFlags() and clearWarning or nil
end

local macroFlagsName = "Macro Flags"

-- What the Settings page calls macro flags when it finds them, such as the name of what provides them.
function RA:SetMacroFlagsName(name)
	macroFlagsName = name
end

function RA:MacroFlagsName()
	return macroFlagsName
end

RA.FLAGS_CHANGES = "Smart Picks skips lines with macro flags instead of clearing your target: presses no longer "
	.. "flicker it or restart your auto attack, and the macro is shorter. Hold Presses During the Global Cooldown "
	.. "no longer touches your target either. The Preview tab shows the macro."

-- Smart Picks' hold on presses during the global cooldown: the player's choice, else the default.
function RA:HoldsDuringGcd()
	local chosen = RA.db and RA.db.gcdHold
	if chosen == nil then chosen = gcdHoldDefault end
	return chosen
end

function RA:PairName(a, b)
	return a and b and pairNames[a .. "/" .. b]
end

function RA:Print(fmt, ...)
	local msg = select("#", ...) > 0 and fmt:format(...) or fmt
	DEFAULT_CHAT_FRAME:AddMessage("|cffffc400Rotation Assist|r: " .. msg)
end

-- The character's classes in pick order, as class keys.
function RA:PlayerClasses()
	local classes = classProvider and classProvider()
	if not classes or #classes == 0 then classes = { select(2, UnitClass("player")) } end
	return classes
end

function RA:HasClass(key)
	local found = false
	for _, k in ipairs(self:PlayerClasses()) do
		if k == key then found = true end
	end
	return found
end

function RA:Fits(rotation)
	local fits = true
	for _, class in ipairs(rotation.classes or {}) do
		if not self:HasClass(class) then fits = false end
	end
	return fits
end

local function className(key)
	return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[key] or key
end

-- Class names in class colors, or plain: a module's name for a two-class pair, otherwise each class.
function RA:ClassText(classes, plain)
	classes = classes or {}
	local pairName = #classes == 2 and self:PairName(classes[1], classes[2])
	local first = classes[1] and RAID_CLASS_COLORS[classes[1]]
	local function paint(c, text)
		return (not plain and c) and ("|cff%02x%02x%02x%s|r"):format(c.r * 255, c.g * 255, c.b * 255, text) or text
	end
	local text
	if pairName then
		text = paint(first, pairName)
	else
		local parts, seen = {}, {}
		for _, key in ipairs(classes) do
			if not seen[key] then
				seen[key] = true
				parts[#parts + 1] = paint(RAID_CLASS_COLORS[key], className(key))
			end
		end
		text = table.concat(parts, " / ")
	end
	return text
end

function RA:ActiveGroup()
	return GetActiveTalentGroup and GetActiveTalentGroup(false, false) or 1
end

function RA:SpecCount()
	return GetNumTalentGroups and GetNumTalentGroups(false, false) or 1
end

function RA:SpecName(group)
	local name = specNameProvider and specNameProvider(group)
	return ("Spec %d"):format(group) .. ((name and name ~= "") and (": " .. name) or "")
end

local function sharesClass(rotation)
	local shares = not rotation or not rotation.classes or #rotation.classes == 0
	for _, class in ipairs(rotation and rotation.classes or {}) do
		if RA:HasClass(class) then shares = true end
	end
	return shares
end

-- Links saved under the old "Name-Realm" key may belong to a deleted character whose name was reused, so they're
-- kept only when every linked rotation shares a class with this one.
local function adoptNameLinks(db)
	local key = (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
	local old, fits = db.links[key], db.links[key] ~= nil
	for _, name in pairs(old or {}) do
		if not sharesClass(db.rotations[name]) then fits = false end
	end
	db.links[key] = nil
	return fits and old or {}
end

-- This character's spec-to-rotation links, keyed by character GUID. Kept in the account file so renames and deletes
-- reach every character.
function RA:Links()
	local guid = UnitGUID("player")
	local links = {}
	if guid then
		self.db.links[guid] = self.db.links[guid] or adoptNameLinks(self.db)
		links = self.db.links[guid]
	end
	return links
end

function RA:LinkedSpecs(name)
	local groups = {}
	for group, linked in pairs(self:Links()) do
		if linked == name and group <= self:SpecCount() then groups[#groups + 1] = group end
	end
	table.sort(groups)
	return groups
end

-- Links a rotation to a spec on this character, on top of its other links; the spec's previous rotation loses it.
function RA:LinkSpec(name, group)
	self:Links()[group] = name
	self:Changed()
end

-- Unlinks a rotation from one spec, or from every spec on this character when group is nil.
function RA:UnlinkSpec(name, group)
	local links = self:Links()
	for g, linked in pairs(links) do
		if linked == name and (group == nil or g == group) then links[g] = nil end
	end
	self:Changed()
end

-- The rotation linked to the active spec, if there is one.
function RA:ActiveRotation()
	local name = self:Links()[self:ActiveGroup()]
	return name and self.db.rotations[name]
end

-- Anything that changes a rotation, a link or a setting ends here: the button is rebuilt (after combat, if need be)
-- and the window redraws.
function RA:Changed()
	if self.Engine then self.Engine.Request() end
	if self.Window then self.Window.Refresh() end
end

local frame = CreateFrame("Frame")
RA.frame = frame
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
	if name == ADDON then
		RotationAssistDB = RotationAssistDB or {}
		local db = RotationAssistDB
		db.rotations = db.rotations or {}
		db.links = db.links or {}
		db.keys = db.keys or {}
		-- keys used to be per character: the first character to log in with one sets it for the account
		local old = RotationAssistCharDB and RotationAssistCharDB.keys or {}
		for which, key in pairs(old) do
			if db.keys[which] == nil then db.keys[which] = key end
		end
		RotationAssistCharDB = nil
		db.button = db.button or { shown = true, locked = true, scale = 1 }
		-- the hold used to be part of Quiet Errors, so turning that off had turned it off too
		if db.quiet == false and db.gcdHold == nil then db.gcdHold = false end
		if db.quiet == nil then db.quiet = true end
		RA.db = db
		self:UnregisterEvent("ADDON_LOADED")
	end
end)
