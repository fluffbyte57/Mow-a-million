--!strict
-- Grass grid math shared by client (rendering/detection) and server (validation).
local Areas = require(script.Parent.Parent.Config.Areas)

local Grid = {}

export type Info = { cols: number, rows: number, minX: number, minZ: number, cell: number, count: number, y: number }

local cache: { [number]: Info } = {}

function Grid.Info(areaId: number): Info
	local info = cache[areaId]
	if info then return info end
	local a = Areas[areaId]
	local cols = math.floor(a.size.X / a.cellSize)
	local rows = math.floor(a.size.Y / a.cellSize)
	info = {
		cols = cols,
		rows = rows,
		minX = a.center.X - cols * a.cellSize / 2,
		minZ = a.center.Z - rows * a.cellSize / 2,
		cell = a.cellSize,
		count = cols * rows,
		y = a.center.Y,
	}
	cache[areaId] = info
	return info
end

function Grid.CellCenter(areaId: number, index: number): (number, number)
	local g = Grid.Info(areaId)
	local row = index // g.cols
	local col = index % g.cols
	return g.minX + (col + 0.5) * g.cell, g.minZ + (row + 0.5) * g.cell
end

-- Which area (if any) contains this XZ point, with an optional margin.
function Grid.AreaAt(x: number, z: number, margin: number?): number?
	local m = margin or 0
	for id in Areas do
		local g = Grid.Info(id)
		if x >= g.minX - m and x <= g.minX + g.cols * g.cell + m and z >= g.minZ - m and z <= g.minZ + g.rows * g.cell + m then
			return id
		end
	end
	return nil
end

-- Calls fn(index) for every cell whose center is within radius of (x, z).
function Grid.ForEachInRadius(areaId: number, x: number, z: number, radius: number, fn: (number) -> ())
	local g = Grid.Info(areaId)
	local c0 = math.max(0, math.floor((x - radius - g.minX) / g.cell))
	local c1 = math.min(g.cols - 1, math.floor((x + radius - g.minX) / g.cell))
	local r0 = math.max(0, math.floor((z - radius - g.minZ) / g.cell))
	local r1 = math.min(g.rows - 1, math.floor((z + radius - g.minZ) / g.cell))
	local r2 = radius * radius
	for row = r0, r1 do
		local cz = g.minZ + (row + 0.5) * g.cell - z
		for col = c0, c1 do
			local cx = g.minX + (col + 0.5) * g.cell - x
			if cx * cx + cz * cz <= r2 then
				fn(row * g.cols + col)
			end
		end
	end
end

return Grid
