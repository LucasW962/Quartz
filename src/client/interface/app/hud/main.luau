local ReplicatedStorage = game:GetService("ReplicatedStorage")

local react = require(ReplicatedStorage.Packages.React)
local shared_props = require(script.Parent.Parent.Parent.props)
local button = require(script.Parent.Parent.Parent.components.button)

type element_props = shared_props.element_props

local function element(props: element_props)
	local hud = shared_props.use_hud()
	local shop_actions = shared_props.use_shop_actions()

	return react.createElement("Frame", {
		Size = UDim2.fromScale(0.28, 0.22),
		Position = UDim2.fromScale(0.03, 0.72),
		BackgroundColor3 = Color3.fromRGB(32, 32, 40),
		BorderSizePixel = 0,
		Visible = hud.state.visible,
	}, {
		OpenShopButton = button << "TextButton" >> {
			Text = "Open Shop",
			Size = UDim2.fromOffset(120, 44),
			Position = UDim2.fromScale(1, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(70, 120, 255),
			TextColor3 = Color3.fromRGB(255, 255, 255),
			on_activated = function()
				shop_actions.toggle_visible()
			end,
		},
	})
end

return {
	element = element,
}
