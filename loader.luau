-- ==========================================
-- LOADER - חיבור והרצה מרכזית של כל הקבצים
-- ==========================================
local LoaderConfig = {
	BaseRawUrl = "https://raw.githubusercontent.com/thepro2324/script/main/",
	Scripts = {
		"src/ActionUtility.luau"
		-- אפשר להוסיף כאן קבצים נוספים לפי סדר ההרצה, למשל:
		-- "src/ExtraModule.luau",
	},
	TimeoutRetryDelay = 1.5,
	MaxRetries = 2
}

local function httpGetSafe(url)
	if typeof(game.HttpGet) == "function" then
		return game:HttpGet(url)
	elseif type(game.HttpGet) == "function" then
		return game:HttpGet(url)
	end

	local reqFn = (syn and syn.request) or (http and http.request) or request or (fluxus and fluxus.request)
	assert(type(reqFn) == "function", "אין פונקציית בקשת רשת (HttpGet / request) זמינה באקסקיוטר")

	local response = reqFn({
		Url = url,
		Method = "GET"
	})
	assert(type(response) == "table" and type(response.Body) == "string", "תגובת רשת לא תקינה")
	return response.Body
end

local function fetchAndRunOne(relativePath)
	assert(type(loadstring) == "function", "loadstring אינו זמין באקסקיוטר")

	local fullUrl = LoaderConfig.BaseRawUrl .. relativePath:gsub("^/", "")
	local rawCode = httpGetSafe(fullUrl)
	assert(type(rawCode) == "string" and #rawCode > 0, "התקבל קוד ריק עבור: " .. relativePath)

	local cleanCode = rawCode:gsub("^\239\187\191", ""):match("^%s*(.-)%s*$") or rawCode
	assert(#cleanCode > 0, "הקוד ריק לאחר ניקוי עבור: " .. relativePath)

	local prefix = cleanCode:sub(1, 32):lower()
	assert(not prefix:find("<!doctype") and not prefix:find("<html"), "התקבל HTML במקום קוד Lua עבור: " .. relativePath)

	local fn, compileErr = loadstring(cleanCode)
	assert(type(fn) == "function", string.format("שגיאת קומפילציה ב-%s: %s", relativePath, tostring(compileErr)))

	return fn()
end

local function runScriptWithRetries(relativePath)
	local lastErr = nil

	for attempt = 1, LoaderConfig.MaxRetries + 1 do
		local ok, res = pcall(function()
			return fetchAndRunOne(relativePath)
		end)

		if ok then
			return true, res
		end

		lastErr = res
		warn(string.format("[Loader] %s | ניסיון %d נכשל: %s", relativePath, attempt, tostring(res)))

		if attempt <= LoaderConfig.MaxRetries then
			task.wait(LoaderConfig.TimeoutRetryDelay)
		end
	end

	return false, lastErr
end

local allOk = true
for _, scriptPath in ipairs(LoaderConfig.Scripts) do
	local ok = runScriptWithRetries(scriptPath)
	if not ok then
		allOk = false
	end
end

if allOk then
	print("[Loader] כל הסקריפטים נטענו והופעלו בהצלחה!")
else
	warn("[Loader] חלק מהסקריפטים לא נטענו — בדוק שהנתיבים ב-LoaderConfig.Scripts קיימים בריפוזיטורי.")
end
