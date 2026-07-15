module.exports = {
  presets: [
    ['@babel/preset-env', { targets: { node: 'current' } }],
    ['@babel/preset-react', { runtime: 'automatic' }],
    ['@babel/preset-typescript'],
  ],
  plugins: [
    // Transform Vite's import.meta.env to process.env for Jest compatibility
    'transform-vite-meta-env',
  ],
};
