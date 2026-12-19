--!strict
-- MOW A MILLION :: Mower tiers
-- Add a new tier by appending a table. Order = progression order.
-- radius   : cutting radius in studs (before upgrades)
-- speed    : walk speed while mowing
-- mult     : cash multiplier per grass cell
-- style    : "push" | "riding" | "future" (controls the generated model)
-- scale    : overall model size
-- rebirths : rebirths required to buy (0 = none)

export type Mower = {
	id: number,
	name: string,
	price: number,
	radius: number,
	speed: number,
	mult: number,
	style: string,
	scale: number,
	color: Color3,
	accent: Color3,
	rebirths: number,
	description: string,
}

local Mowers: { Mower } = {
	{ id = 1, name = "Basic Push Mower", price = 0, radius = 3, speed = 14, mult = 1, style = "push", scale = 1, color = Color3.fromRGB(220, 60, 60), accent = Color3.fromRGB(60, 60, 60), rebirths = 0, description = "Old, squeaky, and yours." },
	{ id = 2, name = "Improved Push Mower", price = 100, radius = 3.5, speed = 15, mult = 1.4, style = "push", scale = 1.1, color = Color3.fromRGB(255, 140, 40), accent = Color3.fromRGB(50, 50, 50), rebirths = 0, description = "Sharper blades, smoother wheels." },
	{ id = 3, name = "Electric Mower", price = 700, radius = 4, speed = 16, mult = 2, style = "push", scale = 1.2, color = Color3.fromRGB(60, 170, 255), accent = Color3.fromRGB(240, 240, 240), rebirths = 0, description = "Quiet and zippy." },
	{ id = 4, name = "Gas-Powered Mower", price = 4000, radius = 4.6, speed = 17, mult = 3, style = "push", scale = 1.35, color = Color3.fromRGB(40, 160, 70), accent = Color3.fromRGB(255, 210, 60), rebirths = 0, description = "VROOM. Real mowing power." },
	{ id = 5, name = "Riding Mower", price = 25000, radius = 5.3, speed = 18, mult = 4.5, style = "riding", scale = 1.2, color = Color3.fromRGB(255, 205, 50), accent = Color3.fromRGB(40, 120, 50), rebirths = 0, description = "Why walk when you can ride?" },
	{ id = 6, name = "Professional Mower", price = 150000, radius = 6, speed = 19.5, mult = 6.5, style = "riding", scale = 1.35, color = Color3.fromRGB(230, 70, 160), accent = Color3.fromRGB(255, 255, 255), rebirths = 0, description = "Built for the pros." },
	{ id = 7, name = "Industrial Mower", price = 1000000, radius = 6.8, speed = 21, mult = 9, style = "riding", scale = 1.5, color = Color3.fromRGB(250, 160, 20), accent = Color3.fromRGB(30, 30, 30), rebirths = 0, description = "Mows parking lots for fun." },
	{ id = 8, name = "Heavy-Duty Mower", price = 6000000, radius = 7.6, speed = 22.5, mult = 13, style = "riding", scale = 1.7, color = Color3.fromRGB(120, 80, 220), accent = Color3.fromRGB(255, 200, 40), rebirths = 0, description = "Twin engines. Zero mercy." },
	{ id = 9, name = "Super Mower", price = 35000000, radius = 8.5, speed = 24, mult = 18, style = "future", scale = 1.6, color = Color3.fromRGB(240, 50, 50), accent = Color3.fromRGB(255, 230, 80), rebirths = 0, description = "It has a cape. Probably." },
	{ id = 10, name = "Futuristic Mower", price = 200000000, radius = 9.5, speed = 26, mult = 25, style = "future", scale = 1.8, color = Color3.fromRGB(235, 240, 255), accent = Color3.fromRGB(0, 220, 255), rebirths = 0, description = "Hovers. Hums. Harvests." },
	{ id = 11, name = "Ultimate Mega Mower", price = 1200000000, radius = 10.5, speed = 28, mult = 35, style = "future", scale = 2.1, color = Color3.fromRGB(30, 30, 40), accent = Color3.fromRGB(255, 60, 220), rebirths = 0, description = "The lawn fears it." },
	{ id = 12, name = "Cosmic Mower", price = 3000000000, radius = 12, speed = 30, mult = 50, style = "future", scale = 2.4, color = Color3.fromRGB(40, 20, 90), accent = Color3.fromRGB(140, 255, 200), rebirths = 1, description = "Rebirth exclusive. Mows across galaxies." },
}

return Mowers
