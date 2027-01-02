local W, F, E, L = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable
local S = W.Modules.Skins ---@type Skins

local _G = _G

function S:WorldMapFrame()
	if not self:CheckDB("worldmap", "worldMap") then
		return
	end

	local map = _G.WorldMapFrame
	self:CreateBackdropShadow(map)
	self:CreateBackdropShadow(map.ScrollContainer)
	self:CreateBackdropShadow(_G.QuestMapFrame)
end

S:AddCallbackForAddon("Blizzard_WorldMap", "WorldMapFrame")
