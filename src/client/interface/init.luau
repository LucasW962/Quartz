local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local react = require(ReplicatedStorage.Packages.React)
local react_roblox = require(ReplicatedStorage.Packages.ReactRoblox)
local shared_props = require(script.props)
local app = script.app

--[[frames are likely to be the highest order made in an element, components would be anythings]]
type react_element = react.ReactElement<any, any>
type element_props = shared_props.element_props
type main_props = shared_props.main_props
type hud_state = shared_props.hud_state
type hud_context_value = shared_props.hud_context_value
type shop_state = shared_props.shop_state
type shop_context_value = shared_props.shop_context_value
type shop_actions_context_value = shared_props.shop_actions_context_value
type app_name = "hud" | "shop"
type element_component = react.ComponentType<element_props>
type element_module = {
	default: element_component?,
	element: element_component?,
}
type app_root_props = {
	main: main_props,
}

type AppChildren = { [string]: react_element }
type RootType = react_roblox.RootType

local function resolve_element(module_value: unknown): element_component?
	if type(module_value) == "function" then
		return module_value :: element_component
	end

	if type(module_value) == "table" then
		local module_table = module_value :: element_module
		if type(module_table.default) == "function" then -- default cause im use to typescript, want support for that
			return module_table.default :: element_component
		end

		if type(module_table.element) == "function" then
			return module_table.element :: element_component
		end
	end

	return nil
end

local function collect_app_elements(app_folder: Instance?, current_app_name: app_name, main: main_props): AppChildren
	local children: AppChildren = {}

	if app_folder == nil then
		warn(`APP FOLDER {current_app_name} WAS NOT FOUND`)
		return children
	end

	for _, descendant in app_folder:QueryDescendants(">ModuleScript") do
		local ok, loaded = pcall(require, descendant)
		if not ok then
			warn(`WAS NOT ABLE TO REQUIRE {descendant:GetFullName()}`)
			continue
		end

		local element = resolve_element(loaded)
		if nil == element then
			warn(`DID NOT EXTRACT A COMPONENT FROM {descendant:GetFullName()}`)
			continue
		end

		children[descendant:GetFullName()] = react.createElement(
			element :: any,
			{
				module_name = descendant:GetFullName(),
				app_name = current_app_name,
				main = main,
			} :: element_props
		) :: any
	end

	return children
end

local function app_root(props: app_root_props): react_element
	local hud, set_hud_internal = react.useState({
		visible = true,
	} :: hud_state)

	local set_hud = react.useCallback(function(next_state: hud_state)
		set_hud_internal(next_state)
	end, {})

	local shop, set_shop_internal = react.useState({
		visible = false,
	} :: shop_state)

	local set_shop = react.useCallback(function(next_state: shop_state)
		set_shop_internal(next_state)
	end, {})
	local toggle_shop_visible = react.useCallback(function()
		set_shop_internal(function(previous_state: shop_state): shop_state
			return {
				visible = not previous_state.visible,
			}
		end)
	end, {})

	local hud_value = react.useMemo(function(): hud_context_value
		return {
			state = hud,
			set_state = set_hud,
		}
	end, { hud, set_hud })

	local shop_value = react.useMemo(function(): shop_context_value
		return {
			state = shop,
			set_state = set_shop,
		}
	end, { shop, set_shop })

	local shop_actions_value = react.useMemo(function(): shop_actions_context_value
		return {
			set_state = set_shop,
			toggle_visible = toggle_shop_visible,
		}
	end, { set_shop, toggle_shop_visible })

	local hud_app = app:FindFirstChild("hud")
	local shop_app = app:FindFirstChild("shop")
	local hud_children = react.useMemo(function()
		return collect_app_elements(hud_app, "hud", props.main)
	end, { hud_app, props.main })
	local shop_children = react.useMemo(function()
		return collect_app_elements(shop_app, "shop", props.main)
	end, { shop_app, props.main })

	return react.createElement(
		shared_props.shop_actions_context.Provider,
		{
			value = shop_actions_value,
		},
		react.createElement(shared_props.hud_context.Provider, {
			value = hud_value,
		}, react.createElement(react.Fragment, nil, hud_children :: any)),
		react.createElement(shared_props.shop_context.Provider, {
			value = shop_value,
		}, react.createElement(react.Fragment, nil, shop_children :: any))
	) :: any
end

local function mount_app()
	local player = Players.LocalPlayer
	local player_gui = player:WaitForChild("PlayerGui")

	local screen_gui = Instance.new("ScreenGui")
	screen_gui.Name = "InterfaceApp"
	screen_gui.ResetOnSpawn = false
	screen_gui.IgnoreGuiInset = true
	screen_gui.Parent = player_gui
	local main: main_props = {
		player = player,
		player_gui = player_gui :: PlayerGui,
	}

	local root: RootType = react_roblox.createRoot(screen_gui)
	root:render(react.createElement(
		app_root :: any,
		{
			main = main,
		} :: any
	) :: any)

	return root
end

return {
	init = mount_app,
}
