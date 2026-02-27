local ReplicatedStorage = game:GetService("ReplicatedStorage")

local use_button_hook = require("../hooks/use_button_hook")
local types = require("../types")
local React = require(ReplicatedStorage.Packages.React)

type element<T = "TextButton"> = types.CreateElement<T>
type ripple_button_style = use_button_hook.ripple_button_style


local e = React.createElement :: element


type shared_props = {
    on_activated: (() -> ())?,
    button_style: ripple_button_style?,
    button_type: "Image" | "Text"?,
}


local function button<T>(props: shared_props & types.MembersForClass<T>)
    local scale, with_props = use_button_hook.use_pair(props.on_activated or function() end, props.button_style)
    local sanitized_props = table.clone(props)
    sanitized_props.on_activated = nil
    sanitized_props.button_style = nil
    sanitized_props.button_type = nil

    if props.button_type == "Image" then

        local final_props = with_props(sanitized_props)
        return e<<"ImageButton">>(
            "ImageButton",
            final_props,
            e<<"UIScale">>("UIScale", {
                Scale = scale,
            })
        )
    else
        local final_props = with_props(sanitized_props)
        return e(
            "TextButton",
            final_props,
            e<<"UIScale">>("UIScale", {
                Scale = scale,
            })
        )
    end
end


return button
