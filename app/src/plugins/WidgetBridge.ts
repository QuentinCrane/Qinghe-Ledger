import { registerPlugin } from '@capacitor/core';

export interface WidgetBridgePlugin {
  updateWidgetData(data: any): Promise<void>;
  checkShortcut(): Promise<{ shortcut?: string }>;
}

const WidgetBridge = registerPlugin<WidgetBridgePlugin>('WidgetBridge');

export default WidgetBridge;
