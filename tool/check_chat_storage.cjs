// Local Storage rules runtime + local Firestore. No real bucket, credentials or billing.
const fs=require('node:fs'),assert=require('node:assert/strict');
const root='/opt/homebrew/Cellar/firebase-cli/15.29.0/libexec/lib/node_modules/firebase-tools/lib';
const {StorageRulesRuntime}=require(`${root}/emulator/storage/rules/runtime`),{EmulatorRegistry}=require(`${root}/emulator/registry`);
const runtime=new StorageRulesRuntime(),project='demo-1212';
const base='http://127.0.0.1:8087/v1/projects/demo-1212/databases/(default)/documents';
EmulatorRegistry.set('firestore',{getInfo:()=>({host:'127.0.0.1',port:8087}),getName:()=> 'firestore'});
async function seed(path,fields){const result=await fetch(`${base}/${path}`,{method:'PATCH',headers:{authorization:'Bearer owner','content-type':'application/json'},body:JSON.stringify({fields})});assert.equal(result.ok,true);}
(async()=>{
 await seed('parentCircles/photo-test',{isClosed:{booleanValue:false}});
 await seed('admin/blockedUsers',{userIds:{arrayValue:{values:[{stringValue:'blocked'}]}}});
 for(const uid of ['member','second','blocked'])await seed(`parentCircles/photo-test/members/${uid}`,{joinedAt:{timestampValue:new Date().toISOString()}});
 await runtime.start();const {ruleset,issues}=await runtime.loadRuleset({files:[{name:'storage.rules',content:fs.readFileSync('storage.rules','utf8')}]});assert.ok(ruleset,JSON.stringify(issues));
 const target=`/b/demo-1212.appspot.com/o/circle_photos/member/photo-test/m1/${'a'.repeat(64)}.jpg`,image={size:100,contentType:'image/jpeg'};
 function token(uid){return ['e30',Buffer.from(JSON.stringify({user_id:uid,...(uid==='owner-admin'?{email:'jtccheung5@gmail.com',email_verified:true,firebase:{sign_in_provider:'google.com'}}:{})})).toString('base64url'),'x'].join('.');}
 let checks=0;
 async function check(label,expected,{uid='member',method='get',path=target,before=image,after}={}){
  const result=await ruleset.verify({projectId:project,path,method,token:uid===null?undefined:token(uid),file:{before,after}});
  assert.equal(!!result.permitted,expected,`${label}: ${JSON.stringify(result.issues)}`);checks++;
 }
 await check('members can read',true);await check('another member can read',true,{uid:'second'});await check('outsiders cannot read',false,{uid:'outsider'});await check('anonymous cannot read',false,{uid:null});
 await check('member can upload their own JPEG',true,{method:'create',before:null,after:image});
 await check('another member cannot write as sender',false,{uid:'second',method:'create',before:null,after:image});
 await check('oversize upload rejected',false,{method:'create',before:null,after:{...image,size:10*1024*1024}});
 await check('non-photo rejected',false,{method:'create',before:null,after:{...image,contentType:'text/plain'}});
 await check('empty upload rejected',false,{method:'create',before:null,after:{...image,size:0}});
 await check('photo paths are immutable',false,{method:'update',after:image});
 await check('blocked member cannot upload',false,{uid:'blocked',method:'create',path:target.replace('/member/','/blocked/'),before:null,after:image});
 await check('another circle cannot read',false,{path:target.replace('/photo-test/','/elsewhere/')});
 await seed('parentCircles/photo-test',{isClosed:{booleanValue:true}});
 await check('closed groups revoke photo read access',false,{uid:'second'});
 await check('closed groups reject uploads',false,{method:'create',before:null,after:image});
 await seed('parentCircles/photo-test',{isClosed:{booleanValue:false}});
 const removed=await fetch(`${base}/parentCircles/photo-test/members/member`,{method:'DELETE',headers:{authorization:'Bearer owner'}});assert.equal(removed.ok,true);
 await check('leaving immediately removes photo read access',false);
 await fetch(`${base}/accounts/second/blockedPeers/member`,{method:'DELETE',headers:{authorization:'Bearer owner'}});
 await seed('chatPhotoScopes/private-test',{buyerUserId:{stringValue:'member'},sellerUserId:{stringValue:'second'}});
 const privateTarget=`/b/demo-1212.appspot.com/o/chat_photos/member/private-test/m1/${'b'.repeat(64)}.jpg`;
 await check('verified owner admin may review reported private photos',true,{uid:'owner-admin',path:privateTarget});
 await check('verified owner admin may review group photos',true,{uid:'owner-admin',path:target});
 await seed('adminUsers/delegated-admin',{role:{stringValue:'admin'},managedByOwner:{booleanValue:true}});
 await check('delegated admin may review private photos',true,{uid:'delegated-admin',path:privateTarget});
 await check('ordinary account cannot claim admin photo access',false,{uid:'untrusted-admin',path:privateTarget});
 await check('private sender reads',true,{path:privateTarget});
 await check('private receiver reads',true,{uid:'second',path:privateTarget});
 await check('private outsider cannot read',false,{uid:'outsider',path:privateTarget});
 await check('private anonymous cannot read',false,{uid:null,path:privateTarget});
 await check('private sender uploads',true,{path:privateTarget,method:'create',before:null,after:image});
 await check('private receiver cannot impersonate sender',false,{uid:'second',path:privateTarget,method:'create',before:null,after:image});
 await check('private cannot reference unknown scope',false,{path:privateTarget.replace('/private-test/','/another/'),method:'create',before:null,after:image});
 await check('private oversized image rejected',false,{path:privateTarget,method:'create',before:null,after:{...image,size:10*1024*1024}});
 await check('private non-image rejected',false,{path:privateTarget,method:'create',before:null,after:{...image,contentType:'text/plain'}});
 await check('private attachments immutable',false,{path:privateTarget,method:'update',after:image});
 await seed('accounts/second/blockedPeers/member',{name:{stringValue:'Member'}});
 await check('private blocked receiver prevents sender upload',false,{path:privateTarget,method:'create',before:null,after:image});
 await check('private blocked sender also cannot upload',false,{uid:'second',path:privateTarget.replace('/member/','/second/'),method:'create',before:null,after:image});
 await check('private history remains readable after blocking',true,{uid:'second',path:privateTarget});
 await seed('chatPhotoScopes/blocked-test',{buyerUserId:{stringValue:'blocked'},sellerUserId:{stringValue:'second'}});
 await check('restricted account cannot upload private photos',false,{uid:'blocked',path:privateTarget.replace('/member/','/blocked/').replace('/private-test/','/blocked-test/'),method:'create',before:null,after:image});
 fs.writeFileSync('output/ux-chat-build6-2026-12-08/storage-rules-tests.json',JSON.stringify({localStorageRulesRuntime:true,firestoreMembershipIntegration:true,checksPassed:checks,realBucketUsed:false,billingChanged:false},null,2));console.log(`${checks} Storage membership and image-security checks passed.`);
})().catch(error=>{console.error(error.message);process.exitCode=1;}).finally(async()=>{await runtime.stop();});
