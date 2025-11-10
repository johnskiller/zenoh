//
// Copyright (c) 2023 ZettaScale Technology
//
// This program and the accompanying materials are made available under the
// terms of the Eclipse Public License 2.0 which is available at
// http://www.eclipse.org/legal/epl-2.0, or the Apache License, Version 2.0
// which is available at https://www.apache.org/licenses/LICENSE-2.0.
//
// SPDX-License-Identifier: EPL-2.0 OR Apache-2.0
//
// Contributors:
//   ZettaScale Zenoh Team, <zenoh@zettascale.tech>
//
use clap::Parser;
use zenoh::{key_expr::KeyExpr, Config};
use zenoh_examples::CommonArgs;
use futures::select;
use futures::FutureExt;
use serde_json;

#[tokio::main]
async fn main() {
    // Initiate logging
    zenoh::init_log_from_env_or("error");

    let (mut config, key_exprs, aggregate_keys) = parse_args();

    if let Some(keys) = aggregate_keys {
        let keys_json = serde_json::to_string(&keys).unwrap();
        println!("Enabling aggregation for keys: {}", keys_json);
        config
            .insert_json5("aggregation/subscribers", &keys_json)
            .unwrap();
    }

    println!("Opening session with config {}...", config);
    let session = zenoh::open(config).await.unwrap();

    // 为每个key表达式创建subscriber
    let mut subscribers = Vec::new();
    for key_expr in &key_exprs {
        println!("Declaring Subscriber on '{}'...", &key_expr);
        let subscriber = session.declare_subscriber(key_expr).await.unwrap();
        subscribers.push(subscriber);
    }

    println!("Press CTRL-C to quit...");
    println!("Subscribed to {} key expressions: {:?}", key_exprs.len(), key_exprs);
    
    // 使用select!来处理多个subscriber的消息
    loop {
        let mut futures = Vec::new();
        for (i, subscriber) in subscribers.iter().enumerate() {
            futures.push(subscriber.recv_async().map(move |result| (i, result)).boxed());
        }
        
        select! {
            result = futures::future::select_all(futures).fuse() => {
                let (sample_result, _index, _) = result;
                let (subscriber_index, result) = sample_result;
                match result {
                    Ok(sample) => {
                        // Refer to z_bytes.rs to see how to deserialize different types of message
                        let payload = sample
                            .payload()
                            .try_to_string()
                            .unwrap_or_else(|e| e.to_string().into());

                        print!(
                            ">> [Subscriber {} on '{}'] Received {} ('{}': '{}')",
                            subscriber_index + 1,
                            key_exprs[subscriber_index].as_str(),
                            sample.kind(),
                            sample.key_expr().as_str(),
                            payload
                        );
                        if let Some(att) = sample.attachment() {
                            let att = att.try_to_string().unwrap_or_else(|e| e.to_string().into());
                            print!(" ({})", att);
                        }
                        println!();
                    }
                    Err(e) => {
                        eprintln!("Error on subscriber {}: {}", subscriber_index + 1, e);
                    }
                }
            }
        }
    }
}

#[derive(clap::Parser, Clone, PartialEq, Eq, Hash, Debug)]
struct SubArgs {
    #[arg(short, long, default_values = &["demo/example/**", "test/**"])]
    /// The Key Expressions to subscribe to (multiple values supported).
    keys: Vec<KeyExpr<'static>>,
    #[command(flatten)]
    common: CommonArgs,
    #[arg(long, value_delimiter = ',')]
    /// A comma-separated list of key expressions to aggregate subscriptions for.
    aggregate: Option<Vec<String>>,
}

fn parse_args() -> (Config, Vec<KeyExpr<'static>>, Option<Vec<String>>) {
    let args = SubArgs::parse();
    (args.common.into(), args.keys, args.aggregate)
}
