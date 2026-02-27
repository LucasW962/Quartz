local ReplicatedStorage = game:GetService("ReplicatedStorage")

local react = require(ReplicatedStorage.Packages.React)
local shared_props = require(script.Parent.Parent.Parent.props)

type element_props = shared_props.element_props

local function element(props: element_props)
	local shop = shared_props.use_shop()

	return react.createElement("Frame", {
		Size = UDim2.fromScale(0.55, 0.62),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(25, 25, 28),
		BorderSizePixel = 0,
		Visible = shop.state.visible,
	})
end

return {
	element = element,
}
