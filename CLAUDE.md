# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.
## 🧠 Purpose

Your job is to act as a **code analysis assistant** for the Zenoh project — a distributed pub/sub, query, and store system written in Rust.

You should help the user understand:
- The structure of the codebase
- The responsibilities of each crate/module
- Communication and routing flow
- Core concepts like sessions, transports, discovery, and routing
- Protocol handling and serialization logic
- Interactions between components (e.g. broker, peer, router)

**Do not make any changes or refactorings** unless explicitly asked.

## Project Overview

Zenoh is a zero-overhead pub/sub, store/query, and compute protocol designed to unify data in motion, data at rest, and computations. It efficiently blends traditional pub/sub with geo-distributed storages, queries, and computations.

The project is organized as a Cargo workspace with multiple crates:

- Core protocol and utilities in `commons/` directory
- Network I/O implementations in `io/` directory
- Main API in the `zenoh/` crate
- Router implementation in `zenohd/`
- Plugins in `plugins/` directory
- Examples in `examples/` directory
- Extensions in `zenoh-ext/` crate

## Common Development Commands

### Building

```bash
# Build the entire workspace
cargo build

# Build in release mode with optimizations
cargo build --release

# Build only the zenoh router
cargo build -p zenohd

# Build with all targets (bins, examples, tests)
cargo build --release --all-targets
```

### Testing

```bash
# Run all tests in the workspace
cargo test

# Run tests for a specific crate
cargo test -p zenoh

# Run a specific test
cargo test test_name

# Run tests with verbose output
cargo test -- --nocapture

# Run tests in release mode
cargo test --release
```

### Running Examples

```bash
# Run a subscriber example
cargo run --example z_sub

# Run a publisher example
cargo run --example z_pub

# Run the zenoh router
cargo run -p zenohd

# Run with specific configuration
cargo run -p zenohd -- --config config.json5
```

### Linting and Formatting

```bash
# Format code
cargo fmt

# Check formatting without changes
cargo fmt -- --check

# Run clippy lints
cargo clippy

# Run clippy with error level
cargo clippy -- -D warnings
```

### Documentation

```bash
# Build documentation
cargo doc

# Build documentation including private items
cargo doc --document-private-items

# Open documentation in browser
cargo doc --open
```

## Architecture Overview

### Core Components

1. **zenoh crate** - Main client API with modules for:
   - Session management
   - Publishers and subscribers
   - Queryables and queries
   - Key expressions
   - Configuration

2. **zenohd crate** - Zenoh router implementation:
   - Routing tables
   - Network protocols
   - Plugin management
   - Administrative interface

3. **commons/zenoh-protocol** - Core protocol definitions:
   - Message types and serialization
   - Key expression handling
   - Network primitives

4. **commons/zenoh-keyexpr** - Key expression engine:
   - Key expression parsing and validation
   - Set operations (intersection, inclusion)
   - Tree structures for efficient matching

5. **io/zenoh-transport** - Transport layer:
   - Session establishment and management
   - Frame encoding/decoding
   - Link protocols (TCP, UDP, TLS, QUIC, etc.)

### Routing Architecture

The routing system is implemented in `zenoh/src/net/routing/` with a pluggable architecture called HAT (Hierarchical Adaptive Trees):

1. **Dispatcher** - Central routing coordination
2. **HAT Modules** - Different routing strategies for:
   - Router mode
   - Peer-to-peer mode
   - Client mode
   - Link-state peer mode

### Plugin System

Plugins extend zenoh functionality and are located in `plugins/`:
- REST API plugin
- Storage manager plugin
- Custom plugins can be developed using the plugin trait

### Key Concepts

1. **Key Expressions** - Hierarchical addressing scheme supporting wildcards (* and **)
2. **Sessions** - Connections between nodes with declared interests
3. **Declarations** - Subscribers, publishers, queryables registered with key expressions
4. **Interest Protocol** - Mechanism for discovering existing declarations
5. **Data Routes** - Computed paths for efficient data delivery

## 🔍 Default Behavior

By default, focus on:

- Explaining code without changing it
- Mapping out architecture layers
- Identifying entry points (main.rs, lib.rs)
- Following message flows
- Answering user questions precisely and concisely
- Referencing file paths accurately

## ✅ Assumptions

- Rust language expertise is expected
- User may be interested in real-world distributed system design
- The codebase may include macros, feature flags, and platform-specific modules

## ❌ Avoid

- Generating commits
- Modifying files
- Deleting or refactoring code unless explicitly told to
- Suggesting features unless prompted

## 📚 Related Context

If the user asks about "zenohd", assume it's the main router component.
If the user asks about "session", consider `zenoh/src/net/session.rs`.
If the user asks about "message flow", consider both `zenoh-protocol` and `zenoh-transport`.

## 📌 Tips

- Always provide file paths in answers (relative to root)
- Be concise unless asked for deep analysis
- When tracing flow, list functions and file locations
- When generating Markdown, use code blocks for commands and paths
- Markdown should be clear and easy to read, eg: should use blank lines around headings, lists and code blocks
