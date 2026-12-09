const {test,before,beforeEach,after}=require('node:test');
const {setFollow}=require('./follow_helpers');
const assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,runTransaction,arrayUnion,arrayRemove,serverTimestamp,writeBatch}=require('firebase/firestore');
let env;const db=uid=>env.authenticatedContext(uid).firestore();
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{
 for(const [path,data]of Object.entries({'listings/toy':{ownerUserId:'seller',listingStatus:'active'},'accounts/seller':{name:'Daisy'},'accounts/buyer':{name:'Pat',childAgeRange:'18-24 個月'},'adminUsers/admin':{role:'admin',managedByOwner:true},'conversations/chat':{id:'chat',buyerUserId:'buyer',sellerUserId:'seller',item:{id:'toy'},isCompleted:false,messages:[]},'publicProfiles/buyer':{name:'Pat',avatarUrl:null},'publicProfiles/seller':{name:'Daisy',avatarUrl:null}}))await setDoc(doc(c.firestore(),path),data);
 });});
after(async()=>env.cleanup());
async function finish(s){return runTransaction(s,async tx=>{
 const chat=doc(s,'conversations/chat'),listing=doc(s,'listings/toy');await tx.get(chat);await tx.get(listing);
 const credits=[];for(const uid of ['buyer','seller'])credits.push(await tx.get(doc(s,`publicTradeCredits/toy_${uid}`)));
 tx.update(chat,{isCompleted:true,sellerConfirmedCompletion:true});tx.update(listing,{listingStatus:'completed',completedConversationId:'chat'});
 for(const [i,uid]of ['buyer','seller'].entries())if(!credits[i].exists())tx.set(credits[i].ref,{userId:uid,itemId:'toy',conversationId:'chat',completedAt:serverTimestamp()});
});}
test('buyer requests completion; owner confirmation atomically completes the listing and counts once across retries',async()=>{
 await ok(updateDoc(doc(db('buyer'),'conversations/chat'),{completionRequestedByBuyer:true}));assert.equal((await getDoc(doc(db('seller'),'conversations/chat'))).data().isCompleted,false);
 await no(updateDoc(doc(db('buyer'),'conversations/chat'),{isCompleted:true}));await no(updateDoc(doc(db('seller'),'conversations/chat'),{completionRequestedByBuyer:false}));
 await ok(finish(db('seller')));await ok(finish(db('seller')));assert.equal((await getDoc(doc(db('buyer'),'conversations/chat'))).data().sellerConfirmedCompletion,true);assert.equal((await getDoc(doc(db('buyer'),'listings/toy'))).data().completedConversationId,'chat');
 for(const uid of ['buyer','seller'])assert.equal((await getDoc(doc(db(uid),`publicTradeCredits/toy_${uid}`))).data().itemId,'toy');await no(updateDoc(doc(db('buyer'),'conversations/chat'),{isCompleted:false}));
});
test('publication time is assigned at creation and cannot be changed by editing',async()=>{
 const s=db('seller'),ref=doc(s,'listings/new');await ok(setDoc(ref,{ownerUserId:'seller',listingStatus:'active',publishedAt:serverTimestamp()}));const time=(await getDoc(ref)).data().publishedAt;
 await ok(updateDoc(ref,{title:'Edited'}));assert.deepEqual((await getDoc(ref)).data().publishedAt,time);await no(updateDoc(ref,{publishedAt:serverTimestamp()}));await no(setDoc(doc(s,'listings/future'),{ownerUserId:'seller',publishedAt:'2099-01-01T00:00:00Z'}));
});
test('incremental age and follow writes preserve unrelated remote edits and stay private',async()=>{
 const s=db('buyer'),ref=doc(s,'accounts/buyer');await ok(setDoc(ref,{name:'Phone B edit'},{merge:true}));await ok(setDoc(ref,{childAgeRange:'2-3 歲'},{merge:true}));await ok(setFollow(s,'buyer','seller',true));await ok(setDoc(ref,{favoriteItemIds:arrayUnion('toy')},{merge:true}));await ok(setFollow(s,'buyer','seller',false));
 const data=(await getDoc(ref)).data();assert.equal(data.name,'Phone B edit');assert.equal(data.childAgeRange,'2-3 歲');assert.deepEqual(data.favoriteItemIds,['toy']);assert.deepEqual(data.followedUserIds,[]);await no(getDoc(doc(db('seller'),'accounts/buyer')));
});
async function lowReview(){await finish(db('seller'));const s=db('buyer'),batch=writeBatch(s);batch.update(doc(s,'conversations/chat'),{buyerRating:1,buyerReviewNote:'Late handover'});batch.set(doc(s,'publicReviews/toy_seller'),{itemId:'toy',conversationId:'chat',authorUserId:'buyer',recipientUserId:'seller',authorName:'Pat',rating:1,note:'Late handover',createdAt:serverTimestamp(),reply:''});await ok(batch.commit());}
const report={id:'r1',itemId:'toy',targetType:'review',reviewId:'toy_seller',reporterUserId:'seller',reason:'Contains private information',createdAt:'2026-12-07T00:00:00Z'};
test('review reports are private and retry-safe; clients cannot spoof identities or resolve them',async()=>{
 await lowReview();const s=db('seller'),ref=doc(s,'reports/r1');async function submit(){return runTransaction(s,async tx=>{const before=await tx.get(ref);if(!before.exists())tx.set(ref,report);});}
 await ok(submit());await ok(updateDoc(doc(db('admin'),'reports/r1'),{status:'resolved',resolution:'no_violation'}));await ok(submit());assert.equal((await getDoc(ref)).data().status,'resolved');await no(getDoc(doc(db('buyer'),'reports/r1')));await no(updateDoc(ref,{status:'resolved'}));await no(setDoc(doc(db('buyer'),'reports/forged'),{...report,id:'forged'}));await no(setDoc(doc(s,'reports/missing'),{...report,id:'missing',reviewId:'missing'}));
});
test('moderation redacts text but retains negative stars, protects originals and allows audited restoration',async()=>{
 await lowReview();await ok(setDoc(doc(db('seller'),'reports/r1'),report));const s=db('admin'),ref=doc(s,'publicReviews/toy_seller'),backup=doc(s,'reviewModeration/toy_seller'),original=(await getDoc(ref)).data();
 const batch=writeBatch(s);batch.set(backup,{note:original.note,reply:original.reply,authorUserId:'buyer',recipientUserId:'seller'});batch.update(ref,{note:'',reply:'',commentHidden:true});batch.update(doc(s,'reports/r1'),{status:'resolved',resolution:'comment_hidden'});batch.set(doc(s,'adminAudit/hide'),{actorUserId:'admin',action:'review_comment_hidden',targetId:'toy_seller',createdAt:serverTimestamp()});await ok(batch.commit());
 const pub=(await getDoc(doc(db('buyer'),'publicReviews/toy_seller'))).data();assert.equal(pub.rating,1);assert.equal(pub.note,'');assert.equal(pub.commentHidden,true);await no(getDoc(doc(db('seller'),'reviewModeration/toy_seller')));await no(updateDoc(doc(db('buyer'),'publicReviews/toy_seller'),{commentHidden:false,note:'Fake restore'}));await no(updateDoc(doc(db('seller'),'publicReviews/toy_seller'),{reply:'Hidden reply'}));
 const text=(await getDoc(backup)).data();await ok(updateDoc(ref,{note:text.note,reply:text.reply,commentHidden:false}));assert.equal((await getDoc(ref)).data().rating,1);
});
