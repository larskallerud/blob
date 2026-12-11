// HINDERBLOB: the web version no longer uses a service worker. This file
// replaces the old one, so browsers that installed it clear the old copy of
// the game, stop caching, and reload once to get the newest version.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => {
	event.waitUntil((async () => {
		const keys = await caches.keys();
		await Promise.all(keys.filter((k) => k.startsWith('HINDERBLOB-sw-cache-')).map((k) => caches.delete(k)));
		await self.registration.unregister();
		const clients = await self.clients.matchAll({ type: 'window' });
		clients.forEach((c) => c.navigate(c.url));
	})());
});
