const {test, before, beforeEach, after} = require('node:test');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc, getDoc, updateDoc, deleteDoc, serverTimestamp, arrayUnion, writeBatch, increment, collection, query, where, getDocs} = require('firebase/firestore');

let env;
const message = (id, senderUserId) => ({id, senderUserId, text: 'Hello', sentAt: '2026-12-04T12:00:00Z'});
const chat = {item:{id:'toy',ownerUserId:'seller'}, buyerUserId: 'buyer', sellerUserId: 'seller', messages: [message('m1', 'buyer')],
  isCompleted: false, buyerRating: null, sellerRating: null};
const db = uid => env.authenticatedContext(uid).firestore();
const device = {token: 'test-device-token', platform: 'android', language: 'English', updatedAt: serverTimestamp()};

const inviteCode = 'A'.repeat(22);
const groupData = (owner, isPublic = true, maxMembers = 100) => ({name: 'Toy neighbours', description: 'Share toys',
  ownerUserId: owner, isPublic, maxMembers, memberCount: 1, inviteCode: isPublic ? null : inviteCode, createdAt: serverTimestamp()});
function createGroup(uid, id, isPublic = true, limit = 100) {
  const store = db(uid), batch = writeBatch(store);
  batch.set(doc(store, `parentCircles/${id}`), groupData(uid, isPublic, limit));
  batch.set(doc(store, `parentCircles/${id}/members/${uid}`), {joinedAt: serverTimestamp()});
  batch.set(doc(store, `accounts/${uid}/circleMemberships/${id}`), {joinedAt: serverTimestamp()});
  batch.set(doc(store, `parentCircles/${id}/subscribers/${uid}`), {enabled:true,updatedAt:serverTimestamp()});
  if (!isPublic) batch.set(doc(store, `circleInvites/${inviteCode}`), {circleId: id, createdAt: serverTimestamp()});
  return batch.commit();
}
function joinGroup(uid, id, code) {
  const store = db(uid), batch = writeBatch(store);
  batch.update(doc(store, `parentCircles/${id}`), {memberCount: increment(1)});
  batch.set(doc(store, `parentCircles/${id}/members/${uid}`), {joinedAt: serverTimestamp(), ...(code ? {inviteCode:code} : {})});
  batch.set(doc(store, `accounts/${uid}/circleMemberships/${id}`), {joinedAt: serverTimestamp()});
  batch.set(doc(store, `parentCircles/${id}/subscribers/${uid}`), {enabled:true,updatedAt:serverTimestamp()});
  return batch.commit();
}
function leaveGroup(uid, id) {
  const store = db(uid), batch = writeBatch(store);
  batch.update(doc(store, `parentCircles/${id}`), {memberCount: increment(-1)});
  batch.delete(doc(store, `parentCircles/${id}/members/${uid}`));
  batch.delete(doc(store, `accounts/${uid}/circleMemberships/${id}`));
  batch.delete(doc(store, `parentCircles/${id}/subscribers/${uid}`));
  return batch.commit();
}

before(async () => {
  env = await initializeTestEnvironment({projectId: 'demo-1212',
    firestore: {rules: fs.readFileSync('../firestore.rules', 'utf8')}});
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c => {
    const store = c.firestore();
    await setDoc(doc(store, 'adminUsers/admin'), {role: 'admin', managedByOwner:true});
    await setDoc(doc(store, 'admin/blockedUsers'), {userIds: []});
    await setDoc(doc(store, 'conversations/chat'), chat);
    await setDoc(doc(store, 'listings/toy'), {ownerUserId: 'seller', listingStatus: 'active'});
    await setDoc(doc(store, 'parentCircles/tai_koo'), {...groupData('system', true, 1000), memberCount:0});
  });
});
after(async () => env?.cleanup());

test('private messages deny outsiders and forged senders', async () => {
  await assertSucceeds(setDoc(doc(db('buyer'), 'conversations/new-chat'), chat));
  await assertFails(setDoc(doc(db('seller'), 'conversations/forged-chat'), chat));
  await assertSucceeds(getDoc(doc(db('buyer'), 'conversations/chat')));
  await assertFails(getDoc(doc(db('other'), 'conversations/chat')));
  await assertFails(updateDoc(doc(db('buyer'), 'conversations/chat'),
    {messages: arrayUnion(message('m2', 'seller'))}));
  await assertSucceeds(updateDoc(doc(db('buyer'), 'conversations/chat'),
    {messages: arrayUnion(message('m2', 'buyer'))}));
  await assertSucceeds(updateDoc(doc(db('seller'), 'conversations/chat'),
    {messages: arrayUnion(message('m3', 'seller'))}));
  await assertFails(updateDoc(doc(db('seller'), 'conversations/chat'), {messages: []}));
  await assertFails(deleteDoc(doc(db('buyer'), 'conversations/chat')));
});

test('notification tokens are only accessible to their owner', async () => {
  await assertSucceeds(setDoc(doc(db('buyer'), 'accounts/buyer/devices/test'), device));
  await assertFails(getDoc(doc(db('seller'), 'accounts/buyer/devices/test')));
  await assertFails(setDoc(doc(db('seller'), 'accounts/buyer/devices/other'), device));
  await assertSucceeds(deleteDoc(doc(db('buyer'), 'accounts/buyer/devices/test')));
});

test('only admins can moderate and owners cannot undo a takedown', async () => {
  await assertFails(setDoc(doc(db('buyer'), 'adminUsers/buyer'), {role: 'admin'}));
  await assertFails(updateDoc(doc(db('buyer'), 'listings/toy'), {listingStatus: 'blocked'}));
  await assertSucceeds(updateDoc(doc(db('admin'), 'listings/toy'), {listingStatus: 'blocked'}));
  await assertFails(updateDoc(doc(db('seller'), 'listings/toy'), {listingStatus: 'active'}));
  await assertSucceeds(updateDoc(doc(db('admin'), 'listings/toy'), {listingStatus: 'active'}));
  await assertFails(updateDoc(doc(db('seller'), 'listings/toy'), {ownerUserId: 'buyer'}));
  const audit = {actorUserId: 'admin', targetId: 'toy', action: 'listing_blocked', createdAt: serverTimestamp()};
  await assertSucceeds(setDoc(doc(db('admin'), 'adminAudit/a1'), audit));
  await assertFails(setDoc(doc(db('buyer'), 'adminAudit/a2'), {...audit, actorUserId: 'buyer'}));
  await assertFails(updateDoc(doc(db('admin'), 'adminAudit/a1'), {action: 'changed'}));
  await assertFails(getDoc(doc(db('buyer'), 'adminAudit/a1')));
});

test('suspension is enforced by the server for listings and both chat types', async () => {
  await assertFails(setDoc(doc(db('seller'), 'admin/blockedUsers'), {userIds: []}));
  await assertSucceeds(setDoc(doc(db('admin'), 'admin/blockedUsers'), {userIds: ['seller']}));
  await assertFails(setDoc(doc(db('seller'), 'listings/new'), {ownerUserId: 'seller', listingStatus: 'active'}));
  await assertFails(updateDoc(doc(db('seller'), 'conversations/chat'), {messages: arrayUnion(message('m2', 'seller'))}));
  await assertFails(setDoc(doc(db('seller'), 'parentCircles/tai_koo/messages/m1'),
    {senderUserId: 'seller', senderName: 'Seller', text: 'Hi', sentAt: serverTimestamp()}));
  await assertSucceeds(setDoc(doc(db('admin'), 'userStatus/seller'), {blocked: true}));
  await assertSucceeds(getDoc(doc(db('seller'), 'userStatus/seller')));
  await assertFails(setDoc(doc(db('seller'), 'userStatus/seller'), {blocked: false}));
});

test('normal users cannot read reports or administrator records', async () => {
  await assertSucceeds(setDoc(doc(db('buyer'), 'reports/r1'), {id:'r1',itemId:'toy',targetType:'listing',reporterUserId:'buyer',reason:'Unsafe',createdAt:'2026-12-07T00:00:00Z'}));
  await assertFails(getDoc(doc(db('seller'), 'reports/r1')));
  await assertSucceeds(getDoc(doc(db('admin'), 'reports/r1')));
  await assertFails(getDoc(doc(db('buyer'), 'admin/blockedUsers')));
});

test('circle notifications require the user to opt in for their own account', async () => {
  const subscription = {enabled: true, updatedAt: serverTimestamp()};
  await assertFails(setDoc(doc(db('buyer'), 'parentCircles/tai_koo/subscribers/buyer'), subscription));
  await assertSucceeds(joinGroup('buyer', 'tai_koo'));
  await assertSucceeds(setDoc(doc(db('buyer'), 'parentCircles/tai_koo/subscribers/buyer'), subscription));
  await assertFails(setDoc(doc(db('seller'), 'parentCircles/tai_koo/subscribers/buyer'), subscription));
  await assertFails(getDoc(doc(db('seller'), 'parentCircles/tai_koo/subscribers/buyer')));
  await assertFails(setDoc(doc(db('buyer'), 'parentCircles/unknown/subscribers/buyer'), subscription));
});

test('a circle can be created, joined, shared in, and left without exposing chat to nonmembers', async () => {
  const buyer = db('buyer'), seller = db('seller'), other = db('other');
  await assertSucceeds(createGroup('buyer', 'new-circle'));
  await assertSucceeds(getDoc(doc(other, 'parentCircles/new-circle')));
  await assertFails(setDoc(doc(other, 'parentCircles/new-circle/members/seller'), {joinedAt: serverTimestamp()}));
  await assertFails(setDoc(doc(other, 'parentCircles/missing/members/other'), {joinedAt: serverTimestamp()}));
  await assertSucceeds(joinGroup('seller', 'new-circle'));
  const m = {senderUserId: 'seller', senderName: 'Seller', text: 'My toy', listingId: 'toy', sentAt: serverTimestamp()};
  await assertSucceeds(setDoc(doc(seller, 'parentCircles/new-circle/messages/m1'), m));
  await assertSucceeds(getDoc(doc(buyer, 'parentCircles/new-circle/messages/m1')));
  await assertFails(getDoc(doc(other, 'parentCircles/new-circle/messages/m1')));
  await assertFails(setDoc(doc(buyer, 'parentCircles/new-circle/messages/forged'), {...m, senderUserId: 'buyer'}));
  await assertFails(updateDoc(doc(seller, 'parentCircles/new-circle'), {ownerUserId: 'seller'}));
  await assertSucceeds(leaveGroup('seller', 'new-circle'));
  await assertFails(getDoc(doc(seller, 'parentCircles/new-circle/messages/m1')));
  await assertFails(setDoc(doc(seller, 'parentCircles/new-circle/messages/after-leave'), m));
});

test('blocked users cannot create or join circles', async () => {
  await setDoc(doc(db('admin'), 'admin/blockedUsers'), {userIds: ['seller']});
  await assertFails(createGroup('seller', 'bad'));
  await assertFails(joinGroup('seller', 'tai_koo'));
});


test('private groups are hidden and require a real invitation before reading or joining', async () => {
  await assertSucceeds(createGroup('buyer', 'private', false));
  await assertSucceeds(getDoc(doc(db('buyer'), 'parentCircles/private')));
  await assertFails(getDoc(doc(db('seller'), 'parentCircles/private')));
  const visible = await assertSucceeds(getDocs(query(collection(db('seller'), 'parentCircles'), where('isPublic','==',true))));
  assert.equal(visible.docs.some(doc => doc.id === 'private'), false);
  await assertFails(getDocs(collection(db('seller'), 'parentCircles')));
  await assertFails(getDocs(collection(db('seller'), 'circleInvites')));
  await assertSucceeds(getDoc(doc(db('seller'), `circleInvites/${inviteCode}`)));
  await assertFails(joinGroup('seller', 'private'));
  await assertFails(joinGroup('seller', 'private', 'B'.repeat(22)));
  assert.equal((await getDoc(doc(db('buyer'), 'parentCircles/private'))).data().memberCount, 1);
  await assertSucceeds(joinGroup('seller', 'private', inviteCode));
  await assertSucceeds(getDoc(doc(db('seller'), 'parentCircles/private')));
  await assertSucceeds(getDoc(doc(db('seller'), 'accounts/seller/circleMemberships/private')));
  await assertFails(getDoc(doc(db('other'), 'accounts/seller/circleMemberships/private')));
  await assertSucceeds(leaveGroup('seller', 'private'));
  await assertFails(getDoc(doc(db('seller'), 'parentCircles/private')));
});

test('membership and counters must change together and owners cannot orphan a group', async () => {
  await createGroup('buyer','counted');
  await assertFails(updateDoc(doc(db('buyer'),'parentCircles/counted'), {memberCount:2}));
  await assertFails(setDoc(doc(db('seller'),'parentCircles/counted/members/seller'), {joinedAt:serverTimestamp()}));
  await assertFails(setDoc(doc(db('seller'),'accounts/seller/circleMemberships/counted'), {joinedAt:serverTimestamp()}));
  await assertSucceeds(joinGroup('seller','counted'));
  await assertFails(deleteDoc(doc(db('seller'),'parentCircles/counted/members/seller')));
  await assertFails(leaveGroup('buyer','counted'));
  await assertSucceeds(leaveGroup('seller','counted'));
  assert.equal((await getDoc(doc(db('buyer'),'parentCircles/counted'))).data().memberCount, 1);
});

test('only 100 or 1000 members are allowed, including the creator', async () => {
  for (const limit of [100,1000]) await assertSucceeds(createGroup('buyer',`limit-${limit}`,true,limit));
  await assertFails(createGroup('buyer','invalid-limit',true,50));
  await assertFails(createGroup('buyer','removed-limit',true,200));
});

test('two users racing for the last place cannot exceed the cap', async () => {
  await createGroup('buyer','last-slot');
  await env.withSecurityRulesDisabled(async context => {
    const store=context.firestore(), batch=writeBatch(store);
    batch.update(doc(store,'parentCircles/last-slot'),{memberCount:99});
    for(let i=0;i<98;i++) batch.set(doc(store,`parentCircles/last-slot/members/seed-${i}`),{joinedAt:new Date()});
    await batch.commit();
  });
  const results=await Promise.allSettled([joinGroup('seller','last-slot'),joinGroup('other','last-slot')]);
  assert.equal(results.filter(r=>r.status==='fulfilled').length,1);
  assert.equal((await getDoc(doc(db('admin'),'parentCircles/last-slot'))).data().memberCount,100);
  assert.equal((await getDocs(collection(db('admin'),'parentCircles/last-slot/members'))).size,100);
});


test('a completed trade permits one review per participant for the other participant', async () => {
  const seller = doc(db('seller'), 'conversations/chat');
  const buyer = doc(db('buyer'), 'conversations/chat');
  await assertFails(updateDoc(seller, {isCompleted:true, sellerRating:4, sellerReviewNote:'On time'}));
  await assertSucceeds(updateDoc(seller, {isCompleted:true,sellerConfirmedCompletion:true,messages:arrayUnion(message('done','seller'))}));
  await assertSucceeds(updateDoc(seller, {sellerRating:4, sellerReviewNote:'On time'}));
  await assertFails(updateDoc(seller, {sellerRating:5}));
  await assertFails(updateDoc(seller, {buyerRating:5}));
  await assertFails(updateDoc(doc(db('other'), 'conversations/chat'), {buyerRating:5}));
  await assertFails(updateDoc(buyer, {buyerRating:6}));
  await assertFails(updateDoc(buyer, {buyerRating:4, buyerReviewNote:'x'.repeat(1001)}));
  await assertSucceeds(updateDoc(buyer, {buyerRating:5, buyerReviewNote:'Great handover'}));
  const saved = (await getDoc(buyer)).data();
  assert.equal(saved.sellerRating, 4);
  assert.equal(saved.buyerRating, 5);
  await assertFails(updateDoc(buyer, {isCompleted:false}));
});
