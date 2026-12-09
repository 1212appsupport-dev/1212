// Preview by default. No billing, Storage, Functions or app installation changes.
const fs=require('node:fs'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const root='/opt/homebrew/Cellar/firebase-cli/15.29.0/libexec/lib/node_modules/firebase-tools/lib';
const auth=require(`${root}/auth`),{requireAuth}=require(`${root}/requireAuth`),rules=require(`${root}/gcp/rules`),{Client}=require(`${root}/apiv2`);
const project='project-8156903810836915343',hash=s=>crypto.createHash('sha256').update(s).digest('hex');
(async()=>{
 await requireAuth({project,...auth.getGlobalDefaultAccount()});
 const content=fs.readFileSync('firestore.rules','utf8'),files=[{name:'firestore.rules',content}];
 assert.ok(!content.includes('match /publicSocialStats/'),'Use prepare_social_counts.cjs with the matching iPhone/APK rollout; follow-counter migration is required.');
 const result=await rules.testRuleset(project,files),errors=(result.body?.issues||[]).filter(i=>i.severity==='ERROR');assert.equal(errors.length,0,errors.map(i=>i.description).join('\n'));
 const release=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));assert.ok(release);const oldFiles=await rules.getRulesetContent(release.rulesetName);
 const api=new Client({urlPrefix:'https://firestore.googleapis.com',apiVersion:'v1',auth:true}),base=`projects/${project}/databases/(default)/documents`;
 async function list(name){let token,docs=[];do{const r=await api.get(`${base}/${name}`,{queryParams:{pageSize:100,...(token?{pageToken:token}:{})},skipLog:{resBody:true}});docs.push(...r.body.documents||[]);token=r.body.nextPageToken;}while(token);return docs;}
 const [listings,chats]=await Promise.all([list('listings'),list('conversations')]);
 const missing=listings.filter(d=>!d.fields?.publishedAt),legacyCompleted=chats.filter(d=>d.fields?.isCompleted?.booleanValue && !d.fields?.sellerConfirmedCompletion?.booleanValue);
 console.log(JSON.stringify({cloudCompilation:'passed',listingCount:listings.length,chatCount:chats.length,publicationTimesToBackfill:missing.length,legacyUnconfirmedCompletions:legacyCompleted.length,apply:process.argv.includes('--apply')}));
 assert.equal(legacyCompleted.length,0,'Legacy completion states need a separate, reviewed migration');
 if(!process.argv.includes('--apply'))return;
 const prefix=`backups/before-free-fixes-cloud-${Date.now()}`;fs.mkdirSync('backups',{recursive:true});fs.writeFileSync(`${prefix}.json`,JSON.stringify({release,oldFiles,listings},null,2),{mode:0o600,flag:'wx'});
 for(const d of missing){assert.ok(d.createTime);await api.post(`${base}:commit`,{writes:[{update:{name:d.name,fields:{publishedAt:{timestampValue:d.createTime}}},updateMask:{fieldPaths:['publishedAt']},currentDocument:{updateTime:d.updateTime}}]},{skipLog:{body:true,resBody:true}});}
 const staged=await rules.createRuleset(project,files);assert.equal((await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore')).rulesetName,release.rulesetName,'Rules changed during preparation');await rules.updateRelease(project,staged,'cloud.firestore');
 const published=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));assert.equal(published.rulesetName,staged);assert.equal(hash((await rules.getRulesetContent(staged)).find(f=>f.name==='firestore.rules').content),hash(content));
 const after=await list('listings');assert.equal(after.length,listings.length);
 const previous=new Map(listings.map(d=>[d.name,d]));for(const d of after){const before=previous.get(d.name);assert.ok(before);const copy={...d.fields};if(!before.fields?.publishedAt){assert.equal(copy.publishedAt.timestampValue,before.createTime);delete copy.publishedAt;}assert.deepEqual(copy,before.fields);}
 assert.deepEqual((await list('conversations')).sort((a,b)=>a.name.localeCompare(b.name)),chats.sort((a,b)=>a.name.localeCompare(b.name)));
 const report={project,rulesSha256:hash(content),ruleset:staged,backupPrefix:prefix,publicationTimesBackfilled:missing.length,allOtherListingFieldsUnchanged:true,conversationsUnchanged:true,billingChanged:false,storageEnabled:false,functionsDeployed:false,completedAt:new Date().toISOString()};
 fs.mkdirSync('output/free-fixes-2026-12-07',{recursive:true});fs.writeFileSync('output/free-fixes-2026-12-07/cloud-deployment.json',JSON.stringify(report,null,2));console.log('Free-tier rules deployed and verified; only missing publication times backfilled. Other data preserved.');
})().catch(e=>{console.error('Deployment stopped:',e.message);process.exitCode=1;});
