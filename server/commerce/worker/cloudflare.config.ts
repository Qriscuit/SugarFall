import {bindings, defineConfig, triggers} from 'cf/config';

export default defineConfig(({mode, isPreview}) => {
  const isTest = mode === 'test' || isPreview;
  const name = isTest ? 'sugarfall-commerce-test' : 'sugarfall-commerce';
  return {
    accountId: 'eb9e4b9db1b72d84991ca1975a1ff373',
    worker: {
      name,
      entrypoint: './src/index.js',
      compatibilityDate: '2026-12-06',
      compatibilityFlags: ['nodejs_compat'],
      workersDev: true,
      previewUrls: false,
      observability: {
        enabled: true,
        redactQueryString: true,
        logs: {enabled: true, invocationLogs: false},
        // Google requires purchase tokens in the Publisher URL path.
        traces: {enabled: false},
      },
      env: {
        COMMERCE_DB: isTest ? bindings.d1({name}) : bindings.d1({name, id: 'e9ef4624-dc15-4027-b0b2-1d5d71cac82c'}),
        COMMERCE_SESSION_KEY: bindings.secret(),
        GOOGLE_SERVICE_ACCOUNT: bindings.secret(),
        COMMERCE_ALLOW_TEST_PURCHASES: bindings.text(isTest ? 'true' : 'false'),
      },
      triggers: [triggers.scheduled({schedule: '17 * * * *'})],
    },
  };
});
