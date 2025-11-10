# Zenoh Router 集群部署总结

## 项目概述

本项目成功部署了一个包含10个Zenoh路由器的单向链式拓扑结构，用于测试和演示Pub/Sub消息路由功能。

## 1. Router配置文件生成

### 配置文件列表

总共生成了10个路由器配置文件，采用单向链式连接：

| 配置文件 | 端口 | 路由器ID | 连接目标 |
|---------|------|----------|----------|
| r1.json5 | 7447 | `11111111111111111111111111111111` | 无（起点） |
| r2.json5 | 7448 | `22222222222222222222222222222222` | r1 (7447) |
| r3.json5 | 7449 | `33333333333333333333333333333333` | r2 (7448) |
| r4.json5 | 7450 | `44444444444444444444444444444444` | r3 (7449) |
| r5.json5 | 7451 | `55555555555555555555555555555555` | r4 (7450) |
| r6.json5 | 7452 | `66666666666666666666666666666666` | r5 (7451) |
| r7.json5 | 7453 | `77777777777777777777777777777777` | r6 (7452) |
| r8.json5 | 7454 | `88888888888888888888888888888888` | r7 (7453) |
| r9.json5 | 7455 | `99999999999999999999999999999999` | r8 (7454) |
| r10.json5 | 7456 | `10101010101010101010101010101010` | r9 (7455) |

## 2. 测试

### 启动router集群

```bash
./start_routers.sh
./view_logs.sh r1
```

### z_sub 连接r10

启动z_sub, sub了三个topic：

```shell
cargo run --example z_sub -- -c ./z_sub_config.json5 --keys "demo/example/t1" --keys "test/t2" --keys "my/topic/t3"
   Compiling zenoh v1.3.3 (/Users/john/Projects/zenoh/zenoh)
   Compiling zenoh-ext v1.3.3 (/Users/john/Projects/zenoh/zenoh-ext)
   Compiling zenoh-examples v1.3.3 (/Users/john/Projects/zenoh/examples)
    Finished `dev` profile [unoptimized + debuginfo] target(s) in 4.01s
     Running `target/debug/examples/z_sub -c ./z_sub_config.json5 --keys demo/example/t1 --keys test/t2 --keys my/topic/t3`
Opening session...
Declaring Subscriber on 'demo/example/t1'...
Declaring Subscriber on 'test/t2'...
Declaring Subscriber on 'my/topic/t3'...
Press CTRL-C to quit...
Subscribed to 3 key expressions: [ke`demo/example/t1`, ke`test/t2`, ke`my/topic/t3`]
```

### z_pub 连接r1

启动时声明一个publisher，然后向这个topic发送消息：

```shell
Opening session...
Declaring Publisher on 'demo/example/t1'...
Press CTRL-C to quit...
Putting Data ('demo/example/t1': '[   0] Pub from Rust!')...
Putting Data ('demo/example/t1': '[   1] Pub from Rust!')...
Putting Data ('demo/example/t1': '[   2] Pub from Rust!')...
```

### 此时r1的日志输出显示了所有route table

```log
2025-09-11T05:56:10.560481Z  INFO rx-1 ThreadId(07) zenoh::net::routing::hat::router::pubsub: Router subs: demo/example/t1
@/11111111111111111111111111111111/router/config/**
test/t2
@/55555555555555555555555555555555/router/config/**
@/66666666666666666666666666666666/router/config/**
@/77777777777777777777777777777777/router/config/**
@/44444444444444444444444444444444/router/config/**
@/10101010101010101010101010101010/router/config/**
@/99999999999999999999999999999999/router/config/**
my/topic/t3
@/22222222222222222222222222222222/router/config/**
@/33333333333333333333333333333333/router/config/**
@/88888888888888888888888888888888/router/config/**
```

### 结论

z_sub声明的subscribe topic，经过r10传播到了r1。

### PlantUML连接拓扑图

```plantuml
@startuml
!theme plain
title Zenoh Router 完整系统拓扑结构（包含Publisher和Subscriber）

skinparam linetype ortho
skinparam rectangle {
  BorderColor #2266AA
  BackgroundColor #E8F2FF
  Shadowing false
}

skinparam actor {
  BorderColor #AA2222
  BackgroundColor #FFE8E8
  Shadowing false
}

actor z_pub as pub
rectangle r1 as r1
rectangle r2 as r2
rectangle r3 as r3
rectangle r4 as r4
rectangle r5 as r5
rectangle r6 as r6
rectangle r7 as r7
rectangle r8 as r8
rectangle r9 as r9
rectangle r10 as r10
actor z_sub as sub


pub --> r1 : 发布消息\n连接到r1\ntopic: demo/example/t1
r1 --> r2 : TCP连接\n单向路由
r2 --> r3 : TCP连接\n单向路由
r3 --> r4 : TCP连接\n单向路由
r4 --> r5 : TCP连接\n单向路由
r5 --> r6 : TCP连接\n单向路由
r6 --> r7 : TCP连接\n单向路由
r7 --> r8 : TCP连接\n单向路由
r8 --> r9 : TCP连接\n单向路由
r9 --> r10 : TCP连接\n单向路由
r10 --> sub : 传递消息\n连接到r10\n订阅者接收

note top of pub
**z_pub 发布者**
• 连接到r1路由器
• 发布topic: demo/example/t1
• 定期发送消息
• 示例消息: "[N] Pub from Rust!"
end note

note bottom of sub
**z_sub 订阅者**
• 连接到r10路由器
• 订阅3个topic:
  - demo/example/t1
  - test/t2
  - my/topic/t3
• 异步处理多个订阅
• 支持多key表达式
end note

note top of r1
**起点路由器**
ID: 11111111111111111111111111111111
监听: tcp/0.0.0.0:7447
接收发布者消息
无上游连接
end note

note bottom of r10
**终点路由器**
ID: 10101010101010101010101010101010
监听: tcp/0.0.0.0:7456
连接到订阅者
连接到: r9 (127.0.0.1:7455)
end note

note right of r5
**消息传播路径:**
• Publisher → r1 → r2 → r3 → r4 → r5 → r6 → r7 → r8 → r9 → r10 → Subscriber
• 订阅信息反向传播到所有路由器
• 单向链式结构便于观察路由过程
• 聚合策略优化路由表
end note

note left of r6
**路由表传播:**
当z_sub订阅topic时，订阅信息会从r10反向传播到r1，在r1的路由
表中可以看到所有订阅者信息：
- demo/example/t1
- test/t2
- my/topic/t3
以及各路由器的ID
end note

@enduml
```

## 1.1 配置文件结构特点

每个配置文件包含以下关键配置：

```json5
{
  mode: "router",                    // 路由器模式
  id: "unique_identifier",          // 唯一标识符
  listen: {
    endpoints: ["tcp/0.0.0.0:port"]  // 监听端口
  },
  connect: {
    endpoints: ["tcp/127.0.0.1:upstream_port"]  // 连接上游
  },
  scouting: {
    multicast: { enabled: false }   // 禁用多播发现
  },
  queries_default_timeout: 10000    // 查询超时时间
}
```

## 3. 部署脚本

### 3.1 主启动脚本: `start_routers.sh`

**功能特性：**
- 后台启动10个路由器
- 每个路由器日志输出到独立文件
- 自动创建日志目录
- 进程管理（PID文件保存）
- 启动状态检查和报告
- 自动生成辅助脚本

**使用方法：**

```bash
# 确保zenohd已编译
cargo build --manifest-path zenohd/Cargo.toml

# 启动所有路由器
./start_routers.sh
```

**脚本核心逻辑：**

```bash
# 配置文件和对应关系
CONFIGS=("r1.json5" "r2.json5" "r3.json5" "r4.json5" "r5.json5"
         "r6.json5" "r7.json5" "r8.json5" "r9.json5" "r10.json5")

# 为每个配置文件创建独立的日志和PID
for i in {0..9}; do
    CONFIG="${CONFIGS[$i]}"
    LOG_FILE="$LOG_DIR/${CONFIG%.json5}.log"
    PID_FILE="$LOG_DIR/${CONFIG%.json5}.pid"
    
    # 后台启动路由器
    nohup ./target/debug/zenohd -c "$CONFIG" > "$LOG_FILE" 2>&1 &
    echo $! > "$PID_FILE"
done
```

### 3.2 停止脚本: `stop_routers.sh`

**功能特性：**
- 通过PID文件优雅停止路由器
- 清理相关进程
- 删除PID文件

**使用方法：**

```bash
# 停止所有路由器
./stop_routers.sh
```

### 3.3 日志查看脚本: `view_logs.sh`

**功能特性：**

- 支持查看所有路由器日志
- 支持查看特定路由器日志
- 实时跟踪日志输出

**使用方法：**

```bash
# 查看所有日志（实时）
./view_logs.sh

# 查看特定路由器日志
./view_logs.sh r1
./view_logs.sh r10

# 列出可用日志文件
./view_logs.sh list
```

## 4. 日志系统

### 4.1 日志文件结构

```log
logs/
├── r1.log      # 路由器1日志 (端口7447)
├── r1.pid      # 路由器1进程ID
├── r2.log      # 路由器2日志 (端口7448)
├── r2.pid      # 路由器2进程ID
├── r3.log      # 路由器3日志 (端口7449)
├── r3.pid      # 路由器3进程ID
├── r4.log      # 路由器4日志 (端口7450)
├── r4.pid      # 路由器4进程ID
├── r5.log      # 路由器5日志 (端口7451)
├── r5.pid      # 路由器5进程ID
├── r6.log      # 路由器6日志 (端口7452)
├── r6.pid      # 路由器6进程ID
├── r7.log      # 路由器7日志 (端口7453)
├── r7.pid      # 路由器7进程ID
├── r8.log      # 路由器8日志 (端口7454)
├── r8.pid      # 路由器8进程ID
├── r9.log      # 路由器9日志 (端口7455)
├── r9.pid      # 路由器9进程ID
├── r10.log     # 路由器10日志 (端口7456)
└── r10.pid     # 路由器10进程ID
```

### 4.2 日志查看命令

```bash
# 实时查看所有路由器日志
tail -f logs/*.log

# 查看特定路由器日志
tail -f logs/r1.log
tail -f logs/r5.log

# 查看路由器运行状态
ps aux | grep "target/debug/zenohd"

# 检查所有PID文件是否存在
ls -la logs/*.pid
```

## 5. 测试用例增强

### 5.1 z_sub.rs 多Key表达式支持

**改进内容：**

- 支持订阅多个key表达式
- 异步并发处理多个订阅者
- 消息来源标识和追踪

**新增功能：**

```rust
// 支持多个key表达式
#[arg(short, long, default_values = &["demo/example/**", "test/**"])]
keys: Vec<KeyExpr<'static>>,
```

**使用方法：**

```bash
# 默认订阅两个key表达式
cargo run --example z_sub

# 订阅多个key表达式
cargo run --example z_sub -- --keys "demo/example/**" --keys "test/**" --keys "my/topic/*"

# 短格式
cargo run --example z_sub -- -k "demo/**" -k "test/**"
```

## 6. 总结

### 6.1 项目成果

1. ✅ **成功创建10个router配置文件**，采用单向链式拓扑
2. ✅ **实现完整的部署脚本系统**，包括启动、停止、日志查看
3. ✅ **增强测试工具**，支持多key表达式订阅
4. ✅ **建立完善的日志系统**，便于调试和监控
5. ✅ **提供详细的文档说明**，包含部署流程和测试方法
