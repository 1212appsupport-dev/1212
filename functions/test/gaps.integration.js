const {test,before,beforeEach,after}=require('node:test');
const assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc,writeBatch,runTransaction,arrayUnion,deleteDoc}=require('firebase/firestore');
let env;const db=uid=>env.authenticatedContext(uid).firestore();
const swap={id:'swap',buyerUserId:'buyer',sellerUserId:'seller',item:{id:'toy',ownerUserId:'seller'},isSwapOffer:true,offeredItem:'Books',offeredPhotoPaths:[],swapStatus:'pending',isCompleted:false,messages:[{id:'m1',senderUserId:'buyer',text:'Books for camera',sentAt:'2026-12-06T10:00:00Z'}]};
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{await setDoc(doc(c.firestore(),'listings/toy'),{ownerUserId:'seller',listingStatus:'active'});await setDoc(doc(c.firestore(),'accounts/seller'),{name:'Seller'});});});
after(async()=>env?.cleanup());
test('favorites are private, scoped to one account, and never edit another owner listing',async()=>{
 await ok(setDoc(doc(db('buyer'),'accounts/buyer'),{favoriteItemIds:arrayUnion('toy')},{merge:true}));
 await no(getDoc(doc(db('other'),'accounts/buyer')));await no(setDoc(doc(db('other'),'accounts/buyer'),{favoriteItemIds:[]},{merge:true}));
 await no(updateDoc(doc(db('buyer'),'listings/toy'),{isFavorite:true}));assert.equal((await getDoc(doc(db('buyer'),'listings/toy'))).data().isFavorite,undefined);
});
test('public profiles reject private fields and forged owners',async()=>{
 await ok(setDoc(doc(db('seller'),'publicProfiles/seller'),{name:'Pat',avatarUrl:null}));assert.equal((await getDoc(doc(db('other'),'publicProfiles/seller'))).data().name,'Pat');
 await no(setDoc(doc(db('seller'),'publicProfiles/seller'),{name:'Pat',avatarUrl:null,email:'private@example.invalid'}));await no(setDoc(doc(db('buyer'),'publicProfiles/seller'),{name:'Fake',avatarUrl:null}));
});
async function boost(store,id){return runTransaction(store,async tx=>{
 const account=doc(store,'accounts/seller'),snapshot=await tx.get(account),old=snapshot.data()?.boostedListingId;
 if(snapshot.data()?.freeBoostListingId)throw new Error('already-used');
 if(old&&old!==id){const held=await tx.get(doc(store,`listings/${old}`));if(held.exists()&&held.data().isBoosted&&!['completed','deleted'].includes(held.data().listingStatus))throw new Error('slot-in-use');}
 tx.set(doc(store,`listings/${id}`),{ownerUserId:'seller',listingStatus:'active',isBoosted:true});tx.set(account,{boostedListingId:id,freeBoostListingId:id},{merge:true});
});}
test('concurrent phones get only one boost; completion and deletion never permit reuse',async()=>{
 const results=await Promise.allSettled([boost(db('seller'),'one'),boost(db('seller'),'two')]);assert.equal(results.filter(r=>r.status==='fulfilled').length,1);
 const store=db('seller'),slot=(await getDoc(doc(store,'accounts/seller'))).data().boostedListingId,other=slot==='one'?'two':'one';
 await no(setDoc(doc(store,`listings/${other}`),{ownerUserId:'seller',listingStatus:'active',isBoosted:true}));await no(updateDoc(doc(store,'accounts/seller'),{boostedListingId:other}));
 const batch=writeBatch(store);batch.update(doc(store,`listings/${slot}`),{listingStatus:'completed'});batch.update(doc(store,'accounts/seller'),{boostedListingId:null});await ok(batch.commit());
 await no(updateDoc(doc(store,`listings/${slot}`),{listingStatus:'active'}));
 await assert.rejects(boost(store,other));await no(updateDoc(doc(store,'accounts/seller'),{freeBoostListingId:null}));await no(deleteDoc(doc(store,'accounts/seller')));
 await ok(updateDoc(doc(store,`listings/${slot}`),{listingStatus:'deleted'}));await assert.rejects(boost(store,'third'));
});
test('seller-only swap decisions cannot be forged or reversed; completion must be accepted',async()=>{
 await ok(setDoc(doc(db('buyer'),'conversations/swap'),swap));
 for(const uid of ['buyer','other'])await no(updateDoc(doc(db(uid),'conversations/swap'),{swapStatus:'accepted'}));
 await no(updateDoc(doc(db('buyer'),'conversations/swap'),{isCompleted:true}));await no(updateDoc(doc(db('buyer'),'conversations/swap'),{offeredItem:'Other'}));
 await no(updateDoc(doc(db('buyer'),'listings/toy'),{listingStatus:'completed',completedConversationId:'swap'}));
 await ok(updateDoc(doc(db('seller'),'conversations/swap'),{swapStatus:'accepted'}));await no(updateDoc(doc(db('seller'),'conversations/swap'),{swapStatus:'declined'}));
 await no(updateDoc(doc(db('buyer'),'conversations/swap'),{isCompleted:true}));
 await ok(updateDoc(doc(db('buyer'),'conversations/swap'),{completionRequestedByBuyer:true}));await no(updateDoc(doc(db('buyer'),'listings/toy'),{listingStatus:'completed',completedConversationId:'swap'}));
 await no(updateDoc(doc(db('buyer'),'conversations/swap'),{sellerConfirmedCompletion:true}));
 await ok(updateDoc(doc(db('seller'),'conversations/swap'),{isCompleted:true,sellerConfirmedCompletion:true}));
 await ok(updateDoc(doc(db('buyer'),'listings/toy'),{listingStatus:'completed',completedConversationId:'swap'}));
 await no(updateDoc(doc(db('other'),'listings/toy'),{listingStatus:'completed',completedConversationId:'swap'}));await ok(updateDoc(doc(db('seller'),'conversations/swap'),{sellerRating:5,sellerReviewNote:'Thanks'}));
});
test('cancelled offers stay cancelled; nonexistent listings and forged sellers are denied',async()=>{
 await no(setDoc(doc(db('buyer'),'conversations/forged'),{...swap,sellerUserId:'other'}));await no(setDoc(doc(db('buyer'),'conversations/missing'),{...swap,item:{id:'missing'}}));
 await ok(setDoc(doc(db('buyer'),'conversations/swap'),swap));await ok(updateDoc(doc(db('buyer'),'conversations/swap'),{swapStatus:'cancelled'}));await no(updateDoc(doc(db('seller'),'conversations/swap'),{swapStatus:'accepted'}));await no(updateDoc(doc(db('buyer'),'conversations/swap'),{isCompleted:true}));
});
