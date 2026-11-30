/**
 * Runtime settings. `serviceUrl` defaults to the local API and is overridden at startup
 * by `public/config.json` (see main.ts), so a Docker image can point at any API
 * without a rebuild.
 */
export const Globals: { serviceUrl: string } = {
    serviceUrl: "http://localhost:5017/"
};

export async function loadRuntimeConfig(): Promise<void> {
    try {
        const res = await fetch('config.json', { cache: 'no-store' });
        if (!res.ok) return;
        const cfg = await res.json();
        if (typeof cfg.serviceUrl === 'string' && cfg.serviceUrl.length > 0) {
            Globals.serviceUrl = cfg.serviceUrl.endsWith('/') ? cfg.serviceUrl : cfg.serviceUrl + '/';
        }
    } catch {
        // No config.json: keep the default.
    }
}
