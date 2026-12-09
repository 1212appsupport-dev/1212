const {test, before, after} = require('node:test');
const assert = require('node:assert/strict');
const {createHash} = require('node:crypto');
assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Use the local emulator only');
process.env.GCLOUD_PROJECT = 'demo-1212';
const {notifyCircleMessage} = require('../index');
const {getFirestore,Timestamp} = require('firebase-admin/firestore');
const {getApp, deleteApp} = require('firebase-admin/app');
const db = getFirestore();
before(async () => {
  await fetch(`http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-1212/databases/(default)/documents`, {method:'DELETE'});
});
after(async () => {await db.terminate(); await deleteApp(getApp());});
test('custom-circle triggers only deliver to opted-in current members', async () => {
  const id = 'user-created-circle';
  await db.doc(`parentCircles/${id}`).set({isPublic:true});
  for (const uid of ['sender', 'member']) { await db.doc(`parentCircles/${id}/members/${uid}`).set({joinedAt:new Date()});await db.doc(`accounts/${uid}`).set({name:uid}); }
  for (const uid of ['sender', 'member', 'outsider']) await db.doc(`parentCircles/${id}/subscribers/${uid}`).set({enabled:true,updatedAt:Timestamp.fromMillis(1)});
  // No device registrations: this test cannot contact FCM or send real notifications.
  const event = {params:{circleId:id, messageId:'m1'}, data:{data:()=>({senderUserId:'sender',text:'Hello',sentAt:Timestamp.now()})}};
  await notifyCircleMessage.run(event);
  const deliveries = await db.collection('pushDeliveries').get();
  assert.equal(deliveries.size, 1);
  assert.equal(deliveries.docs[0].id, createHash('sha256').update(`circle:${id}:m1:member`).digest('hex'));
  await db.doc(`parentCircles/${id}/members/member`).delete();
  await notifyCircleMessage.run({...event, params:{circleId:id, messageId:'m2'}});
  assert.equal((await db.collection('pushDeliveries').get()).size, 1);
});

test('a closed group never creates a new delivery even while old memberships remain',async()=>{
 const before=(await db.collection('pushDeliveries').get()).size;
 const id='closed';await db.doc(`parentCircles/${id}`).set({isClosed:true});
 for(const uid of ['sender','member'])await db.doc(`parentCircles/${id}/members/${uid}`).set({});
 await db.doc(`parentCircles/${id}/subscribers/member`).set({enabled:true,updatedAt:Timestamp.fromMillis(0)});
 await notifyCircleMessage.run({params:{circleId:id,messageId:'closed-message'},data:{data:()=>({senderUserId:'sender',text:'No new copy',sentAt:Timestamp.now()})}});
 assert.equal((await db.collection('pushDeliveries').get()).size,before);
});
