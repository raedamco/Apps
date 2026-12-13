import { getAuth } from 'firebase-admin/auth';
import { logger } from '../utils/logger.js';
import { testPaymentsEnabled } from '../utils/payments.js';
import { validateRequest } from './validation.js';

export class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

async function authenticate(request) {
  const match = /^Bearer (\S+)$/i.exec(request.get('Authorization') ?? '');
  if (!match) throw new HttpError(401, 'Sign in first');
  try {
    const token = await getAuth().verifyIdToken(match[1]);
    return token.uid;
  } catch {
    throw new HttpError(401, 'Invalid session');
  }
}

// Shared handler for Firebase HTTPS functions. Only health and configuration are public.
export function handler({ method, schema, run, payment = false }, identify = authenticate) {
  return async (req, res) => {
    res.set('Cache-Control', 'no-store');
    try {
      if (req.method !== method) {
        res.set('Allow', method);
        throw new HttpError(405, 'Unsupported method');
      }
      let input = {};
      if (schema) {
        const uid = await identify(req);
        const data = method === 'GET' ? req.query : req.body;
        if (!data || typeof data !== 'object' || Array.isArray(data)) {
          throw new HttpError(400, 'Expected an object');
        }
        if ('uid' in data && data.uid !== uid) throw new HttpError(403, 'User mismatch');
        if (payment && !testPaymentsEnabled()) throw new HttpError(503, 'Test payments unavailable');
        const { error, value } = validateRequest({ ...data, uid }, schema);
        if (error) {
          return res
            .status(400)
            .json({ success: false, error: 'Validation failed', fields: error.details.map(item => item.field) });
        }
        input = value;
      }
      const data = await run(input);
      if (data == null) throw new HttpError(404, 'Record not found');
      return res.status(200).json({ success: true, data, timestamp: new Date().toISOString() });
    } catch (error) {
      if (error instanceof HttpError) {
        return res.status(error.status).json({ success: false, error: error.message });
      }
      logger.error('Request failed');
      return res.status(500).json({ success: false, error: 'Request failed' });
    }
  };
}
