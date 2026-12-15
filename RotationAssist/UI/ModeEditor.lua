local _, NS = ...
local RA = NS.RA

-- The Modes tab: the rotation's modes (names and order) on the left; how the button switches between them and
-- what every press does on the right.
local Editor = {}
RA.ModeEditor = Editor

local S = RA.Style
local C = S.colors
local W = RA.Widgets
local PAD, GAP, CONTROL_H = S.PAD, S.GAP, S.CONTROL_H
local ROW_H = CONTROL_H + 6
local LEFT_W = 300
local HANDLE_W, REMOVE_W = 28, 60
local OPTION_H = CONTROL_H + 14

local frame

local SWITCHES = {
	{ value = "none", text = "No Switching", tooltip = "The button always runs mode 1." },
	{ value = "toggle", text = "Mode Key", tooltip = "The Mode key (or the small button) goes to the next mode, in or out of combat, and can cast a spell on the way." },
	{ value = "rule", text = "Condition Rule", tooltip = "Modes switch by themselves, in combat too, on what macro conditions see: stances, forms, modifier keys, the target." },
}
local SWITCH_HELP = {
	none = "Add a second mode to switch between them.",
	toggle = "Without a spell, the Mode key only cycles modes. With one, mode 2 casts it and mode 1 cancels it; out of combat the mode follows its buff.",
	rule = "Conditions, then the mode number, like [mod:shift] 2; 1. Macro conditions can't see buffs or procs; use triggers for those.",
}
local OPTIONS = {
	{ key = "target", label = "Target the Nearest Enemy", note = "When you have no target, or a dead one.", tip = "With no target, or a dead one, a press targets the nearest enemy first." },
	{ key = "attack", label = "Start Auto-Attack", note = "Melee or ranged, on a living enemy.", tip = "Each press starts auto-attack on a living enemy." },
	{ key = "pet", label = "Send the Pet to Attack", note = "At your target.", tip = "Each press sends your pet at your target." },
	{ key = "channels", label = "Don't Interrupt Channels", note = "Mashing can't cut a channel short.", tip = "Presses do nothing while you channel, so mashing can't cut it short." },
	{ key = "cycle", label = "One Spell per Press", note = "One GCD spell a press, top ones most often.", tip = "Each press tries one spell on the global cooldown, top first (1, 1 2, 1 2 3 and so on), so the top ones come up most. For lists a plain macro gets stuck on." },
	{ key = "smart", label = "Smart Picks", note = "Skips what isn't ready; a met trigger goes first.", tip = "Each press casts the spell the Rotation Button shows, skipping what isn't ready, and triggers decide what goes first. In combat it needs a target, so it doesn't suit healing. Replaces One Spell per Press." },
}
-- How Smart Picks skips a line, which depends on the client
local SMART_FLAGS = "With macro flags it skips lines without touching your target."
local SMART_CLEARS = "It skips lines by clearing and restoring your target, so target frames may flicker while you mash."

local function edit(fn)
	local rotation = RA.Window.Selected()
	if rotation then
		fn(rotation)
		RA.Window.Edited()
	end
end

local function modeLabel(row)
	local text = row.input:GetText() or ""
	return text ~= "" and text or ("Mode " .. row.moveIndex)
end

-- A mode row: a grip and its number, the handle that drags it to a new place, then its name and Remove.
local function newRow(parent, i, reorder)
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(LEFT_W, ROW_H)
	row.handle = CreateFrame("Button", nil, row)
	row.handle:SetSize(HANDLE_W - 4, ROW_H)
	row.handle:SetPoint("LEFT", 0, 0)
	S.Highlight(row.handle)
	row.grip = S.Grip(row.handle)
	row.grip:SetPoint("LEFT", 3, 0)
	row.handle:SetScript("OnEnter", function(self)
		row.grip:SetColor(C.text)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Drag to change the order. Mode numbers in a Condition Rule don't follow.", nil, nil, nil, nil, true)
		GameTooltip:Show()
	end)
	row.handle:SetScript("OnLeave", function()
		row.grip:SetColor(C.muted)
		GameTooltip:Hide()
	end)
	reorder:Attach(row.handle, modeLabel, row)
	row.number = S.Text(row.handle, "normal", C.muted)
	row.number:SetPoint("LEFT", row.grip, "RIGHT", 5, 0)
	row.number:SetText(i)
	local inputW = LEFT_W - HANDLE_W - REMOVE_W - GAP
	row.input = S.Input(row, "RotationAssistModeName" .. i, inputW, "Mode " .. i, 24)
	row.input:SetPoint("LEFT", HANDLE_W, 0)
	row.input:SetScript("OnTextChanged", function(self, userInput)
		self:UpdatePlaceholder()
		if userInput then edit(function(r) r.modes[i].label = self:GetText() end) end
	end)
	row.remove = S.Button(row, "Remove", "danger", REMOVE_W, function()
		edit(function(r)
			table.remove(r.modes, i)
			RA.Window.state.mode = 1
		end)
	end)
	row.remove:SetPoint("LEFT", row.input, "RIGHT", GAP, 0)
	return row
end

function Editor.Create(parent, width, height)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(width, height)
	frame = f

	local modes = W.Heading(f, "Modes")
	modes:SetPoint("TOPLEFT", 0, 0)
	f.rows = {}
	f.reorder = S.Reorder.New({ rows = f.rows, lineParent = f, onMove = function(from, to)
		edit(function(r) RA.Rotation.Move(r.modes, from, to) end)
	end })
	for i = 1, RA.Rotation.MAX_MODES do
		local row = newRow(f, i, f.reorder)
		row:SetPoint("TOPLEFT", 0, -(16 + (i - 1) * ROW_H))
		f.rows[i] = row
	end
	f.addMode = S.Button(f, "Add Mode", "secondary", 90, function()
		edit(function(r) RA.Rotation.AddMode(r, "") end)
	end, "Another list of actions, like an AoE mode or a mode for a form.")
	f.modesHelp = S.Text(f, "small", C.muted)
	f.modesHelp:SetWidth(LEFT_W)
	f.modesHelp:SetJustifyH("LEFT")
	f.modesHelp:SetText("Each mode is its own priority list on the Actions tab. Drag a mode by its grip to change its place. A Condition Rule switches by these numbers, so moving a mode changes which rule value picks it.")

	-- centered on the old 1px line, on whole pixels whatever the skin's width
	local divider, dividerW = S.VerticalDivider(f)
	local dividerX = LEFT_W + PAD - math.floor((dividerW - 1) / 2)
	divider:SetPoint("TOPLEFT", dividerX, 0)
	divider:SetPoint("BOTTOMLEFT", dividerX, 0)

	local rightX = LEFT_W + 2 * PAD + 1
	local rightW = width - rightX
	local switching = W.Heading(f, "Switching Modes")
	switching:SetPoint("TOPLEFT", rightX, 0)
	f.switch = S.Dropdown(f, rightW, function(value)
		edit(function(r)
			r.switch = r.switch or {}
			r.switch.kind = value
		end)
	end)
	f.switch:SetPoint("TOPLEFT", rightX, -16)
	f.switch:SetOptions(SWITCHES)
	f.valueLabel = S.Text(f, "small", C.muted)
	f.valueLabel:SetPoint("TOPLEFT", rightX, -(16 + CONTROL_H + GAP))
	f.value = S.Input(f, "RotationAssistSwitchValue", rightW, "", 200)
	f.value:SetPoint("TOPLEFT", rightX, -(16 + CONTROL_H + GAP + 16))
	f.value:SetScript("OnTextChanged", function(self, userInput)
		self:UpdatePlaceholder()
		if userInput then
			edit(function(r)
				if r.switch.kind == "toggle" then
					local text = RA.Spells.Trim(self:GetText())
					r.switch.spell = text ~= "" and RA.Spells.FromText(text) or nil
				else
					r.switch.rule = self:GetText()
				end
			end)
		end
	end)
	f.help = S.Text(f, "small", C.muted)
	f.help:SetWidth(rightW)
	f.help:SetJustifyH("LEFT")
	f.help:SetJustifyV("TOP")

	f.pressHeading = W.Heading(f, "Every Press")
	f.options = {}
	for i, opt in ipairs(OPTIONS) do
		local t = W.Toggle(f, opt.label, opt.tip, function(on)
			edit(function(r)
				r.options = r.options or {}
				r.options[opt.key] = on or nil
			end)
		end)
		t.note = S.Text(f, "small", C.muted)
		t.note:SetPoint("TOPLEFT", t, "BOTTOMLEFT", S.CHECK_H + GAP, 4)
		t.note:SetWidth(rightW - S.CHECK_H - GAP)
		t.note:SetJustifyH("LEFT")
		t.note:SetText(opt.note)
		f.options[i] = t
	end
	return f
end

local function setText(input, text)
	if not input.focused then
		input:SetText(text or "")
		input:UpdatePlaceholder()
	end
end

function Editor.Render(rotation)
	local count = #rotation.modes
	for i, row in ipairs(frame.rows) do
		local mode = rotation.modes[i]
		if mode then
			setText(row.input, mode.label)
			if count > 1 then row.remove:Enable() else row.remove:Disable() end
			row.moveIndex = count > 1 and i or nil
			row:Show()
		else
			row.moveIndex = nil
			row:Hide()
		end
	end
	frame.addMode:ClearAllPoints()
	frame.addMode:SetPoint("TOPLEFT", HANDLE_W, -(16 + count * ROW_H))
	if count < RA.Rotation.MAX_MODES then frame.addMode:Enable() else frame.addMode:Disable() end
	frame.modesHelp:ClearAllPoints()
	frame.modesHelp:SetPoint("TOPLEFT", 0, -(16 + count * ROW_H + CONTROL_H + 2 * GAP))

	local switch = rotation.switch or { kind = "none" }
	local kind = count > 1 and switch.kind or "none"
	for _, opt in ipairs(SWITCHES) do
		if opt.value == switch.kind then frame.switch:SetText(opt.text) end
	end
	if count > 1 then frame.switch:Enable() else frame.switch:Disable() end
	local hasValue = kind == "toggle" or kind == "rule"
	if hasValue then
		frame.valueLabel:SetText(kind == "toggle" and "Spell the Mode Key Casts" or "Rule")
		frame.value.placeholder:SetText(kind == "toggle" and "None: Only Switch Modes" or "[mod:shift] 2; 1")
		setText(frame.value, kind == "toggle" and (switch.spell and RA.Spells.Name(switch.spell) or "") or switch.rule)
		frame.valueLabel:Show()
		frame.value:Show()
	else
		frame.valueLabel:Hide()
		frame.value:Hide()
	end
	frame.help:ClearAllPoints()
	frame.help:SetPoint("TOPLEFT", hasValue and frame.value or frame.switch, "BOTTOMLEFT", 0, -GAP)
	frame.help:SetText(SWITCH_HELP[kind])

	frame.pressHeading:ClearAllPoints()
	frame.pressHeading:SetPoint("TOPLEFT", frame.help, "BOTTOMLEFT", 0, -2 * GAP)
	local options = rotation.options or {}
	for i, t in ipairs(frame.options) do
		local key = OPTIONS[i].key
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", frame.pressHeading, "BOTTOMLEFT", 0, -(4 + (i - 1) * OPTION_H))
		t:SetChecked(options[key])
		-- Smart Picks clears the target to skip lines unless the client has macro flags; a server module can warn
		local warning = key == "smart" and RA:ClearWarning()
		t.note:SetText(warning and S.Hex(C.warn, warning) or OPTIONS[i].note)
		if key == "smart" then
			t:SetTooltip(OPTIONS[i].tip .. "\n\n" .. (RA:HasMacroFlags() and SMART_FLAGS or SMART_CLEARS))
			t:SetWarning(warning or nil)
		end
		-- Smart Picks replaces One Spell per Press, so that one is grayed out while it's on
		t:SetEnabled(not (key == "cycle" and options.smart))
	end

	local compiled = RA.Compiler.Compile(rotation)
	local summary = S.Count(count, "Mode")
	if compiled.warnings[1] then summary = summary .. "  " .. S.Hex(C.warn, compiled.warnings[1]) end
	return summary
end
