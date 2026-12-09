// One-time migration after the membership/cap rules are deployed. Default is read-only.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const executable = fs.realpathSync('/opt/homebrew/bin/firebase');
const cli = [path.resolve(path.dirname(executable), '..'),path.resolve(path.dirname(executable),'../libexec/lib/node_modules/firebase-tools/lib')].find(dir => fs.existsSync(path.join(dir,'auth.js')));
if(!cli) throw new Error('Firebase CLI libraries not found');
const auth = require(`${cli}/auth`);
const {requireAuth} = require(`${cli}/requireAuth`);
const {Client} = require(`${cli}/apiv2`);
const rules = require(`${cli}/gcp/rules`);
const project = 'project-8156903810836915343';
const base = `projects/${project}/databases/(default)/documents`;
const api = new Client({auth:true, apiVersion:'v1', urlPrefix:'https://firestore.googleapis.com'});
const starter = {tai_koo:'太古爸媽 Group', playgroup:'Playgroup 交換 Group', estate:'屋苑交收 Group'};
const str = value => ({stringValue:value});
const num = value => ({integerValue:String(value)});
async function list(collection) {
  const docs=[]; let pageToken;
  do {
    const response = await api.get(`${base}/${collection}`, {queryParams:{pageSize:1000, ...(pageToken ? {pageToken} : {})}, skipLog:{resBody:true}});
    docs.push(...(response.body.documents || [])); pageToken=response.body.nextPageToken;
  } while(pageToken);
  return docs;
}
(async () => {
  const account=auth.getGlobalDefaultAccount();
  if(!account) throw new Error('Firebase login required');
  await requireAuth({project,...account});
  const apply=process.argv.includes('--apply');
  if(apply) {
    const release=(await rules.listAllReleases(project)).find(r=>r.name.endsWith('/releases/cloud.firestore'));
    const content=await rules.getRulesetContent(release.rulesetName);
    assert.ok(content.some(f=>f.content.includes('function validMemberCountChange')), 'Deploy membership/cap rules first');
  }
  const groups=new Map((await list('parentCircles')).map(doc=>[doc.name.split('/').pop(),doc]));
  for(const id of Object.keys(starter)) if(!groups.has(id)) groups.set(id,null);
  const plan=[];
  for(const [id, root] of groups) {
    const members=await list(`parentCircles/${id}/members`);
    assert.ok(members.length<=450, 'Large-group migration requires a separate batching review');
    const count=members.length;
    const oldLimit=Number(root?.fields?.maxMembers?.integerValue || 1000);
    const limit=[100,1000].includes(oldLimit) && oldLimit>=count ? oldLimit : [100,1000].find(n=>n>=Math.max(count,oldLimit));
    assert.ok(limit, 'An existing group exceeds the supported cap');
    const isPublic=root?.fields?.isPublic?.booleanValue !== false;
    const owner=root?.fields?.ownerUserId?.stringValue || 'system';
    assert.ok(isPublic || owner!=='system', 'A private group needs a valid owner');
    const previousCode=root?.fields?.inviteCode?.stringValue;
    const code=isPublic ? null : (previousCode || crypto.randomBytes(16).toString('base64url'));
    plan.push({id,root,members,count,limit,isPublic,owner,code});
  }
  console.log(`Prepared ${plan.length} groups and ${plan.reduce((n,g)=>n+g.count,0)} memberships. No posts or messages will be changed.`);
  if(!apply) { console.log('Read-only check complete.'); return; }
  fs.mkdirSync('backups',{recursive:true});
  const backup=`backups/circles-before-cap-${Date.now()}.json`;
  fs.writeFileSync(backup,JSON.stringify(plan,null,2),{mode:0o600,flag:'wx'});
  for(const group of plan) {
    const {id,root,members,count,limit,isPublic,owner,code}=group;
    const fields={memberCount:num(count),maxMembers:num(limit),inviteCode:code ? str(code) : {nullValue:null}};
    if(!root) Object.assign(fields,{name:str(starter[id]),description:str('附近家長交流、分享用品'),
      ownerUserId:str(owner),isPublic:{booleanValue:true},createdAt:{timestampValue:new Date().toISOString()}});
    else if(!root.fields.isPublic) fields.isPublic={booleanValue:isPublic};
    const writes=[{update:{name:`${base}/parentCircles/${id}`,fields},updateMask:{fieldPaths:Object.keys(fields)},
      currentDocument:root ? {updateTime:root.updateTime} : {exists:false}}];
    for(const member of members) {
      const uid=member.name.split('/').pop();
      writes.push({update:{name:`${base}/accounts/${uid}/circleMemberships/${id}`,
        fields:{joinedAt:member.fields?.joinedAt || {timestampValue:new Date().toISOString()}}},updateMask:{fieldPaths:['joinedAt']}});
    }
    if(code && !root.fields.inviteCode?.stringValue) writes.push({update:{name:`${base}/circleInvites/${code}`,
      fields:{circleId:str(id),createdAt:{timestampValue:new Date().toISOString()}}},currentDocument:{exists:false}});
    await api.post(`${base}:commit`,{writes},{skipLog:{body:true,resBody:true}});
    const actual=(await api.get(`${base}/parentCircles/${id}`,{skipLog:{resBody:true}})).body;
    assert.equal(Number(actual.fields.memberCount.integerValue),count);
    assert.equal(Number(actual.fields.maxMembers.integerValue),limit);
  }
  console.log('Membership counts and private account indexes migrated and verified. Backup saved with owner-only file permissions.');
})().catch(error=>{console.error('Group migration stopped:',error.message);process.exitCode=1;});
