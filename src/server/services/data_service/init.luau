local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharmSync = require(ReplicatedStorage.Packages.CharmSync)
local Lyra = require(ReplicatedStorage.Packages.Lyra)
local atoms = require(ReplicatedStorage.modules.atoms)

local schema = require(script.schema)
local template = require(ReplicatedStorage.modules.data.player_data)
local server_network = require(ReplicatedStorage.network.server_network)
local types = require(ReplicatedStorage.types)

type player_data = typeof(template)

local store = Lyra.createPlayerStore({
	name = "yodas_balls",
	template = template,
	schema = schema,
})

local has_initialized: { [Player]: boolean } = {}

CharmSync.config.interval = 0
CharmSync.config.preserveHistory = false
CharmSync.config.fixArrays = false

local syncer = {}

function syncer.connect(callback: (player: Player, payloads: { CharmSync.SyncPayload }) -> ())
	CharmSync.server.connect(callback)
end

local function clone_value<K, V>(value: types.map<K, V>): types.map<K, V>
	if type(value) ~= "table" then
		return value
	end

	local copy = {}
	for key, nested in value do
		copy[key] = clone_value(nested)
	end

	return copy
end

local function apply_data_to_atoms(player: Player, data: player_data)
	has_initialized[player] = true

	for key, value in data do
		local atom = atoms[key]
		if atom ~= nil then
			atom(clone_value(value))
		end
	end
end

local function sync_from_store(player: Player)
	local data = store:getAsync(player) :: player_data
	apply_data_to_atoms(player, data)
end

function syncer.hydrate(player: Player)
	CharmSync.server.addSignalsToClient(player, atoms)
	CharmSync.server.flush()
end

syncer.connect(function(player: Player, payloads: { CharmSync.SyncPayload })
	server_network.server.charm_sync.fire(player, payloads)
end)

local function get_data(player: Player): player_data
	return store:getAsync(player) :: player_data
end

local function write_and_sync(player: Player, transform: (data: player_data) -> boolean): boolean
	local ok, updated = pcall(function()
		return store:updateAsync(player, function(data: any)
			return transform(data)
		end)
	end)

	if not ok then
		warn(`Failed to update data for {player.Name}: {updated}`)
		return false
	end

	if updated then
		sync_from_store(player)
	end

	return updated == true
end

local function player_added(player: Player)
	store
		:load(player)
		:timeout(12, "Data load timeout")
		:andThen(function()
			task.delay(1, function()
				write_and_sync(player, function(data)
					data.currencies.coins += 5
					return true
				end)
			end)
			sync_from_store(player)
			syncer.hydrate(player)
		end)
		:catch(function(err: any)
			warn(`Error loading data for {player.Name}: {tostring(err)}`)
			if player.Parent ~= nil then
				player:Kick("Data load timed out, please rejoin.")
			end
		end)
end

local function player_removing(player: Player)
	has_initialized[player] = nil
	CharmSync.server.removeClient(player)

	pcall(function()
		store:unloadAsync(player)
	end)
end

local function init()
	server_network.client.request_state.on(function(player: Player, _value: unknown)
		if has_initialized[player] then
			syncer.hydrate(player)
			return
		end

		CharmSync.server.addSignalsToClient(player, atoms)
	end)
end

return {
	store = store,
	get_data = get_data,
	write_and_sync = write_and_sync,
	player_added = player_added,
	player_removing = player_removing,
	init = init,
}
