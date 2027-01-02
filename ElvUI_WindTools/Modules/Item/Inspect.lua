local W, F, E, L = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable
local I = W:NewModule("Inspect", "AceEvent-3.0", "AceHook-3.0") ---@class Inspect: AceModule, AceEvent-3.0, AceHook-3.0
local C = W.Utilities.Color
local S = W.Modules.Skins ---@type Skins
local MF = W.Modules.MoveFrames ---@type MoveFrames
local async = W.Utilities.Async

-- Core logic, utility functions are modified from TinyInspect.
-- Credits & Copyright: loudsoul, Witnesscm
local _G = _G
local abs = abs
local floor = floor
local format = format
local gsub = gsub
local hooksecurefunc = hooksecurefunc
local ipairs = ipairs
local math_pi = math.pi
local max = max
local pairs = pairs
local select = select
local strfind = strfind
local strmatch = strmatch
local tContains = tContains
local tinsert = tinsert
local tonumber = tonumber
local tremove = tremove
local type = type
local wipe = wipe

local ChatEdit_ActivateChat = ChatEdit_ActivateChat
local ChatEdit_ChooseBoxForSend = ChatEdit_ChooseBoxForSend
local ChatEdit_InsertLink = ChatEdit_InsertLink
local CreateFrame = CreateFrame
local GetInventoryItemLink = GetInventoryItemLink
local GetInventoryItemTexture = GetInventoryItemTexture
local GetItemGem = GetItemGem
local GetItemInfo = GetItemInfo
local GetItemInfoInstant = GetItemInfoInstant
local GetItemQualityColor = GetItemQualityColor
local GetItemStats = GetItemStats
local IsAddOnLoaded = IsAddOnLoaded
local Mixin = Mixin
local SetPortraitTexture = SetPortraitTexture
local UnitClass = UnitClass
local UnitGUID = UnitGUID
local UnitHealthMax = UnitHealthMax
local UnitIsUnit = UnitIsUnit
local UnitLevel = UnitLevel
local UnitName = UnitName

local C_Inspect_GetAvgItemLevel = C_Inspect.GetAvgItemLevel

local GetInspectSpecialization = E.GetInspectSpecialization
local GetSpecialization = E.GetSpecialization
local GetSpecializationInfo = E.GetSpecializationInfo
local GetSpecializationInfoByID = E.GetSpecializationInfoByID

local EMPTY = EMPTY
local Enum_ItemQuality = Enum.ItemQuality

local MISSING_ICON = "Interface\\Cursor\\Quest"
local CIRCLE_MASK = "Interface\\FriendsFrame\\Battlenet-Portrait"
local LABEL_COLOR = C.GetRGBFromTemplate("cyan-300")
local PANEL_MIN_WIDTH = 250
local PANEL_COMPONENT_SPACING = 4
local STAT_ROW_SEPARATOR_SPACING = 3
local STAT_ROW_HEIGHT = 20
local STAT_PADDING = 10
local ITEM_LEVEL_CHECK_INTERVAL = 0.08
local INSPECT_WAIT_MAX_SECONDS = 1
local INSPECT_WAIT_MAX_ROUNDS = floor(INSPECT_WAIT_MAX_SECONDS / ITEM_LEVEL_CHECK_INTERVAL)

local RETRIEVING_ITEM_INFO = RETRIEVING_ITEM_INFO
local ITEM_LEVEL = ITEM_LEVEL
local ITEM_LEVEL_ALT = ITEM_LEVEL_ALT
local ITEM_MIN_LEVEL = ITEM_MIN_LEVEL

local MATCH_ITEM_LEVEL = ITEM_LEVEL:gsub("%%d", "(%%d+)")
local MATCH_MIN_LEVEL = ITEM_MIN_LEVEL:gsub("%%d", "(%%d+)")
local MATCH_ITEM_LEVEL_ALT = ITEM_LEVEL_ALT and ITEM_LEVEL_ALT:gsub("%%d(%s?)%(%%d%)", "%%d+%1%%((%%d+)%%)")

local DISPLAY_SLOTS = {}
for index, localizedName in ipairs(W.EquipmentSlots) do
	if not tContains({ INVSLOT_BODY, INVSLOT_TABARD }, index) then
		tinsert(DISPLAY_SLOTS, { index = index, name = gsub(localizedName, "%d", "") })
	end
end

local STATS_CONFIG = {
	groups = {
		{
			type = "header",
			rows = {
				{ key = "header", isHeader = true },
			},
		},
		{
			type = "basic",
			color = "blue-400",
			rows = {
				{ key = "level", name = L["[ABBR] Level"] },
				{ key = "health", name = L["[ABBR] Health"] },
				{ key = "itemLevel", name = L["[ABBR] Item Level"], diffType = "value" },
			},
		},
		{
			type = "primary",
			color = "amber-400",
			rows = {
				{ key = "stamina", name = L["[ABBR] Stamina"], diffType = "percent" },
				{ key = "strength", name = L["[ABBR] Strength"], diffType = "percent" },
				{ key = "agility", name = L["[ABBR] Agility"], diffType = "percent" },
				{ key = "intellect", name = L["[ABBR] Intellect"], diffType = "percent" },
			},
		},
		{
			type = "combat",
			color = "green-500",
			rows = {
				{ key = "crit", name = L["[ABBR] Critical Strike"], diffType = "percent" },
				{ key = "haste", name = L["[ABBR] Haste"], diffType = "percent" },
			},
		},
	},
}

---@type { released: InspectCircleIcon[] }
local circleIconPool = {
	nextID = 1,
	released = {},
}

---@class InspectCircleIcon
local circleIconPrototype = {}

function circleIconPrototype:OnEnter()
	if not self.itemLink and not self.itemID and not self.name then
		return
	end

	_G.GameTooltip:SetOwner(self, "ANCHOR_CURSOR", 0, 10)
	_G.GameTooltip:ClearLines()

	if self.itemLink then
		_G.GameTooltip:SetHyperlink(self.itemLink)
	elseif self.itemID then
		_G.GameTooltip:SetHyperlink("item:" .. self.itemID)
	elseif self.name and self.name ~= "" then
		_G.GameTooltip:AddLine(self.name, 1, 1, 1)
	end

	_G.GameTooltip:Show()
end

function circleIconPrototype:OnLeave()
	_G.GameTooltip:Hide()
end

function circleIconPrototype:Reset()
	self.name = nil
	self.itemLink = nil
	self.itemID = nil
	self.Texture:SetTexture(nil)
	self.Border:SetVertexColor(1, 1, 1, 1)
	self:Hide()
end

---Updates the size of the circle icon
---@param size number? The size of the icon (default: 17)
function circleIconPrototype:UpdateSize(size)
	size = size or 17
	self:Size(size)
	self.Texture:Size(size - 2)
	self.Border:Size(size + 4)
end

---Sets the data for the circle icon
---@param data SocketGemInfo The item link to display
function circleIconPrototype:AsGemSocket(data)
	self.name, self.itemLink, self.itemID = data.name, data.link, data.socketItemID

	if not data.link then
		self:UpdateStyle(MISSING_ICON, nil, data.socketItemID and "stone-500" or "red-800")
		return
	end

	async.WithItemLink(data.link, function(item)
		if self.itemLink ~= data.link then
			return
		end

		if not item or item:IsItemEmpty() then
			return self:Reset()
		end

		local tex, quality = item:GetItemIcon(), item:GetItemQuality()
		if not tex then
			return self:Reset()
		end

		self:UpdateStyle(tex, quality or Enum_ItemQuality.Common)
	end)
end

---Applies the texture and border color to the circle icon
---@param texture number|string The texture path or texture ID
---@param quality Enum.ItemQuality? The item quality for the border color
---@param colorTemplate ColorTemplate? The color template for the border
function circleIconPrototype:UpdateStyle(texture, quality, colorTemplate)
	self.Texture:SetTexture(texture)
	self.Texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	if texture == MISSING_ICON then
		self.Texture:SetRotation(-math_pi / 18)
		self.Texture:SetScale(0.92)
	else
		self.Texture:SetRotation(0)
		self.Texture:SetScale(1)
	end

	local r, g, b, a
	if quality then
		r, g, b = GetItemQualityColor(quality)
		a = 1
	else
		r, g, b = C.ExtractRGBFromTemplate(colorTemplate or "red-800")
		a = 0.7
	end

	self.Border:SetVertexColor(r, g, b, a)
	self.Texture:Show()
	self.Border:Show()
	self:Show()
end

---Creates a new circle icon
---@return InspectCircleIcon
function circleIconPool:CreateIcon()
	---@class InspectCircleIcon : Frame, BackdropTemplateMixin
	local frame = CreateFrame("Frame", "WTInspectCircleIcon" .. self.nextID, E.UIParent)
	Mixin(frame, circleIconPrototype)

	frame.Texture = frame:CreateTexture(nil, "ARTWORK")
	frame.Texture:Point("CENTER")
	frame.Texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	frame.Border = frame:CreateTexture(nil, "BORDER")
	frame.Border:SetTexture(W.Media.Textures.inspectGemBG)
	frame.Border:Point("CENTER", frame.Texture, "CENTER")

	frame:SetScript("OnEnter", frame.OnEnter)
	frame:SetScript("OnLeave", frame.OnLeave)

	self.nextID = self.nextID + 1

	return frame
end

---Acquires a circle icon from the pool
---@return InspectCircleIcon icon The acquired circle icon
function circleIconPool:Acquire()
	return tremove(self.released) or self:CreateIcon()
end

---Releases a circle icon back to the pool
---@param icon InspectCircleIcon The circle icon to release
function circleIconPool:Release(icon)
	if not icon then
		return
	end

	icon:Reset()
	icon:SetParent(E.UIParent)
	icon:ClearAllPoints()
	tinsert(self.released, icon)
end

---@alias SocketGemInfo { name: string?, link: string?, socketItemID: number? }

---Gets gem information for an item including empty sockets
---Modified from TinyInspect
---@param itemLink string The item link to analyze
---@return SocketGemInfo[]? gemInfo Array of gem information including empty sockets
local gemRequestTooltip

local function RequestGemInfo(itemLink)
	if not gemRequestTooltip then
		gemRequestTooltip = CreateFrame("GameTooltip", "WTInspectGemRequestTooltip", nil, "GameTooltipTemplate")
	end
	gemRequestTooltip:SetOwner(E.UIParent, "ANCHOR_NONE")
	gemRequestTooltip:SetHyperlink(itemLink)
	gemRequestTooltip:Hide()
end

local function GetItemGemInfo(itemLink)
	local info = {} ---@type SocketGemInfo[]
	local stats = GetItemStats(itemLink)

	if stats then
		for key, num in pairs(stats) do
			if strfind(key, "EMPTY_SOCKET_", 1, true) then
				for _ = 1, num do
					tinsert(info, { name = _G[key] or EMPTY })
				end
			end
		end
	end

	local gemFields = { strmatch(itemLink, "item:%-?%d+:%-?%d+:(%-?%d+):(%-?%d+):(%-?%d+):(%-?%d+)") }
	local pending = false
	for i = 1, 4 do
		local name, link = GetItemGem(itemLink, i)
		if link then
			if info[i] then
				info[i].name, info[i].link = name, link
			else
				tinsert(info, { name = name, link = link })
			end
		elseif (tonumber(gemFields[i]) or 0) ~= 0 then
			pending = true
		end
	end

	-- GetItemGem returns nil for gems missing from the item cache; the item tooltip makes the client request them.
	if pending then
		RequestGemInfo(itemLink)
	end

	return info, pending
end

local function ParseItemLevelFromTooltipLine(text)
	if not text or text == "" then
		return
	end
	local ilvl = (MATCH_ITEM_LEVEL_ALT and strmatch(text, MATCH_ITEM_LEVEL_ALT))
		or (not strmatch(text, MATCH_MIN_LEVEL) and strmatch(text, MATCH_ITEM_LEVEL))
	return ilvl and tonumber(ilvl) or nil
end

--- Item level as shown on the item tooltip.
---@param link string
---@return number?
local function GetDisplayedItemLevelFromHyperlink(link)
	local info = E:ScanTooltip_HyperlinkInfo(link)
	if not info or not info.lines then
		return
	end
	local firstLine = info.lines[1]
	local firstText = firstLine and firstLine.leftText
	if firstText == RETRIEVING_ITEM_INFO then
		return
	end
	for i = 1, #info.lines do
		local line = info.lines[i]
		if line then
			local level = ParseItemLevelFromTooltipLine(line.leftText)
			if level then
				return level
			end
			level = ParseItemLevelFromTooltipLine(line.rightText)
			if level then
				return level
			end
		end
	end
end

---@alias InspectItemInfo {
--- level: number,
--- link: string,
--- name: string,
--- quality: Enum.ItemQuality,
--- slotIndex: number,
--- subType: string,
--- texture: string,
--- type: string,
---}

---Gets item information for a specific inventory slot of a unit
---@param unit UnitToken The unit to inspect
---@param slotIndex number The inventory slot index
---@return InspectItemInfo? itemInfo The item information, or nil if no item is found
local function GetUnitSlotItemInfo(unit, slotIndex)
	local link = GetInventoryItemLink(unit, slotIndex)
	if not link then
		if GetInventoryItemTexture(unit, slotIndex) then
			E:GetGearSlotInfo(unit, slotIndex, true)
		end
		return
	end

	local itemName, _, itemQuality, baseItemLevel, _, itemType, itemSubType, _, _, itemTexture = GetItemInfo(link)
	local _, _, _, _, _, itemClassID, itemSubClassID = GetItemInfoInstant(link)

	local actualItemLevel = baseItemLevel

	local slotInfo = E:GetGearSlotInfo(unit, slotIndex)
	if type(slotInfo) == "table" and type(slotInfo.iLvl) == "number" then
		actualItemLevel = slotInfo.iLvl
	end

	if not actualItemLevel or actualItemLevel <= 0 then
		actualItemLevel = GetDisplayedItemLevelFromHyperlink(link)
	end

	return {
		classID = itemClassID,
		level = actualItemLevel,
		link = link,
		name = itemName,
		quality = itemQuality,
		slotIndex = slotIndex,
		subClassID = itemSubClassID,
		subType = itemSubType,
		texture = itemTexture,
		type = itemType,
	}
end

local function GetUnitSpecializationInfo(unit)
	if unit == "player" then
		local specIndex = GetSpecialization()
		if not specIndex then
			return
		end

		local _, name, _, icon = GetSpecializationInfo(specIndex)
		return { icon = icon, name = name }
	end

	local specID = GetInspectSpecialization(unit)
	if not specID or specID == 0 then
		return
	end

	local _, name, _, icon = GetSpecializationInfoByID(specID)
	return { icon = icon, name = name }
end

---@class EquipmentStats
---@field stamina number
---@field strength number
---@field agility number
---@field intellect number
---@field crit number
---@field haste number

---Calculates stats from all equipped items
---@param unit UnitToken The unit to collect stats from
---@return EquipmentStats stats Table containing all stats from equipment
local function CalculateStatsFromEquipment(unit)
	---@type EquipmentStats
	local stats = {
		stamina = 0,
		strength = 0,
		agility = 0,
		intellect = 0,
		crit = 0,
		haste = 0,
	}
	for _, slotInfo in ipairs(DISPLAY_SLOTS) do
		local itemLink = GetInventoryItemLink(unit, slotInfo.index)
		if itemLink then
			local itemStats = GetItemStats(itemLink)
			if itemStats then
				stats.stamina = stats.stamina + (itemStats["ITEM_MOD_STAMINA_SHORT"] or 0)
				stats.strength = stats.strength + (itemStats["ITEM_MOD_STRENGTH_SHORT"] or 0)
				stats.agility = stats.agility + (itemStats["ITEM_MOD_AGILITY_SHORT"] or 0)
				stats.intellect = stats.intellect + (itemStats["ITEM_MOD_INTELLECT_SHORT"] or 0)
				stats.crit = stats.crit + (itemStats["ITEM_MOD_CRIT_RATING_SHORT"] or 0)
				stats.haste = stats.haste + (itemStats["ITEM_MOD_HASTE_RATING_SHORT"] or 0)
			end
		end
	end

	return stats
end

---@class UnitStatistics : EquipmentStats
---@field level number
---@field health number
---@field itemLevel number?

---Collects unit statistics for comparison
---@param unit string The unit to collect stats from
---@param itemLevel number? The item level of the unit
---@return UnitStatistics stats Table containing all collected statistics
local function GetUnitStats(unit, itemLevel)
	local result = CalculateStatsFromEquipment(unit)

	result.level = UnitLevel(unit)
	result.health = UnitHealthMax(unit)
	result.itemLevel = type(itemLevel) == "number" and itemLevel or nil

	---@cast result UnitStatistics

	return result
end

function I:ShouldShowPanel(unit, parent)
	if not self.db or not self.db.enable or not parent or not parent:IsShown() then
		return false
	end

	if parent == _G.PaperDollFrame then
		if not self.db.player then
			return false
		end
	elseif parent == _G.InspectFrame then
		if not self.db.inspect or _G.CharacterFrame:IsShown() then
			return false
		end
	elseif unit == "player" and _G.InspectFrame.WTInspect and parent == _G.InspectFrame.WTInspect then
		if not self.db.playerOnInspect or UnitIsUnit(parent.unit, "player") then
			return false
		end
	end

	return true
end

function I:CreatePanel(parent)
	if parent.WTInspect then
		return parent.WTInspect
	end

	local frame = CreateFrame("Frame", nil, parent)

	-- Frame
	frame:Width(PANEL_MIN_WIDTH)
	frame:SetFrameLevel(0)
	frame:Point("TOPLEFT", parent, "TOPRIGHT", 3, 0)
	frame:Point("BOTTOMLEFT", parent, "BOTTOMRIGHT", 3, 0)
	frame:SetTemplate("Transparent")
	S:CreateShadowModule(frame)
	S:MerathilisUISkin(frame)

	frame.CloseButton = CreateFrame("Button", nil, frame, "UIPanelCloseButton") --[[@as Button]]
	frame.CloseButton:Point("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	S:Proxy("HandleCloseButton", frame.CloseButton)
	frame.CloseButton:SetScript("OnClick", function(_)
		frame:Hide()
	end)

	hooksecurefunc(parent, "Hide", function()
		frame:Hide()
	end)

	MF:InternalHandle(frame, MF:GetMoveTarget(parent) or parent)

	frame.PortraitFrame = CreateFrame("Frame", nil, frame)
	frame.PortraitFrame:Size(50)
	frame.PortraitFrame:Point("TOPLEFT", frame, "TOPLEFT", 16, -12)
	frame.PortraitFrame:SetScale(0.9)
	frame.PortraitFrame.Portrait = frame.PortraitFrame:CreateTexture(nil, "ARTWORK")
	frame.PortraitFrame.Portrait:SetAllPoints()
	frame.PortraitFrame.Level = frame.PortraitFrame:CreateFontString(nil, "OVERLAY")
	F.SetFont(frame.PortraitFrame.Level, F.GetCompatibleFont("Chivo Mono"), 18)
	frame.PortraitFrame.Level:Point("BOTTOMRIGHT", frame.PortraitFrame, "BOTTOMRIGHT")

	frame.PortraitBorder = frame:CreateTexture(nil, "BORDER")
	frame.PortraitBorder:SetTexture(W.Media.Textures.round)
	frame.PortraitBorder:Size(49)
	frame.PortraitBorder:Point("CENTER", frame.PortraitFrame.Portrait)

	-- Player Information
	frame.PlayerName = frame:CreateFontString(nil, "ARTWORK")
	frame.PlayerItemLevel = frame:CreateFontString(nil, "ARTWORK")
	F.SetFont(frame.PlayerName, E.db.general.font, 18)
	F.SetFont(frame.PlayerItemLevel, E.db.general.font, 14)
	frame.PlayerItemLevel:SetTextColor(C.ExtractRGBFromTemplate("amber-400"))
	frame.PlayerName:Point("TOPLEFT", frame, "TOPLEFT", 75, -17)
	frame.PlayerItemLevel:Point("TOPLEFT", frame, "TOPLEFT", 75, -42)

	frame.SpecIcon = CreateFrame("Button", nil, frame)
	frame.SpecIcon:Size(38)
	frame.SpecIcon:Point("TOPRIGHT", frame, "TOPRIGHT", -28, -17)
	frame.SpecIcon:SetShown(false)
	frame.SpecIcon:CreateBackdrop()
	frame.SpecIcon.Texture = frame.SpecIcon:CreateTexture(nil, "ARTWORK")
	frame.SpecIcon.Texture:SetAllPoints()
	frame.SpecIcon.Texture:SetTexCoords()

	frame.SpecIcon:SetScript("OnEnter", function()
		if frame.specName and frame.specName ~= "" then
			_G.GameTooltip:SetOwner(frame, "ANCHOR_CURSOR", 0, 0)
			_G.GameTooltip:SetText(frame.specName, 1, 1, 1)
			_G.GameTooltip:Show()
		end
	end)

	frame.SpecIcon:SetScript("OnLeave", function()
		_G.GameTooltip:Hide()
	end)

	-- Lines
	local parentHeight = parent:GetHeight()
	parentHeight = parentHeight > 400 and parentHeight or 424

	frame.Lines = {}
	frame.lineHeight = (parentHeight - 82) / #DISPLAY_SLOTS

	for displayIndex, slotInfo in ipairs(DISPLAY_SLOTS) do
		-- Line
		local line = CreateFrame("Button", nil, frame)
		line:Size(160, frame.lineHeight)
		line.index = slotInfo.index
		if displayIndex == 1 then
			line:Point("TOPLEFT", frame, "TOPLEFT", 15, -70)
		else
			line:Point("TOPLEFT", frame.Lines[displayIndex - 1], "BOTTOMLEFT")
		end
		frame.Lines[displayIndex] = line

		-- Label
		line.Label = CreateFrame("Frame", nil, line)
		line.Label:Size(38, 18)
		line.Label:Point("LEFT")
		line.Label:SetTemplate()
		line.Label:SetBackdropBorderColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 0.5)
		line.Label:SetBackdropColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 0.2)

		line.Label.Text = line.Label:CreateFontString(nil, "ARTWORK")
		F.SetFontWithDB(line.Label.Text, self.db.slotText)
		line.Label.Text:Point("CENTER", 1, 0)
		line.Label.Text:SetText(slotInfo.name)
		line.Label.Text:Height(self.db.slotText.size + 2)
		local textWidth = line.Label.Text:GetStringWidth() + 4
		line.Label.Text:Width(textWidth)
		line.Label.Text:SetTextColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 0.8)

		-- Item Level
		line.ItemLevel = line:CreateFontString(nil, "ARTWORK")
		F.SetFontWithDB(line.ItemLevel, self.db.levelText)
		line.ItemLevel:Point("LEFT", line.Label, "RIGHT", PANEL_COMPONENT_SPACING + 2, 0)
		line.ItemLevel:SetJustifyH("CENTER")

		-- Item Texture
		line.ItemTextureFrame = CreateFrame("Frame", nil, line)
		line.ItemTextureFrame.Texture = line.ItemTextureFrame:CreateTexture(nil, "ARTWORK")
		line.ItemTextureFrame:Size(self.db.itemIcon.width, self.db.itemIcon.height)
		line.ItemTextureFrame:Point("LEFT", line.ItemLevel, "RIGHT", PANEL_COMPONENT_SPACING, 0)
		line.ItemTextureFrame.Texture:SetInside(line.ItemTextureFrame)
		line.ItemTextureFrame.Texture:SetTexCoord(E:CropRatio(self.db.itemIcon.width, self.db.itemIcon.height))
		line.ItemTextureFrame:SetTemplate()

		line.ItemTextureFrame.Indicator = line.ItemTextureFrame:CreateFontString(nil, "OVERLAY")
		F.SetFont(line.ItemTextureFrame.Indicator, F.GetCompatibleFont("Chivo Mono"), 20)
		line.ItemTextureFrame.Indicator:Point("CENTER", line.ItemTextureFrame.Texture, "TOPRIGHT", 1, -2)

		-- Item Name
		line.ItemName = line:CreateFontString(nil, "ARTWORK")
		F.SetFontWithDB(line.ItemName, self.db.itemNameText)
		line.ItemName:Height(self.db.itemNameText.size + 2)
		line.ItemName:Point("LEFT", line.ItemTextureFrame, "RIGHT", PANEL_COMPONENT_SPACING + 2, -1)
		line.ItemName:SetJustifyH("LEFT")

		-- Tooltips
		line:SetScript("OnEnter", function(this)
			this.Label:SetBackdropColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 0.7)
			this.Label:SetBackdropBorderColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 1)
			if this.link or (this.level and this.level > 0) then
				_G.GameTooltip:SetOwner(this, "ANCHOR_BOTTOMRIGHT", 18, 30)
				_G.GameTooltip:SetInventoryItem(this:GetParent().unit, this.index)
				_G.GameTooltip:Show()
			end
		end)

		line:SetScript("OnLeave", function(this)
			this.Label:SetBackdropColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 0.2)
			this.Label:SetBackdropBorderColor(LABEL_COLOR.r, LABEL_COLOR.g, LABEL_COLOR.b, 0.5)
			_G.GameTooltip:Hide()
		end)

		line:SetScript("OnDoubleClick", function(this)
			if this.link then
				ChatEdit_ActivateChat(ChatEdit_ChooseBoxForSend())
				ChatEdit_InsertLink(this.link)
			end
		end)
	end

	parent.WTInspect = frame

	return frame
end

function I:ShowPanel(unit, parent, ilevel)
	if not self:ShouldShowPanel(unit, parent) then
		if parent and parent.WTInspect then
			parent.WTInspect:Hide()
		end
		return
	end

	local frame = self:CreatePanel(parent)
	frame.unit = unit

	local _, class = UnitClass(unit)
	if not class then
		if parent and parent.WTInspect then
			parent.WTInspect:Hide()
		end
		return
	end
	local classColor = E:ClassColor(class, true) --[[@as ClassColor]]

	frame.PortraitFrame.Level:SetText(UnitLevel(unit))
	SetPortraitTexture(frame.PortraitFrame.Portrait, unit)
	frame.PortraitBorder:SetVertexColor(classColor.r, classColor.g, classColor.b)

	frame.PlayerName:SetText(UnitName(unit))
	frame.PlayerName:SetTextColor(classColor.r, classColor.g, classColor.b)
	frame.PlayerItemLevel:SetText(format("%s %s", L["Item Level"], ilevel == "tooSoon" and "..." or (ilevel or 0)))

	local specInfo = GetUnitSpecializationInfo(unit)
	frame.specName = specInfo and specInfo.name
	if specInfo and specInfo.icon then
		frame.SpecIcon.backdrop:SetBackdropBorderColor(classColor.r, classColor.g, classColor.b)
		frame.SpecIcon.Texture:SetTexture(specInfo.icon)
		frame.SpecIcon:SetShown(true)
	else
		frame.SpecIcon:SetShown(false)
	end

	local maxLabelTextWidth, maxItemLevelTextWidth, maxItemNameTextWidth = 30, 0, 0
	local gemsPending = false

	for displayIndex, slotInfo in ipairs(DISPLAY_SLOTS) do
		local line = frame.Lines[displayIndex]
		local itemInfo = GetUnitSlotItemInfo(unit, slotInfo.index)

		line.name = itemInfo and itemInfo.name
		line.link = itemInfo and itemInfo.link
		line.level = itemInfo and itemInfo.level
		line.quality = itemInfo and itemInfo.quality
		line.ItemName:Width(0)

		F.SetFontWithDB(line.Label.Text, self.db.slotText)
		line.Label.Text:Height(self.db.slotText.size + 2)
		F.SetFontWithDB(line.ItemLevel, self.db.levelText)
		line.ItemLevel:Height(self.db.levelText.size + 2)
		F.SetFontWithDB(line.ItemName, self.db.itemNameText)
		line.ItemName:Height(self.db.itemNameText.size + 2)

		if itemInfo and itemInfo.level and itemInfo.level > 0 then
			line.ItemLevel:SetText(format("%d", itemInfo.level))
			line.ItemName:SetText(itemInfo.link or itemInfo.name)
		else
			line.ItemLevel:SetText("")
			line.ItemName:SetText(L["Not Equipped"])
		end

		line.ItemTextureFrame:ClearAllPoints()
		if self.db.itemIcon.enable then
			line.ItemTextureFrame:Size(self.db.itemIcon.width, self.db.itemIcon.height)
			line.ItemTextureFrame.Texture:SetTexCoord(E:CropRatio(self.db.itemIcon.width, self.db.itemIcon.height))
			line.ItemTextureFrame:Point("LEFT", line.ItemLevel, "RIGHT", 4, 0)
			if itemInfo and itemInfo.level and itemInfo.level > 0 then
				line.ItemTextureFrame.Texture:SetTexture(itemInfo.texture)
				local r, g, b = E.db.general.bordercolor.r, E.db.general.bordercolor.g, E.db.general.bordercolor.b
				if self.db.itemIcon.qualityBorder then
					r, g, b = GetItemQualityColor(itemInfo.quality or Enum_ItemQuality.Common)
				end
				line.ItemTextureFrame:SetBackdropBorderColor(r, g, b)
				line.ItemTextureFrame:Show()
			else
				line.ItemTextureFrame:Hide()
			end
		else
			line.ItemTextureFrame:Point("RIGHT", line.ItemLevel, "RIGHT", -3, 0)
			line.ItemTextureFrame:Hide()
		end

		line.ItemTextureFrame.Indicator:Hide()
		line.ItemLevel:SetTextColor(C.ExtractRGBFromTemplate("neutral-100"))

		if slotInfo.index == 16 or slotInfo.index == 17 then
			line:SetAlpha(itemInfo and itemInfo.level and itemInfo.level > 0 and 1 or 0.4)
		end

		-- Icons
		if line.circleIcons then
			for _, icon in ipairs(line.circleIcons) do
				circleIconPool:Release(icon)
			end
			wipe(line.circleIcons)
		else
			line.circleIcons = {}
		end

		local circleIconsWidth = 0

		local function UpdateCircleIconPosition(icon)
			if #line.circleIcons == 0 then
				icon:Point("LEFT", line.ItemName, "RIGHT", PANEL_COMPONENT_SPACING, 0)
				circleIconsWidth = circleIconsWidth + self.db.gemIcon.size
			else
				icon:Point("LEFT", line.circleIcons[#line.circleIcons], "RIGHT", 3, 0)
				circleIconsWidth = circleIconsWidth + self.db.gemIcon.size + 3
			end
		end

		if self.db.gemIcon.enable then
			local gemSocketInfo, pending
			if itemInfo then
				gemSocketInfo, pending = GetItemGemInfo(itemInfo.link)
			end
			gemSocketInfo = gemSocketInfo or {}
			gemsPending = gemsPending or pending

			for _, data in ipairs(gemSocketInfo) do
				local icon = circleIconPool:Acquire()
				icon:SetParent(line)
				icon:AsGemSocket(data)
				icon:UpdateSize(self.db.gemIcon.size)
				UpdateCircleIconPosition(icon)
				tinsert(line.circleIcons, icon)
			end
		end

		-- Width adjustment for dynamic font size
		local BETTER_GETSTRING_WIDTH = 3
		maxLabelTextWidth = max(maxLabelTextWidth, line.Label.Text:GetStringWidth())
		maxItemLevelTextWidth = max(maxItemLevelTextWidth, line.ItemLevel:GetStringWidth() + BETTER_GETSTRING_WIDTH)
		local itemNameTextWidth = line.ItemName:GetStringWidth() + BETTER_GETSTRING_WIDTH
		if #line.circleIcons > 0 then
			itemNameTextWidth = itemNameTextWidth + circleIconsWidth + PANEL_COMPONENT_SPACING
		end
		maxItemNameTextWidth = max(maxItemNameTextWidth, itemNameTextWidth)
	end

	local lineWidth = (maxLabelTextWidth + 3 * 2) -- padding is 3
		+ PANEL_COMPONENT_SPACING
		+ maxItemLevelTextWidth
		+ PANEL_COMPONENT_SPACING
		+ maxItemNameTextWidth

	if self.db.itemIcon.enable then
		lineWidth = lineWidth + self.db.itemIcon.width + 2 + PANEL_COMPONENT_SPACING
	end

	lineWidth = max(lineWidth, PANEL_MIN_WIDTH)

	for _, line in ipairs(frame.Lines) do
		line.Label.Text:Width(maxLabelTextWidth + 3 * 2)
		line.Label:Width(maxLabelTextWidth + 3 * 2)
		line.ItemLevel:Width(maxItemLevelTextWidth)
		line:Width(lineWidth)
	end

	frame:Width(lineWidth + 15 * 2)
	frame:Show()

	local guid = UnitGUID(unit)
	if frame.gemRetryGUID ~= guid or not gemsPending then
		frame.gemRetryGUID = guid
		frame.gemRetries = 0
	end

	if gemsPending and frame.gemRetries < 3 then
		frame.gemRetries = frame.gemRetries + 1
		E:Delay(1, function()
			if frame:IsShown() and frame.unit == unit and UnitGUID(unit) == guid then
				self:ShowPanel(unit, parent, ilevel)
			end
		end)
	end

	return frame
end

function I:CreateStatsComparePanel(parent)
	if parent.WTInspectStatsCompare then
		return parent.WTInspectStatsCompare
	end

	local frame = CreateFrame("Frame", nil, parent)
	frame:SetFrameLevel(0)
	frame:Point("TOPLEFT", parent, "TOPRIGHT", 3, 0)
	frame:SetTemplate("Transparent")
	S:CreateShadowModule(frame)
	S:MerathilisUISkin(frame)

	frame.rows = {}
	frame.separators = {}

	for groupIndex, group in ipairs(STATS_CONFIG.groups) do
		for _, def in ipairs(group.rows) do
			local row = CreateFrame("Frame", nil, frame)
			row:Height(STAT_ROW_HEIGHT)

			if not def.isHeader then
				row:SetScript("OnEnter", function(self)
					self:SetBackdrop({ bgFile = E.media.normTex })
					self:SetBackdropColor(1, 1, 1, 0.15)
				end)
				row:SetScript("OnLeave", function(self)
					self:SetBackdrop(nil)
				end)
			end

			row.label = row:CreateFontString(nil, "OVERLAY")
			row.label:Point("LEFT", 5, 0)
			row.label:SetJustifyH("LEFT")

			row.inspectedValue = row:CreateFontString(nil, "OVERLAY")
			row.inspectedValue:Point("CENTER", 0, 0)
			row.inspectedValue:SetJustifyH("RIGHT")

			row.playerValue = row:CreateFontString(nil, "OVERLAY")
			row.playerValue:Point("RIGHT", -5, 0)
			row.playerValue:SetJustifyH("RIGHT")

			row.def = def
			row.groupColor = group.color
			row.groupIndex = groupIndex

			tinsert(frame.rows, row)
		end

		if groupIndex < #STATS_CONFIG.groups then
			local separator = frame:CreateTexture(nil, "ARTWORK")
			separator:SetTexture(E.media.normTex)
			separator:SetVertexColor(0.5, 0.5, 0.5, 0.5)
			separator:Height(1)
			tinsert(frame.separators, separator)
		end
	end

	hooksecurefunc(parent, "Hide", function()
		frame:Hide()
	end)

	MF:InternalHandle(frame, MF:GetMoveTarget(parent) or parent)
	parent.WTInspectStatsCompare = frame

	return frame
end

function I:UpdateStatsComparePanel(frame, inspectedUnit, inspectedItemLevel)
	if not frame or not frame.rows then
		return
	end

	local inspectedStats = GetUnitStats(inspectedUnit, inspectedItemLevel)
	local playerStats = GetUnitStats("player", E:GetUnitItemLevel("player"))

	local inspectedName = UnitName(inspectedUnit)
	local playerName = UnitName("player")
	local inspectedClassFile = select(2, UnitClass(inspectedUnit))
	local inspectedClassColor = E:ClassColor(E.myclass, true)
	if inspectedClassFile then
		inspectedClassColor = E:ClassColor(inspectedClassFile, true) or inspectedClassColor
	end
	local playerClassColor = E:ClassColor(E.myclass, true)

	local maxWidths = { label = 0, inspected = 0, player = 0 }
	local visibleRows = {}

	for _, row in ipairs(frame.rows) do
		local def = row.def

		F.SetFontWithDB(row.label, self.db.statistics.text)
		F.SetFontWithDB(row.inspectedValue, self.db.statistics.text)
		F.SetFontWithDB(row.playerValue, self.db.statistics.text)

		local isVisible = false
		local inspectedWidth, playerWidth = 0, 0

		if def.isHeader then
			row.label:Hide()
			row.inspectedValue:SetText(inspectedName)
			row.playerValue:SetText(playerName)
			row.label:SetTextColor(C.ExtractRGBFromTemplate("cyan-300"))
			row.inspectedValue:SetTextColor(inspectedClassColor.r, inspectedClassColor.g, inspectedClassColor.b)
			row.playerValue:SetTextColor(playerClassColor.r, playerClassColor.g, playerClassColor.b)

			isVisible = true
			inspectedWidth = row.inspectedValue:GetStringWidth()
			playerWidth = row.playerValue:GetStringWidth()
		else
			local inspectedValue = inspectedStats[def.key]
			local playerValue = playerStats[def.key]

			isVisible = inspectedValue ~= nil
				and playerValue ~= nil
				and not (self.db.statistics.comparison.hideIfBothZero and inspectedValue == 0 and playerValue == 0)

			if isVisible then
				row.label:SetText(def.name)

				local inspectedText, playerText = E:ShortValue(inspectedValue, 1), E:ShortValue(playerValue, 1)

				if self.db.statistics.comparison.enable and playerValue > 0 and inspectedValue > 0 then
					local diffText, isPositive = "", false

					if def.diffType == "value" then
						local diff = inspectedValue - playerValue
						if diff ~= 0 then
							isPositive = diff > 0
							diffText = (isPositive and "+" or "") .. E:ShortValue(diff, 1)
						end
					elseif def.diffType == "percent" then
						local diffPercent = ((inspectedValue - playerValue) / playerValue) * 100
						if abs(diffPercent) >= 0.1 then
							isPositive = diffPercent > 0
							diffText = (isPositive and "+" or "") .. format("%.1f%%", diffPercent)
						end
					end

					if diffText ~= "" then
						local colorConfig = isPositive and self.db.statistics.comparison.higherColor
							or self.db.statistics.comparison.lowerColor
						inspectedText = format("%s %s", C.StringWithRGB(diffText, colorConfig), inspectedText)
					end
				end

				row.inspectedValue:SetText(inspectedText)
				row.playerValue:SetText(playerText)

				local colorTemplate = def.color or row.groupColor ---@type ColorTemplate
				row.label:SetTextColor(C.ExtractRGBFromTemplate(colorTemplate))
				local inspectedColorTemplate = inspectedValue == 0 and "gray-500" or "neutral-50"
				row.inspectedValue:SetTextColor(C.ExtractRGBFromTemplate(inspectedColorTemplate))
				local playerColorTemplate = playerValue == 0 and "gray-500" or "neutral-50"
				row.playerValue:SetTextColor(C.ExtractRGBFromTemplate(playerColorTemplate))

				inspectedWidth = row.inspectedValue:GetStringWidth()
				playerWidth = row.playerValue:GetStringWidth()
			end
		end

		if isVisible then
			tinsert(visibleRows, { row = row, groupIndex = row.groupIndex })

			maxWidths.label = max(maxWidths.label, row.label:GetStringWidth())
			maxWidths.inspected = max(maxWidths.inspected, inspectedWidth)
			maxWidths.player = max(maxWidths.player, playerWidth)
		end
	end

	maxWidths.label = maxWidths.label + 10
	maxWidths.inspected = maxWidths.inspected + 10
	maxWidths.player = maxWidths.player + 10

	local yOffset = -STAT_PADDING
	local separatorIndex = 1
	local previousGroupIndex = nil

	for _, rowData in ipairs(visibleRows) do
		local row = rowData.row
		local currentGroupIndex = rowData.groupIndex

		local needsSeparator = previousGroupIndex and currentGroupIndex ~= previousGroupIndex

		if needsSeparator and frame.separators[separatorIndex] then
			yOffset = yOffset - STAT_ROW_SEPARATOR_SPACING
			local separator = frame.separators[separatorIndex]
			separator:ClearAllPoints()
			separator:Point("TOPLEFT", frame, "TOPLEFT", STAT_PADDING, yOffset)
			separator:Point("TOPRIGHT", frame, "TOPRIGHT", -STAT_PADDING, yOffset)
			separator:Show()
			separatorIndex = separatorIndex + 1
			yOffset = yOffset - 1 - STAT_ROW_SEPARATOR_SPACING
		end

		row:ClearAllPoints()
		row:Point("TOPLEFT", frame, "TOPLEFT", STAT_PADDING, yOffset)
		row:Point("TOPRIGHT", frame, "TOPRIGHT", -STAT_PADDING, yOffset)

		row.label:Width(maxWidths.label)
		row.inspectedValue:Width(maxWidths.inspected)
		row.playerValue:Width(maxWidths.player)

		row.inspectedValue:ClearAllPoints()
		row.playerValue:ClearAllPoints()
		row.inspectedValue:Point("LEFT", row.label, "RIGHT", 5, 0)
		row.playerValue:Point("LEFT", row.inspectedValue, "RIGHT", 5, 0)

		row:Show()
		yOffset = yOffset - STAT_ROW_HEIGHT
		previousGroupIndex = currentGroupIndex
	end

	for i = separatorIndex, #frame.separators do
		frame.separators[i]:Hide()
	end

	for _, row in ipairs(frame.rows) do
		local isVisible = false
		for _, rowData in ipairs(visibleRows) do
			if row == rowData.row then
				isVisible = true
				break
			end
		end
		if not isVisible then
			row:Hide()
		end
	end

	local contentHeight = -yOffset + STAT_PADDING
	local totalWidth = maxWidths.label + maxWidths.inspected + maxWidths.player + 40
	frame:Size(totalWidth, contentHeight)
	frame:Show()
end

function I:ShowAllPlayerPanels()
	self:ShowPanel("player", _G.PaperDollFrame, E:GetUnitItemLevel("player"))
	self:ShowPanel("player", _G.InspectFrame and _G.InspectFrame.WTInspect, E:GetUnitItemLevel("player"))
end

function I:ShowInspectPanels(unit, itemLevel)
	local inspectedFrame = self:ShowPanel(unit, _G.InspectFrame, itemLevel)
	local playerFrame = self:ShowPanel("player", inspectedFrame, E:GetUnitItemLevel("player"))

	if self.db.statistics.enable and playerFrame then
		local statsFrame = self:CreateStatsComparePanel(playerFrame)
		self:UpdateStatsComparePanel(statsFrame, unit, itemLevel)
	end

	for _, slotInfo in ipairs(DISPLAY_SLOTS) do
		if not GetInventoryItemLink(unit, slotInfo.index) and GetInventoryItemTexture(unit, slotInfo.index) then
			F.WaitFor(function()
				return GetInventoryItemLink(unit, slotInfo.index) ~= nil
			end, function()
				self:UNIT_INVENTORY_CHANGED(nil, unit)
			end, ITEM_LEVEL_CHECK_INTERVAL, INSPECT_WAIT_MAX_ROUNDS)
			break
		end
	end
end

function I:NotifyInspect(unit)
	for k in pairs(self.inspecting) do
		if self.inspecting[k] == unit then
			self.inspecting[k] = nil
		end
	end

	local guid = UnitGUID(unit)
	if guid then
		self.inspecting[guid] = unit
	end
end

function I:INSPECT_READY(_, guid)
	if not self.inspecting[guid] then
		return
	end

	local itemLevelContext = nil ---@type number|string?
	local rounds = 0

	F.WaitFor(function()
		if self.inspecting[guid] == nil then
			return "end"
		end

		local unit = self.inspecting[guid]
		if not unit or UnitGUID(unit) ~= guid then
			return false
		end

		rounds = rounds + 1
		local itemLevel = C_Inspect_GetAvgItemLevel(unit) or E:GetUnitItemLevel(unit)
		if type(itemLevel) ~= "number" or itemLevel <= 0 then
			if rounds < INSPECT_WAIT_MAX_ROUNDS then
				return false
			end
			itemLevel = "tooSoon"
		end

		itemLevelContext = itemLevel
		return true
	end, function()
		local latestUnit = _G.InspectFrame and _G.InspectFrame.unit
		local latestGUID = latestUnit and UnitGUID(latestUnit)
		if itemLevelContext and latestGUID == guid then
			local key = "ShowInspectPanels_" .. latestUnit
			F.Throttle(0.05, key, self.ShowInspectPanels, self, latestUnit, itemLevelContext)
		end
	end, ITEM_LEVEL_CHECK_INTERVAL, INSPECT_WAIT_MAX_ROUNDS)
end

function I:UNIT_INVENTORY_CHANGED(_, unit)
	if _G.InspectFrame and _G.InspectFrame.unit and _G.InspectFrame.unit == unit then
		local guid = UnitGUID(unit)
		if guid then
			self:INSPECT_READY(_, guid)
		end
	end
end

function I:Initialize()
	self.db = E.db.WT.item.inspect

	if IsAddOnLoaded("TinyInspect") then
		self.StopRunning = "TinyInspect"
		return
	end

	if not self.db.enable or self.initialized then
		return
	end

	-- Player
	self:SecureHookScript(_G.PaperDollFrame, "OnShow", function()
		self:ShowPanel("player", _G.PaperDollFrame, E:GetUnitItemLevel("player"))
	end)

	self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", "ShowAllPlayerPanels")
	E:RegisterEventForObject("PLAYER_AVG_ITEM_LEVEL_READY", self, self.ShowAllPlayerPanels)

	-- Inspect
	self.inspecting = {}
	self:SecureHook("NotifyInspect")
	self:RegisterEvent("INSPECT_READY")
	self:RegisterEvent("UNIT_INVENTORY_CHANGED")
	E:RegisterEventForObject("INSPECT_ITEM_LEVEL_UPDATE", self, self.INSPECT_READY)

	self:SecureHookScript(_G.CharacterFrame, "OnShow", function()
		local panel = _G.InspectFrame and _G.InspectFrame.WTInspect
		if panel then
			panel:Hide()
		end
	end)
	self:SecureHookScript(_G.CharacterFrame, "OnHide", function()
		local unit = _G.InspectFrame and _G.InspectFrame.unit
		if unit then
			self:UNIT_INVENTORY_CHANGED(nil, unit)
		end
	end)

	self.initialized = true
end

I.ProfileUpdate = I.Initialize

W:RegisterModule(I:GetName())
