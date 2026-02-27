local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local input_utility = require(ReplicatedStorage.modules.utility.input_utility)
local loading_util = require(ReplicatedStorage.modules.utility.loading_utility)
local types = require(ReplicatedStorage.types)
local module = {}
local dynamic_require: (ModuleScript) -> loaded_interface = require

input_utility.initialize()

input_utility.registerAction("some_thing", {
	Keyboard = { Enum.UserInputType.MouseButton1 },
	Mobile = { Enum.UserInputType.Touch },
	Xbox = { Enum.KeyCode.ButtonA },
	Playstation = { Enum.KeyCode.ButtonA },
})

input_utility.onAction(
	"some_thing",
	function(inputObject: InputObject, gameProcessed: boolean, state: "Began" | "Changed" | "Ended")
		if gameProcessed then
			return
		end
		print("yes")
	end
)

local Player = Players.LocalPlayer :: Player

type loaded_interface = types.map<string, {
	init: types.func<(), ()>?,
	character_added: (char: Model) -> ()?,
}>

module.loaded_modules = {} :: loaded_interface
--[[Will include nested directories]]
type valid_directories = {
	controllers: true,
	interface: true,
}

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
		assert(
			directory:IsDescendantOf(script),
			`Loading on client is for direct descendant of client, rest should act as dependnecies`
		)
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

register_directiory("controllers", false)
register_directiory("interface", false)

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

Player.CharacterAdded:Connect(character_added)
