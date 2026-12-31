local identityFields = { host = true, port = true, username = true, domain = true }

local ConnectionForm = {}
ConnectionForm.__index = ConnectionForm

function ConnectionForm.new()
    return setmetatable({ revision = 0, passwordRevision = 0 }, ConnectionForm)
end

function ConnectionForm:reset(record)
    self.selected = record
    self.values = {
        id = record and record.id or "",
        name = record and record.name or "",
        host = record and record.host or "",
        port = record and record.port or "3389",
        username = record and record.username or "",
        domain = record and record.domain or "",
        extra = record and record.extra or "",
    }
    self.password = ""
    self.reuse = record ~= nil and record.remembered == "yes"
    self.save = false
    self.remember = false
    self:setError(nil, nil)
    self.revision = self.revision + 1
    self.passwordRevision = self.passwordRevision + 1
end

function ConnectionForm:setError(field, message)
    self.errorField = field
    self.errorMessage = message
end

function ConnectionForm:fieldValue(key)
    return key == "password" and self.password or self.values[key]
end

function ConnectionForm:fieldRevision(key)
    return key == "password" and self.passwordRevision or self.revision
end

function ConnectionForm:fieldError(key)
    if self.errorField == key then
        return self.errorMessage, true
    end
    return nil, false
end

function ConnectionForm:changeField(key, value)
    local redraw = false
    if key == "password" then
        self.password = value
        redraw = self.reuse
        self.reuse = false
    else
        if identityFields[key] and self.values[key] ~= value and (self.reuse or self.password ~= "") then
            self.password = ""
            self.reuse = false
            self.passwordRevision = self.passwordRevision + 1
            redraw = true
        end
        self.values[key] = value
    end
    if self.errorField == key then
        self:setError(nil, nil)
        redraw = true
    end
    return redraw
end

function ConnectionForm:setSave(value)
    self.save = value
    if not self.save then
        self.remember = false
    end
end

function ConnectionForm:setRemember(value)
    self.remember = value
end

function ConnectionForm:request()
    return {
        form = self.values,
        password = self.password,
        reuse = self.reuse,
        save = self.save,
        remember = self.remember,
    }
end

local helper = "noctalia-rdp-connect"

local function connectionTarget(values)
    if type(values.host) ~= "string" or type(values.port) ~= "string" then return nil end
    local host = values.host:match("^%s*(.-)%s*$")
    if not values.port:match("^%d+$") or #values.port > 5 then return nil end
    local port = tonumber(values.port)
    if port < 1 or port > 65535 then return nil end
    if host:find(":", 1, true) then
        host = host:match("^%[(.+)%]$") or host
        local address = host:match("^([%x:.]+)%%[%w_.-]+$") or host
        if not address:match("^[%x:.]*:[%x:.]*:[%x:.]*$") then return nil end
        host = "[" .. host .. "]"
    else
        -- Accept hostname characters without displaying URLs, credentials, or markup.
        if not host:match("^[%w\128-\255][%w%.%-\128-\255]*$") or not utf8.len(host) then return nil end
        for _, code in utf8.codes(host) do
            if (code >= 0x80 and code <= 0xA0) or (code >= 0x2000 and code <= 0x206F)
                or code == 0x061C or code == 0xFEFF then
                return nil
            end
        end
    end
    return host .. ":" .. tostring(port)
end

local ConnectionService = {}
ConnectionService.__index = ConnectionService

function ConnectionService.new(onError)
    return setmetatable({ generation = 0, onError = onError }, ConnectionService)
end

function ConnectionService:invalidate()
    self.generation = self.generation + 1
end

function ConnectionService:run(args, callback, target)
    local generation = self.generation
    local completed = false
    local started = noctalia.runAsync(args, function(result)
        if completed or self.generation ~= generation then return end
        completed = true
        local payload = result.exitCode == 0 and noctalia.json.decode(result.stdout) or nil
        if type(payload) ~= "table" then
            self.onError("The connection helper failed. Check the client installation and desktop session.", target)
        else
            callback(payload)
        end
    end, 60000)
    if not started and not completed and self.generation == generation then
        self.onError("Could not start the connection helper. Check the client installation.", target)
    end
end

function ConnectionService:list(dataDir, callback)
    self:run({ helper, "list", dataDir }, callback)
end

function ConnectionService:connect(dataDir, target, makeRequest, callback)
    self:run({ helper, "prepare" }, function(result)
        if not result.ok or type(result.path) ~= "string" or result.path == "" then
            self.onError("Could not prepare the connection request. Check your desktop session.", target)
            return
        end
        local request = noctalia.json.encode(makeRequest())
        if not request or not noctalia.writeFile(result.path, request) then
            self.onError("Could not send the connection request. Check your desktop session.", target)
            return
        end
        self:run({ helper, "connect", result.path, dataDir }, function(response)
            if not response.ok and response.reason == "request" then
                self.onError("Could not read the connection request. Try connecting again.", target)
            else
                callback(response)
            end
        end, target)
    end, target)
end

function ConnectionService:delete(dataDir, record, callback)
    local target = connectionTarget(record)
    self:run({ helper, "delete", dataDir, record.id, target or "Saved connections" }, callback, target)
end

local ConnectionPanel = {}
ConnectionPanel.__index = ConnectionPanel
ConnectionPanel.sidebarWidth = 160
ConnectionPanel.spacing = {
    label = 3,
    listItem = 6,
    control = 8,
    section = 10,
    column = 22,
}

function ConnectionPanel.new()
    local self = setmetatable({
        form = ConnectionForm.new(),
        records = {},
        busy = false,
        confirming = false,
    }, ConnectionPanel)
    self.service = ConnectionService.new(function(message, target)
        self:fail(message, target)
    end)
    return self
end

function ConnectionPanel:resetForm(record)
    self.form:reset(record)
    self.confirming = false
end

function ConnectionPanel:fail(message, target)
    self.busy = false
    noctalia.notifyError("Remote Desktop Connection", target and target .. "\n" .. message or message)
    self:render()
end

function ConnectionPanel:open()
    self.service:invalidate()
    self.busy = false
    self.dataDir = noctalia.pluginDataDir()
    self.records = {}
    self:resetForm(nil)
    self:render()
    if self.dataDir then
        self.service:list(self.dataDir, function(result)
            if result.ok then
                self.records = result.records
                self:render()
            end
        end)
    else
        self:fail("Could not access the connection settings directory.")
    end
end

function ConnectionPanel:close()
    self.service:invalidate()
    self:resetForm(nil)
    self.records = {}
end

function ConnectionPanel:canConnect()
    return not self.busy and not self.confirming and self.dataDir ~= nil
end

function ConnectionPanel:connect()
    if not self:canConnect() then return end
    self.busy = true
    self.form:setError(nil, nil)
    self:render()
    self.service:connect(self.dataDir, connectionTarget(self.form.values), function()
        return self.form:request()
    end, function(response)
        self.busy = false
        if response.ok then
            panel.close()
            return
        end
        self.form:setError(response.field, response.message)
        self:render()
    end)
end

function ConnectionPanel:selectRecord(record)
    self:resetForm(record)
    self:render()
end

function ConnectionPanel:setConfirming(confirming)
    self.confirming = confirming
    self:render()
end

function ConnectionPanel:deleteConnection()
    local selected = self.form.selected
    if not selected or self.busy then return end
    local id = selected.id
    self.busy = true
    self:render()
    self.service:delete(self.dataDir, selected, function(result)
        self.busy = false
        self.confirming = false
        if result.ok then
            for index, record in ipairs(self.records) do
                if record.id == id then
                    table.remove(self.records, index)
                    break
                end
            end
            self:resetForm(nil)
        end
        self:render()
    end)
end

function ConnectionPanel:renderField(key, label, options, width)
    local form = self.form
    local nodes = { ui.label({ text = label, color = "on_surface_variant" }) }
    options.key = key .. "-" .. form:fieldRevision(key)
    options.value = form:fieldValue(key)
    options.enabled = not self.busy
    options.onChange = function(value)
        if not self.busy and form:changeField(key, value) then
            self:render()
        end
    end
    table.insert(nodes, ui.input(options))
    local errorMessage, hasError = form:fieldError(key)
    if hasError then
        table.insert(nodes, ui.label({ text = errorMessage, color = "error", wrap = true }))
    end
    return ui.column({ gap = self.spacing.label, width = width, flexGrow = width and 0 or 1 }, nodes)
end

function ConnectionPanel:renderToggle(key, label, checked, enabled, change)
    return ui.row({ gap = self.spacing.control, align = "center" }, {
        ui.toggle({
            key = key,
            checked = checked,
            enabled = enabled,
            onChange = function(value) change(value == "true") end,
        }),
        ui.label({ text = label }),
    })
end

function ConnectionPanel:renderConnectionForm()
    local form = self.form
    local _, passwordHasError = form:fieldError("password")
    return ui.column({ gap = self.spacing.section, flexGrow = 1 }, {
        ui.label({ text = "Remote Desktop Connection", fontSize = 20 }),
        ui.scroll({ gap = self.spacing.control, flexGrow = 1 }, {
            self:renderField("name", "Connection name", { placeholder = "Required to save a connection" }),
            ui.row({ gap = self.spacing.control }, {
                self:renderField("host", "Host", {}),
                self:renderField("port", "Port", {}, 100),
            }),
            self:renderField("username", "Username", {}),
            self:renderField("domain", "Domain (optional)", {}),
            self:renderField("password", "Password", {
                password = true,
                placeholder = passwordHasError and "Re-enter your password"
                    or (form.reuse and "Using saved password" or ""),
            }),
            self:renderField("extra", "Additional arguments", { placeholder = '/size:1280x720 /t:"Office Desktop"' }),
            self:renderToggle("save", "Save on connect", form.save, not self.busy, function(value)
                form:setSave(value)
                self:render()
            end),
            self:renderToggle("remember", "Remember password", form.remember, form.save and not self.busy, function(value)
                form:setRemember(value)
                self:render()
            end),
        }),
        ui.button({
            key = "connect", text = self.busy and "Working…" or "Connect",
            glyph = "device-desktop", variant = "primary",
            enabled = self:canConnect(),
            onClick = function() self:connect() end,
        }),
    })
end

function ConnectionPanel:renderSavedHeader()
    return ui.row({ align = "center", gap = self.spacing.control }, {
        ui.label({ text = "Saved", fontSize = 18, flexGrow = 1 }),
        ui.button({
            key = "close", glyph = "x", variant = "ghost", controlSize = "sm",
            tooltip = "Close", onClick = function() panel.close() end,
        }),
    })
end

function ConnectionPanel:renderSavedList()
    local selected = self.form.selected
    local rows = {}
    for _, record in ipairs(self.records) do
        local isSelected = selected ~= nil and selected.id == record.id
        table.insert(rows, ui.button({
            key = "saved-" .. record.id,
            text = record.name,
            tooltip = record.host .. ":" .. record.port,
            variant = "ghost",
            contentAlign = "start",
            selected = isSelected,
            enabled = not self.busy and not self.confirming,
            onClick = function() self:selectRecord(not isSelected and record or nil) end,
        }))
    end
    if #rows == 0 then
        table.insert(rows, ui.label({ text = "No saved connections", wrap = true, color = "on_surface_variant" }))
    end
    return ui.scroll({ flexGrow = 1, gap = self.spacing.listItem }, rows)
end

function ConnectionPanel:renderDeleteActions()
    if self.confirming then
        return ui.column({ gap = self.spacing.control }, {
            ui.label({ text = "Delete this connection and its saved password?", wrap = true }),
            ui.button({
                key = "delete-cancel", text = "Cancel", enabled = not self.busy,
                onClick = function() self:setConfirming(false) end,
            }),
            ui.button({
                key = "delete-confirm", text = "Confirm Delete", variant = "destructive",
                enabled = not self.busy, onClick = function() self:deleteConnection() end,
            }),
        })
    end
    return ui.button({
        key = "delete", text = "Delete", glyph = "trash",
        variant = "destructive", enabled = self.form.selected ~= nil and not self.busy,
        onClick = function() self:setConfirming(true) end,
    })
end

function ConnectionPanel:renderSavedConnections()
    return ui.column({ width = self.sidebarWidth, gap = self.spacing.section }, {
        self:renderSavedHeader(),
        self:renderSavedList(),
        self:renderDeleteActions(),
    })
end

function ConnectionPanel:render()
    panel.render(ui.row({ gap = self.spacing.column, flexGrow = 1 }, {
        self:renderConnectionForm(),
        self:renderSavedConnections(),
    }))
end

local connectionPanel = ConnectionPanel.new()

function onOpen()
    connectionPanel:open()
end

function onClose()
    connectionPanel:close()
end
