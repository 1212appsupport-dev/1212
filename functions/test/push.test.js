const test = require('node:test');
const assert = require('node:assert/strict');
const {chatPushTargets, messagePayload, circlePayload} = require('../push');

const chat = {buyerUserId: 'buyer', sellerUserId: 'seller', messages: []};
const message = (id, senderUserId) => ({id, senderUserId, text: 'private text'});

test('notifies the other participant for new messages only', () => {
  const before = {...chat, messages: [message('old', 'buyer')]};
  const after = {...before, messages: [...before.messages, message('new', 'seller')]};
  assert.deepEqual(chatPushTargets(before, after),
    [{recipient: 'buyer', sender: 'seller', messageId: 'new'}]);
  assert.deepEqual(chatPushTargets(after, {...after, sellerRating: 5}), []);
});

test('rejects forged senders, changed participants and duplicate messages', () => {
  assert.deepEqual(chatPushTargets(chat, {...chat, messages: [message('x', 'outsider')]}), []);
  assert.deepEqual(chatPushTargets(chat, {...chat, sellerUserId: 'other', messages: [message('x', 'buyer')]}), []);
  assert.equal(chatPushTargets(chat, {...chat, messages: [message('x', 'buyer'), message('x', 'buyer')]}).length, 1);
  assert.deepEqual(chatPushTargets(chat, null), []);
});

test('a legacy timestamp collision between two senders does not lose an alert', () => {
  const before = {...chat, messages: [message('same', 'buyer')]};
  assert.deepEqual(chatPushTargets(before, {...chat, messages: [...before.messages, message('same', 'seller')]}),
    [{recipient: 'buyer', sender: 'seller', messageId: 'same'}]);
});

test('notification hides private text and identifies its intended account', () => {
  const payload = messagePayload('chat-1', {recipient: 'buyer'}, 'English');
  assert.equal(payload.notification.body, 'You have a new message.');
  assert.equal(payload.data.recipientUserId, 'buyer');
  assert.equal(payload.android.notification.channelId, 'messages');
  assert.equal(JSON.stringify(payload).includes('private text'), false);
  assert.equal(messagePayload('chat-1', {recipient: 'buyer'}, '繁體中文').notification.body, '你收到一則新訊息。');
});

test('circle alerts route to the selected room without carrying message text', () => {
  const payload = circlePayload('tai_koo', 'buyer', 'English');
  assert.deepEqual(payload.data, {type: 'circle', circleId: 'tai_koo', recipientUserId: 'buyer'});
  assert.equal(payload.notification.body, 'New messages in your parent circle.');
});
