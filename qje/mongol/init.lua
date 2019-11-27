module("qje.mongol", package.seeall)

local mod_name = (...)

local assert , pcall = assert , pcall
local ipairs , pairs = ipairs , pairs
local setmetatable = setmetatable

local socket = ngx.socket.tcp

local connmethods = { }
local connmt = { __index = connmethods }

local dbmt = require ( mod_name .. ".dbmt" )

function connmethods:ismaster()
    local db = self:new_db_handle("admin")
    local r, err = db:cmd({ismaster = true}) 
    if not r then
        return nil, err
    end
    return r.ismaster, r.hosts
end

local function parse_host ( str )
    local host , port = str:match ( "([^:]+):?(%d*)" )
    port = port or 27017
    return host , port
end

function connmethods:getprimary ( searched, crcle )
    searched = searched or { [ self.host .. ":" .. self.port ] = true }
    crcle = crcle or 0
    if crcle > 10 then
        return nil, "No master server found, search step limited"
    end

    local db = self:new_db_handle("admin")
    local r, err = db:cmd({ ismaster = true })
    if not r then
        return nil, "query admin failed: "..err
    elseif r.ismaster then return self
    elseif r.primary then
        local host, port = parse_host(r.primary)
        local conn = new()
        if self._inherit_timeouts then
            self._inherit_timeouts(conn)
        end
        local ok, err = conn:connect(host, port, self.connops)
        if not ok then
            return nil, "connect failed: "..err..v
        end
        local found = conn:getprimary(searched, crcle + 1)
        if found then
            return found
        end
    else
        for i , v in pairs ( r.hosts ) do
            if not searched[v] then
                searched[v] = true
                local host, port = parse_host(v)
                local conn = new()
                if self._inherit_timeouts then
                    self._inherit_timeouts(conn)
                end
                local ok, err = conn:connect(host, port, self.connops)
                if not ok then
                    return nil, "connect failed: "..err..v
                end

                local found = conn:getprimary(searched, crcle + 1)
                if found then
                    return found
                end
            end
        end
    end
    return nil , "No master server found"
end

function connmethods:databases()
    local db = self:new_db_handle("admin")
    local r = assert ( db:cmd({ listDatabases = true } ))
    return r.databases
end

function connmethods:shutdown()
    local db = self:new_db_handle("admin")
    db:cmd({ shutdown = true } )
end

function connmethods:new_db_handle ( db )
    if not db then
        return nil
    end

    return setmetatable ( {
            conn = self ;
            db = db ;
        } , dbmt )
end

function connmethods:set_timeout(timeout)
    local sock = self.sock
    if not sock then
        return nil, "not initialized"
    end

    return sock:settimeout(timeout)
end

function connmethods:set_timeouts(connect_timeout, send_timeout, read_timeout)
    local sock = self.sock
    if not sock then
        return nil, "not initialized"
    end
    self._set_timeouts = function(sock)
        return sock:settimeouts(connect_timeout, send_timeout, read_timeout)
    end
    self._inherit_timeouts = function(newconn)
        return newconn:set_timeouts(connect_timeout, send_timeout, read_timeout)
    end
end

function connmethods:set_keepalive(...)
    local sock = self.sock
    if not sock then
        return nil, "not initialized"
    end

    return sock:setkeepalive(...)
end

function connmethods:get_reused_times()
    local sock = self.sock
    if not sock then
        return nil, "not initialized"
    end

    return sock:getreusedtimes()
end

function connmethods:connect(host, port, ops)
    self.host = host or self.host
    self.port = port or self.port
    self.connops = ops
    local sock = self.sock
    if self._set_timeouts then
        self._set_timeouts(sock)
    end
    return sock:connect(self.host, self.port, self.connops)
end

function connmethods:close()
    local sock = self.sock
    if not sock then
        return nil, "not initialized"
    end

    return sock:close()
end

connmt.__call = connmethods.new_db_handle

function new(self)
    return setmetatable ( {
            sock = socket();
            host = "localhost";
            port = 27017;
        } , connmt )
end

-- to prevent use of casual module global variables
getmetatable(qje.mongol).__newindex = function (table, key, val)
    error('attempt to write to undeclared variable "' .. key .. '": '
            .. debug.traceback())
end
