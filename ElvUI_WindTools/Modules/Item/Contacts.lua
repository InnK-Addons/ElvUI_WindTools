local W, F, E, L = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable
local CT = W:NewModule("Contacts", "AceHook-3.0")
local S = W.Modules.Skins ---@type Skins
local ES = E.Skins
local MF = W.Modules.MoveFrames ---@type MoveFrames
local C = W.Utilities.Color

local _G = _G
local ceil = ceil
local max = max
local min = min
local format = format
local pairs = pairs
local sort = sort
local strmatch = strmatch
local tinsert = tinsert
local unpack = unpack

local CreateFrame = CreateFrame
local GameTooltip = _G.GameTooltip
local GetClassColor = GetClassColor
local GetGuildRosterInfo = GetGuildRosterInfo
local GetNumGuildMembers = GetNumGuildMembers
local IsAddOnLoaded = IsAddOnLoaded
local IsInGuild = IsInGuild
local MenuUtil_CreateContextMenu = MenuUtil.CreateContextMenu

local GetFriendInfo = GetFriendInfo
local GetNumFriends = GetNumFriends

local FACTION_RENEGADE = FACTION_RENEGADE
local LOCALIZED_CLASS_NAMES_FEMALE = LOCALIZED_CLASS_NAMES_FEMALE
local LOCALIZED_CLASS_NAMES_MALE = LOCALIZED_CLASS_NAMES_MALE

local currentPageIndex

---@class ContactData
---@field name string? The name of the contact (character name)
---@field realm string? The realm of the contact
---@field class string? The class of the contact (non-localized class name)
---@field faction string? The faction of the contact ("Horde" or "Alliance")
---@field dType string The type of the contact ("alt", "friend", "bnfriend", "guild", "favorite")
---@field memberIndex number? Guild roster index (only for guild members)

local data ---@type table<ContactData>

local function GetNonLocalizedClass(className)
	for class, localizedName in pairs(LOCALIZED_CLASS_NAMES_MALE) do
		if className == localizedName then
			return class
		end
	end

	for class, localizedName in pairs(LOCALIZED_CLASS_NAMES_FEMALE) do
		if className == localizedName then
			return class
		end
	end
end

local function SetButtonTexture(button, texture, r, g, b)
	local normalTex = button:CreateTexture(nil, "ARTWORK")
	normalTex:Point("CENTER")
	normalTex:Size(button:GetSize())
	normalTex:SetTexture(texture)
	normalTex:SetVertexColor(1, 1, 1)
	button.normalTex = normalTex

	local hoverTex = button:CreateTexture(nil, "OVERLAY")
	hoverTex:Point("CENTER")
	hoverTex:Size(button:GetSize())
	hoverTex:SetTexture(texture)
	if not r or not g or not b then
		r, g, b = unpack(E.media.rgbvaluecolor)
	end
	hoverTex:SetVertexColor(r, g, b)
	hoverTex:SetAlpha(0)
	button.hoverTex = hoverTex

	button:SetScript("OnEnter", function()
		E:UIFrameFadeIn(button.hoverTex, (1 - button.hoverTex:GetAlpha()) * 0.382, button.hoverTex:GetAlpha(), 1)
	end)

	button:SetScript("OnLeave", function()
		E:UIFrameFadeOut(button.hoverTex, button.hoverTex:GetAlpha() * 0.382, button.hoverTex:GetAlpha(), 0)
	end)
end

local function SetButtonTooltip(button, text)
	button:HookScript("OnEnter", function()
		GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
		GameTooltip:ClearLines()
		GameTooltip:SetText(text)
	end)

	button:HookScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

function CT:ShowContextText(button)
	if not button.name then
		return
	end

	MenuUtil_CreateContextMenu(button, function(ownerRegion, rootDescription)
		rootDescription:CreateTitle(button.name)

		if not button.class then -- My favorite do not have it
			rootDescription:CreateButton(L["Remove From Favorites"], function()
				if button.realm then
					E.global.WT.item.contacts.favorites[button.name .. "-" .. button.realm] = nil
					self:ChangeCategory("FAVORITE")
				end
			end)
		else
			if button.dType and button.dType == "alt" then
				rootDescription:CreateButton(L["Remove This Alt"], function()
					E.global.WT.item.contacts.alts[button.realm][button.faction][button.name] = nil
					self:BuildAltsData()
					self:UpdatePage(currentPageIndex)
				end)
			end

			rootDescription:CreateButton(L["Add To Favorites"], function()
				if button.realm then
					E.global.WT.item.contacts.favorites[button.name .. "-" .. button.realm] = true
				end
			end)
		end
	end)
end

function CT:RepositionWithPostal()
	if not self.frame or not _G.Postal_QuickAttachButton1 then
		return
	end

	local width = _G.Postal_QuickAttachButton1:IsShown() and _G.Postal_QuickAttachButton1:GetWidth()
	width = width and width + 2 or 0

	self.frame:ClearAllPoints()
	self.frame:Point("TOPLEFT", _G.MailFrame, "TOPRIGHT", 3 + width, -1)
	self.frame:Point("BOTTOMRIGHT", _G.MailFrame, "BOTTOMRIGHT", 153 + width, 1)
end

function CT:ConstructFrame()
	if self.frame then
		return
	end

	local frame = CreateFrame("Frame", "WTContacts", _G.SendMailFrame)
	frame:Point("TOPLEFT", _G.MailFrame, "TOPRIGHT", 3, -1)
	frame:Point("BOTTOMRIGHT", _G.MailFrame, "BOTTOMRIGHT", 153, 1)
	frame:CreateBackdrop("Transparent")
	frame:EnableMouse(true)

	S:CreateShadowModule(frame.backdrop)
	S:MerathilisUISkin(frame.backdrop)
	MF:InternalHandle(frame, "MailFrame")

	self.frame = frame

	if IsAddOnLoaded("Postal") then
		self:RepositionWithPostal()

		if _G.Postal_QuickAttachButton1 then
			if not self.postalHooked then
				self:SecureHook(_G.Postal_QuickAttachButton1, "Show", "RepositionWithPostal")
				self:SecureHook(_G.Postal_QuickAttachButton1, "Hide", "RepositionWithPostal")
				self.postalHooked = true
			end
		else
			local Postal = _G.LibStub("AceAddon-3.0"):GetAddon("Postal", true)
			local Postal_QuickAttach = Postal and Postal:GetModule("QuickAttach", true)
			if Postal_QuickAttach and Postal_QuickAttach.OnEnable then
				self:SecureHook(Postal_QuickAttach, "OnEnable", function()
					self:RepositionWithPostal()
					if not self.postalHooked then
						self:SecureHook(_G.Postal_QuickAttachButton1, "Show", "RepositionWithPostal")
						self:SecureHook(_G.Postal_QuickAttachButton1, "Hide", "RepositionWithPostal")
						self.postalHooked = true
					end
				end)

				self:SecureHook(Postal_QuickAttach, "OnDisable", function()
					self:RepositionWithPostal()
				end)
			end
		end
	end
end

function CT:ConstructButtons()
	-- Toggle frame
	local toggleButton = CreateFrame("Button", "WTContactsToggleButton", _G.SendMailFrame)
	toggleButton:Size(24)
	SetButtonTexture(toggleButton, W.Media.Icons.list)
	SetButtonTooltip(toggleButton, F.GetWindStyleText(L["Toggle Contacts"]))
	toggleButton:Point("RIGHT", _G.Postal_ModuleMenuButton or _G.MailFrame.CloseButton, "LEFT", -4, 0)
	toggleButton:RegisterForClicks("AnyUp")

	toggleButton:SetScript("OnClick", function()
		if self.frame:IsShown() then
			self.db.forceHide = true
			self.frame:Hide()
		else
			self.db.forceHide = nil
			self.frame:Show()
		end
	end)

	-- Alternate Character
	local altsButton = CreateFrame("Button", "WTContactsAltsButton", self.frame)
	altsButton:Size(25)
	SetButtonTexture(altsButton, W.Media.Icons.barCharacter, 0.945, 0.769, 0.059)
	SetButtonTooltip(altsButton, L["Alternate Character"])
	altsButton:Point("TOPLEFT", self.frame, "TOPLEFT", 10, -10)
	altsButton:RegisterForClicks("AnyUp")

	altsButton:SetScript("OnClick", function()
		self:ChangeCategory("ALTS")
	end)

	-- Online Friends
	local friendsButton = CreateFrame("Button", "WTContactsFriendsButton", self.frame)
	friendsButton:Size(25)
	SetButtonTexture(friendsButton, W.Media.Icons.barFriends, 0.345, 0.667, 0.867)
	SetButtonTooltip(friendsButton, L["Online Friends"])
	friendsButton:Point("LEFT", altsButton, "RIGHT", 10, 0)
	friendsButton:RegisterForClicks("AnyUp")

	friendsButton:SetScript("OnClick", function()
		self:ChangeCategory("FRIENDS")
	end)

	-- Guild Members
	local guildButton = CreateFrame("Button", "WTContactsGuildButton", self.frame)
	guildButton:Size(25)
	SetButtonTexture(guildButton, W.Media.Icons.barGuild, 0.180, 0.800, 0.443)
	SetButtonTooltip(guildButton, L["Guild Members"])
	guildButton:Point("LEFT", friendsButton, "RIGHT", 10, 0)
	guildButton:RegisterForClicks("AnyUp")

	guildButton:SetScript("OnClick", function()
		self:ChangeCategory("GUILD")
	end)

	-- My Favorites
	local favoriteButton = CreateFrame("Button", "WTContactsFavoriteButton", self.frame)
	favoriteButton:Size(25)
	SetButtonTexture(favoriteButton, W.Media.Icons.favorite, 0.769, 0.118, 0.227)
	SetButtonTooltip(favoriteButton, L["My Favorites"])
	favoriteButton:Point("LEFT", guildButton, "RIGHT", 10, 0)
	favoriteButton:RegisterForClicks("AnyUp")

	favoriteButton:SetScript("OnClick", function()
		self:ChangeCategory("FAVORITE")
	end)

	self.toggleButton = toggleButton
	self.altsButton = altsButton
	self.friendsButton = friendsButton
	self.guildButton = guildButton
	self.favoriteButton = favoriteButton
end

function CT:ConstructNameButtons()
	self.frame.nameButtons = {}
	for i = 1, 14 do
		local button = CreateFrame("Button", "WTContactsNameButton" .. i, self.frame, "UIPanelButtonTemplate")
		button:Size(140, 20)

		if i == 1 then
			button:Point("TOP", self.frame, "TOP", 0, -45)
		else
			button:Point("TOP", self.frame.nameButtons[i - 1], "BOTTOM", 0, -4)
		end

		button:SetText("")
		button:RegisterForClicks("LeftButtonDown", "RightButtonDown")
		F.SetFont(button.Text)

		button:SetScript("OnClick", function(_, mouseButton)
			if mouseButton == "LeftButton" then
				if _G.SendMailNameEditBox then
					local playerName = button.name
					if playerName then
						_G.SendMailNameEditBox:SetText(playerName)
					end
				end
			elseif mouseButton == "RightButton" then
				CT:ShowContextText(button)
			end
		end)

		button:SetScript("OnEnter", function(_)
			CT:SetButtonTooltip(button)
		end)

		button:SetScript("OnLeave", function(_)
			GameTooltip:Hide()
		end)

		S:Proxy("HandleButton", button)

		button:Hide()
		self.frame.nameButtons[i] = button
	end
end

function CT:ConstructPageController()
	local pagePrevButton = CreateFrame("Button", "WTContactsPagePrevButton", self.frame)
	pagePrevButton:Size(14)
	SetButtonTexture(pagePrevButton, E.Media.Textures.ArrowUp)
	pagePrevButton.normalTex:SetRotation(ES.ArrowRotation.left)
	pagePrevButton.hoverTex:SetRotation(ES.ArrowRotation.left)
	pagePrevButton:Point("BOTTOMLEFT", self.frame, "BOTTOMLEFT", 8, 8)
	pagePrevButton:RegisterForClicks("AnyUp")

	pagePrevButton:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "LeftButton" then
			currentPageIndex = currentPageIndex - 1
			self:UpdatePage(currentPageIndex)
		end
	end)

	local pageNextButton = CreateFrame("Button", "WTContactsPageNextButton", self.frame)
	pageNextButton:Size(14)
	SetButtonTexture(pageNextButton, E.Media.Textures.ArrowUp)
	pageNextButton.normalTex:SetRotation(ES.ArrowRotation.right)
	pageNextButton.hoverTex:SetRotation(ES.ArrowRotation.right)
	pageNextButton:Point("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -8, 8)
	pageNextButton:RegisterForClicks("AnyUp")

	pageNextButton:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "LeftButton" then
			currentPageIndex = currentPageIndex + 1
			self:UpdatePage(currentPageIndex)
		end
	end)

	local slider = CreateFrame("Slider", "WTContactsSlider", self.frame)
	slider:Size(80, 20)
	slider:Point("BOTTOM", self.frame, "BOTTOM", 0, 8)
	slider:SetOrientation("HORIZONTAL")
	slider:SetValueStep(1)
	slider:SetValue(1)
	slider:SetMinMaxValues(1, 10)

	slider:SetScript("OnValueChanged", function(_, newValue)
		if newValue and newValue ~= currentPageIndex then
			currentPageIndex = newValue
			self:UpdatePage(currentPageIndex)
		end
	end)

	S:Proxy("HandleSliderFrame", slider)

	local pageIndicater = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	pageIndicater:Point("BOTTOM", slider, "TOP", 0, 6)
	F.SetFont(pageIndicater, F.GetCompatibleFont("Montserrat"))
	slider.pageIndicater = pageIndicater

	-- Mouse wheel control
	self.frame:EnableMouseWheel(true)
	self.frame:SetScript("OnMouseWheel", function(_, delta)
		if not currentPageIndex then
			return
		end

		if delta > 0 then
			if pagePrevButton:IsShown() then
				currentPageIndex = currentPageIndex - 1
				self:UpdatePage(currentPageIndex)
			end
		else
			if pageNextButton:IsShown() then
				currentPageIndex = currentPageIndex + 1
				self:UpdatePage(currentPageIndex)
			end
		end
	end)

	self.pagePrevButton = pagePrevButton
	self.pageNextButton = pageNextButton
	self.slider = slider
end

function CT:SetButtonTooltip(button)
	GameTooltip:ClearLines()
	GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT", 8, 20)
	GameTooltip:SetText(button.name or "")
	local r, g, b = 1, 1, 1
	if button.class then
		r, g, b = GetClassColor(button.class)
	end
	GameTooltip:AddDoubleLine(L["Name"], button.name or "", 1, 1, 1, r, g, b)
	if button.realm and button.realm ~= "" then
		GameTooltip:AddDoubleLine(L["Realm"], button.realm, 1, 1, 1, unpack(E.media.rgbvaluecolor))
	end

	if button.faction then
		local text, r, g, b
		if button.faction == "Horde" then
			text = L["Horde"]
			r = 0.906
			g = 0.298
			b = 0.235
		elseif button.faction == "Renegade" then
			text = FACTION_RENEGADE
			r = 1
			g = 0.44
			b = 0
		else
			text = L["Alliance"]
			r = 0.204
			g = 0.596
			b = 0.859
		end

		GameTooltip:AddDoubleLine(L["Faction"], text or "", 1, 1, 1, r, g, b)
	end

	GameTooltip:Show()
end

function CT:UpdatePage(pageIndex)
	local numData = data and #data or 0
	local pages = max(1, ceil(numData / 14))
	pageIndex = max(1, min(pageIndex, pages))
	currentPageIndex = pageIndex

	-- Name buttons
	if numData ~= 0 then
		for i = 1, 14 do
			local temp = data[(pageIndex - 1) * 14 + i]
			local button = self.frame.nameButtons[i]
			if temp then
				button.dType = temp.dType
				if temp.memberIndex then -- Only get guild member info if needed
					local fullname, _, _, _, _, _, _, _, _, _, className = GetGuildRosterInfo(temp.memberIndex)
					local name, realm = F.Strings.Split(fullname, "-")
					realm = realm or E.myrealm
					button.name = name
					button.realm = realm
					button.class = className
					button.faction = E.myfaction
				else
					button.name = temp.name
					button.realm = temp.realm
					button.class = temp.class
					button.faction = temp.faction
				end
				if button.name and button.name ~= "" then
					button:SetText(button.class and C.StringWithClassColor(button.name, button.class) or button.name)
					button:Show()
				else
					button:Hide()
				end
			else
				button.dType = nil
				button:Hide()
			end
		end
	else
		for i = 1, 14 do
			self.frame.nameButtons[i]:Hide()
		end
	end

	-- Previous page button
	if pageIndex == 1 then
		self.pagePrevButton:Hide()
	else
		self.pagePrevButton:Show()
	end

	-- Next page button
	if pageIndex * 14 - numData >= 0 then
		self.pageNextButton:Hide()
	else
		self.pageNextButton:Show()
	end

	-- Slider
	self.slider:SetMinMaxValues(1, pages)
	self.slider:SetValue(pageIndex)
	self.slider.pageIndicater:SetText(format("%d / %d", pageIndex, pages))

	if numData <= 14 then
		self.slider:Hide()
	else
		self.slider:Show()
	end
end

function CT:UpdateAltsTable()
	if not self.altsTable then
		self.altsTable = E.global.WT.item.contacts.alts
	end

	if not E.global.WT.item.contacts.updateAlts then
		return
	end

	if not self.altsTable[E.myrealm] then
		self.altsTable[E.myrealm] = {}
	end

	for faction, characters in pairs(self.altsTable[E.myrealm]) do
		if faction ~= E.myfaction then
			characters[E.myname] = nil
		end
	end

	if not self.altsTable[E.myrealm][E.myfaction] then
		self.altsTable[E.myrealm][E.myfaction] = {}
	end

	if not self.altsTable[E.myrealm][E.myfaction][E.myname] then
		self.altsTable[E.myrealm][E.myfaction][E.myname] = E.myclass
	end
end

function CT:BuildAltsData()
	data = {}
	for faction, characters in pairs(self.altsTable[E.myrealm] or {}) do
		for name, class in pairs(characters) do
			if name ~= E.myname then
				tinsert(data, {
					name = name,
					realm = E.myrealm,
					class = class,
					faction = faction,
					dType = "alt",
				})
			end
		end
	end
end

function CT:BuildFriendsData()
	data = {}

	local numWoWFriend = GetNumFriends()
	for i = 1, numWoWFriend do
		local friendName, _, className, _, connected = GetFriendInfo(i)
		if connected and friendName then
			local name, realm = F.Strings.Split(friendName, "-")
			realm = realm or E.myrealm
			tinsert(data, {
				name = name,
				realm = realm,
				class = GetNonLocalizedClass(className),
				dType = "friend",
			})
		end
	end
end

function CT:BuildGuildData()
	data = {}

	if not IsInGuild() then
		return
	end

	local totalMembers = GetNumGuildMembers(true)
	for i = 1, totalMembers do
		tinsert(data, {
			memberIndex = i,
			dType = "guild",
		})
	end
end

function CT:BuildFavoriteData()
	data = {}
	for fullName in pairs(E.global.WT.item.contacts.favorites) do
		local name, realm = strmatch(fullName, "^([^-]+)-(.+)$")
		if name and realm == E.myrealm then
			tinsert(data, {
				name = name,
				realm = realm,
				dType = "favorite",
			})
		end
	end

	sort(data, function(a, b)
		return a.name < b.name
	end)
end

function CT:ChangeCategory(type)
	type = type or self.db.defaultPage

	if type == "ALTS" then
		self:BuildAltsData()
	elseif type == "FRIENDS" then
		self:BuildFriendsData()
	elseif type == "GUILD" then
		self:BuildGuildData()
	elseif type == "FAVORITE" then
		self:BuildFavoriteData()
	else
		self:ChangeCategory(self.db.defaultPage)
		return
	end

	currentPageIndex = 1
	self:UpdatePage(1)
end

function CT:SendMailFrame_OnShow()
	self:UpdateAltsTable()

	if self.db.forceHide then
		self.frame:Hide()
	else
		self.frame:Show()
	end
end

function CT:Initialize()
	self:UpdateAltsTable()
	self.db = E.db.WT.item.contacts

	if not self.db.enable or self.initialized then
		return
	end

	self:ConstructFrame()
	self:ConstructButtons()
	self:ConstructNameButtons()
	self:ConstructPageController()

	self:SecureHookScript(_G.SendMailFrame, "OnShow", "SendMailFrame_OnShow")

	self:ChangeCategory()
	self.initialized = true
end

function CT:ProfileUpdate()
	self.db = E.db.WT.item.contacts

	if self.db.enable then
		self:Initialize()
		self.frame:Show()
		self.toggleButton:Show()
	else
		if self.initialized then
			self.frame:Hide()
			self.toggleButton:Hide()
		end
	end
end

W:RegisterModule(CT:GetName())
