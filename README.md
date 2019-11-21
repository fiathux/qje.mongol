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

