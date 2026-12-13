import { test } from 'node:test';
import assert from 'node:assert/strict';
import * as functions from '../index.js';
import { handler } from '../middleware/http.js';
import { parkingSchemas, userSchemas } from '../middleware/validation.js';
import { costInCents } from '../services/ParkingService.js';
import { matchesPayment } from '../services/PaymentService.js';
import { testPaymentsEnabled } from '../utils/payments.js';

const input = {
  location: { name: 'Riverplace Garage', latitude: 45.51, longitude: -122.68 },
  organization: 'Raedam'
};

async function invoke({
  schema = parkingSchemas.startSession,
  body = input,
  method = 'POST',
  identify = async () => 'driver',
  run = value => value
} = {}) {
  const output = {
    headers: {},
    set(key, value) {
      this.headers[key] = value;
    },
    status(code) {
      this.code = code;
      return this;
    },
    json(json) {
      this.body = json;
      return this;
    }
  };
  const endpoint = handler({ method: 'POST', schema, run }, identify);
  return endpoint({ body, method, get: () => undefined }, output);
}

test('all Functions exports load without service configuration', () => {
  assert.equal(Object.keys(functions).length, 14);
  for (const fn of Object.values(functions)) assert.equal(typeof fn, 'function');
});

test('identity and hourly rate come from trusted defaults', async () => {
  const response = await invoke();
  assert.equal(response.code, 200);
  assert.equal(response.body.data.uid, 'driver');
  assert.equal(response.body.data.rate, 2);
  assert.equal(response.headers['Cache-Control'], 'no-store');
});

test('invalid request methods do not invoke the operation', async () => {
  const result = await invoke({ method: 'GET', run: () => assert.fail('unexpected operation') });
  assert.equal(result.code, 405);
  assert.equal(result.headers.Allow, 'POST');
});

test('missing sign-in is rejected before reading the user record', async () => {
  const endpoint = handler({ method: 'GET', schema: userSchemas.getProfile, run: () => assert.fail() });
  const result = await endpoint(
    { method: 'GET', get: () => undefined },
    {
      set() {},
      status(code) {
        return { json: () => code };
      }
    }
  );
  assert.equal(result, 401);
});

test('rejects attempts to impersonate a second user', async () => {
  assert.equal((await invoke({ body: { ...input, uid: 'someone-else' } })).code, 403);
});

test('rejects unexpected user fields, path separators and modified rates', async () => {
  for (const body of [
    null,
    [],
    { ...input, rate: 1 },
    { ...input, startTime: new Date() },
    { ...input, location: { ...input.location, latitude: 95 } }
  ]) {
    assert.equal((await invoke({ body })).code, 400);
  }
  assert.equal((await invoke({ schema: parkingSchemas.getSession, body: { sessionId: 'a/b' } })).code, 400);
  assert.equal((await invoke({ schema: userSchemas.updateProfile, body: { updates: { admin: true } } })).code, 400);
});

test('missing records return 404', async () => {
  assert.equal((await invoke({ run: () => null })).code, 404);
});

test('cost is never negative and matches the driver receipt', () => {
  for (const [seconds, cents] of [
    [-8, 0],
    [8, 0],
    [9, 1],
    [2232, 124],
    [2700, 150],
    [3600, 200]
  ]) {
    assert.equal(costInCents(seconds, 200), cents);
  }
});

test('payments require explicit test configuration', () => {
  const prior = process.env.STRIPE_SECRET_KEY;
  try {
    delete process.env.STRIPE_SECRET_KEY;
    assert.equal(testPaymentsEnabled(), false);
  } finally {
    if (prior !== undefined) process.env.STRIPE_SECRET_KEY = prior;
  }
});

test('test payment must match the user, session, currency and billed amount', () => {
  const record = { id: 'payment', uid: 'driver', sessionId: 'visit', currency: 'usd', amount: 1.5 };
  const intent = {
    id: record.id,
    livemode: false,
    metadata: { firebase_uid: record.uid, session_id: record.sessionId },
    currency: record.currency,
    amount: 150
  };
  assert.equal(matchesPayment(intent, record), true);
  for (const change of [{ id: 'other' }, { amount: 200 }, { currency: 'eur' }, { livemode: true }, { metadata: {} }]) {
    assert.equal(matchesPayment({ ...intent, ...change }, record), false);
  }
});
