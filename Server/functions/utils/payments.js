import Stripe from 'stripe';

export function testPaymentsEnabled() {
  return process.env.STRIPE_SECRET_KEY?.startsWith('sk_test_') === true;
}

export function testClient() {
  if (!testPaymentsEnabled()) throw new Error('Stripe test mode is unavailable');
  return new Stripe(process.env.STRIPE_SECRET_KEY, { maxNetworkRetries: 2, timeout: 15000 });
}
