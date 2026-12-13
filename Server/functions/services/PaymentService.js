import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { testClient } from '../utils/payments.js';
import { logger } from '../utils/logger.js';

import { HttpError } from '../middleware/http.js';

export function matchesPayment(intent, record) {
  return (
    intent.livemode === false &&
    intent.id === record.id &&
    intent.metadata?.firebase_uid === record.uid &&
    intent.metadata?.session_id === record.sessionId &&
    intent.currency === record.currency &&
    intent.amount === Math.round(record.amount * 100)
  );
}

class PaymentService {
  constructor() {
    // Lazy initialization of services
    this._db = null;
    this._stripe = null;
  }

  // Lazy getters for services
  get db() {
    if (!this._db) {
      this._db = getFirestore();
    }
    return this._db;
  }

  get stripe() {
    if (!this._stripe) {
      this._stripe = testClient();
    }
    return this._stripe;
  }

  async createPaymentIntent({ uid, sessionId, paymentMethodId }) {
    const userRef = this.db.collection('users').doc(uid);
    const sessionRef = userRef.collection('parkingSessions').doc(sessionId);
    const [user, visit, method] = await Promise.all([
      userRef.get(),
      sessionRef.get(),
      userRef.collection('paymentMethods').doc(paymentMethodId).get()
    ]);
    const customer = user.data()?.stripeCustomerId;
    if (!customer || !method.exists || !visit.exists) throw new HttpError(404, 'Payment details unavailable');
    const session = visit.data();
    if (session.status !== 'completed') throw new HttpError(409, 'Complete parking first');
    const amount = Math.round(session.cost * 100);
    if (amount < 50) throw new HttpError(400, 'Demo total is below the test charge minimum');

    const intent = await this.stripe.paymentIntents.create(
      {
        amount,
        currency: 'usd',
        customer,
        payment_method: paymentMethodId,
        payment_method_types: ['card'],
        metadata: { firebase_uid: uid, session_id: sessionId }
      },
      { idempotencyKey: ['parking', uid, sessionId].join('-') }
    );

    const paymentRef = userRef.collection('payments').doc(intent.id);
    const record = {
      id: intent.id,
      uid,
      sessionId,
      amount: session.cost,
      currency: 'usd',
      status: 'pending',
      stripePaymentIntentId: intent.id,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp()
    };
    await this.db.runTransaction(async transaction => {
      const existing = await transaction.get(paymentRef);
      if (existing.exists) return;
      transaction.create(paymentRef, record);
      transaction.create(this.db.collection('payments').doc(intent.id), record);
    });
    return { id: intent.id, status: intent.status, amount: intent.amount, currency: intent.currency };
  }

  async confirmPayment({ uid, sessionId, paymentIntentId }) {
    const userRef = this.db.collection('users').doc(uid);
    const paymentRef = userRef.collection('payments').doc(paymentIntentId);
    const sessionRef = userRef.collection('parkingSessions').doc(sessionId);
    const record = (await paymentRef.get()).data();
    if (!record || record.sessionId !== sessionId || record.uid !== uid) {
      throw new HttpError(404, 'Payment unavailable');
    }
    if (record.status === 'succeeded') return record;
    const intent = await this.stripe.paymentIntents.retrieve(paymentIntentId);
    if (!matchesPayment(intent, record)) throw new HttpError(409, 'Payment mismatch');
    const confirmed =
      intent.status === 'succeeded'
        ? intent
        : await this.stripe.paymentIntents.confirm(
            paymentIntentId,
            {},
            { idempotencyKey: 'confirm-' + paymentIntentId }
          );
    if (confirmed.status !== 'succeeded') throw new HttpError(409, 'Confirmation incomplete');

    await this.db.runTransaction(async transaction => {
      const [payment, visit] = await Promise.all([transaction.get(paymentRef), transaction.get(sessionRef)]);
      if (payment.data()?.status === 'succeeded') return;
      if (payment.data()?.status !== 'pending' || visit.data()?.status !== 'completed') {
        throw new HttpError(409, 'Session already settled');
      }
      const updatedAt = FieldValue.serverTimestamp();
      const paid = { status: 'paid', updatedAt };
      const succeeded = { status: 'succeeded', updatedAt };
      transaction.update(paymentRef, succeeded);
      transaction.update(this.db.collection('payments').doc(paymentIntentId), succeeded);
      transaction.update(sessionRef, paid);
      transaction.update(this.db.collection('parkingSessions').doc(sessionId), paid);
      transaction.update(userRef, {
        'stats.totalSpent': FieldValue.increment(record.amount),
        'stats.paymentsCompleted': FieldValue.increment(1),
        updatedAt
      });
    });
    return (await paymentRef.get()).data();
  }

  // Get user's payment methods
  async getUserPaymentMethods(uid) {
    try {
      // Get user profile to get Stripe customer ID
      const userProfile = await this.db.collection('users').doc(uid).get();
      if (!userProfile.exists) {
        throw new Error('User profile not found');
      }

      const user = userProfile.data();
      if (!user.stripeCustomerId) {
        return [];
      }

      // Get payment methods from Stripe
      const paymentMethods = await this.stripe.paymentMethods.list({
        customer: user.stripeCustomerId,
        type: 'card'
      });

      return paymentMethods.data.map(method => ({
        id: method.id,
        type: method.type,
        card: {
          brand: method.card.brand,
          last4: method.card.last4,
          expMonth: method.card.exp_month,
          expYear: method.card.exp_year
        },
        isDefault: method.metadata.isDefault === 'true'
      }));
    } catch (error) {
      logger.error('Error getting user payment methods', {
        uid,
        error: error.message
      });
      throw new Error(`Failed to get payment methods: ${error.message}`, { cause: error });
    }
  }

  // Add a new payment method
  async addPaymentMethod(paymentData) {
    try {
      const { uid, paymentMethodId, setAsDefault = false } = paymentData;

      // Get user profile to get Stripe customer ID
      const userProfile = await this.db.collection('users').doc(uid).get();
      if (!userProfile.exists) {
        throw new Error('User profile not found');
      }

      const user = userProfile.data();
      if (!user.stripeCustomerId) {
        throw new Error('User does not have a Stripe customer account');
      }

      // Attach payment method to customer
      await this.stripe.paymentMethods.attach(paymentMethodId, {
        customer: user.stripeCustomerId
      });

      // Set as default if requested
      if (setAsDefault) {
        await this.stripe.customers.update(user.stripeCustomerId, {
          invoice_settings: {
            default_payment_method: paymentMethodId
          }
        });
      }

      // Get the payment method details
      const paymentMethod = await this.stripe.paymentMethods.retrieve(paymentMethodId);

      // Store in user's payment methods collection
      const methodRecord = {
        id: paymentMethod.id,
        type: paymentMethod.type,
        card: {
          brand: paymentMethod.card.brand,
          last4: paymentMethod.card.last4,
          expMonth: paymentMethod.card.exp_month,
          expYear: paymentMethod.card.exp_year
        },
        isDefault: setAsDefault,
        createdAt: FieldValue.serverTimestamp()
      };

      await this.db.collection('users').doc(uid).collection('paymentMethods').doc(paymentMethod.id).set(methodRecord);

      logger.info('Payment method added successfully', {
        uid,
        paymentMethodId: paymentMethod.id,
        setAsDefault
      });

      return methodRecord;
    } catch (error) {
      logger.error('Error adding payment method', {
        uid: paymentData.uid,
        paymentMethodId: paymentData.paymentMethodId,
        error: error.message
      });
      throw new Error(`Failed to add payment method: ${error.message}`, { cause: error });
    }
  }

  // Remove a payment method
  async removePaymentMethod(uid, paymentMethodId) {
    try {
      // Get user profile to get Stripe customer ID
      const userProfile = await this.db.collection('users').doc(uid).get();
      if (!userProfile.exists) {
        throw new Error('User profile not found');
      }

      const user = userProfile.data();
      if (!user.stripeCustomerId) {
        throw new Error('User does not have a Stripe customer account');
      }

      const method = await this.stripe.paymentMethods.retrieve(paymentMethodId);
      if (method.customer !== user.stripeCustomerId) throw new Error('Payment method unavailable');
      // Detach payment method from customer
      await this.stripe.paymentMethods.detach(paymentMethodId);

      // Remove from user's payment methods collection
      await this.db.collection('users').doc(uid).collection('paymentMethods').doc(paymentMethodId).delete();

      logger.info('Payment method removed successfully', {
        uid,
        paymentMethodId
      });
    } catch (error) {
      logger.error('Error removing payment method', {
        uid,
        paymentMethodId,
        error: error.message
      });
      throw new Error(`Failed to remove payment method: ${error.message}`, { cause: error });
    }
  }

  // Set a payment method as default
  async setDefaultPaymentMethod(uid, paymentMethodId) {
    try {
      // Get user profile to get Stripe customer ID
      const userProfile = await this.db.collection('users').doc(uid).get();
      if (!userProfile.exists) {
        throw new Error('User profile not found');
      }

      const user = userProfile.data();
      if (!user.stripeCustomerId) {
        throw new Error('User does not have a Stripe customer account');
      }

      // Update customer's default payment method
      await this.stripe.customers.update(user.stripeCustomerId, {
        invoice_settings: {
          default_payment_method: paymentMethodId
        }
      });

      // Update all payment methods to remove default flag
      const paymentMethodsSnapshot = await this.db.collection('users').doc(uid).collection('paymentMethods').get();

      const batch = this.db.batch();
      paymentMethodsSnapshot.forEach(doc => {
        batch.update(doc.ref, { isDefault: false });
      });

      // Set the specified method as default
      batch.update(this.db.collection('users').doc(uid).collection('paymentMethods').doc(paymentMethodId), {
        isDefault: true
      });

      await batch.commit();

      logger.info('Default payment method updated', {
        uid,
        paymentMethodId
      });
    } catch (error) {
      logger.error('Error setting default payment method', {
        uid,
        paymentMethodId,
        error: error.message
      });
      throw new Error(`Failed to set default payment method: ${error.message}`, { cause: error });
    }
  }

  // Get payment history
  async getPaymentHistory(uid, options = {}) {
    try {
      const { limit = 20, offset = 0, status = null } = options;

      let query = this.db.collection('users').doc(uid).collection('payments').orderBy('createdAt', 'desc');

      if (status) {
        query = query.where('status', '==', status);
      }

      const snapshot = await query.limit(limit).offset(offset).get();

      const payments = [];
      snapshot.forEach(doc => {
        payments.push({
          id: doc.id,
          ...doc.data()
        });
      });

      return {
        payments,
        total: payments.length,
        hasMore: payments.length === limit
      };
    } catch (error) {
      logger.error('Error getting payment history', {
        uid,
        error: error.message
      });
      throw new Error(`Failed to get payment history: ${error.message}`, { cause: error });
    }
  }

  // Process refund
  async processRefund(uid, paymentIntentId, amount = null, reason = 'requested_by_customer') {
    try {
      // Get payment record
      const paymentDoc = await this.db.collection('users').doc(uid).collection('payments').doc(paymentIntentId).get();

      if (!paymentDoc.exists) {
        throw new Error('Payment not found');
      }

      const payment = paymentDoc.data();

      // Create refund in Stripe
      const refundData = {
        payment_intent: paymentIntentId,
        reason
      };

      if (amount) {
        refundData.amount = Math.round(amount * 100); // Convert to cents
      }

      const refund = await this.stripe.refunds.create(refundData);

      // Update payment record
      await this.db
        .collection('users')
        .doc(uid)
        .collection('payments')
        .doc(paymentIntentId)
        .update({
          status: 'refunded',
          refundId: refund.id,
          refundAmount: amount || payment.amount,
          refundReason: reason,
          updatedAt: FieldValue.serverTimestamp()
        });

      logger.info('Refund processed successfully', {
        uid,
        paymentIntentId,
        refundId: refund.id,
        amount: amount || payment.amount
      });

      return refund;
    } catch (error) {
      logger.error('Error processing refund', {
        uid,
        paymentIntentId,
        error: error.message
      });
      throw new Error(`Failed to process refund: ${error.message}`, { cause: error });
    }
  }
}

export default new PaymentService();
