import type { CapacitorConfig } from '@capacitor/cli';

const config: CapacitorConfig = {
  appId: 'com.forgecircle.alumni',
  appName: 'ForgeCircle Alumni Network',
  webDir: '../frontend/build',
  bundledWebRuntime: false,
  server: {
    androidScheme: 'http',
    iosScheme: 'http'
  }
};

export default config;
