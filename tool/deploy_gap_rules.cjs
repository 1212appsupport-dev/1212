// Preview by default. --apply publishes only Firestore rules and free-tier data migrations.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const executable=fs.realpathSync('/opt/homebrew/bin/firebase');
const cli=[path.resolve(path.dirname(executable),'..'),path.resolve(path.dirname(executable),'../libexec/lib/node_modules/firebase-tools/lib')].find(p=>fs.existsSync(path.join(p,'auth.js')));
if(!cli)throw new Error('Firebase CLI libraries unavailable');
const auth=require(`${cli}/auth`),{requireAuth}=require(`${cli}/requireAuth`),rules=require(`${cli}/gcp/rules`),{Client}=require(`${cli}/apiv2`);
const project='project-8156903810836915343';
const hash=value=>crypto.createHash('sha256').update(value).digest('hex');
(async()=>{
 if(process.argv.includes('--apply') && fs.readFileSync('firestore.rules','utf8').includes('match /publicSocialStats/'))throw Error('Use tool/prepare_social_counts.cjs --apply with matching new app builds.');

 const account=auth.getGlobalDefaultAccount();assert.ok(account,'Firebase sign-in required');await requireAuth({project,...account});
 const content=fs.readFileSync('firestore.rules','utf8'),files=[{name:'firestore.rules',content}];
 const checked=await rules.testRuleset(project,files);
 const errors=(checked.body?.issues||[]).filter(i=>i.severity==='ERROR');
 assert.equal(errors.length,0,errors.map(i=>i.description).join('\n'));
 const current=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));
 assert.ok(current,'Existing Firestore release required');
 const oldFiles=await rules.getRulesetContent(current.rulesetName);
 console.log('Cloud compilation passed. Existing active rules verified; no billing services will change.');
 if(!process.argv.includes('--apply')){console.log('Preview only; no deployment or migration performed.');return;}
 fs.mkdirSync('backups',{recursive:true});
 const prefix=`backups/firestore-before-gap-fixes-${Date.now()}`;
 fs.writeFileSync(`${prefix}.json`,JSON.stringify({release:current,files:oldFiles},null,2),{mode:0o600,flag:'wx'});
 const original=oldFiles.find(f=>f.name==='firestore.rules')||oldFiles[0];
 fs.writeFileSync(`${prefix}.rules`,original.content,{mode:0o600,flag:'wx'});
 const staged=await rules.createRuleset(project,files);
 assert.equal((await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore')).rulesetName,current.rulesetName,'Rules changed during preparation; deployment stopped');
 await rules.updateRelease(project,staged,'cloud.firestore');
 const published=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));
 assert.equal(published.rulesetName,staged);
 const deployed=await rules.getRulesetContent(published.rulesetName);
 assert.equal(hash(deployed.find(f=>f.name==='firestore.rules').content),hash(content));
 console.log('New Firestore rules published and exact contents verified. Previous release backed up.');
 execFileSync(process.execPath,['tool/migrate_circle_memberships.cjs','--apply'],{stdio:'inherit'});
 const api=new Client({auth:true,apiVersion:'v1',urlPrefix:'https://firestore.googleapis.com'});
 const base=`projects/${project}/databases/(default)/documents`;
 let token,created=0;const backup=[];
 do{
  const result=await api.get(`${base}/accounts`,{queryParams:{pageSize:100,...(token?{pageToken:token}:{})},skipLog:{resBody:true}});
  for(const doc of result.body.documents||[]){
   const uid=doc.name.split('/').pop(),fields=doc.fields||{},name=fields.name?.stringValue?.trim();
   if(!name||name.length>40||fields.userId?.stringValue!==uid||uid.startsWith('local-'))continue;
   const avatar=fields.avatarUrl?.stringValue;
   const publicFields={name:{stringValue:name},avatarUrl:avatar?.startsWith('https://')?{stringValue:avatar}:{nullValue:null}};
   try{
    await api.post(`${base}:commit`,{writes:[{update:{name:`${base}/publicProfiles/${uid}`,fields:publicFields},currentDocument:{exists:false}}]},{skipLog:{body:true,resBody:true}});
    backup.push(uid);created++;
   }catch(error){if(error.status!==409 && error.context?.response?.statusCode!==409 && error.original?.status!==409 && !/ALREADY_EXISTS|already exists/i.test(error.message))throw error;}
  }
  token=result.body.nextPageToken;
 }while(token);
 fs.writeFileSync(`${prefix}-created-public-profiles.json`,JSON.stringify(backup),{mode:0o600,flag:'wx'});
 fs.mkdirSync('output/gap-fixes-2026-12-06',{recursive:true});
 fs.writeFileSync('output/gap-fixes-2026-12-06/cloud-deployment.json',JSON.stringify({project,sha256:hash(content),backupPrefix:prefix,ruleRelease:staged,groupMigrationVerified:true,publicProfilesCreated:created,billingChanged:false,functionsDeployed:false,storageEnabled:false,completedAt:new Date().toISOString()},null,2));
 console.log(`Group migration verified. Created ${created} minimal public profiles without exposing account or survey fields.`);
})().catch(error=>{console.error('Firestore release stopped:',error.message);process.exitCode=1;});
