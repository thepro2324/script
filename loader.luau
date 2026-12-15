-- ==========================================
-- LOADER - חיבור והרצה מרכזית של הסקריפטים
-- ==========================================
task.wait(0.3)

local Config = {
	BaseRawUrl = "https://raw.githubusercontent.com/thepro2324/script/main/",
	Scripts = {
		"src/ActionUtility.luau"
		-- אפשר להוסיף קבצים נוספים כאן לפי הסדר, למשל:
		-- "src/AnotherModule.luau",
	},
	Retries = 2,
	RetryDelay = 1.2
}

local function getRawContent(url)
	if game and type(game.HttpGet) == "function" then
		local ok, body = pcall(function()
			return game:HttpGet(url)
		end)
		if ok and type(body) == "string" and #body > 0 then
			return body
		end
	end

	local req = (type(request) == "function" and request)
		or (http and type(http.request) == "function" and http.request)
		or (syn and type(syn.request) == "function" and syn.request)

	assert(type(req) == "function", "אין פונקציית HttpGet או request זמינה")

	local ok, res = pcall(req, { Url = url, Method = "GET" })
	assert(ok and type(res) == "table" and type(res.Body) == "string", "בקשת הרשת נכשלה")
	return res.Body
end

local function runFile(relativePath)
	assert(type(loadstring) == "function", "loadstring לא זמין באקסקיוטר")

	local cleanPath = tostring(relativePath):gsub("^/", "")
	local url = Config.BaseRawUrl .. cleanPath
	local raw = getRawContent(url)

	local code = raw:gsub("^\239\187\191", ""):match("^%s*(.-)%s*$") or raw
	assert(#code > 0, "קובץ ריק: " .. cleanPath)
	assert(code ~= "404: Not Found" and not code:match("^404%s*:"), "הקובץ לא נמצא ב-GitHub (404): " .. cleanPath)

	local head = code:sub(1, 32):lower()
	assert(not head:find("<!doctype") and not head:find("<html"), "התקבל HTML במקום קוד עבור: " .. cleanPath)

	local fn, compileErr = loadstring(code)
	assert(type(fn) == "function", "שגיאת קומפילציה ב-" .. cleanPath .. ": " .. tostring(compileErr))

	task.spawn(function()
		local ok, runErr = pcall(fn)
		if not ok then
			warn("[Loader] שגיאה בזמן ריצה ב-" .. cleanPath .. ": " .. tostring(runErr))
		end
	end)
end

for _, scriptPath in ipairs(Config.Scripts) do
	local success = false
	local lastErr = nil

	for attempt = 1, Config.Retries + 1 do
		local ok, err = pcall(runFile, scriptPath)
		if ok then
			success = true
			break
		end
		lastErr = err
		warn(string.format("[Loader] %s | ניסיון %d נכשל: %s", tostring(scriptPath), attempt, tostring(err)))
		if attempt <= Config.Retries then
			task.wait(Config.RetryDelay)
		end
	end

	if not success then
		warn("[Loader] לא הצליח להפעיל את: " .. tostring(scriptPath) .. " | " .. tostring(lastErr))
	end
end
