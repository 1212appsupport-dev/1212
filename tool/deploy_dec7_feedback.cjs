// Preview by default. --apply changes only free-tier Firestore data and rules.
const fs=require('node:fs'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const cli='/opt/homebrew/Cellar/firebase-cli/15.29.0/libexec/lib/node_modules/firebase-tools/lib';
const auth=require(`${cli}/auth`),{requireAuth}=require(`${cli}/requireAuth`),rules=require(`${cli}/gcp/rules`),{Client}=require(`${cli}/apiv2`);
const project='project-8156903810836915343',hash=s=>crypto.createHash('sha256').update(s).digest('hex');
(async()=>{
 if(process.argv.includes('--apply') && fs.readFileSync('firestore.rules','utf8').includes('match /publicSocialStats/'))throw Error('Use tool/prepare_social_counts.cjs --apply with matching new app builds.');

 await requireAuth({project,...auth.getGlobalDefaultAccount()});
 const content=fs.readFileSync('firestore.rules','utf8'),files=[{name:'firestore.rules',content}];
 const checked=await rules.testRuleset(project,files);
 const errors=(checked.body?.issues||[]).filter(i=>i.severity==='ERROR');assert.equal(errors.length,0,errors.map(i=>i.description).join('\n'));
 const release=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));
 assert.ok(release);const oldFiles=await rules.getRulesetContent(release.rulesetName);
 const api=new Client({auth:true,apiVersion:'v1',urlPrefix:'https://firestore.googleapis.com'});
 const base=`projects/${project}/databases/(default)/documents`;
 async function list(name){let token,docs=[];do{const r=await api.get(`${base}/${name}`,{queryParams:{pageSize:100,...(token?{pageToken:token}:{})},skipLog:{resBody:true}});docs.push(...r.body.documents||[]);token=r.body.nextPageToken;}while(token);return docs;}
 const [accounts,listings,chats]=await Promise.all([list('accounts'),list('listings'),list('conversations')]);
 // Never publish historic private comments without a new explicit public-review submission.
 const privateRatings=chats.reduce((n,d)=>n+(d.fields.buyerRating?.integerValue?1:0)+(d.fields.sellerRating?.integerValue?1:0),0);
 const byId=new Map(listings.map(d=>[d.name.split('/').pop(),d]));
 const claims=[];
 for(const account of accounts){
  if(account.fields?.freeBoostListingId?.stringValue)continue;
  const uid=account.name.split('/').pop();
  const own=listings.filter(d=>d.fields.ownerUserId?.stringValue===uid && d.fields.isBoosted?.booleanValue);
  const activeId=account.fields?.boostedListingId?.stringValue,active=byId.get(activeId);
  if(active && active.fields.ownerUserId?.stringValue===uid && active.fields.isBoosted?.booleanValue)own.unshift(active);
  if(own.length)claims.push({account,id:own[0].name.split('/').pop()});
 }
 console.log(JSON.stringify({cloudCompilation:'passed',existingListings:listings.length,existingChats:chats.length,privateRatingsNotRepublished:privateRatings,lifetimeBoostClaimsToPreserve:claims.length,apply:process.argv.includes('--apply')}));
 if(!process.argv.includes('--apply'))return;
 const prefix=`backups/firestore-before-dec7-feedback-${Date.now()}`;fs.mkdirSync('backups',{recursive:true});
 fs.writeFileSync(`${prefix}.json`,JSON.stringify({release,files:oldFiles,claims},null,2),{mode:0o600,flag:'wx'});
 fs.writeFileSync(`${prefix}.rules`,(oldFiles.find(f=>f.name==='firestore.rules')||oldFiles[0]).content,{mode:0o600,flag:'wx'});
 // Each write changes one field and stops if that account changed since the read.
 for(const {account,id} of claims)await api.post(`${base}:commit`,{writes:[{update:{name:account.name,fields:{freeBoostListingId:{stringValue:id}}},updateMask:{fieldPaths:['freeBoostListingId']},currentDocument:{updateTime:account.updateTime}}]},{skipLog:{body:true,resBody:true}});
 const staged=await rules.createRuleset(project,files);
 assert.equal((await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore')).rulesetName,release.rulesetName,'Rules changed during preparation');
 await rules.updateRelease(project,staged,'cloud.firestore');
 const published=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));
 assert.equal(published.rulesetName,staged);const deployed=await rules.getRulesetContent(staged);
 assert.equal(hash(deployed.find(f=>f.name==='firestore.rules').content),hash(content));
 for(const {account,id} of claims){const r=await api.get(account.name,{skipLog:{resBody:true}});assert.equal(r.body.fields.freeBoostListingId.stringValue,id);}
 // Confirm existing marketplace and private conversations were not modified.
 for(const [name,before] of [['listings',listings],['conversations',chats]])assert.deepEqual((await list(name)).sort((a,b)=>a.name.localeCompare(b.name)),before.sort((a,b)=>a.name.localeCompare(b.name)));
 fs.mkdirSync('output/feedback-2026-12-07',{recursive:true});
 const report={project,sha256:hash(content),ruleRelease:staged,backupPrefix:prefix,lifetimeBoostClaimsPreserved:claims.length,listingsAndChatsUnchanged:true,privateReviewsRepublished:false,billingChanged:false,storageEnabled:false,functionsDeployed:false,completedAt:new Date().toISOString()};
 fs.writeFileSync('output/feedback-2026-12-07/cloud-deployment.json',JSON.stringify(report,null,2));
 console.log('Deployed and verified. Existing posts and chats unchanged; previous free boost preserved. No billing changes.');
})().catch(error=>{console.error('Deployment stopped:',error.message);process.exitCode=1;});
