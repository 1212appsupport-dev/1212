const {test,before,beforeEach,after}=require('node:test');
const assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,updateDoc,getDoc,writeBatch,arrayUnion,serverTimestamp}=require('firebase/firestore');
let env,seq=0;const db=uid=>env.authenticatedContext(uid).firestore();
const chat={id:'chat',buyerUserId:'buyer',sellerUserId:'seller',parentName:'Daisy',tag:'購買',item:{id:'toy',ownerUserId:'seller',tradeType:'sale',price:380},messages:[],isCompleted:false};
const offer=(revision,amountCents,proposerUserId,status='pending')=>({revision,amountCents,proposerUserId,status});
const msg=uid=>({id:`offer-${++seq}`,senderUserId:uid,text:'Offer update',sentAt:'2026-12-07T10:00:00Z'});
const change=(uid,priceOffer)=>updateDoc(doc(db(uid),'conversations/chat'),{priceOffer,completionRequestedByBuyer:false,messages:arrayUnion(msg(uid))});
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{const s=c.firestore();
 await setDoc(doc(s,'listings/toy'),{ownerUserId:'seller',listingStatus:'active',tradeType:'sale',price:380});await setDoc(doc(s,'conversations/chat'),chat);
 for(const uid of ['buyer','seller'])await setDoc(doc(s,`publicProfiles/${uid}`),{name:uid,avatarUrl:null});
});});after(async()=>env.cleanup());
async function complete(id='chat') {const s=db('seller'),b=writeBatch(s);b.update(doc(s,`conversations/${id}`),{isCompleted:true,sellerConfirmedCompletion:true});b.update(doc(s,'listings/toy'),{listingStatus:'completed',completedConversationId:id});for(const uid of ['buyer','seller'])b.set(doc(s,`publicTradeCredits/toy_${uid}`),{userId:uid,itemId:'toy',conversationId:id,completedAt:serverTimestamp()});return b.commit();}
async function rate(uid,rating){const s=db(uid),b=writeBatch(s),buyer=uid==='buyer',target=buyer?'seller':'buyer';b.update(doc(s,'conversations/chat'),buyer?{buyerRating:rating,buyerReviewNote:'Review'}:{sellerRating:rating,sellerReviewNote:'Review'});b.set(doc(s,`publicReviews/toy_${target}`),{itemId:'toy',conversationId:'chat',authorUserId:uid,recipientUserId:target,authorName:uid,rating,note:'Review',reply:'',createdAt:serverTimestamp()});return b.commit();}

test('offer amounts, actors, turns and revisions cannot be forged',async()=>{
 await no(change('seller',offer(1,30000,'seller')));await no(change('outside',offer(1,30000,'outside')));
 for(const amount of [0,-1,38001,300.5,100000001])await no(change('buyer',offer(1,amount,'buyer')));
 await no(change('buyer',{...offer(1,30000,'buyer'),extra:'forged'}));await ok(change('buyer',offer(1,30000,'buyer')));
 await no(change('buyer',offer(2,30000,'buyer','accepted')));await no(change('seller',offer(1,35000,'seller')));await no(change('seller',offer(2,30000,'seller')));
 await ok(change('seller',offer(2,35050,'seller')));await no(change('seller',offer(3,35050,'seller','accepted')));await no(change('buyer',offer(3,1,'seller','accepted')));
 await ok(change('buyer',offer(3,35050,'seller','accepted')));
 assert.equal((await getDoc(doc(db('seller'),'listings/toy'))).data().listingStatus,'active');
 await no(change('seller',null));await no(change('buyer',offer(4,35050,'seller','declined')));
});
test('decline, cancellation and full-price request keep the same chat with fresh revisions',async()=>{
 await ok(change('buyer',offer(1,30000,'buyer')));await no(change('seller',offer(2,30000,'buyer','cancelled')));
 await ok(change('seller',offer(2,30000,'buyer','declined')));await no(change('seller',offer(3,30000,'buyer','accepted')));
 await ok(change('buyer',offer(3,38000,'buyer')));await ok(change('seller',offer(4,38000,'buyer','accepted')));
 await no(updateDoc(doc(db('seller'),'conversations/chat'),{isCompleted:true,sellerConfirmedCompletion:true}));
 await ok(updateDoc(doc(db('buyer'),'conversations/chat'),{completionRequestedByBuyer:true}));
 await ok(change('buyer',offer(5,38000,'buyer','cancelled')));assert.equal((await getDoc(doc(db('buyer'),'conversations/chat'))).data().completionRequestedByBuyer,false);await ok(change('buyer',offer(6,36000,'buyer')));await ok(change('buyer',offer(7,36000,'buyer','cancelled')));
});
test('unavailable listings and non-sale/swap chats reject new price offers',async()=>{
 for(const listingStatus of ['held','paused','completed','deleted']){await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'listings/toy'),{listingStatus}));await no(change('buyer',offer(1,30000,'buyer')));}
 await env.withSecurityRulesDisabled(c=>updateDoc(doc(c.firestore(),'listings/toy'),{listingStatus:'active',tradeType:'free'}));await no(change('buyer',offer(1,30000,'buyer')));
 await env.withSecurityRulesDisabled(async c=>{await updateDoc(doc(c.firestore(),'listings/toy'),{tradeType:'sale'});await updateDoc(doc(c.firestore(),'conversations/chat'),{isSwapOffer:true});});await no(change('buyer',offer(1,30000,'buyer')));
});
test('creation cannot inject an offer; every offer transition needs a new actor-owned message',async()=>{
 const s=db('buyer'),initial={...chat,id:'new',messages:[msg('buyer')]};await no(setDoc(doc(s,'conversations/new'),{...initial,priceOffer:offer(1,30000,'buyer','accepted')}));await ok(setDoc(doc(s,'conversations/new'),initial));
 await no(updateDoc(doc(s,'conversations/chat'),{priceOffer:offer(1,30000,'buyer')}));await no(updateDoc(doc(s,'conversations/chat'),{priceOffer:offer(1,30000,'buyer'),messages:arrayUnion(msg('seller'))}));
});
test('competing decisions apply once; confirmed handover updates the listing and enables independent buyer/seller reviews',async()=>{
 await ok(change('buyer',offer(1,30000,'buyer')));await no(complete());await no(rate('buyer',5));
 const results=await Promise.allSettled([change('seller',offer(2,30000,'buyer','accepted')),change('seller',offer(2,30000,'buyer','declined'))]);assert.equal(results.filter(x=>x.status==='fulfilled').length,1);
 const current=(await getDoc(doc(db('buyer'),'conversations/chat'))).data().priceOffer;
 if(current.status==='declined'){await ok(change('buyer',offer(3,30000,'buyer')));await ok(change('seller',offer(4,30000,'buyer','accepted')));}
 await no(updateDoc(doc(db('buyer'),'conversations/chat'),{isCompleted:true,sellerConfirmedCompletion:true}));await ok(complete());
 assert.equal((await getDoc(doc(db('buyer'),'listings/toy'))).data().listingStatus,'completed');
 await ok(rate('buyer',0));await ok(rate('seller',5));
 assert.equal((await getDoc(doc(db('outside'),'publicReviews/toy_seller'))).data().rating,0);assert.equal((await getDoc(doc(db('outside'),'publicReviews/toy_buyer'))).data().rating,5);
 await no(rate('buyer',5));await no(change('seller',offer(9,30000,'buyer','cancelled')));
 await env.withSecurityRulesDisabled(c=>setDoc(doc(c.firestore(),'conversations/second'),{...chat,id:'second',priceOffer:offer(2,32000,'buyer','accepted')}));await no(complete('second'));
});
