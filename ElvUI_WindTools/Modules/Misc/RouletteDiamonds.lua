local W, _, E = unpack((select(2, ...)))
local M = W.Modules.Misc

local _G = _G
local hooksecurefunc = hooksecurefunc
local ipairs = ipairs

local diamond = { itemID = 280505, quality = 5, isJackpot = true, amountMin = 1, amountMax = 1 }

function M:UpdateRouletteDiamonds()
	local frame = _G.Custom_RouletteFrame
	if not frame or not frame.itemButtons or not frame.items then
		return
	end

	for index, button in ipairs(frame.itemButtons) do
		local item = frame.items[index]
		if item then
			button:SetItem(item)
		end
	end
end

function M:RouletteDiamonds()
	local frame = _G.Custom_RouletteFrame
	local mixin = _G.RouletteItemButtonMixin
	if not frame or not frame.itemButtons or not mixin or not mixin.SetItem then
		return
	end

	local function ShowDiamond(button, item)
		if E.private.WT.misc.rouletteDiamonds and item ~= frame.winnerRewardData and item.itemID ~= diamond.itemID then
			mixin.SetItem(button, diamond)
		end
	end

	for _, button in ipairs(frame.itemButtons) do
		hooksecurefunc(button, "SetItem", ShowDiamond)
	end

	hooksecurefunc(frame, "Start", function()
		if E.private.WT.misc.rouletteDiamonds and frame.winnerButton then
			mixin.SetItem(frame.winnerButton, diamond)
		end
	end)

	if E.private.WT.misc.rouletteDiamonds then
		self:UpdateRouletteDiamonds()
	end
end

M:AddCallback("RouletteDiamonds")
