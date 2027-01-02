local W, F, E, L = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable
local S = W.Modules.Skins ---@type Skins

local _G = _G

function S:Blizzard_InspectUI()
	if not self:CheckDB("inspect") then
		return
	end

	self:CreateShadow(_G.InspectFrame)
	for i = 1, _G.InspectFrame.numTabs or 5 do
		self:ReskinTab(_G["InspectFrameTab" .. i])
	end

	if _G.InspectPaperDollFrame.ViewButton then
		self:CreateShadow(_G.InspectPaperDollFrame.ViewButton)
	end
end

S:AddCallbackForAddon("Blizzard_InspectUI")
