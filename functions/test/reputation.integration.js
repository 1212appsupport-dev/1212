const {test,before,beforeEach,after}=require('node:test');
const assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,updateDoc,getDoc,writeBatch,deleteDoc,serverTimestamp}=require('firebase/firestore');
let env;const db=uid=>env.authenticatedContext(uid).firestore();
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{const s=c.firestore();
 await setDoc(doc(s,'listings/toy'),{ownerUserId:'seller',listingStatus:'active'});
 await setDoc(doc(s,'publicProfiles/buyer'),{name:'Pat',avatarUrl:null});
 await setDoc(doc(s,'publicProfiles/seller'),{name:'Daisy',avatarUrl:null});
 await setDoc(doc(s,'conversations/chat'),{buyerUserId:'buyer',sellerUserId:'seller',item:{id:'toy'},messages:[],isCompleted:false});
});});
after(async()=>env.cleanup());
async function complete(){
 await ok(updateDoc(doc(db('seller'),'conversations/chat'),{isCompleted:true,sellerConfirmedCompletion:true}));
 const s=db('seller'),batch=writeBatch(s);batch.update(doc(s,'listings/toy'),{listingStatus:'completed',completedConversationId:'chat'});
 for(const uid of ['buyer','seller'])batch.set(doc(s,`publicTradeCredits/toy_${uid}`),{userId:uid,itemId:'toy',conversationId:'chat',completedAt:serverTimestamp()});
 await ok(batch.commit());
}
async function rate(uid,rating,note='') {
 const recipient=uid==='buyer'?'seller':'buyer',s=db(uid),batch=writeBatch(s);
 batch.update(doc(s,'conversations/chat'),uid==='buyer'?{buyerRating:rating,buyerReviewNote:note}:{sellerRating:rating,sellerReviewNote:note});
 batch.set(doc(s,`publicReviews/toy_${recipient}`),{itemId:'toy',conversationId:'chat',authorUserId:uid,recipientUserId:recipient,authorName:uid==='buyer'?'Pat':'Daisy',rating,note,createdAt:serverTimestamp(),reply:''});
 return batch.commit();
}
test('scores require owner-confirmed completion; both participants receive one immutable credit',async()=>{
 await no(rate('buyer',5,'Fake'));
 await no(updateDoc(doc(db('buyer'),'conversations/chat'),{isCompleted:true,sellerConfirmedCompletion:true}));
 await no(setDoc(doc(db('buyer'),'publicTradeCredits/toy_seller'),{userId:'seller',itemId:'toy',conversationId:'chat',completedAt:serverTimestamp()}));
 await complete();
 await ok(getDoc(doc(db('outside'),'publicTradeCredits/toy_seller')));
 await no(updateDoc(doc(db('buyer'),'publicTradeCredits/toy_seller'),{itemId:'other'}));
 await no(setDoc(doc(db('buyer'),'publicTradeCredits/duplicate'),{userId:'seller',itemId:'toy',conversationId:'chat',completedAt:serverTimestamp()}));
});
test('low ratings and public comments persist; recipient can reply but cannot change or delete stars',async()=>{
 await complete();await ok(rate('buyer',1,'Late handover'));await ok(rate('seller',4,'Good communication'));
 const s=db('seller'),ref=doc(s,'publicReviews/toy_seller');
 assert.equal((await getDoc(doc(db('outside'),'publicReviews/toy_seller'))).data().rating,1);
 await no(updateDoc(ref,{rating:5,note:'Great'}));await no(deleteDoc(ref));await no(rate('buyer',5,'Changed'));
 await no(updateDoc(doc(db('outside'),'publicReviews/toy_seller'),{reply:'Fake'}));
 await ok(updateDoc(ref,{reply:'Sorry for the delay.'}));assert.equal((await getDoc(ref)).data().rating,1);
 await no(updateDoc(ref,{reply:'x'.repeat(1001)}));
});
test('a forged author, unrelated recipient, duplicate transaction or unconfirmed conversation cannot create a review',async()=>{
 await complete();const template={itemId:'toy',conversationId:'chat',authorUserId:'buyer',recipientUserId:'seller',authorName:'Pat',rating:5,note:'',createdAt:serverTimestamp(),reply:''};
 await no(setDoc(doc(db('outside'),'publicReviews/toy_seller'),template));
 await no(setDoc(doc(db('buyer'),'publicReviews/toy_buyer'),{...template,recipientUserId:'buyer'}));
 await no(setDoc(doc(db('buyer'),'publicReviews/toy_seller'),{...template,authorName:'Fake'}));
 await no(updateDoc(doc(db('seller'),'listings/toy'),{completedConversationId:'different'}));
 await env.withSecurityRulesDisabled(async c=>{await setDoc(doc(c.firestore(),'conversations/other'),{buyerUserId:'outside',sellerUserId:'seller',item:{id:'toy'},isCompleted:true,sellerConfirmedCompletion:true,messages:[]});});
 await no(updateDoc(doc(db('outside'),'listings/toy'),{listingStatus:'completed',completedConversationId:'other'}));
});

test('zero is a real completed-trade rating; invalid scores and unconfirmed trades are rejected',async()=>{
 await no(rate('buyer',0,'Before handover'));
 await complete();await no(rate('buyer',-1,'Invalid'));await no(rate('buyer',6,'Invalid'));
 await ok(rate('buyer',0,'Item did not work'));
 const ref=doc(db('seller'),'publicReviews/toy_seller');
 assert.equal((await getDoc(ref)).data().rating,0);
 await no(updateDoc(ref,{rating:5}));await no(deleteDoc(ref));
});
