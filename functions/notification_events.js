const {FieldValue} = require('firebase-admin/firestore');
const {deliverOnce} = require('./delivery');
const {messagePayload, circlePayload} = require('./push');
const aliases={'玩具':'toy toys','傢俬':'furniture','日常用品':'daily essentials','餵食用品':'feeding','日常護理':'baby care','出行用品':'travel gear stroller pram','書本教材':'books learning materials'};
const defaults={messages:true,group_messages:true,activity:true,saved_items:true,search_matches:false,push:true};
const preference=kind=>({message:'messages',circle:'group_messages',favorite_sold:'saved_items',search_match:'search_matches'}[kind] || 'activity');
const date=value=>value?.toDate?.() || (value ? new Date(value) : null);
const validDate=value=>{ const d=date(value);return d && Number.isFinite(d.getTime())?d:null; };
function matchesSearch(search,item) {
  if(!search || (!search.query?.trim() && !search.trades?.length && !search.ages?.length && !search.categories?.length && !search.station && !search.region))return false;
  for(const [filter,field] of [['trades','tradeType'],['ages','ageRange'],['categories','category']]) {
    if(search[filter]?.length && !search[filter].includes(item[field]))return false;
  }
  const stations=item.meetingStations?.length ? item.meetingStations : [String(item.station || '').replace(/站$/,'')];
  if(search.station && !stations.includes(search.station))return false;
  // New clients store the canonical station set. Do not broaden legacy region-only searches.
  if(search.region && !search.station && !search.regionStations?.length)return false;
  if(search.region && search.regionStations?.length && !stations.some(s=>search.regionStations.includes(s)))return false;
  const hay=[item.title,item.category,item.ageRange,item.condition,item.cleanliness,item.station,item.swapWish,...stations,aliases[item.category]].filter(v=>typeof v==='string').join(' ').toLowerCase();
  return String(search.query || '').trim().toLowerCase().split(/\s+/).every(token=>hay.includes(token));
}
function matchesAccountSearch(account,item) {
  const published=validDate(item.publishedAt), since=validDate(account.searchAlertsSince);
  if(!published || !since || published<=since)return false;
  return [...account.savedSearches || [],...account.recentSearches || []].some(search=> {
    const created=validDate(search.createdAt);
    return (!created || published>created) && matchesSearch(search,item);
  });
}
function noticePayload(notice,uid,language) {
  let payload;
  if(notice.kind==='message')payload=messagePayload(notice.targetId,{recipient:uid},language);
  else if(notice.kind==='circle')payload=circlePayload(notice.targetId,uid,language);
  else {
    const en=language==='English', simplified=language==='简体中文';
    const body=notice.kind==='search_match' ? (en?'A new item matches your search.':simplified?'有符合搜索的新物品。':'有符合搜尋嘅新物品。'):
      notice.kind==='favorite_sold' ? (en?'An item you saved has completed its trade.':simplified?'你收藏的物品已成交。':'你收藏嘅物品已成交。'):
      notice.kind==='review' ? (en?'Your trade is complete. You can leave a review.':simplified?'交易已完成，可以评价。':'交易已完成，可以評價。'):
      (en?'There is an update to your trade.':simplified?'你的交易有更新。':'你嘅交易有更新。');
    payload=messagePayload(notice.targetId,{recipient:uid},language);
    payload.notification.body=body;
    payload.data=constChatKinds.has(notice.kind)?{type:'chat',conversationId:notice.targetId,recipientUserId:uid}:
      {type:'listing',listingId:notice.targetId,recipientUserId:uid};
  }
  payload.data.notificationId=notice.id;
  return payload;
}
const constChatKinds=new Set(['review','swap']);
async function emitNotice(db,send,uid,notice,pushId=notice.id+':'+uid) {
  const accountRef=db.doc(`accounts/${uid}`), ref=accountRef.collection('notifications').doc(notice.id);
  const eligible=await db.runTransaction(async tx=> {
    const [accountDoc,existing,blockedDoc]=await Promise.all([tx.get(accountRef),tx.get(ref),tx.get(db.doc('admin/blockedUsers'))]);
    const account=accountDoc.data(), blocked=blockedDoc.data()?.userIds || [];
    if(!account || blocked.includes(uid) || account.notificationPreferences?.[preference(notice.kind)]===false ||
        (notice.kind==='search_match' && account.notificationPreferences?.search_matches!==true))return null;
    if(!existing.exists)tx.create(ref,{kind:notice.kind,text:notice.text || '',targetId:notice.targetId,source:notice.source || {},createdAt:FieldValue.serverTimestamp(),readAt:null});
    return {push:account.notificationPreferences?.push ?? defaults.push,read:existing.data()?.readAt!=null};
  });
  if(!eligible || !eligible.push || eligible.read)return;
  await deliverOnce(db,send,pushId,uid,language=>noticePayload(notice,uid,language));
}
async function notifyListing(db,send,id,before,after) {
  if(!after)return;
  if(((await db.doc('admin/blockedUsers').get()).data()?.userIds || []).includes(after.ownerUserId))return;
  const newlyPosted=!before && (after.listingStatus || 'active')==='active';
  const completed=after.listingStatus==='completed' && before?.listingStatus!=='completed';
  if(!newlyPosted && !completed)return;
  if(newlyPosted) {
    // shortcut: move fan-out into paginated tasks when the opted-in audience outgrows one trigger's runtime.
    const accounts=await db.collection('accounts').where('notificationPreferences.search_matches','==',true).get();
    for(const doc of accounts.docs) {
      if(doc.id===after.ownerUserId || !matchesAccountSearch(doc.data(),after))continue;
      await emitNotice(db,send,doc.id,{id:`search_match:${id}`,kind:'search_match',targetId:id,text:after.title,source:{listingId:id,actorUserId:after.ownerUserId}});
    }
  }
  if(completed) {
    const accounts=await db.collection('accounts').where('favoriteItemIds','array-contains',id).get();
    for(const doc of accounts.docs) {
      if(doc.id===after.ownerUserId)continue;
      await emitNotice(db,send,doc.id,{id:`favorite_sold:${id}`,kind:'favorite_sold',targetId:id,text:after.title,source:{tradeType:after.tradeType,actorUserId:after.ownerUserId}});
    }
  }
}
module.exports={matchesSearch,matchesAccountSearch,noticePayload,emitNotice,notifyListing};
