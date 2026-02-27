local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)

export type main_props = {
	player: Player,
	player_gui: PlayerGui,
}

export type element_props = {
	module_name: string,
	app_name: "hud" | "shop",
	main: main_props,
}

export type hud_state = {
	visible: boolean,
}

export type hud_context_value = {
	state: hud_state,
	set_state: (next_state: hud_state) -> (),
}

export type shop_state = {
	visible: boolean,
}

export type shop_context_value = {
	state: shop_state,
	set_state: (next_state: shop_state) -> (),
}

export type shop_actions_context_value = {
	set_state: (next_state: shop_state) -> (),
	toggle_visible: () -> (),
}

local function filler_function<T>(_: T): ()
	return
end


--[[for context, the point of the fillers are because context requires a full default of what this context will look like
	doing this will not only fix strict typing issues, but outside providers, calling it without this filler will crash
]]
local hud_context: React.Context<hud_context_value> = React.createContext({
	state = {
		visible = true,
	},
	set_state = filler_function<<hud_state>>,
} :: hud_context_value)

local function use_hud(): hud_context_value
	return React.useContext(hud_context) :: hud_context_value
end

local shop_context: React.Context<shop_context_value> = React.createContext({
	state = {
		visible = false,
	},
	set_state = filler_function<<shop_state>>,
} :: shop_context_value)

local function use_shop(): shop_context_value
	return React.useContext(shop_context) :: shop_context_value
end

local shop_actions_context: React.Context<shop_actions_context_value> = React.createContext({
	set_state = filler_function<<shop_state>>,
	toggle_visible = filler_function<<>>,
} :: shop_actions_context_value)

local function use_shop_actions(): shop_actions_context_value
	return React.useContext(shop_actions_context) :: shop_actions_context_value
end

return {
	hud_context = hud_context,
	use_hud = use_hud,
	shop_context = shop_context,
	use_shop = use_shop,
	shop_actions_context = shop_actions_context,
	use_shop_actions = use_shop_actions,
}
