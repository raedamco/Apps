import { onRequest } from 'firebase-functions/v2/https';
import { onDocumentWritten } from 'firebase-functions/v2/firestore';
import { setGlobalOptions } from 'firebase-functions/v2';
import { initializeApp, getApps } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { UserService, ParkingService, PaymentService, NotificationService } from './services/index.js';
import { parkingSchemas, paymentSchemas, userSchemas } from './validation/index.js';
import { handler } from './middleware/http.js';
import { testPaymentsEnabled } from './utils/payments.js';

setGlobalOptions({ region: 'us-central1', minInstances: 0, maxInstances: 2, timeoutSeconds: 30 });
if (!getApps().length) initializeApp();

function endpoint(method, schema, run, payment = false) {
  return onRequest({ cors: false }, handler({ method, schema, run, payment }));
}

export const healthCheck = endpoint('GET', null, async () => {
  await getFirestore().doc('_health/check').get();
  return { status: 'ok', database: 'reachable' };
});
export const getAppConfig = endpoint('GET', null, () => ({
  features: { parking: true, payments: testPaymentsEnabled(), userProfiles: true },
  parking: { currency: 'USD', hourlyCents: 200 }
}));

export const getUserProfile = endpoint('GET', userSchemas.getProfile, ({ uid }) => UserService.getUserProfile(uid));
export const updateUserProfile = endpoint('POST', userSchemas.updateProfile, ({ uid, updates }) =>
  UserService.updateUserProfile(uid, updates)
);

export const startParkingSession = endpoint('POST', parkingSchemas.startSession, input =>
  ParkingService.startSession(input)
);
export const endParkingSession = endpoint('POST', parkingSchemas.endSession, ({ sessionId, uid }) =>
  ParkingService.endSession(sessionId, uid)
);
export const getParkingSession = endpoint('GET', parkingSchemas.getSession, ({ sessionId, uid }) =>
  ParkingService.getSession(sessionId, uid)
);
export const getParkingHistory = endpoint('GET', parkingSchemas.getHistory, ({ uid, ...options }) =>
  ParkingService.getUserHistory(uid, options)
);

export const getPaymentMethods = endpoint(
  'GET',
  paymentSchemas.getMethods,
  ({ uid }) => PaymentService.getUserPaymentMethods(uid),
  true
);
export const addPaymentMethod = endpoint(
  'POST',
  paymentSchemas.addMethod,
  input => PaymentService.addPaymentMethod(input),
  true
);
export const createPaymentIntent = endpoint(
  'POST',
  paymentSchemas.createIntent,
  input => PaymentService.createPaymentIntent(input),
  true
);
export const confirmPayment = endpoint(
  'POST',
  paymentSchemas.confirmPayment,
  input => PaymentService.confirmPayment(input),
  true
);

export const onParkingSessionComplete = onDocumentWritten('users/{userId}/parkingSessions/{sessionId}', async event => {
  if (event.data?.after.data()?.status !== 'completed' || event.data.before.data()?.status === 'completed') return;
  const { userId, sessionId } = event.params;
  await NotificationService.sendSessionCompletionNotification(userId, sessionId);
});
export const onPaymentSuccess = onDocumentWritten('users/{userId}/payments/{paymentId}', async event => {
  if (event.data?.after.data()?.status !== 'succeeded' || event.data.before.data()?.status === 'succeeded') return;
  const { userId, paymentId } = event.params;
  await NotificationService.sendPaymentSuccessNotification(userId, paymentId);
});
