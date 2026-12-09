const {test, before, beforeEach, after} = require('node:test');
const assert = require('node:assert/strict');
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {deliverOnce} = require('../delivery');
const {messagePayload} = require('../push');
let app, db;
const payload = language => messagePayload('chat', {recipient: 'buyer'}, language);

before(() => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Use the local emulator only');
  app = initializeApp({projectId: 'demo-1212'}, 'delivery-tests');
  db = getFirestore(app);
});
beforeEach(async () => {
  const response = await fetch(`http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-1212/databases/(default)/documents`, {method: 'DELETE'});
  assert.ok(response.ok);
  await db.doc('accounts/buyer/devices/d1').set({token: 'fake-test-token', language: 'English'});
});
after(async () => { await db?.terminate(); await deleteApp(app); });

test('duplicate events deliver once and only to the recipient token', async () => {
  const sent = [];
  const send = async value => sent.push(value);
  await deliverOnce(db, send, 'event-one', 'buyer', payload);
  await deliverOnce(db, send, 'event-one', 'buyer', payload);
  assert.equal(sent.length, 1);
  assert.equal(sent[0].token, 'fake-test-token');
  assert.equal(sent[0].notification.body, 'You have a new message.');
});

test('a transient send failure is retried without marking it delivered', async () => {
  await assert.rejects(deliverOnce(db, async () => {throw new Error('network');}, 'retry', 'buyer', payload));
  let sent = 0;
  await deliverOnce(db, async () => sent++, 'retry', 'buyer', payload);
  assert.equal(sent, 1);
});

test('expired device registrations are removed', async () => {
  await deliverOnce(db, async () => {
    const error = new Error('expired'); error.code = 'messaging/registration-token-not-registered'; throw error;
  }, 'expired', 'buyer', payload);
  assert.equal((await db.doc('accounts/buyer/devices/d1').get()).exists, false);
});

test('a partial multi-device failure does not resend to an already-confirmed device',async()=> {
 await db.doc('accounts/buyer/devices/d2').set({token:'second-test-token',language:'English'});
 const sent=[];let fail=true;
 const send=async p=> {if(p.token==='second-test-token' && fail)throw Error('transient');sent.push(p.token);};
 await assert.rejects(deliverOnce(db,send,'two-devices','buyer',payload));fail=false;
 await deliverOnce(db,send,'two-devices','buyer',payload);
 assert.deepEqual(sent,['fake-test-token','second-test-token']);
});
