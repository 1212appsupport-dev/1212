const {test,before,beforeEach,after}=require('node:test');
const assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,getDocs,collection,updateDoc,deleteDoc,serverTimestamp,runTransaction}=require('firebase/firestore');
let env;const db=(uid,claims={})=>env.authenticatedContext(uid,claims).firestore();
const owner=()=>db('owner',{email:'jtccheung5@gmail.com',email_verified:true,firebase:{sign_in_provider:'google.com'}});
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{
 const s=c.firestore();for(const [path,data]of Object.entries({
  'accounts/owner':{userId:'owner',name:'JC'},'accounts/member':{userId:'member',name:'Pat',freeBoostListingId:'old',boostedListingId:null},'accounts/other':{userId:'other',name:'Other'},
  'adminUsers/legacy':{role:'admin'},'parentCircles/group':{name:'Private',isPublic:false,ownerUserId:'owner',memberCount:2,maxMembers:100},
  'parentCircles/group/members/owner':{joinedAt:new Date()},'parentCircles/group/members/member':{joinedAt:new Date()},
  'listings/old':{ownerUserId:'member',isBoosted:true,listingStatus:'completed'}
 }))await setDoc(doc(s,path),data);
 });});
after(async()=>env.cleanup());
async function delegate(s,uid='other'){return setDoc(doc(s,`adminUsers/${uid}`),{role:'admin',managedByOwner:true,grantedBy:'owner',grantedAt:serverTimestamp()});}
async function give(s,actor,id){return runTransaction(s,async tx=>{const ref=doc(s,'accounts/member'),before=await tx.get(ref),previous=await tx.get(doc(s,`boostGrants/${id}`));if(previous.exists())return;tx.update(ref,{boostCredits:(before.data().boostCredits||0)+1,boostGrantId:id});tx.set(doc(s,`boostGrants/${id}`),{userId:'member',amount:1,actorUserId:actor,createdAt:serverTimestamp()});});}
async function consume(s,id){return runTransaction(s,async tx=>{const account=doc(s,'accounts/member'),before=await tx.get(account);await tx.get(doc(s,`listings/${id}`));tx.set(doc(s,`listings/${id}`),{ownerUserId:'member',isBoosted:true,listingStatus:'active',publishedAt:serverTimestamp()});tx.update(account,{boostCredits:(before.data().boostCredits||0)-1,boostedListingId:id});});}
test('only verified owners can delegate; delegates cannot delegate again and revocation is immediate',async()=>{
 await ok(getDocs(collection(owner(),'accounts')));
 await ok(getDocs(collection(db('phoneOwner',{phone_number:'+85269274083',firebase:{sign_in_provider:'phone'}}),'accounts')));
 await no(getDocs(collection(db('fake',{email:'jtccheung5@gmail.com',email_verified:false,firebase:{sign_in_provider:'google.com'}}),'accounts')));
 await no(getDocs(collection(db('password',{email:'jtccheung5@gmail.com',email_verified:true,firebase:{sign_in_provider:'password'}}),'accounts')));
 await no(getDocs(collection(db('legacy'),'accounts')));
 await no(setDoc(doc(db('member'),'adminUsers/member'),{role:'admin',managedByOwner:true}));
 await ok(delegate(owner()));await ok(getDocs(collection(db('other'),'accounts')));
 await no(delegate(db('other'),'member'));await no(deleteDoc(doc(db('other'),'adminUsers/other')));
 await ok(deleteDoc(doc(owner(),'adminUsers/other')));await no(getDocs(collection(db('other'),'accounts')));
});
test('saved searches stay private and persist; contact details and server activity time cannot be forged',async()=>{
 const ref=doc(db('member'),'accounts/member'),saved=[{id:'s1',query:'books',sort:'價錢低至高',trades:['swap'],ages:['18-24 個月'],categories:['書本教材'],region:'港島',station:'太古'}];
 await ok(updateDoc(ref,{savedSearches:saved,lastSeenAt:serverTimestamp()}));assert.deepEqual((await getDoc(doc(db('member'),'accounts/member'))).data().savedSearches,saved);
 await no(getDoc(doc(db('other'),'accounts/member')));await no(updateDoc(ref,{savedSearches:Array(21).fill(saved[0])}));
 await no(updateDoc(ref,{email:'jtccheung5@gmail.com'}));await no(updateDoc(ref,{phoneNumber:'+85269274083'}));await no(updateDoc(ref,{lastSeenAt:new Date('2099-01-01')}));
 await ok(updateDoc(doc(db('member',{email:'pat@example.com',email_verified:true}),'accounts/member'),{email:'pat@example.com'}));
 await ok(updateDoc(doc(db('member',{phone_number:'+85291234567'}),'accounts/member'),{phoneNumber:'+85291234567'}));
 assert.equal((await getDoc(doc(owner(),'accounts/member'))).data().email,'pat@example.com');
});
test('audited boost gifts retain the lifetime record; concurrent phones cannot reuse one credit',async()=>{
 await no(give(db('member'),'member','fraud'));await no(updateDoc(doc(db('member'),'accounts/member'),{boostCredits:100}));
 await ok(delegate(owner()));await ok(give(db('other'),'other','gift'));await ok(give(db('other'),'other','gift'));assert.equal((await getDoc(doc(owner(),'accounts/member'))).data().boostCredits,1);
 const account=doc(db('member'),'accounts/member');assert.equal((await getDoc(account)).data().freeBoostListingId,'old');
 const result=await Promise.allSettled([consume(db('member'),'one'),consume(db('member'),'two')]);assert.equal(result.filter(v=>v.status==='fulfilled').length,1);
 const data=(await getDoc(account)).data();assert.equal(data.boostCredits,0);assert.equal(data.freeBoostListingId,'old');await no(updateDoc(account,{freeBoostListingId:null}));await no(consume(db('member'),'third'));
 await no(deleteDoc(doc(db('other'),'boostGrants/gift')));await no(updateDoc(doc(db('other'),'boostGrants/gift'),{amount:100}));await no(updateDoc(doc(owner(),'accounts/member'),{boostCredits:10}));
});
test('hold is a real non-completed listing status and only its owner can change it',async()=>{
 const ref=doc(db('member'),'listings/held');await ok(setDoc(ref,{ownerUserId:'member',listingStatus:'active'}));await ok(updateDoc(ref,{listingStatus:'held'}));assert.equal((await getDoc(ref)).data().listingStatus,'held');
 await no(updateDoc(doc(db('other'),'listings/held'),{listingStatus:'active'}));await no(updateDoc(ref,{listingStatus:'fake-state'}));await ok(updateDoc(ref,{listingStatus:'active'}));
});
const path=(uid='member',group='group',id='photo1')=>`circle_photos/${uid}/${group}/${id}/${'a'.repeat(64)}.jpg`;
const photo=(overrides={})=>({senderUserId:'member',senderName:'Pat',text:'',photoPaths:[path()],sentAt:serverTimestamp(),...overrides});
test('group photos require membership and sender-owned scoped paths; retries use a stable message ID',async()=>{
 const s=db('member'),ref=doc(s,'parentCircles/group/messages/photo1');await ok(setDoc(ref,photo()));await ok(getDoc(doc(owner(),'parentCircles/group/messages/photo1')));await no(getDoc(doc(db('other'),'parentCircles/group/messages/photo1')));
 for(const [id,paths] of [['foreign',[path('owner','group','foreign')]],['othergroup',[path('member','elsewhere','othergroup')]],['public',['https://example.com/public.jpg']],['empty',[]],['too-many',Array(6).fill(path('member','group','too-many'))]])await no(setDoc(doc(db('member'),`parentCircles/group/messages/${id}`),photo({photoPaths:paths})));
 await no(setDoc(doc(db('other'),'parentCircles/group/messages/photo2'),photo({senderUserId:'other',photoPaths:[path('other','group','photo2')]})));await no(updateDoc(ref,{photoPaths:[path('owner')]}));
 await ok(runTransaction(s,async tx=>{const d=await tx.get(ref);if(!d.exists())tx.set(ref,photo());}));assert.equal((await getDocs(collection(db('member'),'parentCircles/group/messages'))).size,1);
});
