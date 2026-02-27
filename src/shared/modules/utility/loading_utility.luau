--[=[
    --- Helper as both server and client will use to ensure recursive directory is folder

    @param from -- Basescript loading from
    @param str -- name of directory to load

    @return success
]=]
local function ensure_exists(from: BaseScript, str: string): boolean
	if not from then
		return false
	end
	if not str then
		return false
	end

	if typeof(str) ~= "string" then
		debug.traceback(`INTERNAL: LOADING FAILED AS {str} WAS EXPECTED TO BE STRING, GOT {typeof(str)}`)
		return false
	end

	if typeof(from) ~= "Instance" and not from:IsA("BaseScript") then
		debug.traceback(`INTERNAL: LOADING FAILED AS {from} WAS EXPECTED TO BE BASESCRIPT, GOT {typeof(from)}`)
		return false
	end

	local direct_child = from:FindFirstChild(str)
	if direct_child and direct_child:IsA("ModuleScript") then
		return true
	end

	local child = from:FindFirstChild(str, true)

	if not child then
		debug.traceback(`INTERNAL: LOADING FAILED AS DIRECTORY {str} NOT FOUND`)
		return false
	end

	if child:IsA("ModuleScript") then
		debug.traceback(`INTERNAL: LOADING FAILED AS MODULE {str} MUST BE A DIRECT CHILD OF BASESCRIPT`)
		return false
	end

	if not child:IsA("Folder") then
		debug.traceback(`INTERNAL: LOADING FAILED AS CHILD IS NOT A FOLDER, GOT {typeof(child)}`)
		return false
	end

	return true
end

--[=[
    --- list of loadable names

    @param from -- Script to check loadable from

    @return a string listing loadables as Name: (ClassName)
]=]
local function recursive_loadable_names(from: BaseScript): string
	local entries_map = {}

	for _, child in from:QueryDescendants(">ModuleScript") do
		entries_map[`{child.Name}: ({child.ClassName})`] = true
	end

	for _, descendant in from:QueryDescendants("Folder") do
		entries_map[`{descendant.Name}: ({descendant.ClassName})`] = true
	end

	local entries = {}
	for entry in entries_map do
		table.insert(entries, entry)
	end

	table.sort(entries)
	return table.concat(entries, ", ")
end

return {
	ensure_exists = ensure_exists,
	recursive_loadable_names = recursive_loadable_names,
}
