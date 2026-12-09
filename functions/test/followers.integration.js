const {test,before,beforeEach,after}=require('node:test'),assert=require('node:assert/strict'),fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc}=require('firebase/firestore'),{setFollow}=require('./follow_helpers');
let env;const db=uid=>env.authenticatedContext(uid).firestore();
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{for(const uid of ['a','b','seller'])await setDoc(doc(c.firestore(),`accounts/${uid}`),{name:uid,followedUserIds:[]});});});
after(async()=>env.cleanup());
test('follow and unfollow update real popularity while retaining private relationships',async()=>{
 await ok(setFollow(db('a'),'a','seller',true));await ok(setFollow(db('a'),'a','seller',true));
 assert.equal((await getDoc(doc(db('b'),'publicSocialStats/seller'))).data().followerCount,1);
 assert.equal((await getDoc(doc(db('a'),'publicSocialStats/a'))).data().followingCount,1);
 await no(getDoc(doc(db('b'),'accounts/a')));
 await ok(setFollow(db('a'),'a','seller',false));await ok(setFollow(db('a'),'a','seller',false));
 assert.equal((await getDoc(doc(db('a'),'publicSocialStats/seller'))).data().followerCount,0);
});
test('simultaneous phones and fans cannot double-count or lose increments',async()=>{
 const s=db('a');await ok(Promise.all([setFollow(s,'a','seller',true),setFollow(s,'a','seller',true)]));
 await ok(Promise.all([setFollow(db('b'),'b','seller',true),setFollow(s,'a','seller',true)]));
 assert.equal((await getDoc(doc(s,'publicSocialStats/seller'))).data().followerCount,2);
});
test('clients cannot invent popularity, follow themselves or update someone else’s follows',async()=>{
 const s=db('a');await no(setDoc(doc(s,'publicSocialStats/seller'),{followerCount:999}));await no(setDoc(doc(s,'publicSocialStats/a'),{followerCount:99,followingCount:0}));
 await no(setDoc(doc(s,'publicSocialStats/a'),{followingCount:99}));
 await no(updateDoc(doc(s,'accounts/a'),{followedUserIds:['a']}));await no(updateDoc(doc(s,'accounts/b'),{followedUserIds:['seller']}));
 await no(updateDoc(doc(s,'accounts/a'),{followedUserIds:['seller']}));
 await ok(setFollow(s,'a','seller',true));await no(updateDoc(doc(s,'publicSocialStats/seller'),{followerCount:-1}));
});
