local LoaderConfig = {
	ScriptUrl = "https://raw.githubusercontent.com/itiktok2626-tech/SCRIPTS/main/src/ActionUtility.luau",
	TimeoutRetryDelay = 1.5,
	MaxRetries = 2
}

local function fetchAndRun()
	assert(type(game.HttpGet) == "function", "HttpGet אינו זמין בסביבה הנוכחית")
	assert(type(loadstring) == "function", "loadstring אינו זמין בסביבה הנוכחית")

	local rawCode = game:HttpGet(LoaderConfig.ScriptUrl)
	assert(type(rawCode) == "string" and #rawCode > 0, "התקבל קוד ריק מהשרת")

	local cleanCode = rawCode:gsub("^\239\187\191", ""):match("^%s*(.-)%s*$") or rawCode
	assert(#cleanCode > 0, "הקוד ריק לאחר ניקוי")

	local lowerStart = cleanCode:sub(1, 30):lower()
	assert(not lowerStart:find("<!doctype") and not lowerStart:find("<html"), "התקבל HTML במקום קוד Lua/Luau — בדוק את כתובת ה-Raw")

	local compiledFn, compileErr = loadstring(cleanCode)
	assert(type(compiledFn) == "function", "שגיאה בקומפילציית הסקריפט: " .. tostring(compileErr))

	return compiledFn()
end

local lastError = nil
for attempt = 1, LoaderConfig.MaxRetries + 1 do
	local ok, result = pcall(fetchAndRun)
	if ok then
		return result
	end

	lastError = result
	warn(string.format("[Loader] ניסיון %d נכשל: %s", attempt, tostring(result)))

	if attempt <= LoaderConfig.MaxRetries then
		task.wait(LoaderConfig.TimeoutRetryDelay)
	end
end

warn("[Loader] כל ניסיונות הטעינה נכשלו. שגיאה אחרונה:", tostring(lastError))
