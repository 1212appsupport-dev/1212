const {createHash} = require('node:crypto');

function chatPushTargets(before, after) {
  if (!after || typeof after.buyerUserId !== 'string' ||
      typeof after.sellerUserId !== 'string' ||
      after.buyerUserId === after.sellerUserId) return [];
  if (before && (before.buyerUserId !== after.buyerUserId ||
      before.sellerUserId !== after.sellerUserId)) return [];
  const seen = new Set((before?.messages || []).filter(m => m?.id)
    .map(m => `${m.senderUserId}:${m.id}`));
  const targets = [];
  for (const message of after.messages || []) {
    if (!message || typeof message.id !== 'string' || !message.id ||
        seen.has(`${message.senderUserId}:${message.id}`) || typeof message.text !== 'string' ||
        !message.text.trim() || message.text.length > 2000) continue;
    seen.add(`${message.senderUserId}:${message.id}`);
    let recipient;
    if (message.senderUserId === after.buyerUserId) recipient = after.sellerUserId;
    if (message.senderUserId === after.sellerUserId) recipient = after.buyerUserId;
    if (recipient) targets.push({recipient, sender: message.senderUserId, messageId: message.id});
  }
  return targets;
}

function messagePayload(conversationId, target, language) {
  return {
    notification: {
      title: '1212',
      body: language === 'English' ? 'You have a new message.' :
        language === '简体中文' ? '你收到一条新消息。' : '你收到一則新訊息。',
    },
    data: {type: 'chat', conversationId, recipientUserId: target.recipient},
    android: {
      priority: 'high',
      collapseKey: conversationId,
      notification: {channelId: 'messages', icon: 'ic_stat_message', tag: conversationId},
    },
    apns: {headers: {'apns-collapse-id': createHash('sha256').update(conversationId).digest('hex')},
      payload: {aps: {sound: 'default'}}},
  };
}

function circlePayload(circleId, recipient, language) {
  const payload = messagePayload(`circle-${circleId}`, {recipient}, language);
  payload.data = {type: 'circle', circleId, recipientUserId: recipient};
  payload.notification.body = language === 'English' ? 'New messages in your parent circle.' :
    language === '简体中文' ? '你的爸妈圈子有新消息。' : '你嘅爸媽圈子有新訊息。';
  return payload;
}

module.exports = {chatPushTargets, messagePayload, circlePayload};
