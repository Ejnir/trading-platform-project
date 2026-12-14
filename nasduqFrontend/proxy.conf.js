// Browser navigations (Accept: text/html) get the SPA instead of the API.
const bypass = (req) =>
  req.headers.accept && req.headers.accept.includes('text/html') ? '/index.html' : undefined;

const api = (target) => ({ target, secure: false, changeOrigin: true, bypass });

module.exports = {
  '/auth': { target: 'http://localhost:3000', secure: false, changeOrigin: true },
  '/accounts': api('http://localhost:8081'),
  '/accounts/**': api('http://localhost:8081'),
  '/order-events': api('http://localhost:8081'),
  '/insights': api('http://localhost:8081'),
  '/fx': api('http://localhost:8081'),
  '/markets': api('http://localhost:8081'),
  '/markets/**': api('http://localhost:8081'),
};
