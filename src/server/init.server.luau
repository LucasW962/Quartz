local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local loading_util = require(ReplicatedStorage.modules.utility.loading_utility)
local types = require(ReplicatedStorage.types)
local module = {}
local dynamic_require: (ModuleScript) -> loaded_interface = require

type loaded_interface = types.map<string, {
	init: types.func<(), ()>,
	character_added: (char: Model) -> ()?,
	player_added: (player: Player) -> ()?,
	player_removing: (player: Player) -> ()?,
}>

module.loaded_modules = {} :: loaded_interface

--[[Will include nested directories]]
type valid_directories = {
	services: true,
}

local character_connections: { [Player]: RBXScriptConnection } = {}

local function register_directiory(directory: keyof<valid_directories> | Instance, recursive: boolean)
	local selector = recursive and "ModuleScript" or ">ModuleScript"

	if typeof(directory) == "string" then
		local valid_entries = loading_util.recursive_loadable_names(script)

		assert(
			loading_util.ensure_exists(script, directory),
			`Directory {directory}, is not valid, the valid ones are: {valid_entries}`
		)

		local direct = script:FindFirstChild(directory)
		if direct and direct:IsA("ModuleScript") then
			directory = direct
		else
			directory = script:FindFirstChild(directory, true) :: Instance
		end
	else
		assert(directory:IsDescendantOf(script), `Load directly from children of server`)
	end

	local target = directory :: Instance

	if target:IsA("ModuleScript") then
		module.loaded_modules[target.Name] = dynamic_require(target)
		return
	end

	for _, child: ModuleScript in target:QueryDescendants(selector) do
		module.loaded_modules[child.Name] = dynamic_require(child)
	end
end

register_directiory("services", false)

local function init_modules()
	for _, entries in module.loaded_modules do
		if type(entries) ~= "table" then
			continue
		end
		if entries and entries.init and type(entries.init) == "function" then
			entries.init()
		end
	end
end

init_modules()

local function character_added(char: Model)
	for _, entries in module.loaded_modules do
		if type(entries) ~= "table" then
			continue
		end
		if entries and entries.character_added and type(entries.character_added) == "function" then
			entries.character_added(char)
		end
	end
end

local function player_added(player: Player)
	character_connections[player] = player.CharacterAdded:Connect(character_added)
	for _, entries in module.loaded_modules do
		if type(entries) ~= "table" then
			continue
		end
		if entries and entries.player_added and type(entries.player_added) == "function" then
			entries.player_added(player)
		end
	end
end

local function player_removing(player: Player)
	if character_connections[player] then
		character_connections[player]:Disconnect()
	end
	for _, entires in module.loaded_modules do
		if type(entires) ~= "table" then
			continue
		end
		if entires and entires.player_removing and type(entires.player_removing) == "function" then
			entires.player_removing(player)
		end
	end
end

Players.PlayerAdded:Connect(player_added)

Players.PlayerRemoving:Connect(player_removing)

for _, player in Players:GetPlayers() do
	task.spawn(player_added, player) -- some stuff may not be yield safe in future cases, like data.service
end
