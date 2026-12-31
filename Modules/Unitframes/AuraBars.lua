local E, L, _, P = unpack(ElvUI)
local core = E:GetModule("Extras")
local mod = core:NewModule("AuraBars", "AceHook-3.0")
local UF = E:GetModule("UnitFrames")

local modName = mod:GetName()
local barsCreated = {}

local _G, pairs, ipairs, unpack = _G, pairs, ipairs, unpack
local find = string.find
local twipe = table.wipe

mod.initialized = false

P["Extras"]["unitframes"][modName] = {
	["selectedUnit"] = 'player',
	["units"] = {
		["player"] = {
			["enabled"] = false,
			["spelltimeHide"] = false,
			["spelltimePoint"] = 'RIGHT',
			["spelltimeRelativeTo"] = 'RIGHT',
			["spelltimeXOffset"] = 0,
			["spelltimeYOffset"] = 0,
			["spellnameHide"] = false,
			["spellnamePoint"] = 'LEFT',
			["spellnameRelativeTo"] = 'LEFT',
			["spellnameXOffset"] = 0,
			["spellnameYOffset"] = 0,
			["bounce"] = true,
			["bounceFlipStartPos"] = false,
			["iconSize"] = 24,
			["barWidth"] = 0,
			["iconXoffset"] = 8,
		},
	},
}

function mod:LoadConfig(db)
	local function selectedUnit() return db.selectedUnit end
    local function selectedUnitData()
		return core:getSelected("unitframes", modName, format("units[%s]", selectedUnit() or ""), "player")
	end
	core.unitframes.args[modName] = {
		type = "group",
		name = L[modName],
		get = function(info) return selectedUnitData()[info[#info]] end,
		set = function(info, value) selectedUnitData()[info[#info]] = value self:Toggle(db) end,
		args = {
			AuraBars = {
				order = 1,
				type = "group",
				name = L["Aura Bars"],
				guiInline = true,
				args = {
					enabled = {
						order = 1,
						type = "toggle",
						name = core.pluginColor..L["Enable"],
						desc = L["Adds extra configuration options for aura bars.\n\n For options like size and detachment, use ElvUI Aura Bars Movers!"],
					},
					unitDropdown = {
						order = 2,
						type = "select",
						name = L["Select Unit"],
						desc = "",
						get = function() return db.selectedUnit end,
						set = function(_, value) db.selectedUnit = value end,
						values = function() return core:GetUnitDropdownOptions(db.units) end,
					},
				},
			},
			spellTime = {
				order = 2,
				type = "group",
				name = L["Spell Time"],
				guiInline = true,
				disabled = function() return not selectedUnitData().enabled end,
				args = {
					spelltimeHide = {
						order = 1,
						type = "toggle",
						width = "full",
						name = L["Hide"],
						desc = "",
					},
					spelltimePoint = {
						order = 2,
						type = "select",
						name = L["Point"],
						desc = "",
						values = E.db.Extras.pointOptions,
						hidden = function() return selectedUnitData().spelltimeHide end,
					},
					spelltimeRelativeTo = {
						order = 3,
						type = "select",
						name = L["Relative Point"],
						desc = "",
						values = E.db.Extras.pointOptions,
						hidden = function() return selectedUnitData().spelltimeHide end,
					},
					spelltimeXOffset = {
						order = 4,
						type = "range",
						min = -60, max = 60, step = 1,
						name = L["X Offset"],
						desc = "",
						hidden = function() return selectedUnitData().spelltimeHide end,
					},
					spelltimeYOffset = {
						order = 5,
						type = "range",
						min = -60, max = 60, step = 1,
						name = L["Y Offset"],
						desc = "",
						hidden = function() return selectedUnitData().spelltimeHide end,
					},
				},
			},
			spellName = {
				order = 3,
				type = "group",
				name = L["Spell Name"],
				guiInline = true,
				disabled = function() return not selectedUnitData().enabled end,
				args = {
					spellnameHide = {
						order = 1,
						type = "toggle",
						width = "full",
						name = L["Hide"],
						desc = "",
					},
					spellnamePoint = {
						order = 2,
						type = "select",
						name = L["Point"],
						desc = "",
						values = E.db.Extras.pointOptions,
						hidden = function() return selectedUnitData().spellnameHide end,
					},
					spellnameRelativeTo = {
						order = 3,
						type = "select",
						name = L["Relative Point"],
						desc = "",
						values = E.db.Extras.pointOptions,
						hidden = function() return selectedUnitData().spellnameHide end,
					},
					spellnameXOffset = {
						order = 4,
						type = "range",
						min = -60, max = 60, step = 1,
						name = L["X Offset"],
						desc = "",
						hidden = function() return selectedUnitData().spellnameHide end,
					},
					spellnameYOffset = {
						order = 5,
						type = "range",
						min = -60, max = 60, step = 1,
						name = L["Y Offset"],
						desc = "",
						hidden = function() return selectedUnitData().spellnameHide end,
					},
				},
			},
			icon = {
				order = 4,
				type = "group",
				name = L["Icon"],
				guiInline = true,
				disabled = function() return not selectedUnitData().enabled end,
				args = {
					bounce = {
						order = 1,
						type = "toggle",
						name = L["Bounce Icon Points"],
						desc = L["Set icon to the opposite side of the bar each new bar."],
					},
					bounceFlipStartPos = {
						order = 2,
						type = "toggle",
						name = L["Flip Starting Position"],
						desc = "",
						disabled = function() return not selectedUnitData().enabled or not selectedUnitData().bounce end,
					},
					iconSize = {
						order = 3,
						type = "range",
						min = 4, max = 60, step = 1,
						name = L["Icon Size"],
						desc = "",
					},
					iconXoffset = {
						order = 4,
						type = "range",
						min = 0, max = 40, step = 1,
						name = L["X Offset"],
						desc = L["0 to disable."],
					},
				},
			},
		},
	}
	if not db.units.target then
		for _, type in pairs({'target', 'focus', 'pet'}) do
			db.units[type] = CopyTable(db.units.player)
		end
	end
end


local function positionBars(db, bar, iconHolder, barIndex)
	if db.bounce then
		iconHolder:ClearAllPoints()

		local isEvenBar = (barIndex % 2 == 0)

		if db.bounceFlipStartPos then
			if isEvenBar then
				iconHolder:Point("RIGHT", bar, "LEFT", -db.iconXoffset, 0)
			else
				iconHolder:Point("LEFT", bar, "RIGHT", db.iconXoffset, 0)
			end
		else
			if isEvenBar then
				iconHolder:Point("LEFT", bar, "RIGHT", db.iconXoffset, 0)
			else
				iconHolder:Point("RIGHT", bar, "LEFT", -db.iconXoffset, 0)
			end
		end
	elseif db.iconXoffset ~= 0 then
		iconHolder:ClearAllPoints()
		iconHolder:Point("RIGHT", bar, "LEFT", -db.iconXoffset, 0)
	end
end

function mod:Construct_AuraBars()
	local frame = self:GetParent():GetParent()
	local unitframeType = frame.unitframeType
	local db = E.db.Extras.unitframes[modName].units[unitframeType]

	if not db.enabled then return end

	barsCreated[unitframeType] = barsCreated[unitframeType] + 1

	local bar = self.statusBar
	positionBars(db, bar, bar.iconHolder, barsCreated[unitframeType])

	bar.spelltime:ClearAllPoints()
	bar.spelltime:Point(db.spelltimePoint, bar, db.spelltimeRelativeTo, db.spelltimeXOffset, db.spelltimeYOffset)
	bar.spelltime:Show()
	if db.spelltimeHide then
		bar.spelltime:Hide()
	end

	if db.spellnameHide then
		bar.spellname:Hide()
	else
		bar.spellname:ClearAllPoints()
		bar.spellname:Point(db.spellnamePoint, bar, db.spellnameRelativeTo, db.spellnameXOffset, db.spellnameYOffset)
		if not db.spelltimeHide then
			bar.spellname:Point("RIGHT", bar.spelltime, "LEFT")
		elseif not find(db.spellnameRelativeTo, "RIGHT") then
			bar.spellname:Point("RIGHT", bar, "RIGHT")
		end
		bar.spellname:Show()
	end

	bar.iconHolder:Size(db.iconSize, db.iconSize)
end

function mod:UpdateFrame(frame, db)
	local auraBars = frame.AuraBars
	if not auraBars or not db.aurabar.enable then return end

	local unitframeType = frame.unitframeType

	barsCreated[unitframeType] = 0
	for _, bar in ipairs(auraBars.bars) do
		UF.Construct_AuraBars(bar)
		bar.statusBar.icon:SetTexCoord(unpack(E.TexCoords))
	end

	if frame == _G["ElvUF_Player"] and _G["ElvUF_Target"]
	 and E.db.unitframe.units.target.aurabar.enable
	 and E.db.unitframe.units.target.aurabar.attachTo == "PLAYER_AURABARS" then
		barsCreated['target'] = 0
		for _, bar in ipairs(_G["ElvUF_Target"].AuraBars.bars) do
			UF.Construct_AuraBars(bar)
			bar.statusBar.icon:SetTexCoord(unpack(E.TexCoords))
		end
	end
end

function mod:UpdatePostUpdateAuraBars(db)
	twipe(barsCreated)
	local units = db.units
	for _, frame in ipairs(core:AggregateUnitFrames()) do
		local unitframeType = frame.unitframeType
		if units[unitframeType] then
			if frame.db.aurabar and frame.db.aurabar.enable then
				local auraBars = frame.AuraBars

				auraBars.gap = units[unitframeType].enabled and -frame.db.aurabar.height or (-frame.BORDER + frame.SPACING*3)
				auraBars.PostCreateBar = UF.Construct_AuraBars
				if not self:IsHooked(auraBars, "SetAnchors") then
					self:SecureHook(auraBars, "SetAnchors", function(f)
						for _, bar in ipairs(f.bars) do
							local udb = units[unitframeType]
							if udb and udb.enabled then
								bar.statusBar.iconHolder:Size(udb.iconSize, udb.iconSize)
							end
						end
					end)
				end
				auraBars:SetAnchors()

				UF:Configure_AuraBars(frame)

				-- update existing bars
				barsCreated[unitframeType] = 0
				for _, bar in ipairs(auraBars.bars) do
					UF.Construct_AuraBars(bar)
					if not units[unitframeType].enabled then
						bar.statusBar.iconHolder:ClearAllPoints()
						bar.statusBar.iconHolder:Point("RIGHT", bar.statusBar, "LEFT", 0, 0)
						bar.statusBar.spelltime:ClearAllPoints()
						bar.statusBar.spelltime:Point("RIGHT", bar.statusBar, "RIGHT", 0, 0)
					end
					bar.statusBar.icon:SetTexCoord(unpack(E.TexCoords))
				end
			end
		end
	end
end


-- newer versions of ElvUI v7 use the aura bars of retail: the element holds the bars, each bar is the statusbar itself
local function getBarsDB(auraBars)
	local db = not core.reload and E.db.Extras.unitframes[modName].units[auraBars:GetParent().unitframeType]

	return db and db.enabled and db
end

local function movesIcon(db)
	return db.bounce or db.iconXoffset ~= 0
end

function mod:AuraBars_UpdateBar(bar)
	local db = getBarsDB(bar:GetParent())

	if not db then
		if bar.extrasStyled then
			bar.timeText:ClearAllPoints()
			bar.timeText:Point("RIGHT", bar, "RIGHT", -2, 0)
			bar.timeText:Show()

			bar.nameText:ClearAllPoints()
			bar.nameText:Point("LEFT", bar, "LEFT", 2, 0)
			bar.nameText:Point("RIGHT", bar.timeText, "LEFT", -4, 0)
			bar.nameText:Show()

			bar.extrasStyled = nil
		end

		return
	end

	bar.extrasStyled = true

	bar.timeText:ClearAllPoints()
	bar.timeText:Point(db.spelltimePoint, bar, db.spelltimeRelativeTo, db.spelltimeXOffset, db.spelltimeYOffset)

	if db.spelltimeHide then
		bar.timeText:Hide()
	else
		bar.timeText:Show()
	end

	if db.spellnameHide then
		bar.nameText:Hide()
	else
		bar.nameText:ClearAllPoints()
		bar.nameText:Point(db.spellnamePoint, bar, db.spellnameRelativeTo, db.spellnameXOffset, db.spellnameYOffset)
		if not db.spelltimeHide then
			bar.nameText:Point("RIGHT", bar.timeText, "LEFT")
		elseif not find(db.spellnameRelativeTo, "RIGHT") then
			bar.nameText:Point("RIGHT", bar, "RIGHT")
		end
		bar.nameText:Show()
	end
end

function mod:Configure_AuraBars(frame)
	local auraBars = frame.AuraBars
	local db = auraBars and auraBars.border and getBarsDB(auraBars)

	if db and movesIcon(db) then
		auraBars.xOffset = auraBars.border -- the icon is outside, use its space for the bar
	end
end

function mod:PostUpdate_AuraBars() -- the bars are sorted at this point
	local db = getBarsDB(self)
	if not db then return end

	local size = db.iconSize - (self.border * 2)

	for i = 1, self.visibleAuras do
		local bar = self[i]
		bar.icon:SetSize(size, size)

		if movesIcon(db) then
			positionBars(db, bar, bar.icon, i)

			local onRight = db.bounce and (i % 2 == 0) == not db.bounceFlipStartPos
			local inset = -(size + db.iconXoffset)
			bar:SetHitRectInsets(onRight and 0 or inset, onRight and inset or 0, 0, 0) -- the icon shows the tooltip too
		end
	end
end

function mod:UpdateAuraBars(db)
	if not self:IsHooked(UF, "AuraBars_UpdateBar") then
		self:SecureHook(UF, "AuraBars_UpdateBar", self.AuraBars_UpdateBar)
		self:SecureHook(UF, "Configure_AuraBars", self.Configure_AuraBars)
	end

	for _, frame in ipairs(core:AggregateUnitFrames()) do
		local auraBars = frame.AuraBars
		if auraBars and db.units[frame.unitframeType] then
			if not self:IsHooked(auraBars, "PostUpdate") then
				self:SecureHook(auraBars, "PostUpdate", self.PostUpdate_AuraBars)
			end

			UF:Configure_AuraBars(frame)

			if frame:IsElementEnabled("AuraBars") then
				auraBars:ForceUpdate()
			end
		end
	end
end


function mod:Toggle(db)
	if UF.AuraBars_UpdateBar then
		self:UpdateAuraBars(db)

		return
	end

	local enable
	if not core.reload then
		for _, enabled in pairs(db.units) do
			if enabled then enable = true break end
		end
	end
	if enable then
		if not self:IsHooked(UF, "Construct_AuraBars") then self:SecureHook(UF, "Construct_AuraBars", self.Construct_AuraBars) end
		for _, type in ipairs({"Update_PlayerFrame", "Update_TargetFrame", "Update_FocusFrame", "Update_PetFrame"}) do
			if not self:IsHooked(UF, type) then self:SecureHook(UF, type, self.UpdateFrame) end
		end
		self.initialized = true
	elseif self.initialized then
		if self:IsHooked(UF, "Construct_AuraBars") then self:Unhook(UF, "Construct_AuraBars") end
		for _, type in ipairs({"Update_PlayerFrame", "Update_TargetFrame", "Update_FocusFrame", "Update_PetFrame"}) do
			if self:IsHooked(UF, type) then self:Unhook(UF, type) end
		end
	end
	if self.initialized then
		self:UpdatePostUpdateAuraBars(db)
	end
end

function mod:InitializeCallback()
	if not E.private.unitframe.enable then return end

	local db = E.db.Extras.unitframes[modName]
	mod:LoadConfig(db)
	mod:Toggle(db)
end

core.modules[modName] = mod.InitializeCallback