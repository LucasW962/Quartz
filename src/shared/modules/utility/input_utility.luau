--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UserInputService = game:GetService("UserInputService")

local types = require(ReplicatedStorage.types)

export type PlatformType = "Keyboard" | "Mobile" | "Xbox" | "Playstation"
export type InputState = "Began" | "Ended" | "Changed"
export type InputBinding = Enum.KeyCode | Enum.UserInputType

type PlatformInputMap = {
	[PlatformType]: { InputBinding },
}

export type InputConfig = PlatformInputMap & {
	States: { InputState }?,
}

export type ActionCallback = (inputObject: InputObject, gameProcessed: boolean, state: InputState) -> ()
type Disconnect = types.func<(), ()>

type InputTypeDetectorModule = {
	Activated: boolean,
	initialize: types.func<(), ()>,
	GetCurrentPlatform: () -> PlatformType,
	OnPlatformChanged: (callback: (PlatformType) -> ()) -> types.func<(), ()>,
	IsPlatform: (platformType: PlatformType) -> boolean,
	IsGamepad: types.func<(), (boolean)>,
	SetPlatform: (platformType: PlatformType) -> (),
	RegisterAction: (actionName: string, config: InputConfig) -> (),
	OnAction: (actionName: string, callback: ActionCallback, Debounce: number?) -> Disconnect,
	UnregisterAction: (actionName: string) -> (),
	GetActionInputs: (actionName: string, platform: PlatformType?) -> { InputBinding }?,
}

local InputTypeDetector: InputTypeDetectorModule = {
	Activated = false,
} :: any

local currentPlatformType: PlatformType = "Keyboard"
local changeCallbacks: { (PlatformType) -> () } = {}
local registeredActions: { [string]: InputConfig } = {}
local actionCallbacks: { [string]: { ActionCallback } } = {}
local defaultStates: { InputState } = { "Began" }

local debounces: { [string]: boolean } = {}

local function getGamepadType(): "Xbox" | "Playstation"
	local buttonString = UserInputService:GetStringForKeyCode(Enum.KeyCode.ButtonA)
	return if buttonString == "ButtonA" then "Xbox" else "Playstation"
end

local function preferredInputToPlatform(preferredInput: Enum.PreferredInput): PlatformType
	if preferredInput == Enum.PreferredInput.Touch then
		return "Mobile"
	elseif preferredInput == Enum.PreferredInput.Gamepad then
		return getGamepadType()
	elseif preferredInput == Enum.PreferredInput.KeyboardAndMouse then
		return "Keyboard"
	end
	return "Keyboard"
end

local function updatePlatformType()
	local preferredInput = UserInputService.PreferredInput
	local newPlatform = preferredInputToPlatform(preferredInput)

	if newPlatform ~= currentPlatformType then
		currentPlatformType = newPlatform

		for _, callback in changeCallbacks do
			task.spawn(callback, newPlatform)
		end
	end
end

local function matchesInputConfig(inputObject: InputObject, inputs: { InputBinding }): boolean
	for _, input in inputs do
		if typeof(input) == "EnumItem" then
			if input.EnumType == Enum.UserInputType then
				if inputObject.UserInputType == (input :: Enum.UserInputType) then
					return true
				end
			elseif input.EnumType == Enum.KeyCode then
				if inputObject.KeyCode == (input :: Enum.KeyCode) then
					return true
				end
			end
		end
	end
	return false
end

local function checkActionTrigger(actionName: string, inputObject: InputObject, state: InputState): boolean
	local config = registeredActions[actionName]
	if not config then
		return false
	end

	local platformInputs = config[currentPlatformType]
	if not platformInputs then
		return false
	end

	local states = config.States or defaultStates
	local found = false
	for _, s in states do
		if s == state then
			found = true
			break
		end
	end
	if not found then
		return false
	end

	return matchesInputConfig(inputObject, platformInputs)
end

local function initialize()
	if InputTypeDetector.Activated then
		return
	end

	currentPlatformType = preferredInputToPlatform(UserInputService.PreferredInput)

	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updatePlatformType)
	InputTypeDetector.Activated = true

	UserInputService.InputBegan:Connect(function(inputObject, gameProcessed)
		for actionName, callbacks in actionCallbacks do
			if checkActionTrigger(actionName, inputObject, "Began") then
				for _, callback in callbacks do
					task.spawn(callback, inputObject, gameProcessed, "Began")
				end
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(inputObject, gameProcessed)
		for actionName, callbacks in actionCallbacks do
			if checkActionTrigger(actionName, inputObject, "Ended") then
				for _, callback in callbacks do
					task.spawn(callback, inputObject, gameProcessed, "Ended")
				end
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(inputObject, gameProcessed)
		for actionName, callbacks in actionCallbacks do
			if checkActionTrigger(actionName, inputObject, "Changed") then
				for _, callback in callbacks do
					task.spawn(callback, inputObject, gameProcessed, "Changed")
				end
			end
		end
	end)
end

local function getCurrentPlatform(): PlatformType
	return currentPlatformType
end

local function onPlatformChanged(callback: (PlatformType) -> ()): types.func<(), ()>
	table.insert(changeCallbacks, callback)

	return function()
		local index = table.find(changeCallbacks, callback)
		if index then
			table.remove(changeCallbacks, index)
		end
	end
end

local function isPlatform(platformType: PlatformType): boolean
	return currentPlatformType == platformType
end

local function isGamepad(): boolean
	return currentPlatformType == "Xbox" or currentPlatformType == "Playstation"
end

local function setPlatform(platformType: PlatformType)
	if platformType ~= currentPlatformType then
		currentPlatformType = platformType

		for _, callback in changeCallbacks do
			task.spawn(callback, platformType)
		end
	end
end

--[=[
	--- Register a named action with platform-specific input mappings
	
	@param actionName string -- Unique name for the action (e.g., "Fishing", "Attack", "Use")
	@param config InputConfig -- Input mappings for each platform
	
	Example:
	```lua
	InputTypeDetector.RegisterAction("Fishing", {
		Keyboard = { Enum.UserInputType.MouseButton1 },
		Mobile = { Enum.UserInputType.Touch },
		Xbox = { Enum.KeyCode.ButtonA },
		Playstation = { Enum.KeyCode.ButtonA },
		States = { "Began", "Ended" }, -- Optional, defaults to { "Began" }
	})
	```
]=]
local function registerAction(actionName: string, config: InputConfig)
	registeredActions[actionName] = config
	if not actionCallbacks[actionName] then
		actionCallbacks[actionName] = {}
	end
end

--[=[
	Subscribe to a specific named action
	
	@param actionName string -- Name of the registered action to listen for
	@param callback function -- Called with (InputObject, gameProcessed, state) when action input is detected
	@param Debounce number? -- Optional debounce time in seconds
	@return function -- Unsubscribe function
	
	Example:
	```lua
	local disconnect = InputTypeDetector.OnAction("Fishing", function(input, processed, state)
		if processed then return end
		if state == "Began" then
			startFishing()
		elseif state == "Ended" then
			stopFishing()
		end
	end)
	```
]=]
local function onAction(actionName: string, callback: ActionCallback, Debounce: number?): Disconnect
	if not actionCallbacks[actionName] then
		actionCallbacks[actionName] = {}
	end

	local wrappedCallback = callback

	if Debounce and Debounce > 0 then
		local debounceKey = actionName .. tostring(callback)
		wrappedCallback = function(inputObject: InputObject, gameProcessed: boolean, state: InputState)
			if debounces[debounceKey] then
				return
			end

			debounces[debounceKey] = true
			task.delay(Debounce, function()
				debounces[debounceKey] = nil
			end)

			callback(inputObject, gameProcessed, state)
		end
	end
	table.insert(actionCallbacks[actionName], wrappedCallback)
	return function()
		local callbacks = actionCallbacks[actionName]
		if callbacks then
			local index = table.find(callbacks, wrappedCallback)
			if index then
				table.remove(callbacks, index)
			end
		end
	end
end

local function unregisterAction(actionName: string)
	registeredActions[actionName] = nil
	actionCallbacks[actionName] = nil
end

local function getActionInputs(actionName: string, platform: PlatformType?): { InputBinding }?
	local config = registeredActions[actionName]
	if not config then
		return nil
	end

	return config[platform or currentPlatformType]
end

return {
	initialize = initialize,
	getCurrentPlatform = getCurrentPlatform,
	onPlatformChanged = onPlatformChanged,
	isPlatform = isPlatform,
	isGamepad = isGamepad,
	setPlatform = setPlatform,
	registerAction = registerAction,
	onAction = onAction,
	unregisterAction = unregisterAction,
	getActionInputs = getActionInputs,
}
