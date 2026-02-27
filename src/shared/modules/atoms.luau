local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charm = require(ReplicatedStorage.Packages.Charm)
local player_data = require(ReplicatedStorage.modules.data.player_data)
local types = require(ReplicatedStorage.types)

type currencies = types.IndexByPath<typeof(player_data), "currencies">
type mock_value = types.IndexByPath<typeof(player_data), "mock_value">
type settings = types.IndexByPath<typeof(player_data), "settings">

type ordered_keys = "currencies" | "mock_value" | "settings"
type atom_table = types.constructTableLiteralFromKeysAndTuple<
	ordered_keys,
	(Charm.Atom<currencies>, Charm.Atom<mock_value>, Charm.Atom<settings>)
>

local atoms: atom_table = {}

for key, value in player_data do
	atoms[key] = Charm.atom(value)
end

return atoms
