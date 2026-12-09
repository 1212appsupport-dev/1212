// Free-tier rules and verified contact backfill only; never enables billing or Storage.
const fs=require('node:fs'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root='/opt/homebrew/Cellar/firebase-cli/15.29.0/libexec/lib/node_modules/firebase-tools/lib';
const auth=require(`${root}/auth`),{requireAuth}=require(`${root}/requireAuth`),rules=require(`${root}/gcp/rules`),{Client}=require(`${root}/apiv2`),authApi=require(`${root}/gcp/auth`);
const project='project-8156903810836915343',hash=s=>crypto.createHash('sha256').update(s).digest('hex');
(async()=>{
 const cliAccount=auth.getGlobalDefaultAccount();assert.equal(cliAccount?.user?.email,'jtccheung5@gmail.com');await requireAuth({project,...cliAccount});
 const owner=await authApi.findUser(project,'jtccheung5@gmail.com');assert.equal(owner.emailVerified,true);assert.ok(owner.providerUserInfo.some(p=>p.providerId==='google.com'));
 const content=fs.readFileSync('firestore.rules','utf8'),files=[{name:'firestore.rules',content}];
 assert.ok(!content.includes('match /publicSocialStats/'),'Use prepare_social_counts.cjs with the matching iPhone/APK rollout; follow-counter migration is required.');
 for(const [name,text]of [['firestore.rules',content],['storage.rules',fs.readFileSync('storage.rules','utf8')]]){
  const compilation=await rules.testRuleset(project,[{name,content:text}]);const errors=(compilation.body?.issues||[]).filter(i=>i.severity==='ERROR');assert.equal(errors.length,0,errors.map(i=>i.description).join('\n'));
 }
 const release=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));assert.ok(release);
 const oldFiles=await rules.getRulesetContent(release.rulesetName), api=new Client({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1',auth:true}),base=`projects/${project}/databases/(default)/documents`;
 async function list(name){let token,docs=[];do{const r=await api.get(`${base}/${name}`,{queryParams:{pageSize:100,...(token?{pageToken:token}:{})},skipLog:{resBody:true}});docs.push(...r.body.documents||[]);token=r.body.nextPageToken;}while(token);return docs;}
 const [accounts,roles]=await Promise.all([list('accounts'),list('adminUsers')]);const changes=[];
 for(const doc of accounts){
  const uid=doc.name.split('/').pop();let user;
  try{user=await authApi.findUser(project,undefined,undefined,uid);}catch(error){if(error.message?.includes('No user'))continue;throw error;}
  const fields={};if(user.emailVerified && user.email && doc.fields?.email?.stringValue!==user.email)fields.email={stringValue:user.email};
  if(user.phoneNumber && doc.fields?.phoneNumber?.stringValue!==user.phoneNumber)fields.phoneNumber={stringValue:user.phoneNumber};
  if(Object.keys(fields).length)changes.push({doc,fields});
 }
 const summary={firestoreRulesCompiled:true,storageRulesCompiled:true,ownerGoogleVerified:true,accountCount:accounts.length,existingRoleCount:roles.length,contactProfilesToBackfill:changes.length,apply:process.argv.includes('--apply')};console.log(JSON.stringify(summary));
 if(!process.argv.includes('--apply'))return;
 const backup=`backups/before-search-groups-admin-cloud-${Date.now()}.json`;fs.writeFileSync(backup,JSON.stringify({release,oldFiles,accounts,roles},null,2),{mode:0o600,flag:'wx'});
 // Never invent last-active times. New clients record foreground activity using server time.
 for(const {doc,fields}of changes)await api.post(`${base}:commit`,{writes:[{update:{name:doc.name,fields},updateMask:{fieldPaths:Object.keys(fields)},currentDocument:{updateTime:doc.updateTime}}]},{skipLog:{body:true,resBody:true}});
 const staged=await rules.createRuleset(project,files);assert.equal((await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore')).rulesetName,release.rulesetName,'Rules changed during preparation');
 await rules.updateRelease(project,staged,'cloud.firestore');assert.equal((await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore')).rulesetName,staged);
 assert.equal(hash((await rules.getRulesetContent(staged)).find(f=>f.name==='firestore.rules').content),hash(content));
 const after=await list('accounts'), expected=new Map(changes.map(c=>[c.doc.name,c.fields]));assert.equal(after.length,accounts.length);
 for(const doc of after){const before=accounts.find(d=>d.name===doc.name);assert.deepEqual(doc.fields,{...before.fields,...expected.get(doc.name)});}
 assert.deepEqual(await list('adminUsers'),roles);
 const report={...summary,ruleset:staged,rulesSha256:hash(content),storageRulesSha256:hash(fs.readFileSync('storage.rules','utf8')),backup,contactProfilesBackfilled:changes.length,otherAccountFieldsPreserved:true,ownerPolicy:'Verified Google email or verified phone sign-in; only owners may delegate and revoke',billingChanged:false,storageDeployed:false,functionsDeployed:false,appInstalled:false,completedAt:new Date().toISOString()};
 fs.writeFileSync('output/search-groups-admin-2026-12-07/cloud-deployment.json',JSON.stringify(report,null,2));console.log('Free-tier Firestore rules deployed and verified; contacts backfilled from Firebase Auth. Storage remains pending.');
})().catch(error=>{console.error('Deployment stopped:',error.message);process.exitCode=1;});
