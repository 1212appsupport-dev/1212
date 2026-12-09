// Only called after server-side ID-token and recent-sign-in verification.
async function eraseAccount({db, auth, bucket, fieldValue}, uid) {
  if (typeof uid !== 'string' || !uid || uid.includes('/')) throw new Error('Invalid account');
  // Freeze new writes while cleanup runs, including requests using a still-valid old ID token.
  await db.doc('admin/blockedUsers').set({userIds: fieldValue.arrayUnion(uid)}, {merge:true});
  await db.doc(`userStatus/${uid}`).set({blocked:true});
  // Storage failures stop deletion; never claim personal photos were removed if access failed.
  for (const prefix of [`listing_photos/${uid}/`, `profile_photos/${uid}/`, `circle_photos/${uid}/`, `chat_photos/${uid}/`]) {
    try { await bucket.deleteFiles({prefix}); }
    catch (error) { if (Number(error.code) !== 404) throw error; }
  }
  const listings = await db.collection('listings').where('ownerUserId', '==', uid).get();
  for (const listing of listings.docs) await listing.ref.delete();
  const chats = new Map();
  for (const name of ['conversations','directConversations']) {
    for (const field of ['buyerUserId','sellerUserId']) {
      const result=await db.collection(name).where(field,'==',uid).get();
      for (const doc of result.docs) chats.set(doc.ref.path,doc);
    }
  }
  for (const doc of chats.values()) {
    const data = doc.data();
    const messages = (data.messages || []).filter(m => m.senderUserId !== uid);
    const changes = {
      messages, lastMessage: messages.at(-1)?.text || '', parentName: '[Deleted user]',
      buyerReviewNote: null, sellerReviewNote: null,
    };
    if (data.buyerUserId === uid) {
      Object.assign(changes, {buyerName:'[Deleted user]',offeredItem: '[Removed item]', offeredPhotoPaths: [], buyerRating: null});
    } else { changes.sellerName='[Deleted user]';changes.sellerRating = null; }
    if (data.item?.ownerUserId === uid) {
      changes.item = {...data.item, title: '[Removed item]', description: '', station: '',
        photoPaths: [], ownerName:'', meetingStations:[], trustLine: '', swapWish: null, listingStatus: 'deleted'};
    }
    // Retain the other participant's messages and a minimal transaction record.
    await doc.ref.update(changes);
  }
  // Scan the small group directory, including groups left before membership indexing existed.
  // shortcut: move this job to paginated tasks once group volume exceeds a single request's time limit.
  const circles = await db.collection('parentCircles').get();
  for (const circle of circles.docs) {
    if (circle.data().ownerUserId === uid) await circle.ref.update({deleting:true});
    const ownMessages = await circle.ref.collection('messages').where('senderUserId', '==', uid).get();
    for (const message of ownMessages.docs) await message.ref.delete();
    await circle.ref.collection('removedMembers').doc(uid).delete();
    const member = circle.ref.collection('members').doc(uid);
    const members = await circle.ref.collection('members').get();
    const others = members.docs.filter(doc => doc.id !== uid);
    if (circle.data().ownerUserId === uid && others.length === 0) {
      if (circle.data().inviteCode) await db.doc(`circleInvites/${circle.data().inviteCode}`).delete();
      await db.recursiveDelete(circle.ref);
    } else {
      await db.runTransaction(async tx => {
        const [current, ownMember, nextOwner] = await Promise.all([
          tx.get(circle.ref), tx.get(member),
          others.length ? tx.get(others[0].ref) : Promise.resolve(null),
        ]);
        if (!current.exists) return;
        const changes = {};
        if (current.data().ownerUserId === uid && others.length) {
          if (!nextOwner.exists) throw new Error('Group membership changed; retry cleanup');
          changes.ownerUserId = others[0].id;
          changes.deleting = fieldValue.delete();
        }
        if (ownMember.exists) changes.memberCount = Math.max(0, (current.data().memberCount || members.size) - 1);
        if (Object.keys(changes).length) tx.update(circle.ref, changes);
        tx.delete(member);
      });
      await circle.ref.collection('subscribers').doc(uid).delete();
    }
  }
  // Remove outgoing follows one at a time; the private list makes cleanup retry-safe.
  const ownAccount = await db.doc(`accounts/${uid}`).get();
  for (const target of new Set(ownAccount.data()?.followedUserIds || [])) {
    if (typeof target !== 'string' || !target || target.includes('/') || target === uid) continue;
    await db.runTransaction(async tx => {
      const own = db.doc(`accounts/${uid}`), stats = db.doc(`publicSocialStats/${target}`);
      const [account, counter] = await Promise.all([tx.get(own), tx.get(stats)]);
      const ids = new Set(account.data()?.followedUserIds || []);
      if (!ids.delete(target)) return;
      tx.update(own, {followedUserIds:[...ids]});
      tx.set(stats, {followerCount:Math.max(0,(counter.data()?.followerCount || 0)-1)}, {merge:true});
    });
  }
  const followers = await db.collection('accounts').where('followedUserIds', 'array-contains', uid).get();
  for (const follower of followers.docs) {
    if (follower.id === uid) continue;
    await db.runTransaction(async tx => {
      const current = await tx.get(follower.ref), ids = new Set(current.data()?.followedUserIds || []);
      if(!ids.delete(uid)) return;
      tx.update(follower.ref,{followedUserIds:[...ids]});
      tx.set(db.doc(`publicSocialStats/${follower.id}`),{followingCount:ids.size},{merge:true});
    });
  }
  await db.doc(`publicSocialStats/${uid}`).delete();
  for (const [collection,field] of [['chatReports','reporterUserId'],['chatReports','targetUserId'],['boostGrants','userId'],['reviewModeration','authorUserId'],['reviewModeration','recipientUserId'],['publicReviews','authorUserId'],['publicReviews','recipientUserId'],['publicTradeCredits','userId']]) {
    const records=await db.collection(collection).where(field,'==',uid).get();
    for (const record of records.docs) {
      if(collection==='publicReviews') await db.doc(`reviewModeration/${record.id}`).delete();
      await record.ref.delete();
    }
  }
  await db.doc(`publicProfiles/${uid}`).delete();
  const reports = await db.collection('reports').where('reporterUserId', '==', uid).get();
  for (const report of reports.docs) await report.ref.delete();
  // Notices can copy a sender's text/title into another account. Remove those copies too.
  // Query each private inbox using its default single-field index; no public collection-group index.
  let cursor;
  while(true) {
    let query=db.collection('accounts').orderBy('__name__').limit(200);
    if(cursor)query=query.startAfter(cursor);
    const page=await query.get();
    for(const account of page.docs) {
      await account.ref.collection('blockedPeers').doc(uid).delete();
      const notices=await account.ref.collection('notifications').where('source.actorUserId','==',uid).get();
      for(const notice of notices.docs)await notice.ref.delete();
    }
    if(page.size<200)break;
    cursor=page.docs.at(-1);
  }
  const deliveries=await db.collection('pushDeliveries').where('recipientUid','==',uid).get();
  for(const doc of deliveries.docs)await db.recursiveDelete(doc.ref);
  await db.recursiveDelete(db.doc(`accounts/${uid}`));
  // Auth is last, so an interrupted cleanup can be retried by the same verified account.
  try { await auth.deleteUser(uid); }
  catch (error) { if (error.code !== 'auth/user-not-found') throw error; }
}

function authorizeDeletion(decoded, body, nowSeconds) {
  return Boolean(decoded?.uid && body?.confirm === 'DELETE'
    && Number.isFinite(decoded.auth_time) && nowSeconds - decoded.auth_time >= 0
    && nowSeconds - decoded.auth_time <= 300);
}

module.exports = {eraseAccount, authorizeDeletion};
