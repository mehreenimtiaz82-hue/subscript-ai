import { createRemoteJWKSet } from 'jose';
import { handle } from './handler.js';

const keys = createRemoteJWKSet(new URL(
  'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'));

export default { fetch: (request, env) => handle(request, env, keys) };
