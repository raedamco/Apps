import * as functionsLogger from 'firebase-functions/logger';

// Avoid persisting user IDs, addresses and upstream error messages in logs.
export const logger = {
  info: message => functionsLogger.info(message),
  warn: message => functionsLogger.warn(message),
  error: message => functionsLogger.error(message)
};
