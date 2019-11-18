-- remixed qje.mongo driver
-- URL parse
-- Fiathux Su
-- 2019-11-16

local _modname_ = (...):match("(.*)%..-")

local _f = require("functional")

local urldec = ngx.unescape_uri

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
                p.user = urldec(usr)
                local pwd = m:sub(#usr + 2)
                if pwd and pwd ~= "" then
                    p.passwd = urldec(pwd)
                end
            else
                p.usr = urldec(m)
            end
            return p, s:sub(#m + 2)
        end
        return p, s
    end,
    function (p, s) -- parse host
        local m = s:match("^([^/%?]+)")
        if m then
            local hosts = _f.list(_f.filter(_f.badlz(_f.split, function(fhost)
                -- splite host and port
                local mh = fhost:match("([^:]+):")
                if mh then
                    return {
                        host = urldec(mh),
                        port = tonumber(urldec(fhost:sub(#mh + 2))),
                    }
                end
                return {
                    host = urldec(fhost),
                    port = default_mongo_port,
                }
            end)))(m, ",")
            if #hosts > 0 then
                p.hosts = hosts
                return p, s:sub(#m + 1)
            end
            return nil
        end
        return nil
    end,
    function (p, s) -- parse db
        local m = s:match("^/([^/%?]+)")
        if m then
            p.dbname = urldec(m)
            return p, s:sub(#m + 2)
        elseif s:match("^/") then
            return p, s:sub(2)
        end
        return p, s
    end,
    function (p, s) -- parse parameter
        if s == "" then
            return p
        end
        local m = s:match("^%?(.+)$")
        if m then
            p.parameter = _f.foreach(function(r, v)
                r[v.k] = v.v
                return r
            end, {}, _f.badlz(_f.split, function(exp)
                local expm = exp:match("^([^=]+)=")
                if expm then
                    return {k = urldec(expm), v = urldec(exp:sub(#expm + 2))}
                end
                return {k = urldec(exp), v = ""}
            end))(m, "&")
            return p
        end
        return nil
    end
}

local _M = {}

-- split mongodb URL
function _M.parse(url)
    local ret = _f.foreach(function(r, f)
        if r.fail then
            return nil
        end
        local p, s = f(r.p, r.s)
        if not p then
            return {fail = true}
        end
        r.p, r.s = p, s
        return r
    end, {p = {parameter = {}}, s = url}, _f.ival)(url_parse)
    if ret.fail then
        return nil
    end
    return ret.p
end

--[[
-- convert config to URL
local function _M.to_url(cfg)
end
]]

return _M

