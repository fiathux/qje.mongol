qje.mongol Mongo 驱动
=======================

qje.mongol 是从 resty.mongol 的分支项目，它的最终目的是沿用 cosocket 的开发
思路，基于 OpenResty 重写整套驱动，并支持到 Mongo 4.0 以上的更多特性。

中短期目标一览：

1. 调整API结构，重新设计带有自主连接池管理以及标准化访问特征的高级API
1. 对现有CRUD实现进行全面单元测试，尤其是压力测试，验证其生产环境的可行性
1. 补充使用文档资料
1. 基于 C 模块重写 BSON 序列化机制，彻底解决既有的 BSON Bug
1. 重新整理源码结构，重新集成 BOSN
1. 对 MongoDB Wire Protocol 进行重新抽象

qje.mongodb 高级API使用说明
============================

qje.mongodb 是针对 qje.mongol 的一个高级封装，由于 qje.mongol 源自 resty.mongol
在 API 层面较为底层，而且代码风格陈旧且有许多非良构设计。因此我们使用
qje.mongodb 重新进行上层封装以实现一下目标：

1. 高内聚结构，上层 API 有高度的封装独立性，并且将逐渐取代 qje.mongol 使用的全
局成员
1. 更加统一的接口形式和更加简洁的调用
1. 自动接驳连接池和和自动主从切换
1. 使用 MongoDB 风格 URI 连接
1. 链式语法的 query 条件生成器

## qje.mongodb 调用生命周期

```
 Init      | Session
-----------|-----------------------------
 cluster --+--> conn --> database --> collection
```

在 OpenResty 初始化阶段，开发者可以预先加载 MongoDB 配置获得 cluster 对象。

而到了业务响应阶段，首先从 cluster 对象获得连接池中已经连接 Mongo 的 conn 对象；

conn 对象可以生成抽象的 database 对象，database 再生成抽象的 collection 对象即
可正常访问数据。

collection 对象目前已经初步支持 CRUD 所必须的操作命令。

## API 参考

### 生成 cluster 对象

```lua
-- 目前高级 API 对 qje.mongol 和全局命名空间有强依赖，必须确保这些东西预先正确加载
qje = {}
local restymongol = require("qje.mongol")

local mongo = require("qje.mongodb")
local cluster = mongo.cluster("mongodb://your_name:your_passwd@your_host/default_db?parameters")
```

除了使用 Mongo URI，cluster 也可以使用一个 table 进行初始化，他们包含如下字段：

- hosts : Mongo 主机的列表，每个列表单元的格式为 `{host=your_host, port=connect_port}`
- user : （可选）登陆用户名
- passwd : （可选）登陆用户名
- dbname : （可选）默认 database 名称
- parameter : (可选) MongoDB 规定的一些标准连接参数

parameter 目前支持如下参数：

- connectTimeoutMS : 连接或读写 Mongo 的超时时间（毫秒），默认设置为1000
- socketTimeoutMS : 读写 Mongo 的超时时间
- maxPoolSize : 连接池最大连接数，默认值为100
- waitQueueMultiple : 连接池满后的最大等待队列，默认值为100
- maxIdleTimeMS : 连接在连接池内的最大生命周期，默认为60000
- authSource : 认证源 databse，默认为 admin
- authMechanism : 认证加密方式，目前只支持 "SCRAM-SHA-1"

### 获得 Mongo 连接

```lua
local conn, err = cluster:connect()
if not conn then
  -- process error
end
```

### 回收 Mongo 连接

```lua
local conn, err = cluster:set_keepalive()
if not conn then
  -- process error
end
```

该方法主要针对连接池，由于 OpenResty 的机制，连接只有在用完后才能装入连接池，因
此需要调用该方法来实现连接复用。

如果只是希望连接自动 close，不加入连接池，则无需调用该方法，会话结束后让
OpenResty 自己回收连接即可。

### 获得 database 对象

```lua
-- 注意一些保留函数的名字不能用这种方式获得
local db = conn.your_db_name
```

或者：

```lua
-- 可以支持任何合法的 database 名称
local db = conn("your_db_name")

-- 获得默认 database
local db = conn()
```

### 获得 collection 对象

```lua
-- 保留函数的名字不能用这种方式获得
local coll = db.your_collection_name
```

或者：

```lua
-- 可以支持任何合法的 collection 名称
local coll = db("your_collection_name")
```

### 获得 databases 列表

```lua
local dblist = conn.databases()
```

### 获得 collections 列表(实验功能)

```lua
local coll_list = db.collections()
```

### 查询数据

```lua
-- 单条
local result, err = coll:find_one(condition, fieldfilter)

-- 结果集
local cur_iter = coll:find(condition, fieldfilter, options)
for index, value = cur_iter() do
  -- enmu data
end
```

condition 为 Mongo 风格的查询过滤器，由于 mongo 的过滤器书写复杂且抽象，开发者
也可以传入一个函数，使用我们提供的查询条件生成器语法，以更贴近 Lua 开发者的编码
习惯生成查询条件（见后文）

fieldfilter （可选）可以传入字段过滤器，要求 Mongo 只返回文档的特定字段，参考
Mongo 官方文档：https://docs.mongodb.com/compass/current/query/project/#query-bar-project

options （可选）为一个 table 包含一些附加的查询选项，支持如下字段：

- limit : 限制取回的结果集数量，近似 SQL 的 limit 子句
- skip : 结果集中跳过的条目数量，近似 SQL 的 offset 子句
- orderby : 用一个表设置排序字段，字段名为表的 key，表的 value 为 1 时按升序，
-1 时为降序

### 插入数据

```lua
local ok, err = coll:insert(datalist, options)
```

datalist 为需要插入的数据列表

options （可选）为一个 table 包含附加选项，支持如下字段：

- verify : 为 false 时，程序不对插入结果进行检查，不管成功和失败都返回 -1，可以
提执行询速度，默认为 true
- ignore\_err : 为 true 时，当某一条数据插入失败时，其他数据继续执行插入，不会
因此报错中断，默认为 false

### 更新数据

```lua
local ok, err = coll:update(condition, update, options)
```
condition 为 Mongo 风格的查询过滤器，和 find 一样，可以传入函数使用查询条件生成
器。

update 为需要更新的文档内容。

options （可选）为一个 table 包含一些附加的更新选项，支持如下字段：

- verify : 为 false 时，程序不对更新结果进行检查，不管成功和失败都返回 -1，默认
为 true
- single : 为 true 时，只修改符合条件的第一个文档，默认为 false
- upsert : 为 true 时，如果没有找到符合条件的文档，则执将更新操作视为插入

### 删除数据

```lua
local ok, err = coll:delete(condition, options)
```

condition 为 Mongo 风格的查询过滤器，和 find 一样，可以传入函数使用查询条件生成
器。

options （可选）为一个 table 包含一些附加的删除选项，支持如下字段：

- verify : 为 false 时，程序不对删除结果进行检查，不管成功和失败都返回 -1，默认
为 true
- single : 为 true 时，只删除符合条件的第一个文档，默认为 false

### 查询文档总数

```lua
local ok, err = coll:count(condition)
```

condition 为 Mongo 风格的查询过滤器，和 find 一样，可以传入函数使用查询条件生成
器。

## Mongo 查询过滤条件生成器

高级 API 提供一种 Lua 函数式风格的查询条件生成方法，可以取代文档方式表达的
Mongo 查询过滤器。

以查询数据为例：

```lua
-- 传入一个函数来使用查询条件生成器，即传入参数“c”
-- 下面内容相当于 {$and:[{"gender":"male"}, "age":{$lt:50}]}
local cond_proc = function(c)
  return c:And(function(c)
    return c:eq("gender", "male"):lt("age", 50)
  end)
end
local cur_iter = coll:find(cond_proc, fieldfilter, options)
```

生成采用链式语法，可以将各种条件直接叠加在一起：

``` lua
-- 准备了一连串条件表达式
-- a == 1
-- b <= 10
-- c > 100
-- exists d
local clause = function(c)
  return c:eq("a", 1):lte("b", 10):gt("c":100):exists("d")
end
```

然后可以用逻辑符号将这些表达式串接起来：

```lua
-- and 连接成 a == 1 and b <= 10 and c > 100 and exists d
function (c)
  c:And(clause)
end

-- and 连接成 a == 1 or b <= 10 or c > 100 or exists d
function (c)
  c:Or(clause)
end
```

可以组合出非常复杂的逻辑：

```lua
-- a == 1, b <= 10
local clause_a = function(c)
  return c:eq("a", 1):lte("b", 10)
end

-- c > 100, d < 200
local clause_b = function(c)
  return c:gt("c", 100):lt("d", 200)
end

-- a == 1 and b <= 10, c > 100 and d < 200
local clause_c = function(c)
  return c:And(clause_a):And(clause_b)
end

-- (a == 1 and b <= 10) or (c > 100 and d < 200), name != "except"
local clause_d = function(c)
  return c:Or(clause_c):neq("name", "except")
end

-- ((a == 1 and b <= 10) or (c > 100 and d < 200)) and name != "except"
local cond_proc = function(c)
  return c:And(clause_d)
end
local cur_iter = coll:find(cond_proc, fieldfilter, options)
```

一个表达式串没有指定任何逻辑符号的时候，默认使用或（Or）进行连接：

```lua
-- a > 10 or b == 5 or c == 3
local cond_proc = function(c)
  return c:gt("a",10):eq("b",5):eq("c",3)
end
local cur_iter = coll:find(cond_proc, fieldfilter, options)
```

### 支持的过滤器表达式函数

| 函数 | 对应 Mongo Operator | 说明     |
|------|---------------------|----------|
| eq   | $eq                 | 等于     |
| neq  | $neq                | 不等于   |
| lt   | $lt                 | 小于     |
| lte  | $lte                | 小于等于 |
| gt   | $gt                 | 大于     |
| gte  | $gte                | 大于等于 |
| inn  | $in                 | 包含于集合 |
| nin  | $nin                | 不包含于集合 |
| exists| $exists , true     | 字段存在 |
| nexists| $exists , false   | 字段不存在|

### 支持的逻辑连接函数

| 函数 | 对应 Mongo Operator | 说明     |
|------|---------------------|----------|
| And  | $and                | 与       |
| Or   | $or                 | 或       |

