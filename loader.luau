local LoaderConfig = {
	BaseRawUrl = "https://raw.githubusercontent.com/thepro2324/script/main/",
	Scripts = {
		"src/ActionUtility.luau"
	},
	TimeoutRetryDelay = 1.5,
	MaxRetries = 2
}

local function fetchRaw(url)
	if type(game.HttpGet) == "function" then
		return game:HttpGet(url)
	end
	local req = (syn and syn.request) or (http and http.request) or request
	assert(type(req) == "function", "אין HttpGet או request באקסקיוטר")
	local res = req({ Url = url, Method = "GET" })
	assert(type(res) == "table" and type(res.Body) == "string", "תגובת רשת לא תקינה")
	return res.Body
end

local function loadAndRun(path)
	assert(type(loadstring) == "function", "loadstring לא זמין באקסקיוטר")
	local url = LoaderConfig.BaseRawUrl .. path:gsub("^/", "")
	local code = fetchRaw(url)
	assert(type(code) == "string" and #code > 0, "קוד ריק: " .. path)

	local clean = code:gsub("^\239\187\191", ""):match("^%s*(.-)%s*$") or code
	local head = clean:sub(1, 32):lower()
	assert(not head:find("<!doctype") and not head:find("<html"), "התקבל HTML במקום קוד: " .. path)

	local fn, err = loadstring(clean)
	assert(type(fn) == "function", "שגיאת קומפילציה ב-" .. path .. ": " .. tostring(err))
	return fn()
end

for _, scriptPath in ipairs(LoaderConfig.Scripts) do
	local ok, err = false, nil
	for attempt = 1, LoaderConfig.MaxRetries + 1 do
		ok, err = pcall(loadAndRun, scriptPath)
		if ok then
			break
		end
		warn(string.format("[Loader] %s | ניסיון %d נכשל: %s", scriptPath, attempt, tostring(err)))
		if attempt <= LoaderConfig.MaxRetries then
			task.wait(LoaderConfig.TimeoutRetryDelay)
		end
	end
	if not ok then
		warn("[Loader] נכשלה טעינת הקובץ: " .. scriptPath .. " | " .. tostring(err))
	end
end
