// The page has no login, so requests that change something (Add data, Generate timetable) are only accepted
//   - from the computer that runs the server (also when HOST=0.0.0.0 shares the page on a network), and
//   - from the Timetable Finder page itself: another website open in the same browser cannot send them.
import { HttpError } from './validate.js';

const LOCAL_ADDRESSES = new Set(['127.0.0.1', '::1', '::ffff:127.0.0.1']);
const LOCAL_HOST = /^(localhost|127\.0\.0\.1|\[::1\])(:\d+)?$/i;

// True when the request comes from this computer (used to tell the page whether its buttons will work).
export function isLocal(req) {
  return LOCAL_ADDRESSES.has(req.socket.remoteAddress) && LOCAL_HOST.test(req.headers.host || '');
}

export function localOnly(req, res, next) {
  if (!LOCAL_ADDRESSES.has(req.socket.remoteAddress)) {
    return next(new HttpError(403, 'Data can only be changed on the computer that runs the server.'));
  }
  // A browser always says which site sent a request (Origin). Host is checked too, because a website
  // can make its own name point at this computer.
  const host = req.headers.host || '';
  const origin = req.headers.origin;
  const allowed = [`http://${host}`, process.env.FRONTEND_URL].filter(Boolean);
  if (!LOCAL_HOST.test(host) || (origin && !allowed.includes(origin))) {
    return next(new HttpError(403, 'Changes are only accepted from the Timetable Finder page itself.'));
  }
  if (['POST', 'PUT'].includes(req.method) && !req.is('application/json')) {
    return next(new HttpError(415, 'Send the data as JSON.'));
  }
  next();
}
