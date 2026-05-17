--!strict

export type TowerKind = "Base" | "Defense" | "Generator" | "Attack" | "Normal"

local TowerTypes = {
	Normal = "Normal",
	Base = "Base",
	Defense = "Defense",
	Generator = "Generator",
	Attack = "Attack",
}

local function statsFor(kind: TowerKind, level: number)
	local genBonus = level * 0.15
	local maxBonus = level * 20

	if kind == TowerTypes.Defense then
		return {
			MaxTroops = 100 + maxBonus + 40,
			GenerationRate = 0,
			TransferMultiplier = 1,
			DefenseRating = 1 + level * 0.5,
		}
	elseif kind == TowerTypes.Generator then
		return {
			MaxTroops = 100 + maxBonus,
			GenerationRate = 1 + genBonus,
			TransferMultiplier = 1,
			DefenseRating = 0,
		}
	elseif kind == TowerTypes.Attack then
		return {
			MaxTroops = 80 + maxBonus,
			GenerationRate = 0,
			TransferMultiplier = 1.25 + level * 0.1,
			DefenseRating = 0,
		}
	elseif kind == TowerTypes.Base then
		return {
			MaxTroops = 250,
			GenerationRate = 1,
			TransferMultiplier = 1,
			DefenseRating = 0,
		}
	end

	return {
		MaxTroops = 100,
		GenerationRate = 0,
		TransferMultiplier = 1,
		DefenseRating = 0,
	}
end

return {
	Kinds = TowerTypes,
	statsFor = statsFor,
}
