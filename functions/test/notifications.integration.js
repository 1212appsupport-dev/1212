const {test,before,beforeEach,after}=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,serverTimestamp}=require('firebase/firestore');
const {initializeApp,deleteApp}=require('firebase-admin/app'),{getFirestore,Timestamp}=require('firebase-admin/firestore');
const {emitNotice,notifyListing}=require('../notification_events');
let env,app,admin; const db=uid=>env.authenticatedContext(uid).firestore();
before(async()=> {
 assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
 env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});
 app=initializeApp({projectId:'demo-1212'},'notice-tests');admin=getFirestore(app);
});
beforeEach(async()=>{
 await env.clearFirestore();
 for(const uid of ['buyer','seller','outsider'])await admin.doc(`accounts/${uid}`).set({name:uid,followedUserIds:[],favoriteItemIds:['item'],notificationPreferences:{push:false}});
 await admin.doc('listings/item').set({title:'Toy car',ownerUserId:'seller',tradeType:'sale',listingStatus:'active'});
 await admin.doc('conversations/chat').set({buyerUserId:'buyer',sellerUserId:'seller',item:{id:'item',title:'Toy car'},messages:[{id:'m1',senderUserId:'seller',text:'Hello'}]});
});
after(async()=> {await env.cleanup();await admin.terminate();await deleteApp(app);});
const message=()=>({kind:'message',text:'Hello',targetId:'chat',source:{messageId:'m1',messageIndex:0,actorUserId:'seller'},createdAt:serverTimestamp(),readAt:null});
test('only the actual recipient can create a source-verified private notice',async()=> {
 const ref=doc(db('buyer'),'accounts/buyer/notifications/message:chat:m1');await ok(setDoc(ref,message()));
 await no(getDoc(doc(db('outsider'),'accounts/buyer/notifications/message:chat:m1')));
 await no(setDoc(doc(db('outsider'),'accounts/buyer/notifications/message:chat:m2'),message()));
 await no(setDoc(doc(db('outsider'),'accounts/outsider/notifications/message:chat:m1'),message()));
 await no(setDoc(doc(db('seller'),'accounts/seller/notifications/message:chat:m1'),message()));
 await no(setDoc(doc(db('buyer'),'accounts/buyer/notifications/message:chat:fake'),{...message(),source:{messageId:'fake',messageIndex:0}}));
 await no(setDoc(doc(db('buyer'),'accounts/buyer/notifications/message:chat:m2'),{...message(),text:'fabricated'}));
});
test('read state syncs to another device and immutable content cannot be edited',async()=> {
 const path='accounts/buyer/notifications/message:chat:m1';await ok(setDoc(doc(db('buyer'),path),message()));
 await ok(updateDoc(doc(db('buyer'),path),{readAt:serverTimestamp()}));assert.ok((await getDoc(doc(db('buyer'),path))).data().readAt);
 await no(updateDoc(doc(db('buyer'),path),{readAt:null}));await no(updateDoc(doc(db('buyer'),path),{text:'changed',readAt:serverTimestamp()}));
 await no(updateDoc(doc(db('seller'),path),{readAt:serverTimestamp()}));
});
test('favorites require a completed listing and group notices require membership',async()=> {
 const notice={kind:'favorite_sold',text:'Toy car',targetId:'item',source:{tradeType:'sale',actorUserId:'seller'},createdAt:serverTimestamp(),readAt:null};
 const ref=doc(db('buyer'),'accounts/buyer/notifications/favorite_sold:item');await no(setDoc(ref,notice));
 await admin.doc('listings/item').update({listingStatus:'completed'});await ok(setDoc(ref,notice));
 await admin.doc('parentCircles/group').set({isClosed:false});
 await admin.doc('parentCircles/group/messages/p1').set({senderUserId:'seller',text:''});
 const group={kind:'circle',text:'',targetId:'group',source:{messageId:'p1',actorUserId:'seller'},createdAt:serverTimestamp(),readAt:null};
 await no(setDoc(doc(db('buyer'),'accounts/buyer/notifications/circle:group:p1'),group));
 await admin.doc('parentCircles/group/members/buyer').set({joinedAt:new Date()});
 await ok(setDoc(doc(db('buyer'),'accounts/buyer/notifications/circle:group:p1'),group));
});
test('server retries retain one inbox event and do not push an already-read message',async()=> {
 const n={id:'message:chat:m1',kind:'message',targetId:'chat',text:'Hello',source:{messageId:'m1',messageIndex:0,actorUserId:'seller'}};
 await emitNotice(admin,()=>{throw Error('No devices expected');},'buyer',n);
 const ref=admin.doc('accounts/buyer/notifications/'+n.id);await ref.update({readAt:Timestamp.now()});
 await admin.doc('accounts/buyer').update({'notificationPreferences.push':true});
 let sends=0;await emitNotice(admin,()=>sends++,'buyer',n);
 assert.equal((await admin.collection('accounts/buyer/notifications').get()).size,1);assert.ok((await ref.get()).data().readAt);assert.equal(sends,0);
});
test('matching new listings deduplicate, edits do not alert, and saved items get sold events',async()=> {
 const since='2026-12-01T00:00:00.000Z';
 await admin.doc('accounts/buyer').update({notificationPreferences:{push:false,search_matches:true},searchAlertsSince:since,
   savedSearches:[{query:'toy car',createdAt:since}],recentSearches:[{query:'car',createdAt:since}]});
 const item={title:'Toy car',ownerUserId:'seller',tradeType:'sale',listingStatus:'active',publishedAt:'2026-12-07T00:00:00Z'};
 await notifyListing(admin,()=>{},'item',null,item);await notifyListing(admin,()=>{},'item',null,item);
 assert.equal((await admin.collection('accounts/buyer/notifications').get()).size,1);
 assert.equal((await admin.collection('accounts/outsider/notifications').get()).size,0);
 await notifyListing(admin,()=>{},'item',item,{...item,title:'Edited car'});
 assert.equal((await admin.collection('accounts/buyer/notifications').get()).size,1);
 await notifyListing(admin,()=>{},'item',item,{...item,listingStatus:'completed'});
 assert.ok((await admin.doc('accounts/buyer/notifications/favorite_sold:item').get()).exists);
 await admin.doc('accounts/buyer').update({'notificationPreferences.saved_items':false});
 await notifyListing(admin,()=>{},'item',item,{...item,listingStatus:'completed'});
 assert.equal((await admin.collection('accounts/buyer/notifications').get()).size,2);
});
test('oversized histories and invalid notification preferences are refused',async()=> {
 await no(updateDoc(doc(db('buyer'),'accounts/buyer'),{recentSearches:Array(11).fill({id:'x',query:'car'})}));
 await no(updateDoc(doc(db('buyer'),'accounts/buyer'),{notificationPreferences:{messages:'yes'}}));
 await ok(updateDoc(doc(db('buyer'),'accounts/buyer'),{notificationPreferences:{messages:false,search_matches:true}}));
});
test('review, swap, own-status and search notices accept the right real sources only',async()=>{
 await admin.doc('conversations/chat').update({isCompleted:true,isSwapOffer:true,swapStatus:'accepted'});
 const base={text:'Toy car',createdAt:serverTimestamp(),readAt:null};
 await ok(setDoc(doc(db('buyer'),'accounts/buyer/notifications/review:chat'),{...base,kind:'review',targetId:'chat',source:{conversationId:'chat',actorUserId:'seller'}}));
 await ok(setDoc(doc(db('buyer'),'accounts/buyer/notifications/swap:chat:accepted'),{...base,kind:'swap',targetId:'chat',source:{status:'accepted',actorUserId:'seller'}}));
 await no(setDoc(doc(db('seller'),'accounts/seller/notifications/swap:chat:accepted'),{...base,kind:'swap',targetId:'chat',source:{status:'accepted',actorUserId:'seller'}}));
 await admin.doc('listings/item').update({listingStatus:'held'});
 await ok(setDoc(doc(db('seller'),'accounts/seller/notifications/listing:item:held'),{...base,kind:'listing',targetId:'item',source:{status:'held',actorUserId:'seller'}}));
 await admin.doc('listings/item').update({listingStatus:'active'});
 await admin.doc('accounts/buyer').update({notificationPreferences:{search_matches:true},savedSearches:[{id:'a',query:'Toy'}]});
 await ok(setDoc(doc(db('buyer'),'accounts/buyer/notifications/search_match:item'),{...base,kind:'search_match',targetId:'item',source:{query:'Toy',actorUserId:'seller'}}));
 await no(setDoc(doc(db('outsider'),'accounts/outsider/notifications/search_match:item'),{...base,kind:'search_match',targetId:'item',source:{query:'Toy',actorUserId:'seller'}}));
});
test('a zero-score completed trade is already rated and cannot create another review prompt',async()=> {
 await admin.doc('conversations/chat').update({isCompleted:true,buyerRating:0});
 await no(setDoc(doc(db('buyer'),'accounts/buyer/notifications/review:chat'),{kind:'review',text:'Toy car',targetId:'chat',source:{conversationId:'chat',actorUserId:'seller'},createdAt:serverTimestamp(),readAt:null}));
});
