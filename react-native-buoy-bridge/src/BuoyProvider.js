/**
 * BuoyProvider - React component to automatically connect to BuoyDesktop
 * and intercept metrics from react-native-buoy
 */

import React, { useEffect, useRef } from 'react';
import { buoyBridge } from './index';

/**
 * Provider component that automatically connects to BuoyDesktop
 * and forwards all metrics from react-native-buoy
 *
 * @example
 * // Basic usage - wrap your app
 * import { BuoyProvider } from 'react-native-buoy-bridge';
 *
 * function App() {
 *   return (
 *     <BuoyProvider>
 *       <YourApp />
 *     </BuoyProvider>
 *   );
 * }
 *
 * @example
 * // With react-native-buoy stores
 * import { BuoyProvider } from 'react-native-buoy-bridge';
 * import { networkEventStore } from '@react-buoy/network';
 * import { renderTracker } from '@react-buoy/highlight-updates';
 *
 * function App() {
 *   return (
 *     <BuoyProvider
 *       networkEventStore={networkEventStore}
 *       renderTracker={renderTracker}
 *       host="localhost"
 *       port={8347}
 *     >
 *       <YourApp />
 *     </BuoyProvider>
 *   );
 * }
 */
export function BuoyProvider({
  children,
  host = 'localhost',
  port = 8347,
  autoConnect = true,
  networkEventStore,
  renderTracker,
  storageEventStore,
  routeEventStore,
  enabled = __DEV__, // Only enabled in development by default
}) {
  const networkUnsubscribeRef = useRef(null);
  const renderUnsubscribeRef = useRef(null);
  const storageUnsubscribeRef = useRef(null);
  const routeUnsubscribeRef = useRef(null);
  const lastNetworkEventIdRef = useRef(null);

  useEffect(() => {
    if (!enabled) return;

    if (autoConnect) {
      buoyBridge.connect({ host, port });
    }

    return () => {
      buoyBridge.disconnect();
    };
  }, [enabled, autoConnect, host, port]);

  // Network event subscription
  useEffect(() => {
    if (!enabled || !networkEventStore) return;

    networkUnsubscribeRef.current = networkEventStore.subscribe((events) => {
      if (events.length > 0) {
        // Send new or updated events
        const latestEvent = events[0];
        if (latestEvent.id !== lastNetworkEventIdRef.current || latestEvent.status) {
          lastNetworkEventIdRef.current = latestEvent.id;
          buoyBridge.sendNetworkEvent(latestEvent);
        }
      }
    });

    return () => {
      if (networkUnsubscribeRef.current) {
        networkUnsubscribeRef.current();
      }
    };
  }, [enabled, networkEventStore]);

  // Render event subscription
  useEffect(() => {
    if (!enabled || !renderTracker) return;

    renderUnsubscribeRef.current = renderTracker.subscribe((renders) => {
      renders.forEach((render, key) => {
        buoyBridge.sendRenderEvent({
          ...render,
          id: key,
        });
      });
    });

    return () => {
      if (renderUnsubscribeRef.current) {
        renderUnsubscribeRef.current();
      }
    };
  }, [enabled, renderTracker]);

  // Storage event subscription
  useEffect(() => {
    if (!enabled || !storageEventStore) return;

    storageUnsubscribeRef.current = storageEventStore.subscribe((events) => {
      if (events.length > 0) {
        buoyBridge.sendStorageEvent(events[0]);
      }
    });

    return () => {
      if (storageUnsubscribeRef.current) {
        storageUnsubscribeRef.current();
      }
    };
  }, [enabled, storageEventStore]);

  // Route event subscription
  useEffect(() => {
    if (!enabled || !routeEventStore) return;

    routeUnsubscribeRef.current = routeEventStore.subscribe((events) => {
      if (events.length > 0) {
        buoyBridge.sendRouteEvent(events[0]);
      }
    });

    return () => {
      if (routeUnsubscribeRef.current) {
        routeUnsubscribeRef.current();
      }
    };
  }, [enabled, routeEventStore]);

  return children;
}

/**
 * Hook to manually send metrics to BuoyDesktop
 *
 * @example
 * const { sendNetworkEvent, sendPerformanceMetrics } = useBuoyBridge();
 *
 * // Send custom network event
 * sendNetworkEvent({
 *   id: 'custom-1',
 *   method: 'GET',
 *   url: 'https://api.example.com/data',
 *   // ...
 * });
 */
export function useBuoyBridge() {
  return {
    isConnected: buoyBridge.isConnected,
    connect: (options) => buoyBridge.connect(options),
    disconnect: () => buoyBridge.disconnect(),
    sendNetworkEvent: (event) => buoyBridge.sendNetworkEvent(event),
    sendRenderEvent: (event) => buoyBridge.sendRenderEvent(event),
    sendPerformanceMetrics: (metrics) => buoyBridge.sendPerformanceMetrics(metrics),
    sendStorageEvent: (event) => buoyBridge.sendStorageEvent(event),
    sendRouteEvent: (event) => buoyBridge.sendRouteEvent(event),
  };
}

export default BuoyProvider;
