local function check_non_negative_number(value: any, label: string)
	assert(type(value) == "number", `{label} must be a number`)
	assert(value >= 0, `{label} must be >= 0`)
end

local function check_data(data: any)
	assert(type(data) == "table", "data must be a table")

	check_non_negative_number(data.mock_value, "mock_value")

	assert(type(data.currencies) == "table", "currencies must be a table")
	check_non_negative_number(data.currencies.coins, "currencies.coins")
	check_non_negative_number(data.currencies.gems, "currencies.gems")

	assert(type(data.settings) == "table", "settings must be a table")
	check_non_negative_number(data.settings.volume, "settings.volume")
end

return function(data: any): (boolean, string?)
	local ok, err = pcall(function()
		check_data(data)
	end)

	if ok then
		return true
	end

	return false, tostring(err)
end
