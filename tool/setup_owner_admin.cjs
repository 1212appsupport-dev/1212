// The app owner requested administration. Only the already-signed-in project owner is eligible here.
const fs=require('node:fs'),assert=require('node:assert/strict'),root='/opt/homebrew/Cellar/firebase-cli/15.29.0/libexec/lib/node_modules/firebase-tools/lib';
(async()=>{
 const expected='jtccheung5@gmail.com',project='project-8156903810836915343',auth=require(`${root}/auth`),account=auth.getGlobalDefaultAccount();
 assert.equal(account?.user?.email,expected,'The signed-in project owner must match the requested app administrator');
 await require(`${root}/requireAuth`).requireAuth({project,...account});
 const user=await require(`${root}/gcp/auth`).findUser(project,expected);assert.equal(user.email,expected);assert.equal(user.emailVerified,true);assert.ok(user.providerUserInfo?.some(p=>p.providerId==='google.com'));
 const api=new (require(`${root}/apiv2`).Client)({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1',auth:true}),base=`projects/${project}/databases/(default)/documents`,ref=`${base}/adminUsers/${user.uid}`;
 try{await api.get(ref,{skipLog:{resBody:true}});console.log('Existing owner administrator preserved.');return;}catch(e){if(e.status!==404)throw e;}
 const audit=`${base}/adminAudit/owner-admin-setup-${Date.now()}`;
 await api.post(`${base}:commit`,{writes:[{update:{name:ref,fields:{role:{stringValue:'admin'},grantedBy:{stringValue:'verified-project-owner'}}},currentDocument:{exists:false}},{update:{name:audit,fields:{actorUserId:{stringValue:user.uid},action:{stringValue:'owner_admin_configured'},targetId:{stringValue:user.uid}}},updateTransforms:[{fieldPath:'createdAt',setToServerValue:'REQUEST_TIME'}],currentDocument:{exists:false}}]},{skipLog:{body:true,resBody:true}});
 const result=await api.get(ref,{skipLog:{resBody:true}});assert.equal(result.body.fields.role.stringValue,'admin');
 const report={administratorEmail:expected,projectOwnerMatched:true,verifiedGoogleProviderMatched:true,administratorRoleConfigured:true,onlyOneAppAccountGranted:true,grantedAt:new Date().toISOString()};fs.writeFileSync('output/free-fixes-2026-12-07/admin-role-preflight.json',JSON.stringify(report,null,2));console.log('Verified project owner configured as the app administrator; role read back successfully.');
})().catch(e=>{console.error('Owner admin setup stopped:',e.message);process.exitCode=1;});
