local tree
local close_count = 0
local request
local defer_commands = false
local pending = {}
local prepare_path = "/proc/1/fd/4"
local saved = {
    id = "abc", name = "Saved desk", host = "remote.example", port = "3390",
    username = "demo", domain = "", extra = "/f", remembered = "yes",
}

ui = setmetatable({}, {
    __index = function(_, kind)
        return function(props, children)
            return { kind = kind, props = props, children = children or {} }
        end
    end,
})
panel = {
    render = function(value) tree = value end,
    close = function() close_count = close_count + 1; onClose() end,
}
noctalia = {
    pluginDataDir = function() return "/fake" end,
    json = {
        encode = function(value) request = value; return "encoded" end,
        decode = function(value) return value end,
    },
    notifyError = function() error("unexpected notification") end,
    writeFile = function(path) assert(path == prepare_path); return true end,
    runAsync = function(args, callback)
        if defer_commands then
            table.insert(pending, { args = args, callback = callback })
            return true
        end
        local values = {
            list = { ok = true, records = { saved } },
            prepare = { ok = true, path = prepare_path },
            connect = { ok = true },
            delete = { ok = true },
        }
        callback({ exitCode = 0, stdout = assert(values[args[2]]) })
        return true
    end,
}

dofile(arg[1] or "packages/rdp-connect/panel.luau")

local function find(key, node)
    node = node or tree
    if node.props.key == key then
        return node.props
    end
    for _, child in ipairs(node.children) do
        local value = find(key, child)
        if value then return value end
    end
end

onOpen()
assert(find("port-1").value == "3389")
assert(find("delete").enabled == false)
assert(find("connect").enabled == true)
assert(find("save").checked == false and find("remember").checked == false)
assert(find("password-1").password == true)

find("saved-abc").onClick()
assert(find("host-2").value == "remote.example")
assert(find("port-2").value == "3390")
assert(find("delete").enabled == true)
assert(find("save").checked == false and find("remember").checked == false)
assert(find("password-2").placeholder == "Using saved password")
find("saved-abc").onClick()
assert(find("host-3").value == "" and find("password-3").value == "")
assert(find("delete").enabled == false)

find("saved-abc").onClick()
find("host-4").onChange("other.example")
assert(find("password-5").placeholder ~= "Using saved password")
find("delete").onClick()
assert(find("delete-confirm"))
find("delete-cancel").onClick()
assert(not find("delete-confirm") and find("delete").enabled)
find("connect").onClick()
assert(request.form.host == "other.example" and request.password == "" and request.reuse == false)
assert(request.save == false and request.remember == false and close_count == 1)

onOpen()
assert(not find("host-1") and find("host-6").value == "" and not find("delete").enabled)

request = nil
find("host-6").onChange("unsaved.example")
find("password-7").onChange("temporary")
find("save").onChange("true")
assert(find("close").glyph == "x")
find("close").onClick()
assert(close_count == 2 and request == nil)
onOpen()
assert(find("host-8").value == "" and find("password-9").value == "")
assert(not find("save").checked and find("saved-abc"))

local function finish_command(expected, response)
    local command = assert(table.remove(pending, 1), "Expected a pending command")
    assert(table.concat(command.args, " ") == "noctalia-rdp-connect " .. expected)
    command.callback({ exitCode = 0, stdout = response })
end

local function input(key, node)
    node = node or tree
    if node.kind == "input" and node.props.key:match("^" .. key .. "%-%d+$") then
        return node.props
    end
    for _, child in ipairs(node.children) do
        local value = input(key, child)
        if value then return value end
    end
end

-- Saved password reuse, save switches, and validation flow through the panel.
defer_commands = true
onOpen()
finish_command("list /fake", { ok = true, records = { saved } })
find("saved-abc").onClick()
find("save").onChange("true")
find("remember").onChange("true")
find("save").onChange("false")
assert(not find("remember").checked and not find("remember").enabled)
find("save").onChange("true")
find("remember").onChange("true")
find("connect").onClick()
assert(find("connect").text == "Working…" and not input("password").enabled)
finish_command("prepare", { ok = true, path = prepare_path })
assert(request.form.id == "abc" and request.password == "" and request.reuse)
assert(request.save == true and request.remember == true)
finish_command("connect " .. prepare_path .. " /fake", {
    ok = false, field = "password", message = "Enter a new password.",
})
assert(close_count == 2 and find("connect").enabled)
assert(input("password").placeholder == "Re-enter your password")
input("password").onChange("replacement")
assert(input("password").placeholder == "")
find("connect").onClick()
finish_command("prepare", { ok = true, path = prepare_path })
assert(request.password == "replacement" and request.reuse == false)
finish_command("connect " .. prepare_path .. " /fake", { ok = true })
assert(close_count == 3)

-- Deletion uses the selected original endpoint even if the form has changed.
onOpen()
finish_command("list /fake", { ok = true, records = { saved } })
find("saved-abc").onClick()
input("host").onChange("edited.example")
find("delete").onClick()
assert(not find("connect").enabled and not find("saved-abc").enabled)
find("delete-confirm").onClick()
finish_command("delete /fake abc remote.example:3390", { ok = true })
assert(not find("saved-abc") and not find("delete-confirm") and not find("delete").enabled)
assert(input("host").value == "" and input("port").value == "3389")

-- An older open's list callback cannot populate a reopened panel.
onClose()
onOpen()
onClose()
onOpen()
finish_command("list /fake", { ok = true, records = { saved } })
assert(not find("saved-abc"))
finish_command("list /fake", { ok = true, records = {} })

-- Closing during preparation must not send the request or start a connection.
find("connect").onClick()
find("close").onClick()
onOpen()
request = nil
finish_command("prepare", { ok = true, path = prepare_path })
assert(request == nil and find("connect").enabled)
finish_command("list /fake", { ok = true, records = {} })
assert(#pending == 0)

-- Closing after dispatch prevents the old result from closing a reopened panel.
find("connect").onClick()
finish_command("prepare", { ok = true, path = prepare_path })
find("close").onClick()
onOpen()
finish_command("connect " .. prepare_path .. " /fake", { ok = true })
assert(close_count == 5 and find("connect").enabled)
finish_command("list /fake", { ok = true, records = {} })
assert(#pending == 0)

-- Transport failures report the endpoint once and never expose password input.
local notices = {}
noctalia.notifyError = function(title, message)
    assert(title == "Remote Desktop Connection")
    table.insert(notices, message)
end
local function expect_notice(target, password)
    assert(#notices == 1)
    if target then assert(notices[1]:find(target, 1, true)) end
    if password then assert(not notices[1]:find(password, 1, true)) end
    notices = {}
end
input("host").onChange("office.example")
input("port").onChange("3391")
input("password").onChange("private password")
find("connect").onClick()
finish_command("prepare", { ok = false })
expect_notice("office.example:3391", "private password")

local write_file = noctalia.writeFile
noctalia.writeFile = function() return false end
find("connect").onClick()
finish_command("prepare", { ok = true, path = prepare_path })
expect_notice("office.example:3391", "private password")
noctalia.writeFile = write_file

local run_async = noctalia.runAsync
noctalia.runAsync = function() return false end
find("connect").onClick()
expect_notice("office.example:3391", "private password")
noctalia.runAsync = run_async

input("host").onChange("2001:db8::1")
find("connect").onClick()
finish_command("prepare", { ok = true, path = prepare_path })
finish_command("connect " .. prepare_path .. " /fake", false)
expect_notice("[2001:db8::1]:3391")

find("connect").onClick()
finish_command("prepare", { ok = true, path = prepare_path })
finish_command("connect " .. prepare_path .. " /fake", { ok = false })
assert(#notices == 0)

input("port").onChange("03391")
find("connect").onClick()
finish_command("prepare", { ok = true, path = prepare_path })
finish_command("connect " .. prepare_path .. " /fake", { ok = false, reason = "request" })
expect_notice("[2001:db8::1]:3391")
assert(find("connect").enabled)

input("host").onChange("https://user:<secret>@example.com")
find("connect").onClick()
finish_command("prepare", { ok = false })
expect_notice(nil, "<secret>")

onOpen()
finish_command("list /fake", { ok = true, records = { saved } })
find("saved-abc").onClick()
input("host").onChange("edited.example")
find("delete").onClick()
noctalia.runAsync = function() return false end
find("delete-confirm").onClick()
expect_notice("remote.example:3390", "edited.example")
