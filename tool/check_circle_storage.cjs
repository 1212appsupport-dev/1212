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
 function token(uid){return ['e30',Buffer.from(JSON.stringify({user_id:uid})).toString('base64url'),'x'].join('.');}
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
 fs.writeFileSync('output/community-polish-2026-12-08/storage-rules-tests.json',JSON.stringify({localStorageRulesRuntime:true,firestoreMembershipIntegration:true,checksPassed:checks,realBucketUsed:false,billingChanged:false},null,2));console.log(`${checks} Storage membership and image-security checks passed.`);
})().catch(error=>{console.error(error.message);process.exitCode=1;}).finally(async()=>{await runtime.stop();});
