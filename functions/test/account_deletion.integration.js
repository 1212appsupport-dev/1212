const {test,before,beforeEach,after}=require('node:test');const assert=require('node:assert/strict');
const {initializeApp,deleteApp}=require('firebase-admin/app');const {getFirestore,FieldValue}=require('firebase-admin/firestore');
const {eraseAccount,authorizeDeletion}=require('../account_deletion');let app,db;
before(()=>{assert.ok(process.env.FIRESTORE_EMULATOR_HOST,'Local emulator only');app=initializeApp({projectId:'demo-1212'},'deletion-tests');db=getFirestore(app);});
beforeEach(async()=>{assert.ok((await fetch(`http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/demo-1212/databases/(default)/documents`,{method:'DELETE'})).ok);});
after(async()=>{await db?.terminate();await deleteApp(app);});
test('deletion requires explicit confirmation and recent verified sign-in',()=>{
 assert.equal(authorizeDeletion({uid:'u',auth_time:100},{confirm:'DELETE'},200),true);
 for(const [token,body]of [[null,{confirm:'DELETE'}],[{uid:'u',auth_time:0},{confirm:'DELETE'}],[{uid:'u',auth_time:2000},{confirm:'DELETE'}],[{uid:'u',auth_time:100},{confirm:'NO'}]])assert.equal(authorizeDeletion(token,body,1000),false);
});
test('cleanup erases own data, preserves the other participant, transfers groups and permits retry',async()=>{
 for(const [path,data]of Object.entries({
  'boostGrants/mine':{userId:'u'},'boostGrants/other':{userId:'other'},'reviewModeration/orphaned':{authorUserId:'u',note:'Original of removed review'},'reviewModeration/authored':{authorUserId:'u',note:'Private original'},'reviewModeration/received':{recipientUserId:'u',note:'Received original'},'publicReviews/authored':{authorUserId:'u',recipientUserId:'other',note:'Private'},'publicReviews/received':{authorUserId:'other',recipientUserId:'u'},'publicTradeCredits/mine':{userId:'u'},'publicTradeCredits/other':{userId:'other'},
  'accounts/other/blockedPeers/u':{name:'Deleted'},'accounts/u/blockedPeers/other':{name:'Other'},'chatReports/deleted':{targetUserId:'u'},'chatReports/authored':{reporterUserId:'u'},'accounts/u':{name:'Private',familySurvey:{children:'1'},followedUserIds:['other']},'publicSocialStats/u':{followerCount:1,followingCount:1},'publicSocialStats/other':{followerCount:1,followingCount:1},'accounts/u/devices/d':{token:'fake'},'accounts/u/circleMemberships/group':{joinedAt:new Date()},
  'accounts/other/notifications/copied':{text:'Private message',source:{actorUserId:'u'}},'accounts/other/notifications/keep':{text:'Other message',source:{actorUserId:'someone-else'}},'pushDeliveries/mine':{recipientUid:'u'},'pushDeliveries/mine/devices/d':{sent:true},'accounts/other':{name:'Other',followedUserIds:['u']},'publicProfiles/u':{name:'Private'},'listings/toy':{ownerUserId:'u',title:'Private toy'},'listings/other-toy':{ownerUserId:'other'},'reports/mine':{reporterUserId:'u',reason:'Private'},
  'conversations/chat':{buyerName:'Other',sellerName:'Private',buyerUserId:'other',sellerUserId:'u',item:{id:'toy',ownerUserId:'u',title:'Private toy',photoPaths:['private-url']},messages:[{senderUserId:'u',text:'Private'},{senderUserId:'other',text:'Keep mine'}]},
  'directConversations/dm:1:uother':{isDirectChat:true,originCircleId:'group',buyerUserId:'u',sellerUserId:'other',buyerName:'Private',sellerName:'Other',messages:[{senderUserId:'u',text:'Private direct'},{senderUserId:'other',text:'Keep direct'}]},
  'parentCircles/other':{ownerUserId:'other',memberCount:1},'parentCircles/other/removedMembers/u':{removedAt:new Date()},
  'parentCircles/group':{ownerUserId:'u',memberCount:2},'parentCircles/group/members/u':{joinedAt:new Date()},'parentCircles/group/members/other':{joinedAt:new Date()},
  'parentCircles/group/messages/own':{senderUserId:'u',text:'Private'},'parentCircles/group/messages/other':{senderUserId:'other',text:'Keep mine'}
 }))await db.doc(path).set(data);
 let deleted=false;const prefixes=[];
 const args={db,fieldValue:FieldValue,bucket:{deleteFiles:async({prefix})=>prefixes.push(prefix)},auth:{deleteUser:async uid=>{assert.equal(uid,'u');assert.equal((await db.doc('accounts/u').get()).exists,false);assert.equal((await db.doc('accounts/u/devices/d').get()).exists,false);deleted=true;}}};
 await eraseAccount(args,'u');assert.equal(deleted,true);assert.deepEqual(prefixes,['listing_photos/u/','profile_photos/u/','circle_photos/u/','chat_photos/u/']);
 for(const path of ['accounts/other/blockedPeers/u','chatReports/deleted','chatReports/authored','accounts/other/notifications/copied','pushDeliveries/mine','pushDeliveries/mine/devices/d','publicSocialStats/u','boostGrants/mine','reviewModeration/orphaned','reviewModeration/authored','reviewModeration/received','publicReviews/authored','publicReviews/received','publicTradeCredits/mine','listings/toy','publicProfiles/u','reports/mine','parentCircles/group/messages/own'])assert.equal((await db.doc(path).get()).exists,false);
 for(const path of ['accounts/other/notifications/keep','boostGrants/other','publicTradeCredits/other','listings/other-toy','parentCircles/group/messages/other'])assert.equal((await db.doc(path).get()).exists,true);
 assert.equal((await db.doc('parentCircles/other/removedMembers/u').get()).exists,false);
 assert.deepEqual((await db.doc('accounts/other').get()).data().followedUserIds,[]);
 assert.deepEqual((await db.doc('publicSocialStats/other').get()).data(),{followerCount:0,followingCount:0});
 const chat=(await db.doc('conversations/chat').get()).data();assert.deepEqual(chat.messages,[{senderUserId:'other',text:'Keep mine'}]);assert.deepEqual(chat.item.photoPaths,[]);assert.equal(chat.sellerName,'[Deleted user]');assert.equal(chat.buyerName,'Other');
 const direct=(await db.doc('directConversations/dm:1:uother').get()).data();assert.deepEqual(direct.messages,[{senderUserId:'other',text:'Keep direct'}]);assert.equal(direct.buyerName,'[Deleted user]');assert.equal(direct.sellerName,'Other');
 const group=(await db.doc('parentCircles/group').get()).data();assert.equal(group.ownerUserId,'other');assert.equal(group.memberCount,1);
 await eraseAccount(args,'u');
});
test('Storage access failure never deletes Auth or reports success',async()=>{
 await db.doc('accounts/u').set({name:'Private'});let authDeleted=false;
 await assert.rejects(eraseAccount({db,fieldValue:FieldValue,auth:{deleteUser:async()=>authDeleted=true},bucket:{deleteFiles:async()=>{throw Object.assign(new Error('Denied'),{code:403});}}},'u'));
 assert.equal(authDeleted,false);assert.equal((await db.doc('accounts/u').get()).exists,true);assert.equal((await db.doc('userStatus/u').get()).data().blocked,true);
});
