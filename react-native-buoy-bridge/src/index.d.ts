/**
 * React Native Buoy Bridge TypeScript Definitions
 */

import type { ReactNode, ReactElement } from 'react';

export interface DeviceInfo {
  platform: string;
  osVersion: string;
  deviceName: string;
  appName: string;
  appVersion: string;
  bundleId: string | null;
}

export interface NetworkEvent {
  id: string;
  method: string;
  url: string;
  host: string;
  path: string;
  timestamp: number;
  status?: number;
  duration?: number;
  requestHeaders?: Record<string, string>;
  requestData?: unknown;
  requestSize?: number;
  responseHeaders?: Record<string, string>;
  responseData?: unknown;
  responseSize?: number;
  error?: string;
  operationName?: string;
}

export interface RenderCause {
  type: 'mount' | 'props' | 'state' | 'hooks' | 'parent' | 'unknown';
  changedKeys?: string[];
  hookIndices?: number[];
}

export interface RenderEvent {
  id: string;
  componentName: string;
  displayName: string;
  renderCount: number;
  firstRenderTime: number;
  lastRenderTime: number;
  duration?: number;
  cause?: RenderCause;
  renderHistory?: Array<{
    id: string;
    timestamp: number;
    cause: RenderCause;
    renderNumber: number;
  }>;
}

export interface PerformanceMetrics {
  fps?: number;
  jsThreadCPU?: number;
  uiThreadCPU?: number;
  memoryUsage?: number;
  timestamp: number;
}

export interface StorageEvent {
  id: string;
  operation: string;
  key: string;
  value?: unknown;
  timestamp: number;
  storageType: string;
}

export interface RouteEvent {
  id: string;
  routeName: string;
  params?: Record<string, unknown>;
  timestamp: number;
  action: string;
}

export interface ConnectOptions {
  host?: string;
  port?: number;
  autoReconnect?: boolean;
}

export type ConnectionEvent = 'connected' | 'disconnected' | 'clear';
export type ConnectionListener = (event: ConnectionEvent, data?: unknown) => void;

export class BuoyBridge {
  isConnected: boolean;
  deviceInfo: DeviceInfo | null;

  connect(options?: ConnectOptions): void;
  disconnect(): void;

  send(type: string, payload?: unknown): void;
  sendNetworkEvent(event: NetworkEvent): void;
  sendRenderEvent(event: RenderEvent): void;
  sendPerformanceMetrics(metrics: PerformanceMetrics): void;
  sendStorageEvent(event: StorageEvent): void;
  sendRouteEvent(event: RouteEvent): void;

  addListener(callback: ConnectionListener): () => void;
}

export const buoyBridge: BuoyBridge;

export interface NetworkEventStore {
  subscribe(callback: (events: NetworkEvent[]) => void): () => void;
}

export interface RenderTracker {
  subscribe(callback: (renders: Map<string, RenderEvent>) => void): () => void;
}

export function createNetworkInterceptor(networkEventStore: NetworkEventStore): () => void;
export function createRenderInterceptor(renderTracker: RenderTracker): () => void;
export function useBuoyBridgeStatus(): boolean;

export interface StorageEventStore {
  subscribe(callback: (events: StorageEvent[]) => void): () => void;
}

export interface RouteEventStore {
  subscribe(callback: (events: RouteEvent[]) => void): () => void;
}

export interface BuoyProviderProps {
  children: ReactNode;
  host?: string;
  port?: number;
  autoConnect?: boolean;
  networkEventStore?: NetworkEventStore;
  renderTracker?: RenderTracker;
  storageEventStore?: StorageEventStore;
  routeEventStore?: RouteEventStore;
  enabled?: boolean;
}

export function BuoyProvider(props: BuoyProviderProps): ReactElement;

export function useBuoyBridge(): {
  isConnected: boolean;
  connect: (options?: ConnectOptions) => void;
  disconnect: () => void;
  sendNetworkEvent: (event: NetworkEvent) => void;
  sendRenderEvent: (event: RenderEvent) => void;
  sendPerformanceMetrics: (metrics: PerformanceMetrics) => void;
  sendStorageEvent: (event: StorageEvent) => void;
  sendRouteEvent: (event: RouteEvent) => void;
};

export default buoyBridge;
