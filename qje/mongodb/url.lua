-- remixed qje.mongo driver
-- URL parse
-- Fiathux Su
-- 2019-11-16

local _modname_ = (...):match("(.*)%..-")

local _f = require("functional")

-- default MongoDB connect port
local default_mongo_port = 27017

local url_parse = {
    function(p, s) -- parse scheme
        local m = s:match("^mongodb://")
        if m then
            p.scheme = "mongodb"
            return p, s:sub(11)
        end
        return nil
    end,
    function(p, s) -- parse login options
        local m = s:match("^([^@/]+)@")
        if m then
            local usr = m:match("^([^:]*):")
            if usr and usr ~= "" then
                p.user = usr
                local pwd = m:sub(#usr + 2)
                if pwd and pwd ~= "" then
                    p.passwd = pwd
                end
            else
                p.usr = m
            end
            return p, s:sub(#m + 2)
        end
        return nil
    end,
    function (p, s) -- parse host
        local m = s:match("([^/]+)")
        if m then
            local hosts = _f.list(_f.filter(_f.badlz(_f.split, function(fhost)
                -- splite host and port
                local mh = fhost:match("([^:]+):")
                if mh then
                    return {
                        host = mh,
                        port = tonumber(fhost:sub(#mh + 2)),
                    }
                end
                return {
                    host = fhost,
                    port = default_mongo_port,
                }
            end)))(m, ",")
            if #hosts > 0 then
                p.hosts = hosts
                return p, s:sub(#m + 1)
            end
        end
        return nil
    end,
    function (p, s) -- parse db
        -- TODO: parse db
    end,
    function (p, s) -- parse parameter
        -- TODO: parse parameter
    end
}

local _M = {}

-- split mongodb URL
function _M.parse(url)
    
end

--[[
-- convert config to URL
local function _M.to_url(cfg)
end
]]

return _M

