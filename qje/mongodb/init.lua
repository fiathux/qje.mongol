-- remixed qje.mongo driver
-- MongoDB API
-- Fiathux Su
-- 2019-11-16

local _modname_ = (...)
local _conn = require(_modname_ .. ".conn")

local _M = {}

function _M.cluster(conn_config)
    return _conn.create(conn_config)
end

return _M
