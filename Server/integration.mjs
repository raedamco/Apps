import assert from 'node:assert/strict';

const auth = 'http://127.0.0.1:19299/identitytoolkit.googleapis.com/v1/accounts:signUp';
const base = 'http://127.0.0.1:15201/demo-raedam/us-central1/';

async function signIn() {
  // The Auth emulator accepts any nonempty client identifier. Generate one for this run.
  const response = await fetch(auth + '?key=' + crypto.randomUUID(), {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ returnSecureToken: true })
  });
  assert.equal(response.status, 200, 'Could not create anonymous emulator user');
  return (await response.json()).idToken;
}

async function request(endpoint, { token, body, status = 200 } = {}) {
  const response = await fetch(base + endpoint, {
    method: body ? 'POST' : 'GET',
    headers: {
      'Content-Type': 'application/json',
      ...(token && { Authorization: 'Bearer ' + token })
    },
    body: body && JSON.stringify(body)
  });
  assert.equal(response.status, status, endpoint + ' returned ' + response.status);
  const json = await response.json();
  assert.equal(json.success, status === 200);
  return json.data;
}

const token = await signIn();
const other = await signIn();
assert.equal((await request('healthCheck')).status, 'ok');
assert.equal((await request('getAppConfig')).parking.hourlyCents, 200);
await request('getParkingHistory', { status: 401 });
await request('getParkingHistory?uid=another_user', { token, status: 403 });
await request('updateUserProfile', { token, body: { updates: { displayName: 'Demo driver' } } });
assert.equal((await request('getUserProfile', { token })).displayName, 'Demo driver');
const body = {
  organization: 'Raedam',
  location: { name: 'Riverplace Garage', floor: '2', spot: 'B12', latitude: 45.51, longitude: -122.68 }
};
await request('startParkingSession', { token, body: { ...body, rate: 1 }, status: 400 });
const visit = await request('startParkingSession', { token, body });
assert.equal(visit.rate, 2);
const sessionId = visit.id;
const path = 'getParkingSession?sessionId=' + sessionId;
assert.equal((await request(path, { token })).status, 'active');
await request(path, { token: other, status: 404 });
await request('endParkingSession', { token: other, body: { sessionId }, status: 404 });
const finish = () => request('endParkingSession', { token, body: { sessionId } });
const [first, second] = await Promise.all([finish(), finish()]);
assert.equal(first.status, 'completed');
assert.equal(second.cost, first.cost);
assert.equal((await request(path, { token })).cost, first.cost);
assert.equal((await request('getParkingHistory?limit=1', { token })).sessions[0].id, sessionId);
const profile = await request('getUserProfile', { token });
assert.equal(profile.stats.totalSessions, 1);
assert.equal(profile.stats.sessionsCompleted, 1);
console.log('Verified emulator sign-in, isolation, pricing, history and concurrent checkout.');
