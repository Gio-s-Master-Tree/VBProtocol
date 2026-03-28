# VBProtocol

Shared networking and protocol library for the VirtualBench iOS ecosystem.

## Overview

VBProtocol provides the complete set of models, codecs, and transport components that VirtualBench clients and servers use to communicate over WebSocket (local) and HTTPS (cloud) channels.

### Requirements

- Swift 6.0+
- macOS 26+ / iOS 19+
- No external dependencies (Foundation, Network, and Combine only)

### Adding to Your Project

Add VBProtocol as a local package dependency:

```swift
// Package.swift
dependencies: [
    .package(path: "../VBProtocol")
]
```

Then import it:

```swift
import VBProtocol
```

## Architecture

### Models

| Type | Description |
|------|-------------|
| `VBMessage` | Top-level protocol message enum with `"type"` discriminator |
| `VBVMStatus` | VM status snapshot (state, hardware config, thumbnail) |
| `VBVMConfiguration` | VM creation parameters with validation |
| `VBDisplayFrame` | Binary video frame (H.264/HEVC NAL units) |
| `VBInputEvent` | Mouse, keyboard, and iOS multi-touch events |
| `VBPerformanceMetrics` | CPU, memory, disk, network, and FPS telemetry |
| `VBAuthModels` | Handshake, challenge/response, session, and permissions |
| `VBCloudModels` | Cloud regions, instance types, provisioning |
| `VBError` | Comprehensive error type with `LocalizedError` conformance |
| `VBDisplayQuality` | Display stream quality levels (low/medium/high/adaptive) |

### Transport

| Type | Description |
|------|-------------|
| `VBConnection` | Actor-based WebSocket manager with auto-reconnect and keepalive |
| `VBServiceDiscovery` | Bonjour/mDNS browser for `_virtualbench._tcp` services |
| `VBCloudConnector` | HTTPS REST client with JWT auth and WebSocket upgrade |
| `VBMessageCodec` | JSON codec for `VBMessage` (text WebSocket frames) |
| `VBFrameCodec` | Binary codec for `VBDisplayFrame` (binary WebSocket frames) |

## Wire Format

### Text Messages (JSON)

All protocol messages use a `"type"` discriminator field with snake_case values:

```json
{
  "type": "hello",
  "payload": {
    "clientName": "VirtualBench iOS",
    "clientVersion": "1.0.0",
    "clientPlatform": "iOS",
    "protocolVersion": 1
  }
}
```

Messages without a payload (e.g. `list_vms`) omit the `"payload"` key.

### Binary Frames

Display frames use a compact binary format (big-endian):

| Offset | Size | Field |
|--------|------|-------|
| 0 | 16 | VM UUID |
| 16 | 8 | Timestamp (ns) |
| 24 | 4 | Width |
| 28 | 4 | Height |
| 32 | 1 | Flags (bit 0 = keyFrame) |
| 33 | 4 | Payload size |
| 37 | N | Frame data |

## Usage Examples

### Local Discovery and Connection

```swift
// Discover servers on the local network
let discovery = VBServiceDiscovery()
discovery.startBrowsing()

for await servers in discovery.discoveredServers {
    if let server = servers.first {
        let url = URL(string: "ws://\(server.host):\(server.port)")!
        let connection = VBConnection()
        try await connection.connect(to: url)

        // Send hello
        try await connection.send(.hello(VBHello(
            clientName: "My App",
            clientVersion: "1.0",
            clientPlatform: .iOS
        )))

        // Receive messages
        for await message in connection.messages {
            switch message {
            case .vmList(let vms):
                print("Found \(vms.count) VMs")
            default:
                break
            }
        }
    }
}
```

### Cloud API

```swift
let cloud = VBCloudConnector(
    baseURL: URL(string: "https://api.virtualbench.io")!
)
try await cloud.authenticate(token: jwtToken)

let vms = try await cloud.listVMs()
let regions = try await cloud.listRegions()

try await cloud.startVM(id: vms[0].id)
```

### Message Encoding

```swift
let codec = VBMessageCodec()

// Encode
let data = try codec.encode(.startVM(id: vmID))
let json = try codec.encodeToString(.requestDisplay(vmID: vmID, quality: .adaptive))

// Decode
let message = try codec.decode(receivedData)
let parsed = try codec.decodeFromString(jsonString)
```

## Quality Standards

- **Swift 6.0 Strict Concurrency**: All types conform to `Sendable`. Actor isolation for connection management.
- **Codable**: Every model type is `Codable` for JSON serialization.
- **No Force Unwraps**: All optionals are handled safely.
- **Documentation**: Every public API has documentation comments.
- **Error Handling**: Comprehensive `VBError` enum with `LocalizedError` conformance.

## Testing

```bash
swift test
```

Tests cover:
- Round-trip encoding/decoding for every `VBMessage` case
- `VBVMStatus` Codable conformance with all field combinations
- `VBInputEvent` Codable conformance for every event type
- `VBMessageCodec` encode/decode with error handling
- `VBFrameCodec` binary encode/decode
- `VBVMConfiguration` validation

## License

Copyright © 2026 VirtualBench. All rights reserved.
