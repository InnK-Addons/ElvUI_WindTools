-- Run from the repository root with Lua 5.1: lua tests/reborn.lua
local function noop() end
local W = { Modules = { Skins = {} }, Utilities = {}, RegisterModule = noop }
local F = { SetFontWithDB = noop, SetFontColorWithDB = noop }
local E = { Libs = {}, myguid = "player", GetModule = noop }
function W:NewModule(name)
	self.Modules[name] = { GetName = function() return name end }
	return self.Modules[name]
end
function W:GetModule(name)
	return assert(self.Modules[name])
end
local function loadModule(path, locale)
	assert(loadfile("ElvUI_WindTools/" .. path .. ".lua"))("ElvUI_WindTools", { W, F, E, locale or {}, {} })
end

tinsert, tremove, strfind, strmatch = table.insert, table.remove, string.find, string.match
SlashCmdList = {}

-- An instance-only group uses INSTANCE_CHAT. Preserve explicit channels and home groups.
do
	LE_PARTY_CATEGORY_HOME, LE_PARTY_CATEGORY_INSTANCE = 1, 2
	local home, raid = false, false
	IsInGroup = function(category) return category ~= LE_PARTY_CATEGORY_HOME or home end
	IsInRaid = function(category) return raid and IsInGroup(category) end
	loadModule("Modules/Announcement/Core")
	local a = W:GetModule("Announcement")
	local channels = { party = "PARTY", raid = "RAID" }
	assert(a:GetChannel(channels) == "INSTANCE_CHAT")
	assert(a:GetChannel({ party = "NONE" }) == "NONE")
	home = true
	assert(a:GetChannel(channels) == "PARTY")
	raid, home = true, false
	assert(a:GetChannel(channels) == "INSTANCE_CHAT")
	home = true
	assert(a:GetChannel(channels) == "RAID")
end

-- Reborn supplies hideCaster and both raid flags before the spell payload.
do
	COMBATLOG_OBJECT_REACTION_HOSTILE = 64
	bit = { band = function(flags, mask) return flags == mask and mask or 0 end }
	GetSpellInfo = function(id) return "spell", nil, id end
	GetTime = function() return 1 end
	local announcement = W:GetModule("Announcement")
	loadModule("Modules/Announcement/Events")
	loadModule("Modules/Combat/InterruptTracker")
	local tracker = W:GetModule("InterruptTracker")
	local casts, updates = 0, 0
	function announcement:Utility(id)
		assert(id == 2139)
		casts = casts + 1
	end
	function tracker:Layout() updates = updates + 1 end
	function E:Delay(seconds, expire, entry)
		assert(seconds == 24 and entry.texture == 2139)
		expire(entry)
	end
	local function cast(module, guid, flags)
		module:COMBAT_LOG_EVENT_UNFILTERED("COMBAT_LOG_EVENT_UNFILTERED", 42, "SPELL_CAST_SUCCESS",
			false, guid, "source", flags, 0, "target", "dest", 0, 0, 2139)
	end
	cast(announcement, "player", 1)
	cast(announcement, "other", 64)
	cast(tracker, "other", 1)
	cast(tracker, "other", 64)
	assert(casts == 1 and updates == 2)
end

-- Gossip returns five values per active quest and six per available quest.
do
	local npc, active, selected = 123, true
	UnitGUID = function() return npc end
	C_GUID = {
		IsCreature = function(id) return id == npc end,
		GetObjectID = function(id) return id end,
	}
	GetGossipOptions = noop
	GetNumTrackingTypes = function() return 0 end
	GetNumQuestLogEntries = function() return 0 end
	GetGossipActiveQuests = function()
		if active then return "one", 1, false, false, false, "two", 2, false, true, false end
	end
	GetGossipAvailableQuests = function()
		return "low", 1, true, false, false, true, "normal", 2, false, false, false, false
	end
	SelectGossipActiveQuest = function(i) selected = "active" .. i end
	SelectGossipAvailableQuest = function(i) selected = "new" .. i end
	loadModule("Modules/Quest/TurnIn")
	local ti = W:GetModule("TurnIn")
	ti.db = { mode = "ALL", pauseModifier = "NONE" }
	ti:GOSSIP_SHOW()
	assert(selected == "active2")
	active = false
	ti:GOSSIP_SHOW()
	assert(selected == "new2")
	selected, npc = nil, 4311
	ti:GOSSIP_SHOW()
	assert(not selected)
end

-- Simulate cache replies arriving in reverse order on a reused button.
do
	local pending, cached = {}, {}
	C_Item = {
		RequestServerCache = function(id, callback) pending[id] = callback end,
		GetItemInfo = function(id)
			if cached[id] then return "item" .. id, nil, 1, 200, nil, nil, nil, nil, nil, id end
		end,
	}
	GetItemCount = function() return 1 end
	InCombatLockdown = function() return false end
	loadModule("Core/Utilities/Async")
	loadModule("Modules/Item/ExtraItemBar")
	local bar = W:GetModule("ExtraItemsBar")
	local button = {
		tex = { SetTexture = function(self, id) self.id = id end, SetVertexColor = noop },
		count = { SetText = noop }, SetScript = noop, SetAttribute = noop,
		SetBackdropBorderColor = noop, EnableMouse = noop, Show = noop,
	}
	bar:SetUpButton(button, { itemID = 10, questLogIndex = 7 })
	assert(button.questLogIndex == 7)
	bar:SetUpButton(button, { itemID = 11 })
	cached[11], cached[10] = true, true
	pending[11]()
	pending[10]()
	assert(button.itemName == "item11" and button.tex.id == 11 and not button.questLogIndex)
end

-- A void storage flag precedes the slot and bag in the unpacked location.
do
	EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION = 100
	EquipmentManager_UnpackLocation = function(id)
		if id == 1 then return true, false, true, false, 5, 0 end
		if id == 2 then return true, false, false, false, 16 end
		return false, false, false, true, 3
	end
	ItemLocation = {
		CreateFromBagAndSlot = function(_, bag, slot)
			return { GetBagAndSlot = function() return bag, slot end, GetEquipmentSlot = noop }
		end,
		CreateFromEquipmentSlot = function(_, slot)
			return { GetBagAndSlot = noop, GetEquipmentSlot = function() return slot end }
		end,
	}
	GetContainerItemLink = function(bag, slot) assert(bag == 0 and slot == 5) return "item:1" end
	GetInventoryItemLink = function(unit, slot) assert(unit == "player" and slot == 16) return "item:2" end
	local settings = {}
	local label = { SetText = noop, ClearAllPoints = noop, Point = noop }
	local button = { itemLevel = label, location = 1 }
	EquipmentFlyoutFrame = {
		buttons = { button },
		button = { GetParent = function() return { flyoutSettings = settings } end },
	}
	loadModule("Modules/Item/ItemLevel")
	local il = W:GetModule("ItemLevel")
	il.db = { enable = true, flyout = { enable = true, font = {} } }
	il:FlyoutButton()
	assert(label.windItemLink == "item:1")
	button.location = 2
	il:FlyoutButton()
	assert(label.windItemLink == "item:2")
	button.location = 3
	il:FlyoutButton()
	assert(label.windItemLink == nil)
	settings.useItemLocation = true
	function button:GetItemLocation() return ItemLocation:CreateFromEquipmentSlot(16) end
	il:FlyoutButton()
	assert(label.windItemLink == "item:2")
end

-- Only the initiator's empty ready check frame should be hidden.
do
	local skins, hook, hidden = W.Modules.Skins, nil, false
	skins.AddCallback, skins.ReskinTab, skins.CreateShadow = noop, noop, noop
	function skins:CheckDB() return true end
	function skins:SecureHook(name, callback) assert(name == "ShowReadyCheck") hook = callback end
	UnitIsUnit = function(a, b) return a == b end
	ReadyCheckFrame = { Hide = function() hidden = true end }
	loadModule("Modules/Skins/Blizzard/LookingForGroup")
	skins:LookingForGroupFrames()
	hook("party1")
	assert(not hidden)
	hook("player")
	assert(hidden)
end

-- Reborn difficulty IDs 3/4 are normal raids and ID 8 is a mythic dungeon.
do
	gsub = string.gsub
	DIFFICULTY_DUNGEON_MYTHIC, DIFFICULTY_DUNGEON_HEROIC = 8, 2
	local kind, difficulty, players, key = "raid", 3, 10, nil
	IsInInstance = function() return true, kind end
	GetInstanceInfo = function() return "instance", kind, difficulty, "", players end
	GetDifficultyInfo = function(id) return "name", "type", id == 5 or id == 6 end
	C_ChallengeMode = { GetActiveKeystoneInfo = function() return key end }
	loadModule("Modules/Maps/InstanceDifficulty")
	local id = W:GetModule("InstanceDifficulty")
	local strings = { ["10-player Normal"] = "10N", ["25-player Heroic"] = "25H",
		["Mythic Party"] = "M", ["Mythic Keystone"] = "M+%mplus%" }
	id.db = { difficulty = { customStrings = strings } }
	id.frame = { text = { SetText = function(self, text) self.value = text end }, SetShown = noop }
	local function expect(value)
		id:UpdateFrame()
		assert(id.frame.text.value == value)
	end
	expect("10N")
	difficulty, players = 6, 25
	expect("25H")
	kind, difficulty, players = "party", 8, 5
	expect("M")
	key = 12
	expect("M+12")
end

-- Changing the ElvUI shape must restore the mask, backdrop and clickable area together.
do
	ceil, floor, max, min, format = math.ceil, math.floor, math.max, math.min, string.format
	local function frame()
		return {
			IsShown = function() return false end, GetEffectiveScale = function() return 1 end,
			GetHeight = function() return 200 end, GetWidth = function() return 200 end,
			SetClampedToScreen = noop, SetClampRectInsets = noop, SetOutside = noop,
			ClearAllPoints = noop, Point = noop, Size = noop,
		}
	end
	Minimap, MinimapMover, MinimapPanel = frame(), frame(), frame()
	Minimap.backdrop = frame()
	function Minimap.backdrop:SetShown(value) self.visible = value end
	function Minimap:SetMaskTexture(texture) self.mask = texture end
	function Minimap:SetHitRectInsets(_, _, top, bottom) assert(top == bottom) self.inset = top end
	local map = { db = {}, Initialized = true, MapHolder = frame(), LocationPanel = frame() }
	function map:SetMinimapMask(square) Minimap.mask = square and "square" or "circle" end
	E.GetModule = function() return map end
	E.MinimapSize, E.Border = 200, 1
	E.Scale = function(_, value) return value end
	E.db = { general = { minimap = { scale = 1 } } }
	loadModule("Modules/Maps/RectangleMinimap")
	local rm = W:GetModule("RectangleMinimap")
	rm.UnregisterEvent = noop
	rm.db = { enable = true, heightPercentage = 0.5 }
	rm:ChangeShape()
	assert(Minimap.mask:match("64%.tga$") and Minimap.inset == 50 and Minimap.backdrop.visible)
	map.db.circle = true
	rm:ChangeShape()
	assert(Minimap.mask == "circle" and Minimap.inset == 0 and not Minimap.backdrop.visible)
	map.db.circle, rm.db.enable = false, false
	rm:ChangeShape()
	assert(Minimap.mask == "square" and Minimap.inset == 0 and Minimap.backdrop.visible)
end

-- Reborn can put forbidden frames next to, or inside, chat bubble containers.
do
	loadModule("Core/Functions/Core")
	loadModule("Modules/Social/Emote")
	local ce = W:GetModule("Emote")
	ce.db = { enable = true, chatBubbles = true, size = 16 }
	local function forbiddenCall() error("attempt to access forbidden object") end
	local function yes() return true end
	local function no() return false end
	local forbidden = { IsForbidden = yes, IsShown = forbiddenCall, GetChildren = forbiddenCall, GetText = forbiddenCall }
	local restricted = { CanBeAccessedInContext = no, IsShown = forbiddenCall }
	local function frame(...)
		local children = { ... }
		return { IsShown = yes, GetChildren = function() return unpack(children) end }
	end
	local function label(value)
		return {
			value = value, writes = 0,
			GetText = function(self) return self.value end,
			SetText = function(self, msg) self.value, self.writes = msg, self.writes + 1 end,
		}
	end
	local normal, skinned, hidden, locked = frame(), frame(), frame(), frame()
	normal.layoutType, normal.String = "ChatBubble", label("{smile} {unknown}")
	skinned.isSkinnedElvUI, skinned.text = true, label("{right}")
	hidden.layoutType, hidden.String, hidden.IsShown = "ChatBubble", forbidden, no
	locked.layoutType, locked.String = "ChatBubble", forbidden
	WorldFrame = frame(forbidden, restricted, hidden, locked, frame(forbidden, normal), skinned)
	ce:ParseChatBubbles()
	ce:ParseChatBubbles()
	assert(normal.String.value == "|TInterface\\AddOns\\ElvUI_WindTools\\Media\\Emotes\\smile:16|t {unknown}")
	assert(normal.String.writes == 1 and skinned.text.writes == 1)
	assert(skinned.text.value == "|TInterface\\RaidFrame\\ReadyCheck-Ready:16|t")

	WorldFrame = forbidden
	ce:ParseChatBubbles()
	WorldFrame = { GetChildren = forbiddenCall }
	normal.String = label("{smile}")
	C_ChatBubbles = { GetAllChatBubbles = function() return { forbidden, frame(locked, normal) } end }
	ce:ParseChatBubbles()
	assert(normal.String.writes == 1)

	local events, timers = {}, 0
	function ce:RegisterEvent(event, method) events[event] = method end
	function ce:UnregisterEvent(event) events[event] = nil end
	function ce:ScheduleRepeatingTimer(method, delay)
		assert(delay == 0.1)
		timers = timers + 1
		return method
	end
	function ce:CancelTimer(method)
		assert(method == self.bubbleTimer)
		timers = timers - 1
	end
	ce:HandleEmoteWithBubble()
	local event = "CHAT_MSG_SAY"
	local onMessage = ce[events[event]]
	onMessage(ce, event, "hello")
	assert(timers == 0)
	onMessage(ce, event, "{smile}")
	onMessage(ce, event, "{right}")
	assert(timers == 1)
	local tick = ce[ce.bubbleTimer]
	tick(ce)
	normal.String = label("{smile}")
	tick(ce)
	tick(ce)
	assert(normal.String.writes == 1 and timers == 0)
	onMessage(ce, event, "{smile}")
	ce.db.chatBubbles = false
	ce:HandleEmoteWithBubble()
	assert(not next(events) and timers == 0)
	C_ChatBubbles.GetAllChatBubbles = forbiddenCall
	ce:ParseChatBubbles()
end

-- Reborn redraws visible friend rows through a global and a cached scroll callback.
do
	local skins = W.Modules.Skins
	skins.AddCallback, skins.ReskinTab, skins.CreateShadow = noop, noop, noop
	function skins:CheckDB() return true end
	local function label()
		return { SetText = function(self, value) self.value = value end, GetFont = function() return "font", 12, "" end }
	end
	local row = {
		buttonType = 3, id = 1, name = label(), info = label(), status = { SetTexture = noop },
		IsShown = function() return true end, gameIcon = { IsShown = function() return false end },
		right = { SetShown = function(self, value) self.visible = value end },
	}
	FriendsFrame_UpdateFriends = noop
	FriendsList_Update = function() FriendsFrame_UpdateFriends() end
	local scroll = { buttons = { row }, update = FriendsFrame_UpdateFriends }
	FriendsFrameFriendsScrollFrame = scroll
	FRIENDS_BUTTON_TYPE_WOW = 3
	GetFriendInfo = function(index) return "Test" .. index, 80, "Mage", "", true, "" end
	strsplit = function(_, text) return text end
	E.db.WT = { social = { friendList = { enable = true, textures = { status = "default" } } } }
	F.SetFont, F.SetFontWithDB = noop, noop
	loadModule("Core/Functions/Widgets")
	loadModule("Modules/Skins/Blizzard/Friends")
	loadModule("Modules/Social/FriendList")
	local fl = W:GetModule("FriendList")
	local function hook(_, object, key, callback)
		if type(object) == "string" then object, key, callback = _G, object, key end
		local original = object[key]
		assert(type(original) == "function", key)
		object[key] = function() original() callback() end
	end
	skins.SecureHook, fl.SecureHook = hook, hook
	skins:FriendsFrame()
	fl:Initialize()
	assert(row.name.value == "Test1" and row.right.visible == false)
	row.id = 2
	FriendsFrame_UpdateFriends()
	assert(row.name.value == "Test2")
	row.id = 3
	scroll.update()
	assert(row.name.value == "Test3")
	row.id = 4
	fl:ProfileUpdate()
	assert(row.name.value == "Test4")
	row.IsShown = function() return false end
	row.id = 5
	scroll.update()
	assert(row.name.value == "Test4")
end

-- Bags may be enabled before ElvUI has constructed both containers.
do
	local bags = { Initialize = noop }
	E.GetModule = function() return bags end
	E.private = { bags = { enable = true }, WT = { skins = { elvui = { enable = true, bags = true } } } }
	local skins = W.Modules.Skins
	local afterInit
	function skins:IsHooked() return afterInit ~= nil end
	function skins:SecureHook(target, name, callback)
		assert(target == bags and type(target[name]) == "function")
		afterInit = callback
	end
	function skins:CreateShadow(frame) frame.styled = true end
	loadModule("Modules/Skins/ElvUI/Bags")
	skins:ElvUI_Bags()
	bags.BagFrame = { ContainerHolder = {} }
	bags.BankFrame = { ContainerHolder = {} }
	afterInit()
	for _, bag in ipairs({ bags.BagFrame, bags.BankFrame }) do
		assert(bag.styled and bag.ContainerHolder.styled)
	end
end

-- Check delayed loading, map mode changes, combat deferral and reuse of exploration textures.
do
	local onLoad, afterCombat, combat, refresh
	ceil, floor = math.ceil, math.floor
	local events, tiles, explored = {}, {}, {}
	local pin = {}
	function pin:CreateTexture()
		local tile = {
			SetPoint = noop, ClearAllPoints = noop, SetTexCoord = noop, SetVertexColor = noop, SetAlpha = noop,
			SetSize = function(_, w, h) assert(w > 0 and h > 0) end,
			SetTexture = function(self, name) self.path = name end,
			Show = function(self) self.shown = true end, Hide = function(self) self.shown = false end,
		}
		table.insert(tiles, tile)
		return tile
	end
	function pin:RefreshOverlays() end
	EventUtil = { ContinueOnAddOnLoaded = function(name, cb) assert(name == "Blizzard_WorldMap") onLoad = cb end }
	EventRegistry = { RegisterCallback = function(_, event, cb, owner) events[event] = function() cb(owner) end end }
	F.TaskManager = { AfterCombat = function(_, cb, owner)
		assert(not afterCombat, "duplicate scale task")
		afterCombat = function() cb(owner) end
	end }
	IsAddOnLoaded = function() return false end
	InCombatLockdown = function() return combat end
	C_MapExplorationInfo = { GetExploredMapTextures = function() return explored end }
	wipe = function(t) for k in pairs(t) do t[k] = nil end end
	E.private.WT.maps = { worldMap = { enable = true, scale = { enable = true, size = 1.24 } } }
	E.db.WT.maps = { worldMap = { reveal = { enable = true, color = {} } } }
	loadModule("Modules/Maps/WorldMap")
	local wm = W:GetModule("WorldMap")
	function wm:SecureHook(target, method, handler)
		assert(target == pin and type(target[method]) == "function")
		refresh = function() self[handler](self) end
	end
	wm:Initialize()
	local map = { SetClampedToScreen = noop, id = 15 }
	function map:EnumeratePinsByTemplate(name)
		assert(name == "MapExplorationPinTemplate")
		return pairs({ [pin] = true })
	end
	function map:IsShown() return true end
	function map:GetMapID() return self.id end
	function map:IsMaximized() return self.maximized end
	function map:SetScale(scale) self.scale = scale end
	WorldMapFrame = map
	onLoad()
	assert(map.scale == 1.24 and #tiles > 0)
	local found = false
	for _, tile in ipairs(tiles) do
		if tile.shown and tile.path:find("CHILLWINDPOINT") then found = true end
	end
	assert(found)
	map.maximized = true
	events.WorldMapMaximized()
	assert(map.scale == 1)
	combat, map.maximized = true, false
	events.WorldMapMinimized()
	events.WorldMapMinimized()
	assert(map.scale == 1)
	combat = false
	afterCombat()
	assert(map.scale == 1.24)
	explored = { { textureWidth = 350, textureHeight = 370, offsetX = 626, offsetY = 253 } }
	refresh()
	for _, tile in ipairs(tiles) do
		assert(not tile.shown or not tile.path:find("CHILLWINDPOINT"))
	end
	map.id = 100001
	refresh()
	for _, tile in ipairs(tiles) do assert(not tile.shown) end
end

-- Reborn validates the intrinsic type when loading the menu and scroll templates.
do
	local types = { WowStyle1DropdownTemplate = "DropdownButton", MinimalScrollBar = "EventFrame", WowScrollBoxList = "Frame" }
	local menus = 0
	local function widget()
		return setmetatable({}, { __index = function() return noop end })
	end
	function CreateFrame(kind, name, _, template)
		local frame = widget()
		if types[template] then assert(types[template] == kind, template) end
		if template == "WowStyle1DropdownTemplate" then
			function frame:SetupMenu(generator)
				menus = menus + 1
				self.GenerateMenu = function() generator(self, widget()) end
				self:GenerateMenu()
			end
		end
		frame.Instructions, frame.text = widget(), widget()
		frame.CreateFontString, frame.CreateTexture, frame.GetStatusBarTexture = widget, widget, widget
		if template == "FauxScrollFrameTemplate" then _G[name .. "ScrollBar"] = widget() end
		return frame
	end
	CreateFramePool, CreateDataProvider, CreateScrollBoxListLinearView = widget, widget, widget
	ScrollUtil = { InitScrollBoxListWithScrollBar = noop, AddAcquiredFrameCallback = noop }
	GetCategoryList, GetKeysArray = function() return {} end, function() return {} end
	sort, format, max = table.sort, string.format, math.max
	W.Media, W.Title = { Icons = {}, Textures = {} }, "WindTools"
	W.Utilities.Color = { ExtractRGBAFromTemplate = noop }
	W.Modules.Skins.Proxy, W.Modules.Skins.CreateShadow = noop, noop
	E.db.general, E.media, E.SetSmoothing = { fontSize = 12 }, {}, noop
	F.GetAdaptiveTextWidth, F.GetCompatibleFont, F.SetFont = function() return 40 end, noop, noop
	local locale = setmetatable({}, { __index = function(_, key) return key end })
	loadModule("Modules/Quest/AchievementTracker", locale)
	local tracker = W:GetModule("AchievementTracker")
	tracker.db, tracker.SecureHook = { threshold = 0, width = 400, height = 500 }, noop
	tracker:Construct()
	tracker.MainFrame:UpdateDropdowns()
	assert(menus == 2)

	C_Inspect, C_LFGList = {}, {}
	LFGListFrame = { SearchPanel = widget(), GetHeight = function() return 428 end }
	loadModule("Modules/Misc/LFGList", locale)
	local lfg = W:GetModule("LFGList")
	lfg.db = { filter = { minMembers = 0, minIlvl = 0, maxAge = 0, hidden = {}, include = "", exclude = "" } }
	lfg:CreateFilterPanel():UpdateWidgets()
	assert(menus == 7)
end

print("Reborn module tests passed")
