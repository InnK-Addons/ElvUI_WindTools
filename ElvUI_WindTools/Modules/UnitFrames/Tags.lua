local W, F, E, L = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable
local Tags = W:NewModule("Tags") ---@class Tags: AceModule
local RangeCheck = LibStub("LibRangeCheck-2.0")
local C = W.Utilities.Color

local floor = floor
local format = format
local ipairs = ipairs
local pairs = pairs
local select = select
local strlower = strlower

local GetClassColor = GetClassColor
local UnitClass = UnitClass
local UnitGetTotalAbsorbs = UnitGetTotalAbsorbs
local UnitGetTotalHealAbsorbs = UnitGetTotalHealAbsorbs
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local UnitIsConnected = UnitIsConnected
local UnitIsUnit = UnitIsUnit
local UnitPower = UnitPower
local UnitPowerMax = UnitPowerMax
local UnitPowerType = UnitPowerType

local SPELL_POWER_MANA = SPELL_POWER_MANA

local function TruncateWhenZero(value)
	return value and value ~= 0 and value or ""
end

local function HealthPercent(unit)
	local maximum = UnitHealthMax(unit)
	return maximum > 0 and UnitHealth(unit) / maximum * 100 or 0
end

local function PowerPercent(unit)
	local maximum = UnitPowerMax(unit)
	return maximum > 0 and UnitPower(unit) / maximum * 100 or 0
end

local function GetClassColorString(class)
	local hexString = select(4, GetClassColor(class))
	return "|c" .. hexString
end

function Tags:AddTagInfo()
	local info = {
		perhp1f = {
			category = F.GetWindStyleText(L["Health"]),
			description = format(
				L["The percentage of health without percent sign and status"] .. " (%s = 1)",
				L["Decimal Length"]
			),
			order = 1,
		},
		perhp2f = {
			category = F.GetWindStyleText(L["Health"]),
			description = format(
				L["The percentage of health without percent sign and status"] .. " (%s = 2)",
				L["Decimal Length"]
			),
			order = 2,
		},
		perhp3f = {
			category = F.GetWindStyleText(L["Health"]),
			description = format(
				L["The percentage of health without percent sign and status"] .. " (%s = 3)",
				L["Decimal Length"]
			),
			order = 3,
		},
		["absorbs-autohide"] = {
			category = F.GetWindStyleText(L["Health"]),
			description = format(
				L["Just like %s, but it will be hidden when the amount is zero."],
				F.GetWindStyleText("[absorbs]")
			),
			order = 4,
		},
		["healabsorbs-autohide"] = {
			category = F.GetWindStyleText(L["Health"]),
			description = format(
				L["Just like %s, but it will be hidden when the amount is zero."],
				F.GetWindStyleText("[healabsorbs]")
			),
			order = 5,
		},
		["smart-power"] = {
			category = F.GetWindStyleText(L["Power"]),
			description = L["Automatically select the best format of power (e.g. Rogue is 120, Mage is 100%)"],
			order = 1,
		},
		["smart-power-nosign"] = {
			category = F.GetWindStyleText(L["Power"]),
			description = L["Automatically select the best format of power (e.g. Rogue is 120, Mage is 100)"],
			order = 2,
		},
		["range:expectation"] = {
			category = F.GetWindStyleText(L["Range"]),
			description = L["Range Expectation"],
			order = 2,
		},
		["classcolor:player"] = {
			category = F.GetWindStyleText(L["Color"]),
			description = L["The color of the player's class"],
			order = 0,
		},
	}

	for i, classFile in ipairs(_G.CLASS_SORT_ORDER) do
		info["classcolor:" .. strlower(classFile)] = {
			category = F.GetWindStyleText(L["Color"]),
			description = format(L["The color of %s"], C.StringWithClassColor(_G.LOCALIZED_CLASS_NAMES_MALE[classFile], classFile)),
			order = i,
		}
	end

	for _, style in pairs(F.GetClassIconStyleList()) do
		info["classicon-" .. style] = {
			category = F.GetWindStyleText(L["Class Icon"]) .. " - " .. style,
			description = L["The class icon of the player's class"],
		}

		for _, classFile in ipairs(_G.CLASS_SORT_ORDER) do
			info["classicon-" .. style .. ":" .. strlower(classFile)] = {
				category = F.GetWindStyleText(L["Class Icon"]) .. " - " .. style,
				description = format(
					L["The class icon of %s"],
					C.StringWithClassColor(_G.LOCALIZED_CLASS_NAMES_MALE[classFile], classFile)
				),
			}
		end
	end

	for tagName, tagInfo in pairs(info) do
		E:AddTagInfo(tagName, tagInfo.category, tagInfo.description, tagInfo.order, tagInfo.hidden)
	end
end

function Tags:Initialize()
	if not E.private.WT.unitFrames.tags.enable then
		return
	end

	-- Health Percentage
	E:AddTag("perhp1f", "UNIT_HEALTH UNIT_MAXHEALTH", function(unit)
		return format("%.1f", HealthPercent(unit))
	end)

	E:AddTag("perhp2f", "UNIT_HEALTH UNIT_MAXHEALTH", function(unit)
		return format("%.2f", HealthPercent(unit))
	end)

	E:AddTag("perhp3f", "UNIT_HEALTH UNIT_MAXHEALTH", function(unit)
		return format("%.3f", HealthPercent(unit))
	end)

	-- Absorbs autohide
	E:AddTag("absorbs-autohide", "UNIT_ABSORB_AMOUNT_CHANGED", function(unit)
		return TruncateWhenZero(UnitGetTotalAbsorbs(unit))
	end)

	E:AddTag("healabsorbs-autohide", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", function(unit)
		return TruncateWhenZero(UnitGetTotalHealAbsorbs(unit))
	end)

	-- Range
	E:AddTag("range:expectation", 0.1, function(unit)
		if RangeCheck and UnitIsConnected(unit) and not UnitIsUnit(unit, "player") then
			local minRange, maxRange = RangeCheck:GetRange(unit)
			return minRange and maxRange and format("%s", floor((minRange + maxRange) / 2)) or ""
		end
	end)

	-- Smart power
	E:AddTag("smart-power", "UNIT_DISPLAYPOWER UNIT_POWER_FREQUENT UNIT_MAXPOWER", function(unit)
		if UnitPowerType(unit) == SPELL_POWER_MANA then
			return format("%d%%", PowerPercent(unit))
		end

		return UnitPower(unit)
	end)

	E:AddTag("smart-power-nosign", "UNIT_DISPLAYPOWER UNIT_POWER_FREQUENT UNIT_MAXPOWER", function(unit)
		if UnitPowerType(unit) == SPELL_POWER_MANA then
			return format("%d", PowerPercent(unit))
		end

		return UnitPower(unit)
	end)

	-- Class Color Color Prefixes
	E:AddTag("classcolor:player", 1e10, function()
		return GetClassColorString(E.myclass)
	end)

	for _, upperText in ipairs(_G.CLASS_SORT_ORDER) do
		local tag = "classcolor:" .. strlower(upperText)
		E:AddTag(tag, 1e10, function()
			return GetClassColorString(upperText)
		end)
	end

	-- Class Icons
	for _, style in pairs(F.GetClassIconStyleList()) do
		E:AddTag("classicon-" .. style, "UNIT_NAME_UPDATE", function(unit)
			local englishClass = select(2, UnitClass(unit))
			if not englishClass then
				return ""
			end

			return F.GetClassIconStringWithStyle(englishClass, style) or ""
		end)

		for _, englishClass in ipairs(_G.CLASS_SORT_ORDER) do
			E:AddTag("classicon-" .. style .. ":" .. strlower(englishClass), "UNIT_NAME_UPDATE", function()
				return F.GetClassIconStringWithStyle(englishClass, style) or ""
			end)
		end
	end

	self:AddTagInfo()
end

W:RegisterModule(Tags:GetName())
