local addonName, addon = ...
local L = addon.L

local modifier

local ERR_COLOR = CreateColor(1, 32/255, 32/255)
local TEMPLATES = {
	'InsecureActionButtonTemplate',
}

if AutoCastShine_AutoCastStart then
	-- AutoCastShine was removed in 11.0, but we'll keep on using it in classic
	table.insert(TEMPLATES, 'AutoCastShineTemplate')
end

local Molinari = addon:CreateButton('Button', addonName, UIParent, table.concat(TEMPLATES, ','))
Molinari:SetFrameStrata('TOOLTIP')
Molinari:Hide()

local function tooltipHelp(msg, color)
	GameTooltip:AddLine(' ')
	GameTooltip:AddLine(msg, color and color:GetRGB())
	GameTooltip:Show() -- re-render
end

local function tooltipHook(tooltip, item)
	if tooltip:GetOwner() == Molinari then
		-- don't trigger on our own tooltips
		return
	end

	if not item then
		return
	elseif InCombatLockdown() then
		return
	elseif UnitHasVehicleUI and UnitHasVehicleUI('player') then
		return
	elseif (PaperDollFrameItemFlyoutButtons or EquipmentFlyoutFrame) and (PaperDollFrameItemFlyoutButtons or EquipmentFlyoutFrame):IsVisible() then
		return
	elseif (AuctionFrame or AuctionHouseFrame) and (AuctionFrame or AuctionHouseFrame):IsVisible() then
		return
	elseif not IsAltKeyDown() then
		return
	elseif modifier == 'CTRL' and not IsControlKeyDown() then
		return
	elseif modifier ~= 'CTRL' and IsControlKeyDown() then
		return
	elseif modifier == 'SHIFT' and not IsShiftKeyDown() then
		return
	elseif modifier ~= 'SHIFT' and IsShiftKeyDown() then
		return
	end

	local itemID = item:GetItemID()
	if not itemID then
		return
	end

	local spellID, color, numItemsRequired = addon:IsSalvagable(itemID)
	if spellID then
		if not C_SpellBook.IsSpellKnown(spellID) then
			tooltipHelp(L['Requires %s']:format(C_Spell.GetSpellName(spellID)), ERR_COLOR)
			return
		else
			if spellID == 13262 and (addon.data.nondisenchantable[itemID] or (C_Item.IsCosmeticItem and C_Item.IsCosmeticItem(itemID))) then
				tooltipHelp(L['Cannot be disenchanted'], ERR_COLOR)
				return
			end

			local itemLocation = item:GetItemLocation()
			if numItemsRequired and itemLocation and C_Item.GetStackCount(itemLocation) < numItemsRequired then
				tooltipHelp(L['Requires %d %s.']:format(numItemsRequired, C_Item.GetItemNameByID(itemID)), ERR_COLOR)
				return
			else
				return Molinari:ApplySpell(item, spellID, color)
			end
		end
	end

	spellID, color = addon:IsOpenable(itemID)
	if spellID then
		return Molinari:ApplySpell(item, spellID, color)
	end

	local keyItemID
	keyItemID, color = addon:IsOpenableProfession(itemID)
	if keyItemID then
		return Molinari:ApplyItem(item, keyItemID, color)
	end
end

local function tooltipShow(self)
	if self:GetRight() >= GetScreenWidth() / 2 then
		GameTooltip:SetOwner(self, 'ANCHOR_LEFT')
	else
		GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
	end

	if self.itemLink then
		GameTooltip:SetHyperlink(self.itemLink)
	else
		GameTooltip:SetBagItem(self:GetAttribute('target-bag'), self:GetAttribute('target-slot'))
	end

	if self.spellID then
		tooltipHelp(L['Press |A:NPE_LeftClick:18:18|a to cast |cff0090ff%s|r']:format(C_Spell.GetSpellName(self.spellID)))
	elseif self.itemID then
		tooltipHelp(L['Press |A:NPE_LeftClick:18:18|a to use |cff0090ff%s|r']:format(C_Item.GetItemNameByID(self.itemID)))
	end

	GameTooltip:Show()
end

function addon:OnLogin()
	-- load late so our hooks are added late, that way our tooltip lines are more
	-- likely to render at the bottom of the tooltip (but no guarantee)
	addon:HookTooltip(tooltipHook)
end

local MACRO_SALVAGE = '/run C_TradeSkillUI.CraftSalvage(%d, 1, ItemLocation:CreateFromBagAndSlot(%d, %d))'
local MACRO_TRADE = '/cast %s\n/run ClickTargetTradeButton(7)'

function Molinari:ApplySpell(item, spellID, color)
	local location = item:GetItemLocation()
	if location and location:IsBagAndSlot() then
		local bagID, slotID = location:GetBagAndSlot()
		self:SetAttribute('target-bag', bagID)
		self:SetAttribute('target-slot', slotID)

		if not addon:IsRetail() or FindSpellBookSlotBySpellID(spellID) then
			self:SetAttribute('spell', spellID)
		else
			self:SetAttribute('macrotext', MACRO_SALVAGE:format(spellID, bagID, slotID))
		end
	elseif item:GetItemLink() == GetTradeTargetItemLink(7) and color == addon.colors.openable then
		self:SetAttribute('macrotext', MACRO_TRADE:format(C_Spell.GetSpellName(spellID)))
		self.itemLink = item:GetItemLink() -- store item link for the tooltip
	else
		return
	end

	self.spellID = spellID -- for tooltips
	self:Show()
	self:SetColor(color)
end

function Molinari:ApplyItem(item, key, color)
	local location = item:GetItemLocation()
	if location and location:IsBagAndSlot() then
		local bagID, slotID = location:GetBagAndSlot()
		self:SetAttribute('target-bag', bagID)
		self:SetAttribute('target-slot', slotID)
		self:SetAttribute('item', 'item:' .. key)

		self.itemID = key -- for tooltips
		self:Show()
		self:SetColor(color)
	end
end

-- set the action type for the configured modifier combination when shown
Molinari:HookScript('OnShow', function(self)
	local actionType
	if self:GetAttribute('spell') then
		actionType = 'spell'
	elseif self:GetAttribute('item') then
		actionType = 'item'
	elseif self:GetAttribute('macrotext') then
		actionType = 'macro'
	end

	if modifier == 'CTRL' then
		self:SetAttribute('alt-ctrl-type1', actionType)
	elseif modifier == 'SHIFT' then
		self:SetAttribute('alt-shift-type1', actionType)
	else
		self:SetAttribute('alt-type1', actionType)
	end
end)

-- re-anchor when shown
Molinari:HookScript('OnShow', function(self)
	-- some addons put slots into a scrollframe for whatever reason, which we can't anchor to,
	-- lets calculate anchors ourselves instead, adjusting for scale
	local left, bottom, width, height = GameTooltip:GetOwner():GetScaledRect()
	local scaleMultiplier = 1/UIParent:GetScale()
	self:ClearAllPoints()
	self:SetPoint('BOTTOMLEFT', left * scaleMultiplier, bottom * scaleMultiplier)
	self:SetSize(width * scaleMultiplier, height * scaleMultiplier)
end)

-- reset attributes when hidden
Molinari:HookScript('OnHide', function(self)
	self.itemLink = nil
	self.spellID = nil
	self.itemID = nil

	self:ClearAttributes()
end)

-- deactivate when the mouse leaves the item
Molinari:HookScript('OnLeave', function(self)
	GameTooltip_Hide()
	self:Hide()
end)

-- tooltips
Molinari:HookScript('OnEnter', tooltipShow)

-- hide whenever a bag update occurs
function addon:BAG_UPDATE_DELAYED()
	if Molinari:IsShown() then
		Molinari:Hide()
	end
end

-- hide when entering combat, clicks don't work in combat anyways
function addon:PLAYER_REGEN_DISABLED()
	if Molinari:IsShown() then
		Molinari:Hide()
	end
end

-- deactivate when the modifier is released, or activate when it's pressed while hovering an item
function addon:MODIFIER_STATE_CHANGED()
	if Molinari:IsShown() then
		if modifier == 'CTRL' and not IsControlKeyDown() then
			tooltipShow(Molinari)
		elseif modifier ~= 'CTRL' and IsControlKeyDown() then
			tooltipShow(Molinari)
		elseif modifier == 'SHIFT' and not IsShiftKeyDown() then
			tooltipShow(Molinari)
		elseif modifier ~= 'SHIFT' and IsShiftKeyDown() then
			tooltipShow(Molinari)
		else
			Molinari:Hide()
		end
	elseif InCombatLockdown() then
		return
	elseif GameTooltip:IsShown() then
		if GameTooltip:IsForbidden() or GameTooltip:IsProtected() then
			return
		end

		local owner = GameTooltip:GetOwner()
		if owner then
			if owner:IsAnchoringRestricted() or (owner.IsAnchoringSecret and owner:IsAnchoringSecret()) then
				return
			end

			if owner:IsMouseOver() then
				if owner.GetSlotAndBagID then
					local slotIndex, bagID = owner:GetSlotAndBagID()
					if slotIndex and bagID then
						local item = Item:CreateFromBagAndSlot(bagID, slotIndex)
						if item then
							tooltipHook(GameTooltip, item)
							return
						end
					end
				end

				local _, itemLink = GameTooltip:GetItem()
				if itemLink then
					tooltipHook(GameTooltip, Item:CreateFromItemLink(itemLink))
				end
			end
		end
	end
end

addon:RegisterOptionCallback('modifier', function(value)
	modifier = value
end)

if not AutoCastShine_AutoCastStart then
	-- glow animation
	local Glow = Molinari:CreateTexture(nil, 'ARTWORK')
	Glow:SetPoint('CENTER')
	Glow:SetAtlas('UI-HUD-ActionBar-Proc-Loop-Flipbook')
	Glow:SetDesaturated(true) -- it's normally yellow, can't color that

	local Animation = Molinari:CreateAnimationGroup()
	Animation:SetLooping('REPEAT')

	local FlipBook = Animation:CreateAnimation('FlipBook')
	FlipBook:SetTarget(Glow)
	FlipBook:SetDuration(1)
	FlipBook:SetFlipBookColumns(5)
	FlipBook:SetFlipBookRows(6)
	FlipBook:SetFlipBookFrames(30)

	function Molinari:SetColor(color)
		Glow:SetVertexColor(color:GetRGB())

		-- need to adjust the size too
		local width, height = self:GetSize()
		Glow:SetSize(width * 1.4, height * 1.4)
	end

	Molinari:HookScript('OnShow', function()
		Animation:Play()
	end)

	Molinari:HookScript('OnHide', function()
		Animation:Stop()
	end)
else
	-- use AutoCastShine
	function Molinari:SetColor(color)
		AutoCastShine_AutoCastStart(self, color:GetRGB())
	end

	-- adjust the glow sparkles
	for _, sparkle in next, Molinari.sparkles do
		sparkle:SetHeight(sparkle:GetHeight() * 3)
		sparkle:SetWidth(sparkle:GetWidth() * 3)
	end

	Molinari:HookScript('OnHide', AutoCastShine_AutoCastStop)
end
