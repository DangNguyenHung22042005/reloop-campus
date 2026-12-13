// Run on a trusted admin machine with Node 24 and firebase-admin installed.
const folder = 'reloop_campus/listings';
const cloud = 'wcczxccd';
const projectId = 'reloop-campus-23it042';

function unused(assets, documents, now = Date.now()) {
  const refs = new Set();
  function scan(value) {
    if (typeof value === 'string') {
      if (value.startsWith('https://res.cloudinary.com/' + cloud + '/image/upload/')) {
        const filename = new URL(value).pathname.split('/').pop();
        refs.add(filename.replace(/\.[^.]+$/, ''));
      }
    } else if (value && typeof value === 'object') {
      Object.values(value).forEach(scan);
    }
  }
  documents.forEach(scan);
  return assets.filter(a => a.asset_folder === folder && a.type === 'upload' &&
    a.resource_type === 'image' && /^[a-zA-Z0-9_-]+$/.test(a.public_id) &&
    Date.parse(a.created_at) < now - 7 * 86400000 && !refs.has(a.public_id));
}

async function main() {
  const { CLOUDINARY_API_KEY: key, CLOUDINARY_API_SECRET: secret } = process.env;
  if (!key || !secret || process.env.FIRESTORE_EMULATOR_HOST) {
    throw Error('Require Cloudinary server credentials and production Firestore.');
  }
  const {initializeApp} = require('firebase-admin/app');
  const {getFirestore} = require('firebase-admin/firestore');
  const db = getFirestore(initializeApp({projectId}));
  async function api(endpoint, params, method='GET') {
    const url = new URL('https://api.cloudinary.com/v1_1/' + cloud + '/resources/' + endpoint);
    url.search = new URLSearchParams(params);
    const response = await fetch(url, {method,redirect:'error',headers:{
      Authorization:'Basic ' + Buffer.from(key + ':' + secret).toString('base64')
    }});
    if (!response.ok) throw Error('Cloudinary HTTP ' + response.status);
    return response.json();
  }
  const assets = [];
  let cursor;
  do {
    const page = await api('by_asset_folder', {asset_folder:folder,max_results:500,
      fields:'asset_folder,type,resource_type,created_at',...(cursor?{next_cursor:cursor}:{})});
    assets.push(...page.resources);
    cursor = page.next_cursor;
  } while(cursor);
  async function candidates() {
    const docs=[];
    for (const name of ['ownedListings','deals','appointments','users','publicProfiles']) {
      const snapshot = await db.collectionGroup(name).get();
      snapshot.forEach(d=>docs.push(d.data()));
    }
    return unused(assets,docs);
  }
  const list=await candidates();
  console.table(list.map(({public_id,created_at})=>({public_id,created_at})));
  // Explicit one-ID deletion only, after a fresh reference check.
  if (process.argv[2] === '--delete') {
    const id=process.argv[3];
    if (!list.some(a=>a.public_id===id) || !(await candidates()).some(a=>a.public_id===id)) {
      throw Error('Not an eligible orphan.');
    }
    console.log(await api('image/upload', {'public_ids[]':id,invalidate:'true'},'DELETE'));
  }
}
module.exports={unused};
if(require.main===module)main().catch(e=>{console.error(e.message);process.exitCode=1;});
