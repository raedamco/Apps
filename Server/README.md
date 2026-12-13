# Raedam parking services

This optional Node.js project models the server side of a parking visit. It runs locally using the Firebase Authentication, Firestore and Functions emulators. The [SwiftUI app](../README.md) and public website demo work without this backend.

## Run the checks

Use Node.js 24.12 or later in the 24.x line. From this directory, install the locked Functions dependencies and run ESLint and the Node test suite.

    npm ci
    npm run build

The integration test also needs Java 21 and the Firebase CLI. It uses the isolated **demo-raedam** project and generates two anonymous users locally. With the CLI available on your path, run the following.

    npm run integration

You can also run the same check with a temporary copy of the CLI.

    npm exec --yes --package=firebase-tools@15.15.0 -- npm run integration

The [integration script](integration.mjs) checks profile creation, identity isolation, pricing, session history and two near-simultaneous checkouts. Firestore applies the receipt and counters in a single transaction so the second checkout returns the same record.

## Explore the API

Use **npm run serve** to keep the emulators running. The [configuration endpoint](http://127.0.0.1:15201/demo-raedam/us-central1/getAppConfig) and [health check](http://127.0.0.1:15201/demo-raedam/us-central1/healthCheck) are public on the local machine. The other endpoints require a Firebase ID token for the signed-in emulator user in the Authorization header as a Bearer token. The handler derives the user ID from that token.

| Method | Function | Purpose |
| --- | --- | --- |
| GET | getUserProfile | Read the signed-in profile |
| POST | updateUserProfile | Create or update allowed fields under <code>updates</code> |
| POST | startParkingSession | Create a visit from an organization and location |
| POST | endParkingSession | Settle a visit by <code>sessionId</code> |
| GET | getParkingSession | Read a visit by <code>sessionId</code> |
| GET | getParkingHistory | List visits with optional limit, offset and status filters |

The demo rate is $2 per hour. The server counts elapsed seconds, rounds once to the nearest cent, and records a simulated notification after checkout. The Firestore rules deny direct client reads and writes. Use the authenticated API to exercise the model.

### Example visit

    {
      "organization": "Raedam",
      "location": {
        "name": "Riverplace Garage",
        "floor": "2",
        "spot": "B12",
        "latitude": 45.51,
        "longitude": -122.68
      }
    }

### Optional payment code

The historical addPaymentMethod, getPaymentMethods, createPaymentIntent and confirmPayment endpoints remain available for development. They return HTTP 503 without explicit Stripe test configuration and require a test customer linked to the emulator profile. No keys are included. Automated checks exercise payment validation without calling Stripe. Use fictional data and keep all secrets outside version control.

This directory contains no Hosting target or deployment script. The public demo uses static hosting and does not rely on live Functions, push delivery or payment processing.
