/**
 * React Native Buoy Bridge
 * Connects React Native app metrics to BuoyDesktop macOS app via WebSocket
 */

import { Platform, NativeModules } from 'react-native';

const DEFAULT_PORT = 8347;

class BuoyBridge {
  constructor() {
    this.socket = null;
    this.isConnected = false;
    this.reconnectAttempts = 0;
    this.maxReconnectAttempts = 10;
    this.reconnectDelay = 2000;
    this.messageQueue = [];
    this.listeners = new Set();
    this.deviceInfo = null;
  }

  /**
   * Connect to BuoyDesktop server
   * @param {Object} options - Connection options
   * @param {string} options.host - Server host (default: localhost)
   * @param {number} options.port - Server port (default: 8347)
   * @param {boolean} options.autoReconnect - Auto reconnect on disconnect (default: true)
   */
  connect(options = {}) {
    const {
      host = 'localhost',
      port = DEFAULT_PORT,
      autoReconnect = true,
    } = options;

    this.host = host;
    this.port = port;
    this.autoReconnect = autoReconnect;

    this._connect();
  }

  _connect() {
    if (this.socket?.readyState === WebSocket.OPEN) {
      return;
    }

    const url = `ws://${this.host}:${this.port}`;

    try {
      this.socket = new WebSocket(url);

      this.socket.onopen = () => {
        console.log('[BuoyBridge] Connected to BuoyDesktop');
        this.isConnected = true;
        this.reconnectAttempts = 0;

        // Send device info
        this._sendDeviceInfo();

        // Flush queued messages
        this._flushQueue();

        this._notifyListeners('connected');
      };

      this.socket.onclose = (event) => {
        console.log('[BuoyBridge] Disconnected from BuoyDesktop');
        this.isConnected = false;
        this._notifyListeners('disconnected');

        if (this.autoReconnect && this.reconnectAttempts < this.maxReconnectAttempts) {
          this.reconnectAttempts++;
          console.log(`[BuoyBridge] Reconnecting in ${this.reconnectDelay}ms (attempt ${this.reconnectAttempts})`);
          setTimeout(() => this._connect(), this.reconnectDelay);
        }
      };

      this.socket.onerror = (error) => {
        console.warn('[BuoyBridge] WebSocket error:', error.message);
      };

      this.socket.onmessage = (event) => {
        try {
          const message = JSON.parse(event.data);
          this._handleMessage(message);
        } catch (e) {
          console.warn('[BuoyBridge] Failed to parse message:', e);
        }
      };
    } catch (error) {
      console.warn('[BuoyBridge] Failed to connect:', error);
    }
  }

  disconnect() {
    this.autoReconnect = false;
    if (this.socket) {
      this.socket.close();
      this.socket = null;
    }
    this.isConnected = false;
  }

  _sendDeviceInfo() {
    const { PlatformConstants } = NativeModules;

    this.deviceInfo = {
      platform: Platform.OS,
      osVersion: Platform.Version?.toString() || 'unknown',
      deviceName: PlatformConstants?.Brand || Platform.OS,
      appName: PlatformConstants?.appName || 'React Native App',
      appVersion: PlatformConstants?.appVersion || '1.0.0',
      bundleId: PlatformConstants?.bundleIdentifier || null,
    };

    this.send('deviceInfo', this.deviceInfo);
  }

  _handleMessage(message) {
    switch (message.type) {
      case 'clear':
        this._notifyListeners('clear');
        break;
      case 'ping':
        this.send('pong');
        break;
      default:
        break;
    }
  }

  /**
   * Send a message to BuoyDesktop
   * @param {string} type - Message type
   * @param {Object} payload - Message payload
   */
  send(type, payload = null) {
    const message = {
      type,
      payload,
      timestamp: Date.now(),
    };

    if (this.isConnected && this.socket?.readyState === WebSocket.OPEN) {
      try {
        this.socket.send(JSON.stringify(message));
      } catch (error) {
        console.warn('[BuoyBridge] Failed to send message:', error);
        this.messageQueue.push(message);
      }
    } else {
      // Queue message for later (increased limit for request+response pairs)
      if (this.messageQueue.length < 500) {
        this.messageQueue.push(message);
      }
    }
  }

  _flushQueue() {
    const queueLength = this.messageQueue.length;
    if (queueLength > 0) {
      console.log(`[BuoyBridge] Flushing ${queueLength} queued messages`);
    }
    while (this.messageQueue.length > 0 && this.isConnected) {
      const message = this.messageQueue.shift();
      try {
        this.socket.send(JSON.stringify(message));
      } catch (error) {
        this.messageQueue.unshift(message);
        break;
      }
    }
  }

  /**
   * Send network event
   */
  sendNetworkEvent(event) {
    this.send('network', event);
  }

  /**
   * Send render event
   */
  sendRenderEvent(event) {
    this.send('render', event);
  }

  /**
   * Send performance metrics
   */
  sendPerformanceMetrics(metrics) {
    this.send('performance', metrics);
  }

  /**
   * Send storage event
   */
  sendStorageEvent(event) {
    this.send('storage', event);
  }

  /**
   * Send route event
   */
  sendRouteEvent(event) {
    this.send('route', event);
  }

  /**
   * Add connection listener
   */
  addListener(callback) {
    this.listeners.add(callback);
    return () => this.listeners.delete(callback);
  }

  _notifyListeners(event, data = null) {
    this.listeners.forEach((listener) => {
      try {
        listener(event, data);
      } catch (e) {
        console.warn('[BuoyBridge] Listener error:', e);
      }
    });
  }
}

// Singleton instance
export const buoyBridge = new BuoyBridge();

/**
 * Hook to intercept network events from react-native-buoy
 * Use this with the existing networkEventStore
 */
export function createNetworkInterceptor(networkEventStore) {
  if (!networkEventStore) {
    console.warn('[BuoyBridge] networkEventStore is required');
    return () => {};
  }

  const unsubscribe = networkEventStore.subscribe((events) => {
    // Send only the latest event to avoid duplicates
    if (events.length > 0) {
      const latestEvent = events[0];
      buoyBridge.sendNetworkEvent(latestEvent);
    }
  });

  return unsubscribe;
}

/**
 * Hook to intercept render events from react-native-buoy
 * Use this with the existing RenderTracker
 */
export function createRenderInterceptor(renderTracker) {
  if (!renderTracker) {
    console.warn('[BuoyBridge] renderTracker is required');
    return () => {};
  }

  const unsubscribe = renderTracker.subscribe((renders) => {
    renders.forEach((render) => {
      buoyBridge.sendRenderEvent(render);
    });
  });

  return unsubscribe;
}

/**
 * React hook for connection status
 */
export function useBuoyBridgeStatus() {
  const [isConnected, setIsConnected] = React.useState(buoyBridge.isConnected);

  React.useEffect(() => {
    const unsubscribe = buoyBridge.addListener((event) => {
      if (event === 'connected') {
        setIsConnected(true);
      } else if (event === 'disconnected') {
        setIsConnected(false);
      }
    });

    return unsubscribe;
  }, []);

  return isConnected;
}

export { BuoyProvider, useBuoyBridge } from './BuoyProvider';

export default buoyBridge;
