local W, F, E, L = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable
local S = W.Modules.Skins ---@type Skins

local _G = _G

function S:Blizzard_BindingUI()
	if not self:CheckDB(nil, "binding") then
		return
	end

	self:CreateBackdropShadow(_G.KeyBindingFrame)
end

S:AddCallbackForAddon("Blizzard_BindingUI")
S:AddCallbackForAddon("Blizzard_ClickBindingUI", function(self)
	if self:CheckDB(nil, "binding") then
		self:CreateShadow(_G.ClickBindingFrame)
	end
end)
