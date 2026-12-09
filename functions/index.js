const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');
const {getAuth} = require('firebase-admin/auth');
const {getStorage} = require('firebase-admin/storage');
const {FieldValue} = require('firebase-admin/firestore');
const {onRequest} = require('firebase-functions/v2/https');
const {eraseAccount, authorizeDeletion} = require('./account_deletion');
const {onDocumentWritten, onDocumentCreated} = require('firebase-functions/v2/firestore');
const {chatPushTargets} = require('./push');
const {emitNotice,notifyListing} = require('./notification_events');

initializeApp();
const options = {region: 'asia-east2', maxInstances: 2, retry: true};

exports.deleteMyAccount = onRequest({region:'asia-east2', maxInstances:1, timeoutSeconds:540}, async (req,res) => {
  if (req.method !== 'POST') { res.status(405).json({error:'method-not-allowed'}); return; }
  let decoded;
  try {
    const match = /^Bearer (.+)$/.exec(req.headers.authorization || '');
    if (!match) throw new Error('Missing token');
    decoded = await getAuth().verifyIdToken(match[1], true);
  } catch (_) { res.status(401).json({error:'sign-in-required'}); return; }
  if (!authorizeDeletion(decoded, req.body, Date.now()/1000)) {
    res.status(403).json({error:'recent-sign-in-required'}); return;
  }
  try {
    await eraseAccount({db:getFirestore(),auth:getAuth(),bucket:getStorage().bucket(),fieldValue:FieldValue}, decoded.uid);
    res.status(200).json({deleted:true});
  } catch (_) {
    // Do not log tokens, account contents or private message bodies.
    res.status(503).json({error:'cleanup-incomplete-retry'});
  }
});


async function handlePrivateMessage(event) {
  const before=event.data?.before.data(), after=event.data?.after.data();
  if(!after)return;
  const targets = chatPushTargets(before,after), db=getFirestore(), id=event.params.conversationId;
  const blocked = (await db.doc('admin/blockedUsers').get()).data()?.userIds || [];
  for(const target of targets) {
    if(blocked.includes(target.sender) || blocked.includes(target.recipient))continue;
    const peerBlocks=await Promise.all([db.doc(`accounts/${target.sender}/blockedPeers/${target.recipient}`).get(),db.doc(`accounts/${target.recipient}/blockedPeers/${target.sender}`).get()]);
    if(peerBlocks.some(d=>d.exists))continue;
    const index=after.messages.findIndex(m=>m.id===target.messageId && m.senderUserId===target.sender);
    await emitNotice(db,payload=>getMessaging().send(payload),target.recipient,
      {id:`message:${id}:${target.messageId}`,kind:'message',targetId:id,text:after.messages[index].text,source:{messageId:target.messageId,messageIndex:index,actorUserId:target.sender}},
      `chat:${id}:${target.sender}:${target.messageId}`);
  }
  if(after.isCompleted===true && before?.isCompleted!==true) {
    for(const [recipient,rating] of [[after.buyerUserId,after.buyerRating],[after.sellerUserId,after.sellerRating]]) {
      if(rating!=null)continue;
      await emitNotice(db,payload=>getMessaging().send(payload),recipient,
        {id:`review:${id}`,kind:'review',targetId:id,text:after.item?.title,source:{conversationId:id,actorUserId:recipient===after.buyerUserId?after.sellerUserId:after.buyerUserId}});
    }
  }
  if(after.isSwapOffer===true && after.swapStatus!==before?.swapStatus && ['accepted','declined','cancelled'].includes(after.swapStatus)) {
    const recipient=after.swapStatus==='cancelled'?after.sellerUserId:after.buyerUserId;
    await emitNotice(db,payload=>getMessaging().send(payload),recipient,
      {id:`swap:${id}:${after.swapStatus}`,kind:'swap',targetId:id,text:after.item?.title,source:{status:after.swapStatus,actorUserId:recipient===after.buyerUserId?after.sellerUserId:after.buyerUserId}});
  }
}
exports.notifyPrivateMessage = onDocumentWritten({...options, document:'conversations/{conversationId}'}, handlePrivateMessage);
exports.notifyDirectMessage = onDocumentWritten({...options, document:'directConversations/{conversationId}'}, handlePrivateMessage);

exports.notifyListingActivity=onDocumentWritten({...options,document:'listings/{listingId}'},async event=> {
  await notifyListing(getFirestore(),payload=>getMessaging().send(payload),event.params.listingId,event.data?.before.data(),event.data?.after.data());
});

exports.notifyCircleMessage = onDocumentCreated({
  ...options, document: 'parentCircles/{circleId}/messages/{messageId}',
}, async event => {
  const {circleId, messageId} = event.params;
  const sender = event.data?.data()?.senderUserId;
  if (typeof sender !== 'string') return;
  const db = getFirestore();
  const group = await db.doc(`parentCircles/${circleId}`).get();
  if (group.data()?.isClosed === true) return;
  if (!(await db.doc(`parentCircles/${circleId}/members/${sender}`).get()).exists) return;
  const blocked = (await db.doc('admin/blockedUsers').get()).data()?.userIds || [];
  if (blocked.includes(sender)) return;
  const subscribers = await db.collection(`parentCircles/${circleId}/subscribers`).where('enabled', '==', true).get();
  for (const subscriber of subscribers.docs) {
    const recipient = subscriber.id;
    if (recipient === sender || blocked.includes(recipient)) continue;
    if (!(await db.doc(`parentCircles/${circleId}/members/${recipient}`).get()).exists) continue;
    const message=event.data.data(), since=subscriber.data().updatedAt;
    if(!since?.toMillis || !message.sentAt?.toMillis || message.sentAt.toMillis()<since.toMillis())continue;
    await emitNotice(db,payload=>getMessaging().send(payload),recipient,
      {id:`circle:${circleId}:${messageId}`,kind:'circle',targetId:circleId,text:message.text,source:{messageId,actorUserId:sender}},`circle:${circleId}:${messageId}:${recipient}`);
  }
});
