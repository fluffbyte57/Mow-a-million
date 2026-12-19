--!strict
-- MOW A MILLION :: Areas (fields)
-- center/size describe the mowable lawn rectangle on the XZ plane.
-- Grass is a grid of cells of `cellSize` studs. Cell index = row * cols + col (0-based).
-- value  : base cash per cell
-- regen  : seconds until a cut cell grows back
-- price  : cost to unlock (0 = free)

export type Area = {
	id: number,
	name: string,
	price: number,
	value: number,
	regen: number,
	center: Vector3,
	size: Vector2,
	cellSize: number,
	grassA: Color3,
	grassB: Color3,
	cutA: Color3,
	cutB: Color3,
	grassHeight: number,
	description: string,
	rebirths: number,
}

local GROUND_Y = 0.5 -- top of the ground surface

local Areas: { Area } = {
	{
		id = 1, name = "Starter Backyard", price = 0, value = 1, regen = 14,
		center = Vector3.new(0, GROUND_Y, 0), size = Vector2.new(84, 84), cellSize = 4,
		grassA = Color3.fromRGB(96, 196, 74), grassB = Color3.fromRGB(84, 180, 66),
		cutA = Color3.fromRGB(150, 222, 104), cutB = Color3.fromRGB(128, 208, 90),
		grassHeight = 1.2, description = "A cozy backyard. Every legend starts here.", rebirths = 0,
	},
	{
		id = 2, name = "Sunny Neighborhood", price = 2000, value = 6, regen = 16,
		center = Vector3.new(0, GROUND_Y, -140), size = Vector2.new(104, 104), cellSize = 4,
		grassA = Color3.fromRGB(70, 190, 90), grassB = Color3.fromRGB(60, 172, 80),
		cutA = Color3.fromRGB(140, 226, 140), cutB = Color3.fromRGB(118, 210, 120),
		grassHeight = 1.3, description = "White fences and big front lawns.", rebirths = 0,
	},
	{
		id = 3, name = "Countryside Fields", price = 50000, value = 40, regen = 18,
		center = Vector3.new(0, GROUND_Y, -300), size = Vector2.new(130, 130), cellSize = 5,
		grassA = Color3.fromRGB(150, 190, 60), grassB = Color3.fromRGB(134, 176, 52),
		cutA = Color3.fromRGB(205, 220, 120), cutB = Color3.fromRGB(190, 208, 104),
		grassHeight = 1.5, description = "Golden meadows as far as the eye can see.", rebirths = 0,
	},
	{
		id = 4, name = "Tropical Island", price = 1500000, value = 250, regen = 18,
		center = Vector3.new(0, GROUND_Y, -480), size = Vector2.new(130, 130), cellSize = 5,
		grassA = Color3.fromRGB(40, 200, 130), grassB = Color3.fromRGB(32, 182, 116),
		cutA = Color3.fromRGB(120, 235, 180), cutB = Color3.fromRGB(100, 220, 165),
		grassHeight = 1.6, description = "Lush island grass between the palm trees.", rebirths = 0,
	},
	{
		id = 5, name = "Futuristic Garden", price = 40000000, value = 1500, regen = 20,
		center = Vector3.new(0, GROUND_Y, -660), size = Vector2.new(130, 130), cellSize = 5,
		grassA = Color3.fromRGB(60, 220, 210), grassB = Color3.fromRGB(110, 120, 255),
		cutA = Color3.fromRGB(170, 255, 245), cutB = Color3.fromRGB(190, 195, 255),
		grassHeight = 1.7, description = "Glowing grass from the year 3000.", rebirths = 0,
	},
}

return Areas
