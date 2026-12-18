local W, _, E = unpack((select(2, ...)))
local Gradient = W:NewModule("UnitFrameGradient", "AceHook-3.0")
local UF = E.UnitFrames

local function UpdateFill(bar)
	local layer = bar.WTGradient
	if not layer.enabled then
		return
	end

	local minimum, maximum = bar:GetMinMaxValues()
	layer:SetShown(layer.fill ~= nil and maximum > minimum and bar:GetValue() > minimum)
end

local function BindFill(bar)
	local layer = bar.WTGradient
	if not layer.enabled then
		return
	end

	local fill = bar:GetStatusBarTexture()
	if layer.fill ~= fill then
		layer.fill = fill
		layer:ClearAllPoints()
		if fill then
			layer:SetAllPoints(fill)
		end
	end
	UpdateFill(bar)
end

function Gradient:Apply(bar, key)
	if not bar then
		return
	end

	local db = self.db
	local layer = bar.WTGradient
	if not db or not db[key] or db.opacity == 0 then
		if layer then
			layer.enabled = false
			layer:Hide()
		end
		return
	end

	if not layer then
		layer = bar:CreateTexture(nil, "OVERLAY")
		layer:SetTexture(E.media.blankTex)
		bar.WTGradient = layer
		bar:HookScript("OnValueChanged", UpdateFill)
		bar:HookScript("OnMinMaxChanged", UpdateFill)
		bar:HookScript("OnShow", BindFill)
		hooksecurefunc(bar, "SetStatusBarTexture", BindFill)
	end

	layer.enabled = true
	local color = db.color
	local startAlpha, endAlpha = db.opacity, 0
	if db.reverse then
		startAlpha, endAlpha = endAlpha, startAlpha
	end
	layer:SetGradientAlpha(db.orientation, color.r, color.g, color.b, startAlpha, color.r, color.g, color.b, endAlpha)
	BindFill(bar)
end

function Gradient:Configure_HealthBar(_, frame)
	self:Apply(frame.Health, "health")
end

function Gradient:Configure_Power(_, frame)
	self:Apply(frame.Power, "power")
end

function Gradient:Refresh()
	for bar in pairs(UF.statusbars) do
		local frame = bar.origParent or bar:GetParent()
		if frame and frame.Health == bar then
			self:Apply(bar, "health")
		elseif frame and frame.Power == bar then
			self:Apply(bar, "power")
		end
	end
end

function Gradient:ProfileUpdate()
	self.db = E.private.unitframe.enable and E.db.WT.unitFrames.gradient
	if not self.initialized then
		if not self.db or not (self.db.health or self.db.power) then
			return
		end

		self:SecureHook(UF, "Configure_HealthBar")
		self:SecureHook(UF, "Configure_Power")
		self:SecureHook(UF, "Update_StatusBars", "Refresh")
		self.initialized = true
	end

	self:Refresh()
end

Gradient.Initialize = Gradient.ProfileUpdate

W:RegisterModule(Gradient:GetName())
