--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage.Packages.React)
local Ripple = require(ReplicatedStorage.Packages.Ripple)
local types = require(ReplicatedStorage.types)
local shared_types = require(ReplicatedStorage.types)

type map<K = string, V = any> = shared_types.map<K, V>
type props_map = map<any, any>

type motion_value = {
	scale: number,
}

type spring_options = Ripple.SpringOptions<motion_value>
type motion_options = Ripple.MotionOptions<motion_value>
type motion = Ripple.Motion<motion_value>


export type ripple_button_style = {
	scaleDefault: number?,
	scaleEnter: number?,
	scaleDown: number?,
	scaleUp: number?,
	spring: spring_options?,
	motion: motion_options?,
}

type resolved_ripple_button_style = {
	scaleDefault: number,
	scaleEnter: number,
	scaleDown: number,
	scaleUp: number,
	spring: spring_options?,
	motion: motion_options?,
}

export type ripple_button_events = map<any, types.func<(...any), ()>>

export type ripple_button_result = {
	scale: React.Binding<number>,
	events: ripple_button_events,
	with_props: (base_props: props_map) -> props_map,
	motion: motion,
}

local DEFAULT_STYLE = {
	scaleDefault = 1,
	scaleEnter = 1.05,
	scaleDown = 0.95,
	scaleUp = 1.05,
}

local function resolve_style(custom_style: ripple_button_style?): resolved_ripple_button_style
	if nil == custom_style then
		return {
			scaleDefault = DEFAULT_STYLE.scaleDefault,
			scaleEnter = DEFAULT_STYLE.scaleEnter,
			scaleDown = DEFAULT_STYLE.scaleDown,
			scaleUp = DEFAULT_STYLE.scaleUp,
		}
	end

	return {
		scaleDefault = custom_style.scaleDefault or DEFAULT_STYLE.scaleDefault,
		scaleEnter = custom_style.scaleEnter or DEFAULT_STYLE.scaleEnter,
		scaleDown = custom_style.scaleDown or DEFAULT_STYLE.scaleDown,
		scaleUp = custom_style.scaleUp or DEFAULT_STYLE.scaleUp,
		spring = custom_style.spring,
		motion = custom_style.motion,
	}
end

local function merge_props(base_props: props_map, event_props: props_map): props_map
	local result = table.clone(base_props)

	for key, value in event_props do
		result[key] = value
	end

	return result
end

local function create_ripple_events(
	motion: motion,
	style: resolved_ripple_button_style,
	activated_callback: types.func<(), ()>
): ripple_button_events
	return {
		[React.Event.MouseEnter] = function()
			motion:spring({
				scale = style.scaleEnter,
			}, style.spring)
		end,
		[React.Event.MouseLeave] = function()
			motion:spring({
				scale = style.scaleDefault,
			}, style.spring)
		end,
		[React.Event.MouseButton1Down] = function()
			motion:spring({
				scale = style.scaleDown,
			}, style.spring)
		end,
		[React.Event.MouseButton1Up] = function()
			motion:spring({
				scale = style.scaleUp,
			}, style.spring)
		end,
		[React.Event.Activated] = function()
			if activated_callback then
				activated_callback()
			end
		end,
	}
end

local function use_ripple_button(
	activated_callback: types.func<(), ()>,
	custom_style: ripple_button_style?
): ripple_button_result
	local style = resolve_style(custom_style)
	local defaultScale = style.scaleDefault

	local scaleBinding, setScaleBinding = React.useBinding(defaultScale)
	local motion_ref = React.useRef(nil :: motion?)

	if motion_ref.current == nil then
		local created_motion = Ripple.createMotion({
			scale = defaultScale,
		}, style.motion)
		created_motion:start()
		motion_ref.current = created_motion
	end

	local motion = motion_ref.current :: motion

	React.useEffect(function()
		local disconnect = motion:onChange(function(value: motion_value)
			setScaleBinding(value.scale)
		end)

		motion:setPosition({ scale = defaultScale })
		motion:setGoal({ scale = defaultScale })

		return function()
			disconnect()
			motion:destroy()
			motion_ref.current = nil
		end
	end, {})

	local events = create_ripple_events(motion, style, activated_callback)
	local function with_props(base_props: props_map): props_map
		return merge_props(base_props, events)
	end

	return {
		scale = scaleBinding,
		events = events,
		with_props = with_props,
		motion = motion,
	}
end

local function use_ripple_button_pair(
	activated_callback: types.func<(), ()>,
	custom_style: ripple_button_style?
): (React.Binding<number>, (base_props: props_map) -> props_map, motion)
	local hook = use_ripple_button(activated_callback, custom_style)
	return hook.scale, hook.with_props, hook.motion
end

return {
	use_pair = use_ripple_button_pair,
}
