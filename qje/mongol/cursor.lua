local t_insert = table.insert
local t_remove = table.remove
local t_concat = table.concat
local strbyte = string.byte
local strformat = string.format


local cursor_methods = { }
local cursor_mt = { __index = cursor_methods }

--local function new_cursor(col, query, returnfields, num_each_query)
local function new_cursor(col, query, returnfields, limit, skip)
    return setmetatable ( {
            col = col ;
            query = query ;
            returnfields = returnfields ;
            
            id = false ;
            results = { } ;

            done = false ;
            i = 0;
            buf_i = 0;
            limit_n = limit or 0;
            skip_n = skip or 0;

            --num_each = num_each_query;
        } , cursor_mt )
end

cursor_mt.__gc = function( self )
    self.col:kill_cursors({ self.id })
end

cursor_mt.__tostring = function ( ob )
    local t = { }
    for i = 1 , 8 do
        t_insert(t, strformat("%02x", strbyte(ob.id, i, i)))
    end
    return "CursorId(" .. t_concat ( t ) .. ")"
end

function cursor_methods:limit(n)
    assert(n)
    self.limit_n = n
end

function cursor_methods:skip(n)
    assert(n)
    self.skip_n = n;
end

--[=[function cursor_methods:sort(sort_list)
    --[[sort = {};
    for k, v in ipairs(sort_list) do
        sort[k - 1] = v;
    end
    ]]--
    self.query["$orderby"] = sort_list;
end]=]



function cursor_methods:next()
    if self.limit_n > 0 and self.i >= self.limit_n then return nil end
    local v = self.results [ self.buf_i + 1 ]
    if v ~= nil then
        self.i = self.i + 1
        self.buf_i = self.buf_i + 1
        --self.results [ self.i ] = nil
        return self.i , v
    end

    print(self.i)
    if self.done then return nil end

    print("Paging")
    local t
    if not self.id then
        self.id, self.results, t = self.col:query(self.query, 
                        self.returnfields, self.skip_n, self.limit_n)
        if self.id == "\0\0\0\0\0\0\0\0" then
            self.done = true
        end
        print(#self.results)
    else
        self.id, self.results, t = self.col:getmore(self.id, 
                        self.limit_n, self.i)
        if self.id == "\0\0\0\0\0\0\0\0" then
            self.done = true
        elseif t.CursorNotFound then
            self.id = false
        end
        print(#self.results)
    end
    self.buf_i = 0
    return self:next ( )
end

function cursor_methods:pairs( )
    return self.next, self
end

return new_cursor
