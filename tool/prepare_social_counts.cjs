// Preview by default. Apply only with the new iPhone/APK rollout: legacy clients cannot maintain these counters or display zero ratings.
const fs=require('node:fs'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const root='/opt/homebrew/Cellar/firebase-cli/15.29.0/libexec/lib/node_modules/firebase-tools/lib',project='project-8156903810836915343';
const auth=require(`${root}/auth`),rules=require(`${root}/gcp/rules`),{Client}=require(`${root}/apiv2`);
const sha=s=>crypto.createHash('sha256').update(s).digest('hex');
function follows(doc){const values=doc.fields?.followedUserIds?.arrayValue?.values||[];const ids=values.map(v=>v.stringValue);assert.ok(ids.every(v=>typeof v==='string'&&v.length>0&&v.length<=128&&!v.includes('/')),'Invalid legacy follow target');return [...new Set(ids)].filter(v=>v!==doc.name.split('/').pop());}
(async()=>{
 const account=auth.getGlobalDefaultAccount();assert.equal(account?.user?.email,'jtccheung5@gmail.com');await require(`${root}/requireAuth`).requireAuth({project,...account});
 const api=new Client({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1',auth:true}),base=`projects/${project}/databases/(default)/documents`;
 async function list(name){let token,docs=[];do{const r=await api.get(`${base}/${name}`,{queryParams:{pageSize:100,...token?{pageToken:token}:{}},skipLog:{resBody:true}});docs.push(...r.body.documents||[]);token=r.body.nextPageToken;}while(token);return docs;}
 const content=fs.readFileSync('firestore.rules','utf8'),files=[{name:'firestore.rules',content}];const compiled=await rules.testRuleset(project,files);assert.equal((compiled.body?.issues||[]).filter(i=>i.severity==='ERROR').length,0,'Rule compilation failed');
 const [accounts,oldStats]=await Promise.all([list('accounts'),list('publicSocialStats')]);
 const counts=new Map();for(const doc of [...accounts,...oldStats])counts.set(doc.name.split('/').pop(),{followerCount:0,followingCount:0});
 for(const doc of accounts){const uid=doc.name.split('/').pop(),ids=follows(doc);counts.get(uid).followingCount=ids.length;for(const target of ids){if(!counts.has(target))counts.set(target,{followerCount:0,followingCount:0});counts.get(target).followerCount++;}}
 const summary={rulesCompiled:true,accounts:accounts.length,followRelationships:[...counts.values()].reduce((n,v)=>n+v.followingCount,0),publicData:'aggregate counts only; private relationships remain private',apply:process.argv.includes('--apply'),requiresMatchingNewApp:true};console.log(JSON.stringify(summary));
 if(!process.argv.includes('--apply'))return;
 const release=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));assert.ok(release);const oldFiles=await rules.getRulesetContent(release.rulesetName);
 const backup=`backups/before-social-counts-cloud-${Date.now()}.json`;fs.writeFileSync(backup,JSON.stringify({release,oldFiles,accounts,oldStats},null,2),{mode:0o600,flag:'wx'});
 const writes=accounts.map(doc=>({update:{name:doc.name,fields:{followedUserIds:{arrayValue:{values:follows(doc).map(stringValue=>({stringValue}))}}}},updateMask:{fieldPaths:['followedUserIds']},currentDocument:{updateTime:doc.updateTime}}));
 for(const [uid,value]of counts){const previous=oldStats.find(d=>d.name.endsWith('/'+uid));writes.push({update:{name:`${base}/publicSocialStats/${uid}`,fields:Object.fromEntries(Object.entries(value).map(([k,v])=>[k,{integerValue:String(v)}]))},currentDocument:previous?{updateTime:previous.updateTime}:{exists:false}});}
 assert.ok(writes.length<=450,'Use a coordinated migration for a larger account set');
 const staged=await rules.createRuleset(project,files);assert.equal((await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore')).rulesetName,release.rulesetName,'Rules changed during preparation');
 await rules.updateRelease(project,staged,'cloud.firestore');
 try{await api.post(`${base}:commit`,{writes},{skipLog:{body:true,resBody:true}});}catch(error){
  const current=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));
  if(current.rulesetName===staged)await rules.updateRelease(project,release.rulesetName,'cloud.firestore');throw error;
 }
 assert.equal(sha((await rules.getRulesetContent(staged)).find(f=>f.name==='firestore.rules').content),sha(content));
 const report={...summary,ruleset:staged,rulesSha256:sha(content),backup,migrationCommitted:true,privateFieldsChanged:['followedUserIds (deduplicated only)'],billingChanged:false,storageChanged:false,functionsDeployed:false,appInstalled:false};
 fs.mkdirSync('output/wording-audit-followers-2026-12-07',{recursive:true});fs.writeFileSync('output/wording-audit-followers-2026-12-07/social-cutover.json',JSON.stringify(report,null,2));console.log('Social counters and zero-rating rules applied. Install/share the matching new app builds.');
})().catch(error=>{console.error('Social rollout stopped:',error.message);process.exitCode=1;});
