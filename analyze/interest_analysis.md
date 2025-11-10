# Zenoh 订阅 Interest 传递过程分析

## 1. 概述

在 Zenoh 中，当一个节点想要订阅某个主题时，它不仅需要本地注册这个订阅，还需要将其传播到整个网络中，以便其他节点知道有新的订阅者加入。这个过程通过 Interest 机制来实现。

## 2. 核心概念

### 2.1 Interest 消息
Interest 消息是 Zenoh 协议中用于请求传输特定类型声明的消息。对于订阅而言，Interest 消息用来通知网络中有新的订阅者加入。

### 2.2 Interest 模式
Interest 有四种模式：
- `Final`: 结束 Interest
- `Current`: 请求当前已存在的声明
- `Future`: 请求未来的新声明
- `CurrentFuture`: 同时请求当前和未来的声明

### 2.3 Interest 选项
对于订阅，主要使用的选项包括：
- `SUBSCRIBERS`: 表示对订阅者声明感兴趣
- `KEYEXPRS`: 表示对键表达式声明感兴趣

## 3. 本地注册与网络声明的判断

### 3.1 Locality 枚举
Zenoh 使用 `Locality` 枚举来区分订阅的范围：

```rust
pub enum Locality {
    SessionLocal,  // 仅限本地会话
    Remote,        // 仅限远程
    Any,           // 任何位置（默认值）
}
```

### 3.2 判断逻辑
是否发送网络声明的关键判断在 `register_subscriber` 函数中：

```rust
let declared_sub = origin != Locality::SessionLocal;
```

这意味着：
- 如果 `origin` 是 `SessionLocal`，则只进行本地注册，不发送网络声明
- 如果 `origin` 是 `Remote` 或 `Any`，则既进行本地注册又发送网络声明

### 3.3 默认行为
由于 `Locality` 的默认值是 `Any`，所以默认情况下订阅会同时进行本地注册和网络声明。

### 3.4 显式设置
用户可以通过 `allowed_origin` 方法显式设置订阅的范围：

```rust
session
    .declare_subscriber("key/expression")
    .allowed_origin(Locality::SessionLocal)  // 仅本地订阅
    .await
    .unwrap();
```

## 4. 订阅 Interest 传递流程

### 4.1 创建订阅
当用户调用 `session.declare_subscriber("key/expression")` 时，会触发以下步骤：

1. **本地注册**: 在本地会话状态中注册订阅者信息
2. **声明发送**: 如果不是仅本地订阅，则向网络发送声明消息

```rust
// 在 declare_subscriber_inner 函数中
if let Some(key_expr) = declared_sub {
    let primitives = state.primitives()?;
    drop(state);
    let wire_expr = self.optimize_nonwild_prefix(&key_expr)?;

    primitives.send_declare(&mut Declare {
        interest_id: None,
        ext_qos: declare::ext::QoSType::DECLARE,
        ext_tstamp: None,
        ext_nodeid: declare::ext::NodeIdType::DEFAULT,
        body: DeclareBody::DeclareSubscriber(DeclareSubscriber { id, wire_expr }),
    });
}
```

### 4.2 Publisher 的 Interest 发送
更有趣的是，当创建一个 Publisher 时，它会自动发送一个 Interest 来获取现有的订阅者信息：

```rust
// 在 declare_publisher_inner 函数中
primitives.send_interest(&mut Interest {
    id,
    mode: InterestMode::CurrentFuture,
    options: InterestOptions::KEYEXPRS + InterestOptions::SUBSCRIBERS,
    wire_expr: Some(res.to_wire(self).to_owned()),
    ext_qos: network::ext::QoSType::DEFAULT,
    ext_tstamp: None,
    ext_nodeid: network::ext::NodeIdType::DEFAULT,
});
```

这表明 Publisher 对当前和未来与该键表达式匹配的订阅者声明感兴趣。

### 4.3 Interest 在网络中的传播
当 Interest 消息在网络中的节点间传递时，会发生以下过程：

1. **接收 Interest**: 节点接收到 Interest 消息
2. **匹配检查**: 检查本地是否已有匹配的订阅者
3. **声明转发**: 将现有匹配的订阅者声明发送回请求方
4. **持续监听**: 对于 Future 模式的 Interest，持续监听新订阅者的声明

### 4.4 声明聚合
Interest 还支持声明聚合功能，可以减少网络流量：
```rust
options: InterestOptions::KEYEXPRS + InterestOptions::SUBSCRIBERS + InterestOptions::AGGREGATE
```

当启用聚合时，相似的声明会被合并处理。

## 5. 路由层面的实现

### 5.1 Router 处理
在路由器层面，Interest 的处理分为几个部分：

1. **注册 Interest**: 将远程节点的 Interest 注册到本地表中
2. **匹配现有订阅**: 查找本地已有的匹配订阅并发送给请求方
3. **传播到其他节点**: 将 Interest 转发给网络中的其他节点

### 5.2 声明传播
当一个新的订阅被声明时，系统会检查所有注册的 Interest，如果匹配则将声明发送给对应的节点。

```rust
// 在 pubsub.rs 中的 declare_sub_interest 函数
if mode.current() {
    // 发送匹配的现有订阅声明
    for sub in &hat!(tables).router_subs {
        if sub.matches(res) {
            // 发送声明给感兴趣的节点
            send_declare(...);
        }
    }
}
```

## 6. 生命周期管理

### 6.1 取消订阅
当取消订阅时，会发送 Final 模式的 Interest 来结束对该主题的关注：

```rust
primitives.send_interest(&mut Interest {
    id: pub_state.remote_id,
    mode: InterestMode::Final,
    options: InterestOptions::SUBSCRIBERS,
    wire_expr: None,
    ext_qos: declare::ext::QoSType::DEFAULT,
    ext_tstamp: None,
    ext_nodeid: declare::ext::NodeIdType::DEFAULT,
});
```

### 6.2 超时处理
系统还实现了超时机制来清理未完成的 Interest：

```rust
pub(crate) struct CurrentInterestCleanup {
    tables: Arc<TablesLock>,
    face: Weak<FaceState>,
    id: InterestId,
    interests_timeout: Duration,
}
```

## 7. 总结

Zenoh 的订阅 Interest 传递过程是一个复杂但高效的机制，它确保了：

1. **及时性**: 新的订阅能够快速在整个网络中传播
2. **完整性**: 订阅者能够获得所有现有的匹配发布者信息
3. **效率性**: 通过聚合和其他优化减少网络流量
4. **灵活性**: 通过 Locality 设置控制订阅范围
5. **可靠性**: 通过超时和错误处理保证系统的稳定性

判断是否为"本地注册"的关键在于 `Locality` 参数：
- `SessionLocal`: 仅本地注册，不发送网络声明
- `Remote` 或 `Any` (默认): 既本地注册又发送网络声明

这个机制使得 Zenoh 能够在大规模分布式环境中有效地管理订阅关系，为数据的准确传输提供保障。
