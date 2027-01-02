local W, F, E = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI
local S = W.Modules.Skins ---@type Skins

function S:SettingsPanel()
	if not self:CheckDB("blizzardOptions", "settingsPanel") then
		return
	end

	local panel = _G.SettingsPanel
	self:CreateBackdropShadow(panel)
	self:ReskinTab(panel.GameTab)
	self:ReskinTab(panel.AddOnsTab)
end

S:AddCallbackForAddon("Blizzard_Settings_Shared", "SettingsPanel")
