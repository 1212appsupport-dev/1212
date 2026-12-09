const {createHash} = require('node:crypto');
const {FieldValue} = require('firebase-admin/firestore');

async function deliverOnce(db, send, id, recipient, payload) {
  const key = createHash('sha256').update(id).digest('hex');
  const delivery = db.doc(`pushDeliveries/${key}`);
  const claimed = await db.runTransaction(async tx => {
    const previous = (await tx.get(delivery)).data();
    if (previous?.sent) return false;
    if (previous?.leaseUntil > Date.now()) throw new Error('Push delivery is still in progress');
    tx.set(delivery, {leaseUntil: Date.now() + 120000, sent: false, recipientUid:recipient});
    return true;
  });
  if (!claimed) return;
  try {
    const devices = await db.collection(`accounts/${recipient}/devices`).get();
    for (const device of devices.docs) {
      const receipt=delivery.collection('devices').doc(device.id);
      if((await receipt.get()).data()?.sent)continue;
      const {token, language} = device.data();
      if (typeof token !== 'string' || !token) continue;
      try {
        await send({...payload(language), token});
        await receipt.set({sent:true,sentAt:FieldValue.serverTimestamp()});
      } catch (error) {
        if (['messaging/registration-token-not-registered', 'messaging/invalid-registration-token'].includes(error.code)) {
          await device.ref.delete();
        } else {
          throw error;
        }
      }
    }
    await delivery.set({sent: true, recipientUid:recipient, sentAt: FieldValue.serverTimestamp()});
  } catch (error) {
    await delivery.set({sent:false,leaseUntil:0,recipientUid:recipient});
    throw error;
  }
}

module.exports = {deliverOnce};
