# React Native Buoy Bridge

Bridge to connect [react-native-buoy](https://github.com/LovesWorking/react-native-buoy) metrics to the BuoyDesktop macOS app.

## Installation

```bash
# Using npm
npm install react-native-buoy-bridge

# Using yarn
yarn add react-native-buoy-bridge
```

## Quick Start

### 1. Start BuoyDesktop

Open the BuoyDesktop macOS app. It will start a WebSocket server on port 8347 by default.

### 2. Wrap Your App with BuoyProvider

```jsx
import React from 'react';
import { BuoyProvider } from 'react-native-buoy-bridge';

// If you're using react-native-buoy packages:
import { networkEventStore } from '@react-buoy/network';
import { renderTracker } from '@react-buoy/highlight-updates';

function App() {
  return (
    <BuoyProvider
      networkEventStore={networkEventStore}
      renderTracker={renderTracker}
    >
      <YourApp />
    </BuoyProvider>
  );
}

export default App;
```

### 3. View Metrics in BuoyDesktop

All network requests, renders, and other metrics will automatically be forwarded to the BuoyDesktop app.

## Configuration

### BuoyProvider Props

| Prop | Type | Default | Description |
|------|------|---------|-------------|
| `host` | string | `'localhost'` | WebSocket server host |
| `port` | number | `8347` | WebSocket server port |
| `autoConnect` | boolean | `true` | Auto-connect on mount |
| `enabled` | boolean | `__DEV__` | Enable/disable the bridge |
| `networkEventStore` | object | - | Network event store from @react-buoy/network |
| `renderTracker` | object | - | Render tracker from @react-buoy/highlight-updates |
| `storageEventStore` | object | - | Storage event store from @react-buoy/storage |
| `routeEventStore` | object | - | Route event store from @react-buoy/route-events |

## Manual Usage

If you prefer manual control:

```jsx
import { buoyBridge } from 'react-native-buoy-bridge';

// Connect to BuoyDesktop
buoyBridge.connect({
  host: 'localhost',
  port: 8347,
});

// Send custom metrics
buoyBridge.sendNetworkEvent({
  id: 'request-1',
  method: 'GET',
  url: 'https://api.example.com/users',
  host: 'api.example.com',
  path: '/users',
  timestamp: Date.now(),
  status: 200,
  duration: 150,
});

buoyBridge.sendPerformanceMetrics({
  fps: 60,
  jsThreadCPU: 12.5,
  uiThreadCPU: 8.3,
  memoryUsage: 150000000,
  timestamp: Date.now(),
});

// Disconnect
buoyBridge.disconnect();
```

## Hooks

### useBuoyBridge

```jsx
import { useBuoyBridge } from 'react-native-buoy-bridge';

function MyComponent() {
  const {
    isConnected,
    connect,
    disconnect,
    sendNetworkEvent,
    sendRenderEvent,
    sendPerformanceMetrics,
  } = useBuoyBridge();

  // ...
}
```

### useBuoyBridgeStatus

```jsx
import { useBuoyBridgeStatus } from 'react-native-buoy-bridge';

function ConnectionIndicator() {
  const isConnected = useBuoyBridgeStatus();

  return (
    <View style={{ backgroundColor: isConnected ? 'green' : 'red' }}>
      <Text>{isConnected ? 'Connected' : 'Disconnected'}</Text>
    </View>
  );
}
```

## iOS Simulator Setup

When running on iOS simulator, use `localhost` as the host (default).

## Android Emulator Setup

For Android emulator, you may need to use the special IP `10.0.2.2` to access the host machine:

```jsx
<BuoyProvider
  host={Platform.OS === 'android' ? '10.0.2.2' : 'localhost'}
  port={8347}
>
  <YourApp />
</BuoyProvider>
```

## Troubleshooting

### Connection Issues

1. Make sure BuoyDesktop is running
2. Check the port in BuoyDesktop settings (default: 8347)
3. For Android emulator, use `10.0.2.2` as host
4. Check your firewall settings

### No Metrics Showing

1. Verify `enabled` prop is `true` (defaults to `__DEV__`)
2. Make sure you're passing the correct stores from react-native-buoy
3. Check the BuoyDesktop connection status indicator

## License

MIT
