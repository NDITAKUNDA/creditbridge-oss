import { afterEach, describe, expect, it, vi } from 'vitest';
import { Globals, loadRuntimeConfig } from './globals';

describe('loadRuntimeConfig', () => {
  const original = Globals.serviceUrl;

  afterEach(() => {
    Globals.serviceUrl = original;
    vi.unstubAllGlobals();
  });

  it('uses serviceUrl from config.json and adds a trailing slash', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue({
      ok: true,
      json: async () => ({ serviceUrl: 'http://api.example.org:5017' }),
    }));

    await loadRuntimeConfig();

    expect(Globals.serviceUrl).toBe('http://api.example.org:5017/');
  });

  it('keeps the default when config.json is missing', async () => {
    vi.stubGlobal('fetch', vi.fn().mockResolvedValue({ ok: false }));

    await loadRuntimeConfig();

    expect(Globals.serviceUrl).toBe(original);
  });

  it('keeps the default when the request fails', async () => {
    vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new Error('offline')));

    await loadRuntimeConfig();

    expect(Globals.serviceUrl).toBe(original);
  });
});
