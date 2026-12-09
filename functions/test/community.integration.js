const {test,before,beforeEach,after}=require('node:test'),fs=require('node:fs'),assert=require('node:assert/strict');
const {initializeTestEnvironment,assertSucceeds:ok,assertFails:no}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,getDocs,collection,updateDoc,writeBatch,serverTimestamp,arrayUnion}=require('firebase/firestore');
let env;const db=uid=>env.authenticatedContext(uid).firestore();
const oldCode='abcdefghijklmnopqrstuv',nextCode='ABCDEFGHIJKLMNOPQRSTUV';
const group={name:'Private parents',description:'Nearby families',ownerUserId:'owner',isPublic:false,isClosed:false,maxMembers:100,memberCount:3,inviteCode:oldCode};
const message=(uid,id='m1')=>({id,senderUserId:uid,text:'Hello',sentAt:'2026-12-08T10:00:00Z'});
const chatId=(a,b)=>{const ids=[a,b].sort();return`dm:${ids[0].length}:${ids[0]}${ids[1]}`;};
const direct=(a='one',b='two')=>({id:chatId(a,b),isDirectChat:true,originCircleId:'g',buyerUserId:a,sellerUserId:b,parentName:'Parent',buyerName:a,sellerName:b,tag:'私訊',lastMessage:'Hello',messages:[message(a)]});
before(async()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST);env=await initializeTestEnvironment({projectId:'demo-1212',firestore:{rules:fs.readFileSync('../firestore.rules','utf8')}});});
beforeEach(async()=>{await env.clearFirestore();await env.withSecurityRulesDisabled(async c=>{const s=c.firestore();await setDoc(doc(s,'parentCircles/g'),group);await setDoc(doc(s,`circleInvites/${oldCode}`),{circleId:'g',createdAt:new Date()});for(const uid of ['owner','one','two']){await setDoc(doc(s,`parentCircles/g/members/${uid}`),{joinedAt:new Date()});await setDoc(doc(s,`accounts/${uid}/circleMemberships/g`),{joinedAt:new Date()});await setDoc(doc(s,`parentCircles/g/subscribers/${uid}`),{enabled:true,updatedAt:new Date()});}await setDoc(doc(s,'parentCircles/g/messages/m1'),{senderUserId:'one',text:'Hi',senderName:'One',sentAt:new Date()});});});
after(async()=>env.cleanup());
async function remove(actor,target='two'){const s=db(actor),b=writeBatch(s),current=(await getDoc(doc(s,'parentCircles/g'))).data();b.update(doc(s,'parentCircles/g'),{memberCount:current.memberCount-1,lastRemovedUserId:target});b.delete(doc(s,`parentCircles/g/members/${target}`));b.delete(doc(s,`accounts/${target}/circleMemberships/g`));b.delete(doc(s,`parentCircles/g/subscribers/${target}`));b.set(doc(s,`parentCircles/g/removedMembers/${target}`),{removedAt:serverTimestamp()});return b.commit();}
async function join(uid){const s=db(uid),b=writeBatch(s),n=(await getDoc(doc(s,`circleInvites/${oldCode}`))).data();assert.equal(n.circleId,'g');b.update(doc(s,'parentCircles/g'),{memberCount:3});b.set(doc(s,`parentCircles/g/members/${uid}`),{joinedAt:serverTimestamp(),inviteCode:oldCode});b.set(doc(s,`accounts/${uid}/circleMemberships/g`),{joinedAt:serverTimestamp()});b.set(doc(s,`parentCircles/g/subscribers/${uid}`),{enabled:true,updatedAt:serverTimestamp()});return b.commit();}

test('only the current owner can rename or transfer; former owner can leave after transfer',async()=>{
 await no(updateDoc(doc(db('one'),'parentCircles/g'),{name:'Hijacked'}));await ok(updateDoc(doc(db('owner'),'parentCircles/g'),{name:'New parents',description:'New description'}));
 await no(updateDoc(doc(db('owner'),'parentCircles/g'),{name:'X'}));await no(updateDoc(doc(db('owner'),'parentCircles/g'),{ownerUserId:'outside'}));
 await ok(updateDoc(doc(db('owner'),'parentCircles/g'),{ownerUserId:'one'}));await no(updateDoc(doc(db('owner'),'parentCircles/g'),{name:'Old owner'}));await ok(updateDoc(doc(db('one'),'parentCircles/g'),{name:'New owner group'}));
 const s=db('owner'),b=writeBatch(s);b.update(doc(s,'parentCircles/g'),{memberCount:2});b.delete(doc(s,'parentCircles/g/members/owner'));b.delete(doc(s,'accounts/owner/circleMemberships/g'));b.delete(doc(s,'parentCircles/g/subscribers/owner'));await ok(b.commit());
});
test('owner removal updates count, membership, private index and subscription atomically and blocks rejoining until restored',async()=>{
 await no(getDocs(collection(db('one'),'parentCircles/g/members')));await ok(getDocs(collection(db('owner'),'parentCircles/g/members')));
 await no(remove('one'));await no(remove('owner','owner'));
 await no(updateDoc(doc(db('owner'),'parentCircles/g'),{memberCount:2,lastRemovedUserId:'two'}));await ok(remove('owner'));
 await no(getDoc(doc(db('two'),'parentCircles/g/messages/m1')));await no(join('two'));
 const s=db('one'),b=writeBatch(s);b.delete(doc(s,'parentCircles/g/removedMembers/two'));await no(b.commit());
 const owner=db('owner'),restore=writeBatch(owner);restore.delete(doc(owner,'parentCircles/g/removedMembers/two'));await ok(restore.commit());await ok(join('two'));
 assert.equal((await getDoc(doc(db('owner'),'parentCircles/g'))).data().memberCount,3);
});
test('reset invitation revokes old code in the same batch; a nonowner cannot rotate or destroy it',async()=>{
 await no(updateDoc(doc(db('owner'),'parentCircles/g'),{inviteCode:nextCode}));
 for(const actor of ['one','owner']){const s=db(actor),b=writeBatch(s);b.update(doc(s,'parentCircles/g'),{inviteCode:nextCode});b.delete(doc(s,`circleInvites/${oldCode}`));b.set(doc(s,`circleInvites/${nextCode}`),{circleId:'g',createdAt:serverTimestamp()});await(actor==='owner'?ok(b.commit()):no(b.commit()));}
 assert.equal((await getDoc(doc(db('one'),`circleInvites/${oldCode}`))).exists(),false);assert.equal((await getDoc(doc(db('one'),`circleInvites/${nextCode}`))).data().circleId,'g');
});
test('closing a group revokes messages, invitations and new subscription writes and cannot be reversed',async()=>{
 const s=db('owner'),b=writeBatch(s);b.update(doc(s,'parentCircles/g'),{isClosed:true,isPublic:false,inviteCode:null,closedAt:serverTimestamp()});b.delete(doc(s,`circleInvites/${oldCode}`));await ok(b.commit());
 await no(getDoc(doc(db('one'),'parentCircles/g/messages/m1')));await no(setDoc(doc(db('one'),'parentCircles/g/messages/new'),{senderUserId:'one',senderName:'One',text:'No',sentAt:serverTimestamp()}));
 await no(updateDoc(doc(db('one'),'parentCircles/g/subscribers/one'),{enabled:true,updatedAt:serverTimestamp()}));await no(updateDoc(doc(s,'parentCircles/g'),{isClosed:false}));
 await ok(getDoc(doc(db('one'),'parentCircles/g')));await no(getDoc(doc(db('outside'),'parentCircles/g')));
});
test('same-group direct chats contain no pretend listing and cannot generate trades, offers or ratings',async()=>{
 const c=direct(),id=c.id,s=db('one');await ok(getDoc(doc(s,`directConversations/${id}`)));await no(setDoc(doc(db('outside'),`directConversations/${id}`),c));await no(setDoc(doc(s,'directConversations/fake-id'),c));
 await no(setDoc(doc(s,`directConversations/${id}`),{...c,item:{id:'fake'}}));await ok(setDoc(doc(s,`directConversations/${id}`),c));
 await no(getDoc(doc(db('outside'),`directConversations/${id}`)));
 await ok(setDoc(doc(db('two'),`accounts/two/notifications/message:${id}:m1`),{kind:'message',text:'Hello',targetId:id,source:{messageId:'m1',messageIndex:0,actorUserId:'one'},createdAt:serverTimestamp(),readAt:null}));
 for(const patch of [{isCompleted:true},{buyerRating:5},{priceOffer:{status:'accepted'}},{originCircleId:'other'},{sellerUserId:'outside'},{isDirectChat:false}])await no(updateDoc(doc(s,`directConversations/${id}`),patch));
 await ok(updateDoc(doc(db('two'),`directConversations/${id}`),{messages:arrayUnion(message('two','reply')),lastMessage:'Reply'}));
 await remove('owner','two');await ok(updateDoc(doc(db('two'),`directConversations/${id}`),{messages:arrayUnion(message('two','after-leave')),lastMessage:'Still private'}));
 const other=direct('two','owner');await no(setDoc(doc(db('two'),`directConversations/${other.id}`),other));
});

test('personal blocks are pair-private, only owner can remove them, and either side is prevented from messaging',async()=>{
 const {deleteDoc}=require('firebase/firestore');const c=direct(),id=c.id,path=`directConversations/${id}`;
 await ok(setDoc(doc(db('one'),path),c));
 await ok(setDoc(doc(db('two'),'accounts/two/blockedPeers/one'),{name:'One',createdAt:serverTimestamp()}));
 await ok(getDoc(doc(db('one'),'accounts/two/blockedPeers/one')));await no(getDoc(doc(db('outside'),'accounts/two/blockedPeers/one')));
 await no(getDocs(collection(db('one'),'accounts/two/blockedPeers')));await ok(getDocs(collection(db('two'),'accounts/two/blockedPeers')));
 await no(deleteDoc(doc(db('one'),'accounts/two/blockedPeers/one')));
 for(const uid of ['one','two'])await no(updateDoc(doc(db(uid),path),{messages:arrayUnion(message(uid,`blocked-${uid}`)),lastMessage:'Blocked'}));
 await ok(getDoc(doc(db('one'),path)));await ok(deleteDoc(doc(db('two'),'accounts/two/blockedPeers/one')));
 await ok(updateDoc(doc(db('two'),path),{messages:arrayUnion(message('two','unblocked')),lastMessage:'Reply'}));
});
test('first photo grants require shared membership and only permit scoped private attachments',async()=>{
 const c=direct(),id=c.id,path=`directConversations/${id}`,grant=`chatPhotoScopes/${id}`;
 const scope={buyerUserId:'one',sellerUserId:'two',isDirectChat:true,originCircleId:'g',listingId:''};
 await no(setDoc(doc(db('outside'),grant),scope));await ok(setDoc(doc(db('one'),grant),scope));
 await no(getDoc(doc(db('outside'),grant)));await no(updateDoc(doc(db('one'),grant),{sellerUserId:'outside'}));
 const photo=`chat_photos/one/${id}/m1/${'a'.repeat(64)}.jpg`;
 const m={...message('one','m1'),text:'Photo',photoPaths:[photo]};
 for(const invalid of ['/phone/private.jpg','https://example.test/public.jpg',photo.replace('/one/','/two/'),photo.replace(`/${id}/`,'/other/'),photo.replace('/m1/','/m2/')])
   await no(setDoc(doc(db('one'),path),{...c,messages:[{...m,photoPaths:[invalid]}]}));
 await no(setDoc(doc(db('one'),path),{...c,messages:[{...m,photoPaths:Array(6).fill(photo)}]}));
 await ok(setDoc(doc(db('one'),path),{...c,messages:[m]}));await ok(getDoc(doc(db('two'),path)));
 await ok(setDoc(doc(db('two'),'accounts/two/blockedPeers/one'),{name:'One',createdAt:serverTimestamp()}));
 await no(updateDoc(doc(db('one'),path),{messages:arrayUnion({...m,id:'m2',photoPaths:[photo.replace('/m1/','/m2/')]}),lastMessage:'Photo'}));
});
test('safety reports are source verified, private to reporter and admins, with immutable evidence',async()=>{
 const c=direct(),id=c.id;await ok(setDoc(doc(db('one'),`directConversations/${id}`),c));
 await env.withSecurityRulesDisabled(async context=>{for(const uid of ['one','two'])await setDoc(doc(context.firestore(),`publicProfiles/${uid}`),{name:uid});});
 const report={reporterUserId:'two',targetUserId:'one',scope:'directConversations',sourceId:id,messageId:c.messages[0].id,messageIndex:0,text:c.messages[0].text,photoPaths:[],reason:'Harassment',status:'pending',createdAt:serverTimestamp()};
 await ok(setDoc(doc(db('two'),'chatReports/r'),report));
 await no(setDoc(doc(db('outside'),'chatReports/spoof'),{...report,reporterUserId:'outside'}));
 for(const [key,value] of Object.entries({text:'Fabricated',targetUserId:'outside',messageId:'missing',messageIndex:99,photoPaths:['fake']}))await no(setDoc(doc(db('two'),`chatReports/bad-${key}`),{...report,[key]:value}));
 await no(getDoc(doc(db('one'),'chatReports/r')));await ok(getDoc(doc(db('two'),'chatReports/r')));await no(getDocs(collection(db('two'),'chatReports')));
 await no(updateDoc(doc(db('two'),'chatReports/r'),{status:'reviewed'}));
 const adm=env.authenticatedContext('admin',{email:'jtccheung5@gmail.com',email_verified:true,firebase:{sign_in_provider:'google.com'}}).firestore();
 await ok(getDocs(collection(adm,'chatReports')));
 await no(updateDoc(doc(adm,'chatReports/r'),{text:'Altered evidence',status:'reviewed',reviewedBy:'admin',reviewedAt:serverTimestamp()}));
 await ok(updateDoc(doc(adm,'chatReports/r'),{status:'reviewed',reviewedBy:'admin',reviewedAt:serverTimestamp()}));
 await ok(setDoc(doc(db('two'),'chatReports/group'),{...report,scope:'parentCircles',sourceId:'g',messageId:'m1',messageIndex:-1,text:'Hi'}));
 await no(setDoc(doc(db('outside'),'chatReports/group-out'),{...report,reporterUserId:'outside',scope:'parentCircles',sourceId:'g',messageId:'m1',messageIndex:-1,text:'Hi'}));
 const profile={...report,scope:'user',sourceId:'',messageId:'',messageIndex:-1,text:''};
 await ok(setDoc(doc(db('two'),'chatReports/user'),profile));await no(setDoc(doc(db('two'),'chatReports/self'),{...profile,targetUserId:'two'}));await no(setDoc(doc(db('two'),'chatReports/missing'),{...profile,targetUserId:'missing'}));
});
