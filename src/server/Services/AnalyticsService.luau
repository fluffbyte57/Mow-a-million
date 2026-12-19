-- MOW A MILLION :: thin AnalyticsService wrapper (never errors gameplay)
local AnalyticsService = game:GetService("AnalyticsService")

local A = {}
local G

function A.Init(g)
	G = g
end

function A.Economy(player: Player, flow: string, amount: number, transactionType: string, sku: string)
	pcall(function()
		local data = G.Data.Get(player)
		AnalyticsService:LogEconomyEvent(
			player,
			flow == "Source" and Enum.AnalyticsEconomyFlowType.Source or Enum.AnalyticsEconomyFlowType.Sink,
			"Cash",
			math.floor(amount),
			math.floor(data and data.cash or 0),
			transactionType,
			sku
		)
	end)
end

function A.Progression(player: Player, name: string, value: number)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value)
	end)
end

function A.Purchase(player: Player, sku: string, robux: number)
	pcall(function()
		AnalyticsService:LogCustomEvent(player, "Purchase_" .. sku, robux or 0)
	end)
end

function A.Start() end

return A
