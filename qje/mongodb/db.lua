-- remixed qje.mongo driver
-- MongoDB Database hi-level API
-- Fiathux Su
-- 2019-11-19

local _modname_ = (...):match("(.*)%..-")

local _mongo_collref = require(_modname_ .. ".coll")
local _f = require("functional")

local db_meta_assit = {}
local db_meta = {}

-- database element index
function db_meta.__index(self, name)
    if not name or name == "" or name:sub(1,1) == "_" then
        return nil
    end
    if db_meta_assit[name] then
        return db_meta_assit[name]
    elseif rawget(self, name) then
        return rawget(self, name)
    end
    local dbref = rawget(self, "_db")
    local collobj = _mongo_collref.create(name, dbref)
    rawset(self, name, collobj)
    return collobj
end

-- force get collection reference
function db_meta.__call(self, name)
    local dbref = rawget(self, "_db")
    return _mongo_collref.create(name, dbref)
end

-- list collections
function db_meta_assit:collections()
    local dbref = rawget(self, "_db")
    local cur, err = dbref:listcollections()
    if not cur then
        return nil, err
    end
    local cur_iter = function()
        return cur:next()
    end
    --print("CC: "..tostring(cur:next()))
    return _f.list(_f.badlz(cur.pairs, function(v, n)
        print(v)
        print(n)
    end))(cur)
end

-- get grid fs
-- function db_meta_assit:gridfs(name)
-- end

-- create database object
function db_meta.create(dbname, conn)
    local dbref = conn:new_db_handle(dbname)
    local ret = {_db = dbref, _conn = conn}
    return setmetatable(ret, db_meta)
end

return db_meta
