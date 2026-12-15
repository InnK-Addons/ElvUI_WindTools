local W, F, E, L, V, P, G = unpack((select(2, ...))) ---@type WindTools, Functions, ElvUI, LocaleTable, PrivateDB, ProfileDB, GlobalDB
local C = W.Utilities.Color
local options = W.options.misc.args
local LSM = E.Libs.LSM
local M = W.Modules.Misc ---@class Misc
local MF = W.Modules.MoveFrames ---@type MoveFrames
local CT = W:GetModule("ChatText")
local GB = W:GetModule("GameBar")
local AM = W:GetModule("Automation")
local SA = W:GetModule("SpellActivationAlert") ---@class SpellActivationAlert
local LL = W:GetModule("LFGList")
local LFGPI = W.Utilities.LFGPlayerInfo

local format = format
local pairs = pairs
local tonumber = tonumber
local tostring = tostring
local wipe = wipe

local GetCVar = GetCVar
local GetCVarBool = GetCVarBool
local SetCVar = SetCVar

options.general = {
	order = 1,
	type = "group",
	name = L["General"],
	get = function(info)
		return E.private.WT.misc[info[#info]]
	end,
	set = function(info, value)
		E.private.WT.misc[info[#info]] = value
		E:StaticPopup_Show("PRIVATE_RL")
	end,
	args = {
		hideCrafter = {
			order = 6,
			type = "toggle",
			name = L["Hide Crafter"],
			desc = L["Hide crafter name in the item tooltip."],
			get = function(info)
				return E.db.WT.misc[info[#info]]
			end,
			set = function(info, value)
				E.db.WT.misc[info[#info]] = value
			end,
		},
		keybindTextAbove = {
			order = 8,
			type = "toggle",
			name = L["Keybind Text Above"],
			desc = format(
				"%s\n%s",
				L["Show keybinds above the ElvUI cooldown and glow effect on the action buttons."],
				C.StringWithRGB(L["Only works with ElvUI action bar and ElvUI cooldowns."], E.db.general.valuecolor)
			),
		},
		autoToggleChatBubble = {
			order = 12,
			type = "toggle",
			name = L["Auto Toggle Chat Bubble"],
			desc = L["Only show chat bubble in instance."],
			width = 1.5,
		},
		rouletteHistory = {
			order = 14,
			type = "toggle",
			name = L["Roulette History"],
			desc = L["Add a panel next to the roulette that shows how many times each reward was won and the win chance, on this character and on the whole account."],
			width = 1.5,
		},
	},
}

options.automation = {
	order = 2,
	type = "group",
	name = L["Automation"],
	get = function(info)
		return E.db.WT.misc.automation[info[#info]]
	end,
	set = function(info, value)
		E.db.WT.misc.automation[info[#info]] = value
		AM:ProfileUpdate()
	end,
	args = {
		desc = {
			order = 1,
			type = "group",
			inline = true,
			name = L["Description"],
			args = {
				feature = {
					order = 1,
					type = "description",
					name = L["Automate your game life."],
					fontSize = "medium",
				},
			},
		},
		enable = {
			order = 2,
			type = "toggle",
			name = L["Enable"],
			width = "full",
		},
		hideWorldMapAfterEnteringCombat = {
			order = 3,
			type = "toggle",
			name = L["Auto Hide Map"],
			desc = L["Automatically close world map if player enters combat."],
			disabled = function()
				return not E.db.WT.misc.automation.enable
			end,
			width = 1.5,
		},
		hideBagAfterEnteringCombat = {
			order = 4,
			type = "toggle",
			name = L["Auto Hide Bag"],
			desc = L["Automatically close bag if player enters combat."],
			disabled = function()
				return not E.db.WT.misc.automation.enable
			end,
			width = 1.5,
		},
		acceptResurrect = {
			order = 5,
			type = "toggle",
			name = L["Accept Resurrect"],
			desc = L["Accept resurrect from other player automatically when you not in combat."],
			disabled = function()
				return not E.db.WT.misc.automation.enable
			end,
			width = 1.5,
		},
		acceptCombatResurrect = {
			order = 6,
			type = "toggle",
			name = L["Accept Combat Resurrect"],
			desc = L["Accept resurrect from other player automatically when you in combat."],
			disabled = function()
				return not E.db.WT.misc.automation.enable
			end,
			width = 1.5,
		},
		confirmSummon = {
			order = 7,
			type = "toggle",
			name = L["Confirm Summon"],
			desc = L["Confirm summon from other player automatically."],
			disabled = function()
				return not E.db.WT.misc.automation.enable
			end,
			width = 1.5,
		},
	},
}

options.cvars = {
	order = 3,
	type = "group",
	name = L["CVars Editor"],
	get = function(info)
		return GetCVarBool(info[#info])
	end,
	set = function(info, value)
		SetCVar(info[#info], value and "1" or "0")
	end,
	args = {
		desc = {
			order = 1,
			type = "group",
			inline = true,
			name = L["Description"],
			args = {
				feature = {
					order = 1,
					type = "description",
					name = format(
						"%s\n%s %s",
						L["A simple editor for CVars."],
						C.StringByTemplate(format(L["%s never lock the CVars."], W.Title), "rose-500"),
						L["If you found the CVars changed automatically, please check other addons."]
					),
					fontSize = "medium",
				},
			},
		},
		general = {
			order = 10,
			type = "group",
			inline = true,
			name = L["General"],
			args = {
				alwaysCompareItems = {
					order = 1,
					type = "toggle",
					name = L["Auto Compare"],
					desc = L["Always compare items when hovering over them."],
				},
				screenshotQuality = {
					order = 2,
					type = "range",
					name = L["Screenshot Quality"],
					get = function(info)
						return tonumber(GetCVar(info[#info]))
					end,
					set = function(info, value)
						return SetCVar(info[#info], value)
					end,
					min = 1,
					max = 10,
					step = 1,
				},
				screenshotFormat = {
					order = 3,
					type = "select",
					name = L["Screenshot Format"],
					get = function(info)
						return GetCVar(info[#info])
					end,
					set = function(info, value)
						return SetCVar(info[#info], value)
					end,
					values = {
						["jpeg"] = "JPG",
						["png"] = "PNG",
						["tga"] = "TGA",
					},
				},
			},
		},
		combat = {
			order = 11,
			type = "group",
			inline = true,
			name = L["Combat"],
			args = {
				CombatDamage = {
					order = 1,
					type = "toggle",
					name = L["Floating Damage Text"],
				},
				CombatHealing = {
					order = 2,
					type = "toggle",
					name = L["Floating Healing Text"],
				},
				cameraDistanceMaxFactor = {
					order = 3,
					type = "range",
					name = L["Camera Max Zoom"],
					get = function(info)
						return tonumber(GetCVar(info[#info]))
					end,
					set = function(info, value)
						return SetCVar(info[#info], value)
					end,
					min = 1,
					max = 6,
					step = 0.1,
				},
			},
		},
		visualEffect = {
			order = 12,
			type = "group",
			inline = true,
			name = L["Visual Effect"],
			args = {
				ffxGlow = {
					order = 1,
					type = "toggle",
					name = L["Glow Effect"],
				},
				ffxDeath = {
					order = 2,
					type = "toggle",
					name = L["Death Effect"],
				},
			},
		},
	},
}

options.moveFrames = {
	order = 4,
	type = "group",
	name = L["Move Frames"],
	get = function(info)
		return E.private.WT.misc.moveFrames[info[#info]]
	end,
	set = function(info, value)
		E.private.WT.misc.moveFrames[info[#info]] = value
		E:StaticPopup_Show("PRIVATE_RL")
	end,
	args = {
		desc = {
			order = 0,
			type = "group",
			inline = true,
			name = L["Description"],
			disabled = false,
			args = {
				feature = {
					order = 1,
					type = "description",
					name = function()
						if MF.StopRunning then
							local errorMsg = format(L["Because of %s, this module will not be loaded."], MF.StopRunning)
							return C.StringByTemplate(errorMsg, "rose-500")
						else
							return L["This module provides the feature that repositions the frames with drag and drop."]
						end
					end,
					fontSize = "medium",
				},
			},
		},
		enable = {
			order = 1,
			type = "toggle",
			name = L["Enable"],
			disabled = function()
				return MF.StopRunning
			end,
		},
		elvUIBags = {
			order = 2,
			type = "toggle",
			name = L["Move ElvUI Bags"],
			disabled = function()
				return not MF:IsRunning()
			end,
		},
		tradeSkillMasterCompatible = {
			order = 3,
			type = "toggle",
			name = L["TSM Compatible"],
			desc = L["Fix the merchant frame showing when you using Trader Skill Master."],
			disabled = function()
				return not MF:IsRunning()
			end,
		},
		remember = {
			order = 4,
			type = "group",
			inline = true,
			name = L["Remember Positions"],
			disabled = function()
				return not MF:IsRunning()
			end,
			args = {
				rememberPositions = {
					order = 1,
					type = "toggle",
					name = L["Enable"],
					set = function(info, value)
						E.private.WT.misc.moveFrames[info[#info]] = value
					end,
				},
				autoResetOffScreenFrames = {
					order = 2,
					type = "toggle",
					width = 1.5,
					name = L["Auto Reset Off-screen Frames"],
					desc = L["Automatically clear the remembered position if the frame is off the screen."],
					disabled = function()
						return not E.private.WT.misc.moveFrames.rememberPositions or not MF:IsRunning()
					end,
				},
				clearHistory = {
					order = 3,
					type = "execute",
					name = L["Clear History"],
					func = function()
						E.private.WT.misc.moveFrames.framePositions = {}
					end,
				},
				notice = {
					order = 999,
					type = "description",
					name = format(
						"%s %s\n%s",
						C.StringByTemplate(L["Notice"], "rose-500"),
						format(
							L["%s may cause some frames to get messed, but you can use %s button to reset frames."],
							C.StringByTemplate(L["Remember Positions"], "amber-400"),
							C.StringByTemplate(L["Clear History"], "sky-500")
						),
						L["Enable auto reset off-screen frames should make the problem less likely to happen."]
					),
					fontSize = "medium",
				},
			},
		},
	},
}

options.gameBar = {
	order = 7,
	type = "group",
	name = L["Game Bar"],
	get = function(info)
		return E.db.WT.misc.gameBar[info[#info]]
	end,
	set = function(info, value)
		E.db.WT.misc.gameBar[info[#info]] = value
		GB:ProfileUpdate()
	end,
	args = {
		desc = {
			order = 1,
			type = "group",
			inline = true,
			name = L["Description"],
			args = {
				feature = {
					order = 1,
					type = "description",
					name = L["Add a game bar for improving QoL."],
					fontSize = "medium",
				},
			},
		},
		enable = {
			order = 2,
			type = "toggle",
			name = L["Enable"],
			desc = L["Toggle the game bar."],
		},
		general = {
			order = 10,
			type = "group",
			name = L["General"],
			disabled = function()
				return not E.db.WT.misc.gameBar.enable
			end,
			get = function(info)
				return E.db.WT.misc.gameBar[info[#info]]
			end,
			set = function(info, value)
				E.db.WT.misc.gameBar[info[#info]] = value
				GB:UpdateButtons()
				GB:UpdateLayout()
			end,
			args = {
				backdrop = {
					order = 1,
					type = "toggle",
					name = L["Bar Backdrop"],
					desc = L["Show a backdrop of the bar."],
				},
				backdropSpacing = {
					order = 2,
					type = "range",
					name = L["Backdrop Spacing"],
					desc = L["The spacing between the backdrop and the buttons."],
					min = 1,
					max = 30,
					step = 1,
				},
				timeAreaWidth = {
					order = 3,
					type = "range",
					name = L["Time Area Width"],
					min = 1,
					max = 200,
					step = 1,
				},
				timeAreaHeight = {
					order = 4,
					type = "range",
					name = L["Time Area Height"],
					min = 1,
					max = 100,
					step = 1,
				},
				spacing = {
					order = 5,
					type = "range",
					name = L["Button Spacing"],
					desc = L["The spacing between buttons."],
					min = 1,
					max = 30,
					step = 1,
				},
				buttonSize = {
					order = 6,
					type = "range",
					name = L["Button Size"],
					desc = L["The size of the buttons."],
					min = 2,
					max = 80,
					step = 1,
				},
			},
		},
		display = {
			order = 11,
			type = "group",
			name = L["Display"],
			disabled = function()
				return not E.db.WT.misc.gameBar.enable
			end,
			get = function(info)
				return E.db.WT.misc.gameBar[info[#info]]
			end,
			set = function(info, value)
				E.db.WT.misc.gameBar[info[#info]] = value
				GB:UpdateMetadata()
				GB:UpdateButtons()
				GB:UpdateTime()
			end,
			args = {
				bar = {
					order = 1,
					type = "group",
					name = L["Bar"],
					inline = true,
					args = {
						mouseOver = {
							order = 1,
							type = "toggle",
							name = L["Mouse Over"],
							desc = L["Show the bar only when the mouse is hovered over the area."],
							set = function(info, value)
								E.db.WT.misc.gameBar[info[#info]] = value
								GB:UpdateBar()
							end,
						},
						fadeTime = {
							order = 3,
							type = "range",
							name = L["Fade Time"],
							desc = L["The animation speed."],
							min = 0,
							max = 3,
							step = 0.01,
						},
						tooltipsAnchor = {
							order = 4,
							type = "select",
							name = L["Tooltip Anchor"],
							values = {
								ANCHOR_TOP = L["TOP"],
								ANCHOR_BOTTOM = L["BOTTOM"],
							},
						},
						visibility = {
							order = 5,
							type = "input",
							name = L["Visibility"],
							set = function(info, value)
								E.db.WT.misc.gameBar[info[#info]] = value
								GB:UpdateBar()
							end,
							width = "full",
						},
					},
				},
				animation = {
					order = 2,
					type = "group",
					name = L["Animation"],
					inline = true,
					get = function(info)
						return E.db.WT.misc.gameBar[info[#info - 1]][info[#info]]
					end,
					set = function(info, value)
						E.db.WT.misc.gameBar[info[#info - 1]][info[#info]] = value
						GB:UpdateMetadata()
						GB:UpdateButtons()
						GB:UpdateTime()
					end,
					args = {
						duration = {
							order = 1,
							type = "range",
							name = L["Duration"],
							desc = L["The duration of the animation in seconds."],
							min = 0,
							max = 3,
							step = 0.01,
						},
						ease = {
							order = 2,
							type = "select",
							name = L["Ease"],
							width = 1.3,
							desc = L["The easing function used for colorize the button."]
								.. "\n"
								.. L["You can preview the ease type in https://easings.net/"],
							values = W.AnimationEaseTable,
						},
						easeInvert = {
							order = 3,
							type = "toggle",
							name = L["Invert Ease"],
							desc = L["When enabled, this option inverts the easing function."]
								.. " "
								.. L["(e.g., 'in-quadratic' becomes 'out-quadratic' and vice versa)"]
								.. "\n"
								.. L["Generally, enabling this option makes the value increase faster in the first half of the animation."],
						},
					},
				},
				normal = {
					order = 3,
					type = "group",
					name = L["Color"] .. " - " .. L["Normal"],
					inline = true,
					args = {
						normalColor = {
							order = 1,
							type = "select",
							name = L["Mode"],
							values = {
								DEFAULT = L["Default"],
								CLASS = L["Class Color"],
								VALUE = L["Value Color"],
								CUSTOM = L["Custom"],
							},
						},
						customNormalColor = {
							order = 2,
							type = "color",
							hasAlpha = true,
							name = L["Custom Color"],
							hidden = function()
								return E.db.WT.misc.gameBar.normalColor ~= "CUSTOM"
							end,
							get = function(info)
								local db = E.db.WT.misc.gameBar[info[#info]]
								local default = P.misc.gameBar[info[#info]]
								return db.r, db.g, db.b, db.a, default.r, default.g, default.b, default.a
							end,
							set = function(info, r, g, b, a)
								local db = E.db.WT.misc.gameBar[info[#info]]
								db.r, db.g, db.b, db.a = r, g, b, a
								GB:UpdateMetadata()
								GB:UpdateButtons()
								GB:UpdateTime()
							end,
						},
					},
				},
				hover = {
					order = 4,
					type = "group",
					name = L["Color"] .. " - " .. L["Hover"],
					inline = true,
					args = {
						hoverColor = {
							order = 1,
							type = "select",
							name = L["Mode"],
							values = {
								DEFAULT = L["Default"],
								CLASS = L["Class Color"],
								VALUE = L["Value Color"],
								CUSTOM = L["Custom"],
							},
						},
						customHoverColor = {
							order = 2,
							type = "color",
							hasAlpha = true,
							name = L["Custom Color"],
							hidden = function()
								return E.db.WT.misc.gameBar.hoverColor ~= "CUSTOM"
							end,
							get = function(info)
								local db = E.db.WT.misc.gameBar[info[#info]]
								local default = P.misc.gameBar[info[#info]]
								return db.r, db.g, db.b, db.a, default.r, default.g, default.b, default.a
							end,
							set = function(info, r, g, b, a)
								local db = E.db.WT.misc.gameBar[info[#info]]
								db.r, db.g, db.b, db.a = r, g, b, a
								GB:UpdateMetadata()
								GB:UpdateButtons()
								GB:UpdateTime()
							end,
						},
					},
				},
				additionalText = {
					order = 5,
					type = "group",
					name = L["Additional Text"],
					inline = true,
					get = function(info)
						return E.db.WT.misc.gameBar.additionalText[info[#info]]
					end,
					set = function(info, value)
						E.db.WT.misc.gameBar.additionalText[info[#info]] = value
						GB:UpdateButtons()
					end,
					args = {
						enable = {
							order = 1,
							type = "toggle",
							name = L["Enable"],
						},
						anchor = {
							order = 2,
							type = "select",
							name = L["Anchor Point"],
							values = {
								TOP = L["TOP"],
								BOTTOM = L["BOTTOM"],
								LEFT = L["LEFT"],
								RIGHT = L["RIGHT"],
								CENTER = L["CENTER"],
								TOPLEFT = L["TOPLEFT"],
								TOPRIGHT = L["TOPRIGHT"],
								BOTTOMLEFT = L["BOTTOMLEFT"],
								BOTTOMRIGHT = L["BOTTOMRIGHT"],
							},
						},
						x = {
							order = 3,
							type = "range",
							name = L["X-Offset"],
							min = -100,
							max = 100,
							step = 1,
						},
						y = {
							order = 4,
							type = "range",
							name = L["Y-Offset"],
							min = -100,
							max = 100,
							step = 1,
						},
						slowMode = {
							order = 5,
							type = "toggle",
							name = L["Slow Mode"],
							desc = L["Update the additional text every 10 seconds rather than every 1 second such that the used memory will be lower."],
						},
						font = {
							order = 6,
							type = "group",
							name = L["Font Setting"],
							inline = true,
							get = function(info)
								return E.db.WT.misc.gameBar.additionalText[info[#info - 1]][info[#info]]
							end,
							set = function(info, value)
								E.db.WT.misc.gameBar.additionalText[info[#info - 1]][info[#info]] = value
								GB:UpdateButtons()
							end,
							args = {
								name = {
									order = 1,
									type = "select",
									dialogControl = "LSM30_Font",
									name = L["Font"],
									values = LSM:HashTable("font"),
								},
								style = {
									order = 2,
									type = "select",
									name = L["Outline"],
									values = {
										NONE = L["None"],
										OUTLINE = L["OUTLINE"],
										THICKOUTLINE = L["THICKOUTLINE"],
										SHADOW = L["SHADOW"],
										SHADOWOUTLINE = L["SHADOWOUTLINE"],
										SHADOWTHICKOUTLINE = L["SHADOWTHICKOUTLINE"],
										MONOCHROME = L["MONOCHROME"],
										MONOCHROMEOUTLINE = L["MONOCROMEOUTLINE"],
										MONOCHROMETHICKOUTLINE = L["MONOCHROMETHICKOUTLINE"],
									},
								},
								size = {
									order = 3,
									name = L["Size"],
									type = "range",
									min = 5,
									max = 60,
									step = 1,
								},
							},
						},
					},
				},
			},
		},
		time = {
			order = 12,
			type = "group",
			name = L["Time"],
			disabled = function()
				return not E.db.WT.misc.gameBar.enable
			end,
			get = function(info)
				return E.db.WT.misc.gameBar.time[info[#info]]
			end,
			set = function(info, value)
				E.db.WT.misc.gameBar.time[info[#info]] = value
				GB:UpdateTimeArea()
				GB:UpdateLayout()
			end,
			args = {
				localTime = {
					order = 2,
					type = "toggle",
					name = L["Local Time"],
				},
				twentyFour = {
					order = 3,
					type = "toggle",
					name = L["24 Hours"],
				},
				flash = {
					order = 4,
					type = "toggle",
					name = L["Flash"],
				},
				avoidReloadInCombat = {
					order = 4,
					type = "toggle",
					name = L["Avoid Reload in Combat"],
					desc = L["Disable the middle click UI reloading in combat."],
				},
				alwaysSystemInfo = {
					order = 5,
					type = "toggle",
					name = L["Always Show System Info"],
					desc = L["The system information will be always shown rather than showing only being hovered."],
				},
				interval = {
					order = 6,
					type = "range",
					name = L["Interval"],
					desc = L["The interval of updating."],
					set = function(info, value)
						E.db.WT.misc.gameBar.time[info[#info]] = value
						GB:UpdateTimeTicker()
					end,
					min = 1,
					max = 60,
					step = 1,
				},
				font = {
					order = 6,
					type = "group",
					name = L["Font Setting"],
					inline = true,
					get = function(info)
						return E.db.WT.misc.gameBar.time[info[#info - 1]][info[#info]]
					end,
					set = function(info, value)
						E.db.WT.misc.gameBar.time[info[#info - 1]][info[#info]] = value
						GB:UpdateTimeArea()
					end,
					args = {
						name = {
							order = 1,
							type = "select",
							dialogControl = "LSM30_Font",
							name = L["Font"],
							values = LSM:HashTable("font"),
						},
						style = {
							order = 2,
							type = "select",
							name = L["Outline"],
							values = {
								NONE = L["None"],
								OUTLINE = L["OUTLINE"],
								THICKOUTLINE = L["THICKOUTLINE"],
								SHADOW = L["SHADOW"],
								SHADOWOUTLINE = L["SHADOWOUTLINE"],
								SHADOWTHICKOUTLINE = L["SHADOWTHICKOUTLINE"],
								MONOCHROME = L["MONOCHROME"],
								MONOCHROMEOUTLINE = L["MONOCROMEOUTLINE"],
								MONOCHROMETHICKOUTLINE = L["MONOCHROMETHICKOUTLINE"],
							},
						},
						size = {
							order = 3,
							name = L["Size"],
							type = "range",
							min = 5,
							max = 60,
							step = 1,
						},
					},
				},
				systemInfoFont = {
					order = 7,
					type = "group",
					name = L["System Info Font"],
					inline = true,
					get = function(info)
						return E.db.WT.misc.gameBar.time[info[#info - 1]][info[#info]]
					end,
					set = function(info, value)
						E.db.WT.misc.gameBar.time[info[#info - 1]][info[#info]] = value
						GB:UpdateTimeArea()
					end,
					args = {
						name = {
							order = 1,
							type = "select",
							dialogControl = "LSM30_Font",
							name = L["Font"],
							values = LSM:HashTable("font"),
						},
						style = {
							order = 2,
							type = "select",
							name = L["Outline"],
							values = {
								NONE = L["None"],
								OUTLINE = L["OUTLINE"],
								THICKOUTLINE = L["THICKOUTLINE"],
								SHADOW = L["SHADOW"],
								SHADOWOUTLINE = L["SHADOWOUTLINE"],
								SHADOWTHICKOUTLINE = L["SHADOWTHICKOUTLINE"],
								MONOCHROME = L["MONOCHROME"],
								MONOCHROMEOUTLINE = L["MONOCROMEOUTLINE"],
								MONOCHROMETHICKOUTLINE = L["MONOCHROMETHICKOUTLINE"],
							},
						},
						size = {
							order = 3,
							name = L["Size"],
							type = "range",
							min = 5,
							max = 60,
							step = 1,
						},
					},
				},
			},
		},
		hearthstone = {
			order = 14,
			type = "group",
			name = L["Hearthstone"],
			disabled = function()
				return not E.db.WT.misc.gameBar.enable
			end,
			get = function(info)
				return E.db.WT.misc.gameBar.hearthstone[info[#info]]
			end,
			set = function(info, value)
				E.db.WT.misc.gameBar.hearthstone[info[#info]] = value
				GB:UpdateHearthstoneButton()
				GB:UpdateButtons()
			end,
			args = {
				showBindLocation = {
					order = 1,
					type = "toggle",
					name = L["Show Bind Location"],
					desc = L["Show the bind location of the hearthstone in tooltip."],
				},
			},
		},
		leftButtons = {
			order = 16,
			type = "group",
			name = L["Left Panel"],
			disabled = function()
				return not E.db.WT.misc.gameBar.enable
			end,
			get = function(info)
				return E.db.WT.misc.gameBar.left[tonumber(info[#info])]
			end,
			set = function(info, value)
				E.db.WT.misc.gameBar.left[tonumber(info[#info])] = value
				GB:UpdateButtons()
				GB:UpdateLayout()
			end,
			args = {},
		},
		rightButtons = {
			order = 17,
			type = "group",
			name = L["Right Panel"],
			disabled = function()
				return not E.db.WT.misc.gameBar.enable
			end,
			get = function(info)
				return E.db.WT.misc.gameBar.right[tonumber(info[#info])]
			end,
			set = function(info, value)
				E.db.WT.misc.gameBar.right[tonumber(info[#info])] = value
				GB:UpdateButtons()
				GB:UpdateLayout()
			end,
			args = {},
		},
	},
}

do
	local availableButtons = GB:GetAvailableButtons()
	for i = 1, 7 do
		options.gameBar.args.leftButtons.args[tostring(i)] = {
			order = i,
			type = "select",
			name = format(L["Button #%d"], i),
			values = availableButtons,
		}

		options.gameBar.args.rightButtons.args[tostring(i)] = {
			order = i,
			type = "select",
			name = format(L["Button #%d"], i),
			values = availableButtons,
		}
	end

	local hearthstoneDB = function()
		return E.db.WT.misc.gameBar.hearthstone
	end

	for order, key in ipairs({ "left", "middle", "right", "leftFallback", "middleFallback", "rightFallback" }) do
		local side = gsub(key, "Fallback", "")
		local name = L[gsub(side, "^%l", strupper) .. " Button"]
		options.gameBar.args.hearthstone.args[key] = {
			order = 10 + order,
			type = "select",
			name = side == key and name or name .. " (" .. L["Fallback"] .. ")",
			desc = side ~= key and L["The fallback option if the selected hearthstone is not available."] or nil,
			width = "full",
			values = function()
				return (GB:GetHearthstoneChoices(hearthstoneDB()[key], true))
			end,
			sorting = function()
				return select(2, GB:GetHearthstoneChoices(hearthstoneDB()[key], true))
			end,
		}
	end

	options.gameBar.args.hearthstone.args.randomPool = {
		order = 20,
		type = "multiselect",
		name = L["Random Hearthstone"],
		desc = L["Choose what the random hearthstone picks from."],
		values = function()
			return (GB:GetHearthstoneChoices())
		end,
		get = function(_, key)
			return GB:IsInRandomPool(key)
		end,
		set = function(_, key, value)
			hearthstoneDB().randomPool[key] = value
			GB:UpdateButtons()
		end,
	}

	options.gameBar.args.hearthstone.args.customAdd = {
		order = 30,
		type = "input",
		name = L["Add Item or Spell"],
		desc = L["Enter an item or spell name, an item ID, or a spell ID with the letter s in front (s307810), then press Enter. You can also drag a spell or item onto the box, or click the box and Shift+click a link."],
		width = "full",
		get = function()
			return ""
		end,
		set = function(_, value)
			GB:AddCustomHearthstone(value)
		end,
	}

	options.gameBar.args.hearthstone.args.customRemove = {
		order = 31,
		type = "select",
		name = L["Remove"],
		width = "full",
		hidden = function()
			return not next(GB:GetCustomHearthstones())
		end,
		values = function()
			return GB:GetCustomHearthstones()
		end,
		get = function() end,
		set = function(_, key)
			hearthstoneDB().custom[key] = nil
			GB:UpdateHearthStoneTable()
		end,
	}
end

local SampleStrings = {}

do
	local icons = ""
	icons = icons .. E:TextureString(CT.cache.elvuiRoleIconsPath.Tank, ":16:16:0:0:64:64:2:56:2:56") .. " "
	icons = icons .. E:TextureString(CT.cache.elvuiRoleIconsPath.Healer, ":16:16:0:0:64:64:2:56:2:56") .. " "
	icons = icons .. E:TextureString(CT.cache.elvuiRoleIconsPath.DPS, ":16:16")
	SampleStrings.ELVUI = icons

	for _, pack in ipairs({ "FLAT", "FFXIV", "PHILMOD", "HEXAGON", "SUNUI", "LYNUI", "ELVUI_OLD" }) do
		icons = ""

		icons = icons .. E:TextureString(W.Media.RoleIcons[pack].TANK, ":16:16") .. " "
		icons = icons .. E:TextureString(W.Media.RoleIcons[pack].HEALER, ":16:16") .. " "
		icons = icons .. E:TextureString(W.Media.RoleIcons[pack].DAMAGER, ":16:16")
		SampleStrings[pack] = icons
	end
end

options.lfgList = {
	order = 8,
	type = "group",
	name = L["LFG List"],
	get = function(info)
		return E.private.WT.misc.lfgList[info[#info]]
	end,
	set = function(info, value)
		E.private.WT.misc.lfgList[info[#info]] = value
		E:StaticPopup_Show("PRIVATE_RL")
	end,
	args = {
		desc = {
			order = 1,
			type = "group",
			inline = true,
			name = L["Description"],
			args = {
				feature = {
					order = 1,
					type = "description",
					name = function()
						if LL.StopRunning then
							local errorMsg = format(L["Because of %s, this module will not be loaded."], LL.StopRunning)
							return C.StringByTemplate(errorMsg, "rose-500")
						else
							return L["QoLs for LFG list."]
						end
					end,
					fontSize = "medium",
				},
			},
		},
		enable = {
			order = 2,
			type = "toggle",
			name = L["Enable"],
		},
		icon = {
			order = 3,
			type = "group",
			name = L["Icon"],
			disabled = function()
				return not E.private.WT.misc.lfgList.enable
			end,
			get = function(info)
				return E.private.WT.misc.lfgList.icon[info[#info]]
			end,
			set = function(info, value)
				E.private.WT.misc.lfgList.icon[info[#info]] = value
				E:StaticPopup_Show("PRIVATE_RL")
			end,
			args = {
				enable = {
					order = 1,
					type = "toggle",
					name = L["Enable"],
				},
				leader = {
					order = 2,
					type = "toggle",
					name = L["Leader"],
					desc = L["Add an indicator for the leader."],
				},
				reskin = {
					order = 3,
					type = "toggle",
					name = L["Reskin Icon"],
					desc = L["Change role icons."],
				},
				pack = {
					order = 4,
					type = "select",
					name = L["Style"],
					desc = L["Change the icons that indicate the role."],
					hidden = function()
						return not E.private.WT.misc.lfgList.icon.reskin
					end,
					values = {
						SPEC = L["Specialization"],
						SQUARE = L["Square"],
						HEXAGON = SampleStrings.HEXAGON,
						FLAT = SampleStrings.FLAT,
						FFXIV = SampleStrings.FFXIV,
						SUNUI = SampleStrings.SUNUI,
						LYNUI = SampleStrings.LYNUI,
						ELVUI_OLD = SampleStrings.ELVUI_OLD,
						DEFAULT = SampleStrings.ELVUI,
					},
				},
				border = {
					order = 5,
					type = "toggle",
					name = L["Border"],
				},
				size = {
					order = 6,
					type = "range",
					name = L["Size"],
					min = 1,
					max = 20,
					step = 1,
				},
				alpha = {
					order = 7,
					type = "range",
					name = L["Alpha"],
					min = 0,
					max = 1,
					step = 0.01,
				},
				hideDefaultClassCircle = {
					order = 8,
					type = "toggle",
					name = L["Hide default class circles"],
					desc = L["Disable the default class-colored background circle in LFG Lists, leaving only the skinned icons from preferences"],
				},
			},
		},
		line = {
			order = 4,
			type = "group",
			name = L["Class Line"],
			disabled = function()
				return not E.private.WT.misc.lfgList.enable
			end,
			get = function(info)
				return E.private.WT.misc.lfgList.line[info[#info]]
			end,
			set = function(info, value)
				E.private.WT.misc.lfgList.line[info[#info]] = value
				E:StaticPopup_Show("PRIVATE_RL")
			end,
			args = {
				enable = {
					order = 1,
					type = "toggle",
					name = L["Enable"],
					desc = L["Add a line in class color."],
				},
				tex = {
					order = 2,
					type = "select",
					name = L["Texture"],
					dialogControl = "LSM30_Statusbar",
					values = LSM:HashTable("statusbar"),
				},
				width = {
					order = 4,
					type = "range",
					name = L["Width"],
					min = 1,
					max = 20,
					step = 1,
				},
				height = {
					order = 4,
					type = "range",
					name = L["Height"],
					min = 1,
					max = 20,
					step = 1,
				},
				offsetX = {
					order = 5,
					type = "range",
					name = L["X-Offset"],
					min = -20,
					max = 20,
					step = 1,
				},
				offsetY = {
					order = 6,
					type = "range",
					name = L["Y-Offset"],
					min = -20,
					max = 20,
					step = 1,
				},
				alpha = {
					order = 7,
					type = "range",
					name = L["Alpha"],
					min = 0,
					max = 1,
					step = 0.01,
				},
			},
		},
		row = {
			order = 5,
			type = "group",
			name = L["Group Row"],
			disabled = function()
				return not E.private.WT.misc.lfgList.enable
			end,
			get = function(info)
				return E.private.WT.misc.lfgList.row[info[#info]]
			end,
			set = function(info, value)
				E.private.WT.misc.lfgList.row[info[#info]] = value
				LL:Refresh()
			end,
			args = {
				info = {
					order = 1,
					type = "toggle",
					name = L["Info Line"],
					desc = L["Show an extra line with group details in every row of the list."],
				},
				fontSize = {
					order = 2,
					type = "range",
					name = L["Font Size"],
					min = 8,
					max = 14,
					step = 1,
				},
				dimUnqualified = {
					order = 3,
					type = "toggle",
					name = L["Dim Unavailable Groups"],
					desc = L["Fade the groups whose required item level is higher than yours."],
				},
				markIgnored = {
					order = 4,
					type = "toggle",
					name = L["Mark Ignored Leader"],
					desc = L["Color the group name red when its leader is on your ignore list."],
				},
				template = {
					order = 5,
					type = "input",
					name = L["Row Template"],
					desc = function()
						return LFGPI:GetTagHelp("group")
					end,
					width = "full",
				},
				preview = {
					order = 6,
					type = "description",
					name = function()
						local text = LFGPI:RenderGroup(E.private.WT.misc.lfgList.row.template, LFGPI:GetPreviewGroup())
						return "\n" .. C.StringByTemplate(L["Preview"], "blue-400") .. ": " .. text .. "\n"
					end,
				},
				useDefault = {
					order = 7,
					type = "execute",
					name = L["Default"],
					desc = L["Reset the template to default value."],
					func = function()
						E.private.WT.misc.lfgList.row.template = V.misc.lfgList.row.template
						LL:Refresh()
					end,
				},
			},
		},
		filter = {
			order = 6,
			type = "group",
			name = L["Filter"],
			disabled = function()
				return not E.private.WT.misc.lfgList.enable
			end,
			args = {
				enable = {
					order = 1,
					type = "toggle",
					name = L["Filter Button"],
					desc = L["Add a filter button next to the refresh button. It opens a side panel with filters and sorting."],
					get = function()
						return E.private.WT.misc.lfgList.filter.enable
					end,
					set = function(_, value)
						E.private.WT.misc.lfgList.filter.enable = value
						LL:Refresh()
					end,
				},
				note = {
					order = 2,
					type = "description",
					name = "\n"
						.. L["The filters are set in the side panel of the group finder: activities, saved instances, free slots, item level, roles, difficulty, size, age, words in the text and the sort order."]
						.. "\n",
				},
				reset = {
					order = 3,
					type = "execute",
					name = L["Reset"],
					desc = L["Reset every filter to its default value."],
					func = function()
						local db = E.private.WT.misc.lfgList.filter
						local shown = db.panelShown
						wipe(db.hidden)
						E:CopyTable(db, V.misc.lfgList.filter)
						db.panelShown = shown
						LL:Refresh()
					end,
				},
			},
		},
		extras = {
			order = 7,
			type = "group",
			name = L["Menu and Applicants"],
			disabled = function()
				return not E.private.WT.misc.lfgList.enable
			end,
			args = {
				menu = {
					order = 1,
					type = "toggle",
					name = L["Extended Context Menu"],
					desc = L["Add the leader's website profile, name copying, ignore and a member list to the right-click menu of a group."],
					width = "full",
					get = function()
						return E.private.WT.misc.lfgList.menu.enable
					end,
					set = function(_, value)
						E.private.WT.misc.lfgList.menu.enable = value
					end,
				},
				browseWhileListed = {
					order = 2,
					type = "toggle",
					name = L["Browse Groups While Listed"],
					desc = L["Show the Browse Groups button for every member of a listed group and keep the group list open. The button in the list returns to your group."],
					width = "full",
					get = function()
						return E.private.WT.misc.lfgList.browseWhileListed
					end,
					set = function(_, value)
						E.private.WT.misc.lfgList.browseWhileListed = value
					end,
				},
				applicant = {
					order = 3,
					type = "group",
					inline = true,
					name = L["Applicants"],
					get = function(info)
						return E.private.WT.misc.lfgList.applicant[info[#info]]
					end,
					set = function(info, value)
						E.private.WT.misc.lfgList.applicant[info[#info]] = value
					end,
					args = {
						enable = {
							order = 1,
							type = "toggle",
							name = L["Enable"],
							desc = L["Improve the applicant list of your own group."],
						},
						itemLevelColor = {
							order = 2,
							type = "toggle",
							name = L["Item Level Color"],
							desc = L["Color the item level of an applicant."],
						},
						specIcon = {
							order = 3,
							type = "toggle",
							name = L["Specialization Icon"],
							desc = L["Show the specialization icon before the applicant name."],
						},
					},
				},
			},
		},
	},
}

options.spellActivationAlert = {
	order = 9,
	type = "group",
	name = L["Spell Activation Alert"],
	get = function(info)
		return E.db.WT.misc.spellActivationAlert[info[#info]]
	end,
	set = function(info, value)
		E.db.WT.misc.spellActivationAlert[info[#info]] = value
		SA:Update()
	end,
	args = {
		desc = {
			order = 1,
			type = "group",
			inline = true,
			name = L["Description"],
			args = {
				feature = {
					order = 1,
					type = "description",
					name = L["Spell activation alert frame customizations."],
					fontSize = "medium",
				},
			},
		},
		enable = {
			order = 2,
			type = "toggle",
			name = L["Enable"],
		},
		opacity = {
			order = 4,
			type = "range",
			name = L["Opacity"],
			desc = L["Set the opacity of the spell activation alert frame. (Blizzard CVar)"],
			get = function(info)
				return tonumber(GetCVar("spellActivationOverlayOpacity"))
			end,
			set = function(info, value)
				SetCVar("spellActivationOverlayOpacity", value)
				SA:Update()
				SA:Preview()
			end,
			min = 0,
			max = 1,
			step = 0.01,
			disabled = function()
				return not E.db.WT.misc.spellActivationAlert.enable
			end,
		},
		scale = {
			order = 5,
			type = "range",
			name = L["Scale"],
			desc = L["Set the scale of the spell activation alert frame."],
			min = 0.1,
			max = 5,
			step = 0.01,
			disabled = function()
				return not E.db.WT.misc.spellActivationAlert.enable
			end,
			set = function(info, value)
				E.db.WT.misc.spellActivationAlert[info[#info]] = value
				SA:Update()
				SA:Preview()
			end,
		},
	},
}

local selected, fromHotKey, toHotKey = nil, nil, nil

options.keybindAlias = {
	order = 11,
	type = "group",
	name = L["Keybind Alias"],
	get = function(info)
		return E.db.WT.misc.keybindAlias[info[#info]]
	end,
	set = function(info, value)
		E.db.WT.misc.keybindAlias[info[#info]] = value
		M:UpdateAllKeybindText()
	end,
	args = {
		desc = {
			order = 1,
			type = "group",
			inline = true,
			name = L["Description"],
			args = {
				feature = {
					order = 1,
					type = "description",
					name = L["Custom hotkey alias for keybinding."],
					fontSize = "medium",
				},
			},
		},
		enable = {
			order = 2,
			type = "toggle",
			name = L["Enable"],
			width = "full",
		},
		dropdown = {
			order = 3,
			type = "select",
			name = L["Active Aliases"],
			width = 1.5,
			values = function()
				local list = {}
				for k, v in pairs(E.db.WT.misc.keybindAlias.list) do
					list[k] = C.StringByTemplate(v, "teal-400") .. ": " .. k
				end
				return list
			end,
			get = function()
				return selected
			end,
			set = function(_, value)
				selected = value
			end,
			disabled = function()
				return not E.db.WT.misc.keybindAlias.enable
			end,
		},
		remove = {
			order = 4,
			type = "execute",
			name = L["Remove"],
			desc = L["Remove the selected alias."],
			func = function()
				if selected then
					E.db.WT.misc.keybindAlias.list[selected] = nil
					selected = nil
					M:UpdateAllKeybindText()
				end
			end,
			disabled = function()
				return not E.db.WT.misc.keybindAlias.enable
			end,
		},
		devide = {
			order = 5,
			type = "description",
			name = " ",
			width = "full",
		},
		hotKey = {
			order = 6,
			type = "keybinding",
			name = L["Hot Key"],
			desc = L["The hotkey you want to set alias for."],
			get = function()
				return fromHotKey
			end,
			set = function(_, value)
				fromHotKey = value
			end,
			disabled = function()
				return not E.db.WT.misc.keybindAlias.enable
			end,
		},
		alias = {
			order = 7,
			type = "input",
			name = L["Alias"],
			desc = L["The alias you want to set for the hotkey."],
			get = function()
				return toHotKey
			end,
			set = function(_, value)
				toHotKey = value
			end,
			disabled = function()
				return not E.db.WT.misc.keybindAlias.enable
			end,
		},
		addOrUpdate = {
			order = 8,
			type = "execute",
			name = L["Add / Update"],
			func = function()
				if fromHotKey and toHotKey then
					E.db.WT.misc.keybindAlias.list[fromHotKey] = toHotKey
					fromHotKey, toHotKey = nil, nil
					M:UpdateAllKeybindText()
				end
			end,
			disabled = function()
				return not E.db.WT.misc.keybindAlias.enable
			end,
		},
	},
}

options.jokes = {
	order = 12,
	type = "group",
	name = L["Jokes"],
	args = {
		rouletteDiamonds = {
			order = 1,
			type = "toggle",
			name = L["Nothing but Black Diamonds"],
			desc = L["Fill Julia's roulette reel with Black Diamonds. Only the winning card shows the actual prize. This visual effect does not change rewards or odds."],
			width = "full",
			get = function()
				return E.private.WT.misc.rouletteDiamonds
			end,
			set = function(_, value)
				E.private.WT.misc.rouletteDiamonds = value
				M:UpdateRouletteDiamonds()
			end,
		},
	},
}
