import { test } from 'node:test';
import assert from 'node:assert/strict';
import { runTool, nextRenewal } from '../src/tools.js';

const subs = [
  { id: 'a', name: 'Netflix', amount: 10, currency: 'USD', cycle: 'Monthly', status: 'Active' },
  { id: 'b', name: 'Other', amount: 24, currency: 'USD', cycle: 'Yearly', status: 'Active' },
  { id: 'c', name: 'Old', amount: 99, currency: 'USD', cycle: 'Monthly', status: 'Cancelled' },
];

test('calculations and confirmation-only cancellation', () => {
  assert.deepEqual(runTool('calculate_monthly_spending', {}, subs, [], 0), { USD: 12 });
  assert.deepEqual(runTool('calculate_potential_savings', { ids: ['a', 'c'] }, subs, [], 0).yearly, { USD: 120 });
  const actions = [];
  assert.equal(runTool('update_cancellation_status', { id: 'a' }, subs, actions, 0).updated, false);
  assert.equal(subs[0].status, 'Active');
  assert.equal(actions[0].type, 'cancel');
  assert.equal(nextRenewal(new Date('2027-01-31'), 'Monthly', new Date('2027-02-01')), '2027-02-28');
});
