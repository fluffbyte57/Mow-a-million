--!strict
-- MOW A MILLION :: Central monetization config
--
-- ============================ READ ME ============================
-- IDs below are the real passes/products of universe 10790992652 (created 2026-12-19).
-- A new item you add here can start with id = 0 until it exists in Creator Hub.
-- 1. Publish the game, then create each Game Pass / Developer Product in
--    Creator Hub > your experience > Monetization.
-- 2. Paste the numeric ID into `id` here. Prices (`robux`) are shown in
--    the shop only as a label; the real price is whatever you set in
--    Creator Hub, so keep them in sync.
-- 3. While an id is 0, the shop shows the item as "Coming soon" in a live
--    game. In Studio, STUDIO_TEST_GRANTS = true lets you test the effect
--    without a purchase (Studio only, never in a live server).
-- ==================================================================

local M = {}

M.STUDIO_TEST_GRANTS = false

-- Game passes: permanent perks.
M.Passes = {
	VIP = { id = 2132752223, robux = 249, name = "VIP", icon = "👑", description = "VIP name tag, VIP Diamond paint and +20% cash." },
	DoubleCash = { id = 2130796281, robux = 399, name = "2x Cash", icon = "💵", description = "Double all cash from mowing, forever." },
	DoubleCutting = { id = 2128972556, robux = 299, name = "2x Cutting Power", icon = "✂️", description = "+35% cutting width and every cut counts as 2 grass." },
	AutoMow = { id = 2130754429, robux = 49, name = "Auto-Mow", icon = "🤖", description = "Pay once, keep forever: your character mows the field and sells the grass for you." },
	SkinPack = { id = 2128898358, robux = 149, name = "Exclusive Skins", icon = "🎨", description = "Unlocks the Lava Rush and Galaxy mower paints." },
}

-- Developer products: repeatable purchases. `grant` is handled in MonetizationService.
--  kind "boost"  : adds `minutes` to the named boost
--  kind "cash"   : gives cash = current earning rate * `minutesOfEarnings` (min `minCash`)
--  kind "paint"  : unlocks a cosmetic paint (`paint` id)
--  kind "fixedcash": gives exactly `amount` cash
--  kind "donation" : a tip; counts toward donation badges
--  kind "nuke"     : launches a Lawn Nuke in every server (see M.Nuke)
-- hidden = true: off sale on Roblox and not shown in the store, but still
-- fulfilled if an old receipt arrives.
M.Products = {
	-- One-time Starter Pack (offered once per session to players who don't own it)
	StarterPack = { id = 3748972208, robux = 99, name = "Starter Pack", icon = "🎁", kind = "starter", cash = 250000, luckMinutes = 30, description = "One-time deal: $250K cash, PERMANENT 5x money and 30 min of Golden Luck." },
	-- Cash packs
	Cash100K = { id = 3748967277, robux = 75, name = "$100K Cash", icon = "💵", kind = "fixedcash", amount = 100000, description = "Get $100,000 instantly." },
	Cash500K = { id = 3748967281, robux = 199, name = "$500K Cash", icon = "💸", kind = "fixedcash", amount = 500000, description = "Get $500,000 instantly." },
	Cash1M = { id = 3748967285, robux = 499, name = "$1M Cash", icon = "💰", kind = "fixedcash", amount = 1000000, description = "Get $1,000,000 instantly." },
	Cash5M = { id = 3748967290, robux = 999, name = "$5M Cash", icon = "🏦", kind = "fixedcash", amount = 5000000, description = "Get $5,000,000 instantly." },
	Cash10M = { id = 3748967294, robux = 1999, name = "$10M Cash", icon = "💎", kind = "fixedcash", amount = 10000000, description = "Get $10,000,000 instantly." },
	-- Server-wide event
	Nuke = { id = 3748967403, robux = 15000, name = "LAWN NUKE", icon = "☢️", kind = "nuke", description = "Nuke EVERY server: giant explosion, your name announced everywhere, and every player gets 15x money for 10 minutes." },
	-- Donations
	Tip25 = { id = 3748967411, robux = 25, name = "Tip Jar: 25", icon = "💚", kind = "donation", description = "Say thanks with a small donation." },
	Tip100 = { id = 3748967414, robux = 100, name = "Tip Jar: 100", icon = "💙", kind = "donation", description = "A generous donation." },
	Tip500 = { id = 3748967420, robux = 500, name = "Tip Jar: 500", icon = "💜", kind = "donation", description = "A huge donation. Big Supporter badge!" },
	Tip1000 = { id = 3748967425, robux = 1000, name = "Tip Jar: 1000", icon = "💛", kind = "donation", description = "Legendary donation. Big Supporter badge!" },
	CashBoost15 = { id = 3748464978, robux = 49, name = "2x Cash (15 min)", icon = "⏱️", kind = "boost", boost = "cash", minutes = 15, description = "Double cash for 15 minutes. Stacks time." },
	LuckBoost15 = { id = 3748464982, robux = 39, name = "Golden Luck (15 min)", icon = "🍀", kind = "boost", boost = "luck", minutes = 15, description = "Triple golden-clipping chance for 15 minutes." },
	CashSmall = { hidden = true, id = 3748464989, robux = 29, name = "Pocket Cash", icon = "💸", kind = "cash", minutesOfEarnings = 10, minCash = 500, description = "About 10 minutes of your current earnings." },
	CashMedium = { hidden = true, id = 3748464992, robux = 99, name = "Wallet of Cash", icon = "💰", kind = "cash", minutesOfEarnings = 45, minCash = 2500, description = "About 45 minutes of your current earnings." },
	CashLarge = { hidden = true, id = 3748464997, robux = 299, name = "Vault of Cash", icon = "🏦", kind = "cash", minutesOfEarnings = 180, minCash = 12000, description = "About 3 hours of your current earnings." },
	CosmeticBundle = { id = 3748464999, robux = 99, name = "Candy Pop Paint", icon = "🍬", kind = "paint", paint = "candy", description = "A sweet limited paint for any mower." },
}

-- Lawn Nuke event (applies in every server)
M.Nuke = {
	cashMult = 15,
	seconds = 600,
	topic = "MowAMillionNuke", -- MessagingService topic
}

-- Perk values (kept here so balance is in one place)
M.Perks = {
	StarterPackCashMult = 5, -- permanent, from the Starter Pack
	VipCashMult = 1.2,
	PremiumCashMult = 1.1, -- Roblox Premium members
	DoubleCashMult = 2,
	DoubleCuttingWidth = 1.35,
	DoubleCuttingGrass = 2,
	BoostCashMult = 2,
	BoostLuckMult = 3,
}

function M.FindPassById(id: number): string?
	if id == 0 then return nil end
	for key, p in M.Passes do
		if p.id == id then return key end
	end
	return nil
end

function M.FindProductById(id: number): string?
	if id == 0 then return nil end
	for key, p in M.Products do
		if p.id == id then return key end
	end
	return nil
end

return M
