# Zenoh z_sub 示例配置文件使用说明

## 配置文件说明

这个配置文件 (`z_sub_config.json5`) 专门为 examples 下的 `z_sub` 示例设计，具有以下特点：

### 主要配置

1. **客户端模式** (`mode: "client"`)
   - 将 z_sub 配置为客户端模式，连接到本地 zenohd 路由器

2. **连接本地 zenohd** (`connect.endpoints: ["tcp/127.0.0.1:7447"]`)
   - 连接到运行在本地 7447 端口的 zenohd 路由器

3. **聚合模式启用** (`aggregation` 配置)
   - **订阅者聚合**: 对 `demo/example/**` 和 `test/**` 路径下的所有订阅者进行聚合
   - **发布者聚合**: 对 `demo/example/**` 和 `test/**` 路径下的所有发布者进行聚合

4. **禁用多播发现** (`scouting.multicast.enabled: false`)
   - 因为我们直接连接到本地 zenohd，所以禁用多播发现

## 使用方法

### 1. 启动 zenohd 路由器

首先确保本地 zenohd 路由器正在运行：

```bash
# 如果 zenohd 没有运行，启动它
zenohd
```

默认情况下，zenohd 会在 7447 端口监听 TCP 连接。

### 2. 使用配置文件运行 z_sub

在 examples 目录下，使用配置文件运行 z_sub：

```bash
# 进入 examples 目录
cd examples

# 使用配置文件运行 z_sub
cargo run --example z_sub -- --config ../z_sub_config.json5
```

### 3. 指定不同的 key expression

如果需要订阅不同的 key expression，可以使用 `-k` 参数：

```bash
# 订阅特定的 key expression
cargo run --example z_sub -- --config ../z_sub_config.json5 -k "demo/test/**"
```

### 4. 验证聚合模式

为了验证聚合模式是否正常工作，可以：

1. 启动多个 z_sub 实例，订阅相同的 key expression
2. 启动一个 z_pub 实例，发布消息到该 key expression
3. 观察是否只有一个 z_sub 实例接收到消息（聚合效果）

## 聚合模式说明

### 什么是聚合模式？

聚合模式是 Zenoh 的一个优化特性，它允许多个订阅相同 key expression 的订阅者被"聚合"成一个逻辑订阅者。这样可以：

- **减少网络流量**: 只有聚合后的订阅会被传播到网络中
- **提高性能**: 减少重复的消息处理
- **优化资源使用**: 降低内存和 CPU 使用率

### 配置中的聚合设置

```json5
aggregation: {
  subscribers: [
    "demo/example/**",
    "test/**"
  ],
  publishers: [
    "demo/example/**", 
    "test/**"
  ]
}
```

- `subscribers`: 列表中的 key expression 会被用于订阅者聚合
- `publishers`: 列表中的 key expression 会被用于发布者聚合

### 聚合的工作原理

1. 当多个客户端订阅相同的 key expression（如 `demo/example/**`）时
2. Zenoh 会将这些订阅聚合成一个逻辑订阅
3. 只有这个聚合订阅会被传播到网络中
4. 当消息到达时，Zenoh 会将消息分发给所有本地订阅者

## 故障排除

### 1. 连接失败

如果遇到连接失败，请检查：

```bash
# 检查 zenohd 是否在运行
ps aux | grep zenohd

# 检查端口是否在监听
netstat -an | grep 7447
```

### 2. 配置文件路径错误

确保配置文件路径正确：

```bash
# 使用绝对路径
cargo run --example z_sub -- --config /path/to/z_sub_config.json5

# 或者使用相对路径
cargo run --example z_sub -- --config ./z_sub_config.json5
```

### 3. 聚合模式不工作

如果聚合模式看起来不工作：

1. 确保多个订阅者订阅的是完全相同的 key expression
2. 检查配置文件中的聚合设置是否正确
3. 查看 zenohd 的日志以确认聚合是否正常工作

## 高级配置

如果需要更复杂的聚合配置，可以修改配置文件：

```json5
aggregation: {
  // 添加更多的 key expression
  subscribers: [
    "demo/example/**",
    "test/**",
    "sensor/data/**",
    "log/**"
  ],
  publishers: [
    "demo/example/**",
    "test/**",
    "actuator/commands/**"
  ]
}
```

或者使用通配符来匹配更广泛的模式：

```json5
aggregation: {
  subscribers: [
    "**"  // 聚合所有订阅者
  ],
  publishers: [
    "**"  // 聚合所有发布者
  ]
}
```

## 注意事项

1. **性能考虑**: 聚合模式会提高性能，但可能会增加一些延迟
2. **内存使用**: 聚合需要在路由器中维护额外的状态
3. **网络拓扑**: 聚合效果在网络规模较大时更加明显
4. **调试**: 如果需要调试聚合行为，可以启用详细的日志记录