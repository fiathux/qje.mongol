-- remixed qje.mongo driver
-- MongoDB Connect hi-level API
-- Fiathux Su
-- 2019-11-19

local _modname_ = (...):match("(.*)%..-")

-- import common packages
local _f = require("functional")
-- import component from current package
local _mongourl = require(_modname_ .. ".url")
local _mongo_dbref = require(_modname_ .. ".db")

local auth_functions = {
    ["SCRAM-SHA-1"] = function(dbobj, usr, pwd)
        return dbobj:auth_scram_sha1(usr, pwd)
    end,
}

--[[
    MongoDB Connector require initizlize from a URL config table. generally it
    create from MongoDB URL, reference `qje.mongodb.url.lua`
    the config table supported following fields:
        - hosts         (required) a connect hosts list
            items:
            - .host     host name or IP address
            - .port     connect port
        - scheme        (optional) URL scheme, value must set to 'mongodb'
        - user          user name for authorization
        - passwd        password for authorization
        - dbname        default connect database name
        - parameter     addit parameters table. muest set a empty table if it's
                        empty
            avaliable fields:
            - replicaSet        replica set name (prepare for future)
            - connectTimeoutMS  set connect/read/write timeout in millisec
            - socketTimeoutMS   same as connectTimeoutMS
            - maxPoolSize       max connect pool size
            - waitQueueMultiple max queue for wait connection pool
            - authSource        associated databse name for authentication
            - authMechanism     only supported "SCRAM-SHA-1"
]]

local conn_meta_assit = {}
local conn_meta = {}

-- connection element index
function conn_meta.__index(self, name)
    if not name or name == "" or name:sub(1,1) == "_" then
        return nil
    end
    if conn_meta_assit[name] then
        return conn_meta_assit[name]
    elseif rawget(self, name) then
        return rawget(self, name)
    end
    local cli = rawget(self, "_conn")
    local dbref = _mongo_dbref.create(name, cli)
    rawset(self, name, dbref)
    return dbref
end

-- force get database reference
function conn_meta.__call(self, name)
    if not name then
        if self._clust._dft_db then
            name = self._clust._dft_db
        else
            return nil
        end
    end
    local cli = rawget(self, "_conn")
    return _mongo_dbref.create(name, cli)
end

-- release connection and keepalive in pool
function conn_meta_assit:set_keepalive()
    local keepalive = self._max_idle_time_ms
    local cli = rawget(self, "_conn")
    return cli:set_keepalive(keepalive)
end


-- get database list
function conn_meta_assit:databases()
    local cli = rawget(self, "_conn")
    return cli:databases()
end

local clust_meta_index = {}
local clust_meta = {__index = clust_meta_index}

-- create new connect object apply "conn_meta" metatable
function clust_meta.new_connect(cfgobj)
    if not cfgobj.hosts then
        return nil, "invalid connect config, "..
            "require at lest one hostname for connect"
    end
    local hosts = _f.list(_f.filter(_f.ival, function(hinf)
        if hinf.host and hinf.port then
            return hinf
        end
        return nil
    end))(cfgobj.hosts)
    if #hosts == 0 then
        return nil, "invalid connect config, "..
            "no avaliable hostname for connect"
    end
    local ret = {
        _hosts = hosts,
        _dft_db = cfgobj.dbname,
        _user = cfgobj.user,
        _pwd = cfgobj.passwd,
        _replica_set = cfgobj.parameter.replicaSet,
        _conn_timeout = tonumber(cfgobj.parameter.connectTimeoutMS) or 1000,
        _rw_timeout = tonumber(cfgobj.parameter.socketTimeoutMS) or 1000,
        _max_pool_size = tonumber(cfgobj.maxPoolSize) or 100,
        _max_wait_queue = tonumber(cfgobj.waitQueueMultiple) or 100,
        _max_idle_time_ms = tonumber(cfgobj.maxIdleTimeMS) or 60000,
        _auth_source = cfgobj.authSource or "admin",
        _auth_mechanism = "SCRAM-SHA-1",
    }
    return setmetatable(ret, clust_meta)
end

-- create new mongo connect
function clust_meta_index:connect()
    local conn = qje.mongol:new()
    local conn_ops = {
        pool_size = self._max_pool_size,
        backlog = self._max_wait_queue,
    }
    local fhost
    if self._replica_set then   -- for replica
        fhost = self._hosts[1]
    else    -- for cluster
        local idx = (math.floor(ngx.now() * 1000) % #self._hosts) + 1
        fhost = self._hosts[idx]
    end
    conn:set_timeouts(self._conn_timeout,
            self._rw_timeout, self._rw_timeout)
    local ok, err = conn:connect(fhost.host, fhost.port, conn_ops)
    if not ok then
        return nil, err
    end
    -- check master
    local ismst, hosts = conn:ismaster()
    if ismst == nil then
        return nil, tostring(hosts) -- as error msg
    end
    if not ismst then
        local newconn, err = conn:getprimary()
        if not newconn then
            return nil, err
        end
        conn = newconn
        -- test connect
        local ismst, hosts = conn:ismaster()
        if ismst == nil then
            return nil, tostring(hosts)
        end
    end
    -- process reuse
    local times, err = conn:get_reused_times()
    if times <= 1 then
        if qje and qje.qlog then -- debug info to qje framework
            qje.qlog.debug("Mongo reuse - "..tostring(times))
        end
    end
    -- authorization
    if times <= 1 and self._user then
        local authfunc = auth_functions[self._auth_mechanism]
        if not authfunc then
            return nil, "Invalid authorization mechanism"
        end
        local authdb =  conn:new_db_handle(self._auth_source)
        local ok, err = authfunc(authdb, self._user, self._pwd or "")
        if not ok then
            return nil, err
        end
    end
    -- export connection
    return setmetatable({
        _conn = conn,
        _clust = self,
    }, conn_meta)
end

local _M = {}

-- create connect object
function _M.create(conf)
    local confobj
    if type(conf) == "string" then
        confobj = _mongourl.parse(conf)
    elseif type(conf) == "table" then
        confobj = conf
    else
        return nil, "invalid connect config"
    end
    return clust_meta.new_connect(confobj)
end

return _M
