-- remixed qje.mongo driver
-- MongoDB Collection hi-level API
-- Fiathux Su
-- 2019-11-19

local _modname_ = (...):match("(.*)%..-")

local cursor_meta = {}

-- collection methods table
local coll_meta_index = {}

function coll_meta_index:count(cond_proc)

end

function coll_meta_index:find(cond_proc, field_list)
   --self._coll:find
end

function coll_meta_index:find_one(cond_proc, field_list, options)
end

function coll_meta_index:delete(cond_proc)
end

function coll_meta_index:update(cond_proc, options)
end

function coll_meta_index:insert(datalist, options)
end

--[[function coll_meta_index.drop(datalist)
end]]

-- collection meta
local coll_meta = {__index=coll_meta_index}

function coll_meta.create(name, dbref)
    local collref = dbref.get_col(name)
    local ret = { _coll = collref, _db = dbref }
    return setmetatable(ret, coll_meta)
end

return coll_meta
