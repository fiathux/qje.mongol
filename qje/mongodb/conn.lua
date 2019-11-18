-- remixed qje.mongo driver
-- MongoDB Connect hi-level API
-- Fiathux Su
-- 2019-11-19

local _modname_ = (...):match("(.*)%..-")

local _f = require("functional")

local _mongourl = require(_modname_ .. ".url")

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
            - maxPoolSize       max connect pool size
            - maxIdleTimeMS     max number of millisec that connect keepalive
            - authSource        associated databse name for authentication
            - authMechanism     only supported "SCRAM-SHA-1"
]]

local conn_meta_index = {}
local conn_meta = {__index = conn_meta_index}

-- create new connect object apply "conn_meta" metatable
function conn_meta.new_connect(cfgobj)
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
        _max_pool_size = tonumber(cfgobj.maxPoolSize) or 100,
        _max_idle_time_ms = tonumber(cfgobj.maxIdleTimeMS) or 60000,
        _auth_source = cfgobj.authSource,
        _auth_mechanism = "SCRAM-SHA-1",
    }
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
    return conn_meta.new_connect(confobj)
end

return _M
