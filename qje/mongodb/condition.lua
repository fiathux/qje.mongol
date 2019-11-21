-- remixed qje.mongo driver
-- mongo query condition support
-- Fiathux Su
-- 2019-11-16

local _modname_ = (...):match("(.*)%..-")

--
local cond_exp_index = {}
local cond_exp_meta = {__index = cond_exp_index}

-- create condition object
function cond_exp_meta.create()
    local ret = {_exp_stack={{}}, _stack_pos = 1}
    return setmetatable(ret, cond_exp_meta)
end

-- output mongo condition
function cond_exp_meta.__call(self, merge_and)
    local explist = self._exp_stack[1]
    if #explist == 0 then return nil end
    if #explist > 1 then
        if merge_and then
            return {["$and"] = explist}
        end
        return {["$or"] = explist}
    end
    return explist[1]
end

-- clause condition
function cond_exp_index:_clause(clause)
    self._stack_pos = self._stack_pos + 1
    self._exp_stack[self._stack_pos] = {}
    clause(self)
    local ret = self._exp_stack[self._stack_pos]
    self._exp_stack[self._stack_pos] = nil
    self._stack_pos = self._stack_pos - 1
    return ret
end

-- append expression
function cond_exp_index:_set_exp(exp)
    table.insert(self._exp_stack[self._stack_pos], exp)
end

-- equi
function cond_exp_index:eq(key, val)
    self:_set_exp({[key] = val})
    return self
end

-- not equi
function cond_exp_index:ne(key, val)
    self:_set_exp({[key] = {["$ne"] = val}})
    return self
end

-- great than
function cond_exp_index:gt(key, val)
    self:_set_exp({[key] = {["$gt"] = val}})
    return self
end

-- equi or great than
function cond_exp_index:gte(key, val)
    self:_set_exp({[key] = {["$gte"] = val}})
    return self
end

-- less than
function cond_exp_index:lt(key, val)
    self:_set_exp({[key] = {["$lt"] = val}})
    return self
end

-- equi or less than
function cond_exp_index:lte(key, val)
    self:_set_exp({[key] = {["$lte"] = val}})
    return self
end

-- not in set
function cond_exp_index:nin(key, li)
    if type(li) ~= "table" then
        li = {li}
    end
    self:_set_exp({[key] = {["$nin"] = li}})
    return self
end

-- in set
function cond_exp_index:inn(key, li)
    if type(li) ~= "table" then
        li = {li}
    end
    self:_set_exp({[key] = {["$in"] = li}})
    return self
end

-- key exists
function cond_exp_index:exists(key)
    self:_set_exp({[key] = {["$exists"] = true}})
    return self
end

-- key not exists
function cond_exp_index:nexits(key)
    self:_set_exp({[key] = {["$exists"] = false}})
    return self
end

-- and clause
function cond_exp_index:And(clause)
    local ret = self:_clause(clause)
    self:_set_exp({["$and"] = ret})
    return self
end

-- or clause
function cond_exp_index:Or(clause)
    local ret = self:_clause(clause)
    self:_set_exp({["$or"] = ret})
    return self
end

local _M = {}

-- BaaS legacy style
function _M.simp()
    -- TODO: BaaS condition style implement
end

-- structure express style
function _M.exp()
    return cond_exp_meta.create()
end

return _M
