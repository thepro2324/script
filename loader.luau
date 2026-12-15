local ok1, src = pcall(function()
	return game:HttpGet("https://raw.githubusercontent.com/thepro2324/script/main/loader.luau")
end)
print("1_HTTP:", ok1, type(src), ok1 and #tostring(src))

if ok1 and type(src) == "string" then
	local fn, err = loadstring(src)
	print("2_LOADSTRING:", type(fn), err)
	if type(fn) == "function" then
		local ok2, runErr = pcall(fn)
		print("3_RUN:", ok2, runErr)
	end
end
