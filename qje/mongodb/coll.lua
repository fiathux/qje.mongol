-- remixed qje.mongo driver
-- MongoDB Collection hi-level API
-- Fiathux Su
-- 2019-11-19

local _modname_ = (...):match("(.*)%..-")

local _cond = require(_modname_..".condition").exp
local _f = require("functional")

-- collection methods table
local coll_meta_index = {}

-- make condition
local function mkcondition(cond_proc)
    if type(cond_proc) == "table" then
        return cond_proc
    end
    if not cond_proc then
        return {}
    end
    return cond_proc(_cond())()
end

-- count
function coll_meta_index:count(cond_proc)
    local cond = mkcondition(cond_proc)
    return self._coll:count(cond)
end

-- query
function coll_meta_index:find(cond_proc, field_list, options)
   return function()
       local cond = mkcondition(cond_proc)
       local argopt
       if options then
           argopt = {limit = 0, skip = 0}
           if options.orderby then argopt.orderby = options.orderby end
           if options.limit then argopt.limit = options.limit end
           if options.skip then argopt.skip = options.skip end
       end
       local cur = self._coll:find(cond, field_list, options)
       -- export
       return function()
            local i, val = cur:next()
            if i then
                return i, val
            end
       end
   end
end

-- query one
function coll_meta_index:find_one(cond_proc, field_list)
    local cond = mkcondition(cond_proc)
    return self._coll:find_one(cond, field_list)
end

-- delete
function coll_meta_index:delete(cond_proc, options)
    local cond = mkcondition(cond_proc)
    local verify = 1
    local single = 0
    if options then
        if options.verify == false then
            verify = 0
        end
        if options.single == true then
            single = 1
        end
    end
    return self._coll:delete(cond, single, verify)
end

-- update
function coll_meta_index:update(cond_proc, upd, options)
    local cond = mkcondition(cond_proc)
    local verify = 1
    local multi = 1
    local upsert = 0
    if options then
        if options.verify == false then
            verify = 0
        end
        if options.single == true then
            multi = 0
        end
        if options.upsert == true then
            upsert = 1
        end
    end
    return self._coll:update(cond, upd, upsert, multi, verify)
end

-- insert
function coll_meta_index:insert(datalist, options)
    local verify = 1
    local ignore_err = 0
    if options then
        if options.verify == false then
            verify = 0
        end
        if options.ignore_err == true then
            ignore_err = 1
        end
    end
    return self._coll:insert(datalist, ignore_err, verify)
end

--[[function coll_meta_index.drop(datalist)
end]]

-- collection meta
local coll_meta = {__index=coll_meta_index}

function coll_meta.create(name, dbref)
    local collref = dbref:get_col(name)
    local ret = { _coll = collref, _db = dbref }
    return setmetatable(ret, coll_meta)
end

return coll_meta
