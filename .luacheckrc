std = 'lua51'

quiet = 1 -- suppress report output for files without warnings

-- see https://luacheck.readthedocs.io/en/stable/warnings.html#list-of-warnings
-- and https://luacheck.readthedocs.io/en/stable/cli.html#patterns
ignore = {
	'212/self', -- unused argument self
	'631', -- line is too long
}

globals = {
	-- exposed globals
	'Molinari',

	-- savedvariables
	'MolinariDB3',
}

read_globals = {
	table = {fields = {'wipe'}},

	-- FrameXML objects
	'AuctionFrame', -- classic
	'AuctionHouseFrame', -- retail
	'EquipmentFlyoutFrame', -- retail
	'GameTooltip',
	'UIParent',
	'Item',
	'ItemLocation',
	'PaperDollFrameItemFlyoutButtons', -- classic

	-- FrameXML functions
	'CopyTable',
	'CreateColor',
	'GameTooltip_Hide',

	-- GlobalStrings
	'ALT_KEY',
	'ALT_KEY_TEXT',
	'CTRL_KEY',
	'SHIFT_KEY',
	'TRADE_SKILLS',

	-- namespaces
	'C_Item',
	'C_PetInfo',
	'C_SkillInfo',
	'C_Spell',
	'C_SpellBook',
	'C_TooltipInfo', -- retail
	'Enum',
	'TooltipDataProcessor', -- retail

	-- API
	'ExpandSkillHeader', -- classic
	'FindSpellBookSlotBySpellID',
	'GetNumSkillLines', -- classic
	'GetScreenWidth',
	'GetSkillLineInfo', -- classic
	'GetTradeTargetItemLink',
	'InCombatLockdown',
	'IsAltKeyDown',
	'IsControlKeyDown',
	'IsShiftKeyDown',
	'UnitClassBase',
	'UnitHasVehicleUI',
	'UnitLevel',
	'hooksecurefunc',
}
