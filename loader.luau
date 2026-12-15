task.wait(0.5)

local LoaderConfig = {
	BaseRawUrl = "https://raw.githubusercontent.com/thepro2324/script/main/",
	Scripts = {
		"src/ActionUtility.luau"
	},
	TimeoutRetryDelay = 1.5,
	MaxRetries = 1
}

local function safeHttpGet(url)
	local ok, result = pcall(function()
		if game and game.HttpGet then
			return game:HttpGet(url)
		end
		return nil
	end)

	if ok and type(result) == "string" and #result > 0 then
		return result
	end

	local req = (type(request) == "function" and request)
		or (http and type(http.request) == "function" and http.request)
		or (syn and type(syn.request) == "function" and syn.request)

	if type(req) == "function" then
		local reqOk, reqRes = pcall(req, { Url = url, Method = "GET" })
		if reqOk and type(reqRes) == "table" and type(reqRes.Body) == "string" then
			return reqRes.Body
		end
	end

	error("לא ניתן למשוך קוד מהשרת: " .. tostring(url))
end

local function loadOne(relativePath)
	if type(loadstring) ~= "function" then
		error("loadstring אינו זמין באקסקיוטר")
	end

	local url = LoaderConfig.BaseRawUrl .. tostring(relativePath):gsub("^/", "")
	local raw = safeHttpGet(url)

	local cleaned = raw:gsub("^\239\187\191", ""):match("^%s*(.-)%s*$") or raw
	if #cleaned == 0 then
		error("הקובץ ריק: " .. tostring(relativePath))
	end

	local startLower = cleaned:sub(1, 32):lower()
	if startLower:find("<!doctype") or startLower:find("<html") then
		error("התקבל HTML במקום קוד עבור: " .. tostring(relativePath))
	end

	local fn, compileErr = loadstring(cleaned)
	if type(fn) ~= "function" then
		error("שגיאת קומפילציה ב-" .. tostring(relativePath) .. ": " .. tostring(compileErr))
	end

	task.spawn(function()
		pcall(fn)
	end)
end

for _, path in ipairs(LoaderConfig.Scripts) do
	local loaded = false
	for attempt = 1, LoaderConfig.MaxRetries + 1 do
		local ok, err = pcall(loadOne, path)
		if ok then
			loaded = true
			break
		end
		warn(string.format("[Loader] %s | ניסיון %d נכשל: %s", tostring(path), attempt, tostring(err)))
		if attempt <= LoaderConfig.MaxRetries then
			task.wait(LoaderConfig.TimeoutRetryDelay)
		end
	end
	if not loaded then
		warn("[Loader] דילג על טעינה כדי למנוע קריסה: " .. tostring(path))
	end
end
