// Remove only the obsolete public favorite flag. User-specific account favorites are untouched.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const executable=fs.realpathSync('/opt/homebrew/bin/firebase');
const cli=[path.resolve(path.dirname(executable),'..'),path.resolve(path.dirname(executable),'../libexec/lib/node_modules/firebase-tools/lib')].find(dir=>fs.existsSync(path.join(dir,'auth.js')));
const auth=require(`${cli}/auth`),{requireAuth}=require(`${cli}/requireAuth`),{Client}=require(`${cli}/apiv2`);
const project='project-8156903810836915343',base=`projects/${project}/databases/(default)/documents`;
(async()=>{
 const account=auth.getGlobalDefaultAccount();assert.ok(account);await requireAuth({project,...account});
 const api=new Client({auth:true,apiVersion:'v1',urlPrefix:'https://firestore.googleapis.com'});
 const docs=[];let token;
 do{const page=await api.get(`${base}/listings`,{queryParams:{pageSize:100,...(token?{pageToken:token}:{})},skipLog:{resBody:true}});docs.push(...(page.body.documents||[]));token=page.body.nextPageToken;}while(token);
 const affected=docs.filter(doc=>Object.hasOwn(doc.fields||{},'isFavorite'));
 console.log(`Found ${affected.length} obsolete public favorite flags. No private account favorites or other listing fields will change.`);
 if(!process.argv.includes('--apply'))return;
 const backup=`backups/listings-before-favorite-cleanup-${Date.now()}.json`;
 fs.writeFileSync(backup,JSON.stringify(affected,null,2),{mode:0o600,flag:'wx'});
 for(const doc of affected){
  const write={update:{name:doc.name,fields:{}},updateMask:{fieldPaths:['isFavorite']},currentDocument:{updateTime:doc.updateTime}};
  assert.deepEqual(write.updateMask.fieldPaths,['isFavorite']);
  await api.post(`${base}:commit`,{writes:[write]},{skipLog:{body:true,resBody:true}});
  const actual=(await api.get(doc.name,{skipLog:{resBody:true}})).body;
  const expected={...doc.fields};delete expected.isFavorite;
  assert.deepEqual(actual.fields,expected,'A field other than the legacy favorite flag changed');
 }
 const file='output/gap-fixes-2026-12-06/cloud-deployment.json',report=JSON.parse(fs.readFileSync(file));
 Object.assign(report,{legacyFavoriteFlagsRemoved:affected.length,legacyFavoritesBackup:backup});fs.writeFileSync(file,JSON.stringify(report,null,2));
 console.log('Legacy fields removed and every remaining listing field verified unchanged. Backup retained.');
})().catch(error=>{console.error('Favorite cleanup stopped:',error.message);process.exitCode=1;});
