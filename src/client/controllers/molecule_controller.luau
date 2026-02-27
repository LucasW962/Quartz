local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharmSync = require(ReplicatedStorage.Packages.CharmSync)
local atoms = require(ReplicatedStorage.modules.atoms)
local client_network = require(ReplicatedStorage.network.client_network)

CharmSync.client.addSignals(atoms)

client_network.server.charm_sync.on(function(Value: unknown)
	CharmSync.client.patch((Value :: any) :: { CharmSync.SyncPayload })
end)

client_network.client.request_state:fire()

return {}
