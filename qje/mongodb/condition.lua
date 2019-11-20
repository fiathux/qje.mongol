-- remixed qje.mongo driver
-- mongo query condition support
-- Fiathux Su
-- 2019-11-16

local _modname_ = (...):match("(.*)%..-")

--
local cond_exp_index = {}
local cond_exp_meta = {}

function cond_exp_meta.create()
    local ret = {_query = {}, _exp_stack={}}
end

function cond_exp_index:eq(key, val)
end

function cond_exp_index:ne(key, val)
end

function cond_exp_index:gt(key, val)
end

function cond_exp_index:gte(key, val)
end

function cond_exp_index:lt(key, val)
end

function cond_exp_index:lte(key, val)
end

function cond_exp_index:nin(key, li)
end

function cond_exp_index:inn(key, li)
end

function cond_exp_index:exist(key)
end

function cond_exp_index:nexits(key)
end

function cond_exp_index:And(clause)
end

function cond_exp_index:Or(clause)
end

local _M = {}

-- BaaS legacy style
function _M.simp()
end

-- structure express style
function _M.exp()
end

return {}
