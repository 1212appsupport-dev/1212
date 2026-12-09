const {doc,runTransaction}=require('firebase/firestore');
async function setFollow(db,uid,target,follow){for(let attempt=0;;attempt++){try{return await runTransaction(db,async tx=>{
 const own=doc(db,`accounts/${uid}`),stats=doc(db,`publicSocialStats/${target}`),a=await tx.get(own),s=await tx.get(stats);
 const ids=new Set(a.data()?.followedUserIds||[]);if(ids.has(target)===follow)return;
 follow?ids.add(target):ids.delete(target);
 tx.set(own,{followedUserIds:[...ids]},{merge:true});
 tx.set(stats,{followerCount:(s.data()?.followerCount||0)+(follow?1:-1)},{merge:true});
 tx.set(doc(db,`publicSocialStats/${uid}`),{followingCount:ids.size},{merge:true});
});}catch(error){if(error.code!=='permission-denied'||attempt>=2)throw error;}}}
module.exports={setFollow};
