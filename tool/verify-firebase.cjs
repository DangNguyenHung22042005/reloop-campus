const assert = require('node:assert/strict');

const project = 'demo-reloop-campus';
const bucket = 'demo-reloop-campus.appspot.com';
const documents = `projects/${project}/databases/(default)/documents`;
const firestore = `http://127.0.0.1:8080/v1/${documents}`;
const auth = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1';
const storage = `http://127.0.0.1:9199/v0/b/${bucket}/o`;
const image = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jKl0AAAAASUVORK5CYII=',
  'base64',
);

async function request(url, options = {}, expectedStatus = 200) {
  const response = await fetch(url, {
    ...options,
    signal: AbortSignal.timeout(15_000),
  });
  if (response.status !== expectedStatus) {
    assert.equal(
      response.status,
      expectedStatus,
      `${options.method ?? 'GET'} ${new URL(url).pathname}: ${await response.text()}`,
    );
  }
  return response;
}

function postJson(body, headers = {}) {
  return {
    method: 'POST',
    headers: { ...headers, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  };
}

async function createGuest() {
  return authAccount('signUp', {});
}

async function authAccount(action, data, status = 200) {
  const response = await request(
    `${auth}/accounts:${action}?key=demo-reloop-campus-api-key`,
    postJson({ ...data, returnSecureToken: true }),
    status,
  );
  const result = await response.json();
  if (status !== 200) return result;
  const { localId, idToken } = result;
  assert.ok(localId && idToken, 'Auth Emulator returned a UID and ID token');
  return {
    uid: localId,
    token: idToken,
    firestore: { Authorization: `Bearer ${idToken}` },
    storage: { Authorization: `Firebase ${idToken}` },
  };
}

function writeDocument(path, values, serverTimestamps) {
  return {
    update: {
      name: `${documents}/${path}`,
      fields: Object.fromEntries(
        Object.entries(values).map(([key, value]) => [
          key,
          { stringValue: value },
        ]),
      ),
    },
    updateTransforms: serverTimestamps.map((fieldPath) => ({
      fieldPath,
      setToServerValue: 'REQUEST_TIME',
    })),
  };
}

function commit(user, write, status = 200) {
  return request(
    `${firestore}:commit`,
    postJson({ writes: Array.isArray(write) ? write : [write] }, user.firestore),
    status,
  );
}

function readDocument(path, user, status = 200) {
  return request(`${firestore}/${path}`, { headers: user.firestore }, status);
}

function uploadAvatar(user, path, contentType = 'image/png', status = 200) {
  const query = new URLSearchParams({ uploadType: 'media', name: path });
  return request(
    `${storage}?${query}`,
    {
      method: 'POST',
      headers: { ...user.storage, 'Content-Type': contentType },
      body: image,
    },
    status,
  );
}

async function main() {
  const owner = await createGuest();
  const other = await createGuest();
  assert.notEqual(owner.uid, other.uid);
  console.log(`PASS Anonymous Auth: ${owner.uid} / ${other.uid}`);

  const path = `users/${owner.uid}`;
  const profile = {
    displayName: 'Khách kiểm thử',
    university: 'ReLoop Campus',
    dorm: '',
    bio: '',
    avatarUrl: '',
  };
  const timestamps = ['createdAt', 'updatedAt'];
  await commit(owner, writeDocument(path, profile, timestamps));
  const legacyPath = `users/${other.uid}`;
  const legacy = writeDocument(legacyPath, profile, []);
  legacy.update.fields.createdAt = { nullValue: null };
  await commit({ firestore: { Authorization: 'Bearer owner' } }, legacy);
  await commit(other, writeDocument(legacyPath, profile, timestamps));
  const migrated = (await (await readDocument(legacyPath, other)).json()).fields;
  assert.ok(migrated.createdAt.timestampValue);
  await commit(other, writeDocument(legacyPath, profile, timestamps), 403);
  const missingCreatedAt = writeDocument(legacyPath, profile, []);
  await commit({ firestore: { Authorization: 'Bearer owner' } }, missingCreatedAt);
  await commit(other, writeDocument(legacyPath, profile, timestamps));
  const original = (await (await readDocument(path, owner)).json()).fields;

  const avatarPath = `${path}/avatar/smoke.png`;
  const avatarResponse = await uploadAvatar(owner, avatarPath);
  const { downloadTokens } = await avatarResponse.json();
  assert.ok(downloadTokens, 'Storage Emulator returned a download token');
  const avatarObject = `${storage}/${encodeURIComponent(avatarPath)}`;
  const avatarUrl = `${avatarObject}?alt=media&token=${encodeURIComponent(downloadTokens)}`;

  const updated = { ...profile, displayName: 'Khách đã cập nhật', avatarUrl };
  const update = writeDocument(path, updated, ['updatedAt']);
  update.updateMask = { fieldPaths: Object.keys(updated) };
  const publicPath = `publicProfiles/${owner.uid}`;
  const publicProfile = writeDocument(publicPath, {
    displayName: updated.displayName, avatarUrl, university: '',
  }, []);
  await commit(owner, [update, publicProfile]);

  const saved = (await (await readDocument(path, owner)).json()).fields;
  assert.equal(saved.displayName.stringValue, updated.displayName);
  assert.equal(saved.avatarUrl.stringValue, avatarUrl);
  assert.equal(saved.createdAt.timestampValue, original.createdAt.timestampValue);
  const downloaded = await request(saved.avatarUrl.stringValue);
  assert.deepEqual(Buffer.from(await downloaded.arrayBuffer()), image);
  console.log('PASS Profile and avatar persisted and read back');
  const publicView = (await (await readDocument(publicPath, other)).json()).fields;
  assert.equal(publicView.avatarUrl.stringValue, avatarUrl);
  assert.equal(publicView.university.stringValue, '');
  assert.equal(publicView.bio, undefined);
  await readDocument(publicPath, { firestore: {} }, 403);
  await commit(other, publicProfile, 403);
  const fakeVerification = structuredClone(publicProfile);
  fakeVerification.update.fields.studentVerified = { booleanValue: true };
  await commit(owner, fakeVerification, 403);
  await commit({ firestore: { Authorization: 'Bearer owner' } }, fakeVerification);
  const hiddenAvatar = structuredClone(publicProfile);
  hiddenAvatar.update.fields.avatarUrl = { stringValue: '' };
  hiddenAvatar.updateMask = { fieldPaths: ['avatarUrl'] };
  const hide = structuredClone(update);
  hide.update.fields.showAvatar = { booleanValue: false };
  hide.updateMask.fieldPaths.push('showAvatar');
  await commit(owner, [hide, hiddenAvatar]);
  const afterHide = (await (await readDocument(publicPath, other)).json()).fields;
  assert.equal(afterHide.avatarUrl.stringValue, '');
  assert.ok(afterHide.studentVerified.booleanValue);
  await commit(owner, { ...publicProfile, updateMask: { fieldPaths: ['avatarUrl'] } }, 403);
  const inconsistentPrivate = structuredClone(update);
  inconsistentPrivate.update.fields.showAvatar = { booleanValue: true };
  inconsistentPrivate.updateMask.fieldPaths.push('showAvatar');
  await commit(owner, inconsistentPrivate, 403);
  await request(avatarObject, { headers: other.storage }, 403);

  const email = `reloop-${Date.now()}@example.test`;
  const password = 'Emulator-only-26!';
  const linked = await authAccount('update', { idToken: owner.token, email, password });
  assert.equal(linked.uid, owner.uid);
  const collision = await authAccount('update', {
    idToken: other.token, email, password,
  }, 400);
  assert.equal(collision.error.message, 'EMAIL_EXISTS');
  const freshLogin = await authAccount('signInWithPassword', { email, password });
  assert.equal(freshLogin.uid, owner.uid);
  const reloaded = (await (await readDocument(path, freshLogin)).json()).fields;
  assert.equal(reloaded.displayName.stringValue, updated.displayName);
  assert.deepEqual(Buffer.from(await (await request(reloaded.avatarUrl.stringValue)).arrayBuffer()), image);
  await request(`${auth}/accounts:sendOobCode?key=demo-reloop-campus-api-key`,
    postJson({ requestType: 'PASSWORD_RESET', email }));
  const codes = await (await request(`http://127.0.0.1:9099/emulator/v1/projects/${project}/oobCodes`)).json();
  const reset = codes.oobCodes.find((item) => item.email === email && item.requestType === 'PASSWORD_RESET');
  assert.ok(reset?.oobCode);
  const newPassword = 'Emulator-only-new-26!';
  await request(`${auth}/accounts:resetPassword?key=demo-reloop-campus-api-key`,
    postJson({ oobCode: reset.oobCode, newPassword }));
  const recovered = await authAccount('signInWithPassword', { email, password: newPassword });
  assert.equal(recovered.uid, owner.uid);
  console.log('PASS Guest upgrade, duplicate email, second sign-in and password recovery');

  const favoritePath = `${path}/savedListings/lamp-led`;
  await commit(recovered, writeDocument(favoritePath, {}, ['savedAt']));
  await readDocument(favoritePath, other, 403);
  await commit(other, writeDocument(favoritePath, {}, ['savedAt']), 403);
  const listingPath = `${path}/ownedListings/user-${require("node:crypto").randomBytes(16).toString("hex")}`;
  const ownedListing = writeDocument(listingPath, {
    ownerId: owner.uid, title: 'Tin kiểm thử', status: 'active',
    description: 'Đăng bằng tài khoản kiểm thử', category: 'Nội thất',
    condition: 'good', conditionLabel: 'Còn tốt', location: 'Thư viện',
    swapFor:'', loanPeriod:'',returnTerms:'',coverUrl:'assets/v2/lamp.webp',
  }, ['updatedAt']);
  Object.assign(ownedListing.update.fields, {
    published:{booleanValue:true},
    availability:{arrayValue:{values:[{stringValue:'08:00 – 10:00'}]}},
    imagePaths:{arrayValue:{values:[{stringValue:'assets/v2/lamp.webp'},{stringValue:'assets/v2/chair.webp'}]}},
    imageUrls:{arrayValue:{values:[{stringValue:'assets/v2/lamp.webp'},{stringValue:'assets/v2/chair.webp'}]}},
    price: { integerValue: '100000' },
    exchangeModes: { arrayValue: { values: [{ stringValue: 'sell' }] } },
    distanceKm: { doubleValue: 0.4 },
    createdAt: { integerValue: String(Date.now()) },
    conditionDetail: { mapValue: { fields: {
      functionality: { stringValue: 'Tốt' }, appearance: { stringValue: 'Còn đẹp' },
      accessories: { stringValue: '' }, cleanliness: { stringValue: 'Sạch' },
      score: { integerValue: '4' },
    } } },
  });
  const photoTest = structuredClone(ownedListing);
  for(const [source,expected] of [
    ['file:///sdcard/test.jpg',403],
    ['https://res.cloudinary.com/wcczxccd/image/upload/v1797123332/rqjhwr8qbs9aytycaw6n.jpg',200],
    ['http://10.0.2.2:9199/v0/b/demo-reloop-campus.appspot.com/o/test.jpg',200],
  ]){
    photoTest.update.fields.imageUrls.arrayValue.values[1].stringValue=source;
    await commit(recovered,photoTest,expected);
  }
  await commit(recovered, ownedListing);
  await readDocument(listingPath, recovered);
  const fields=ownedListing.update.fields;
  fields.cardColor={stringValue:'#000000'};
  await commit(recovered,ownedListing,403);
  fields.cardColor.stringValue='#D9F1D8';
  await commit(recovered,ownedListing);
  assert.equal((await feed())[0].document.fields.cardColor.stringValue,'#D9F1D8');
  async function feed(){
    const result=await request(firestore+':runQuery',postJson({structuredQuery:{
      from:[{collectionId:'ownedListings',allDescendants:true}],
      orderBy:[{field:{fieldPath:'createdAt'},direction:'DESCENDING'}],limit:13,
      where:{fieldFilter:{field:{fieldPath:'published'},op:'EQUAL',value:{booleanValue:true}}}
    }},other.firestore));
    return (await result.json()).filter(r=>r.document?.name===ownedListing.update.name);
  }
  await commit(recovered,ownedListing);
  assert.equal((await feed()).length,1);
  await readDocument(listingPath, other);
  const buyerEmail = 'buyer-'+other.uid.toLowerCase()+'@example.com';
  const buyer = await authAccount('update',{idToken:other.token,email:buyerEmail,password});
  const favorite = 'users/'+buyer.uid+'/savedListings/'+listingPath.split('/').pop();
  await commit(buyer,writeDocument(favorite,{},['savedAt']));
  const returning = await authAccount('signInWithPassword',{email:buyerEmail,password});
  assert.equal(returning.uid,other.uid);
  await readDocument(favorite,returning);
  await readDocument(favorite,recovered,403);
  console.log('PASS B saves A listing, signs in again, retains private favorite');
  const attack=structuredClone(ownedListing);
  attack.update.fields.ownerId.stringValue=other.uid;
  await commit(other,attack,403);
  await commit(other, ownedListing, 403);
  fields.coverUrl.stringValue='assets/v2/chair.webp';
  await commit(recovered,ownedListing,403);
  fields.cardColor.stringValue='#DCD1F5';
  fields.imageUrls.arrayValue.values.reverse();
  fields.imagePaths.arrayValue.values.reverse();
  await commit(recovered,ownedListing);
  assert.equal((await feed())[0].document.fields.coverUrl.stringValue,'assets/v2/chair.webp');
  assert.equal((await feed())[0].document.fields.cardColor.stringValue,'#DCD1F5');
  for(const status of ['hidden','active','sold']){
    fields.status.stringValue=status;
    fields.published.booleanValue=status==='active';
    await commit(recovered,ownedListing);
    assert.equal((await feed()).length,status==='active'?1:0);
    await readDocument(listingPath,other,status==='active'?200:403);
  }
  const tomb=writeDocument(listingPath,{ownerId:owner.uid,title:'Tin kiểm thử',status:'deleted'},['deletedAt']);
  Object.assign(tomb.update.fields,{price:fields.price,createdAt:fields.createdAt,published:{booleanValue:false}});
  await commit(other,tomb,403);
  await commit(recovered,tomb);
  await commit(recovered,ownedListing,403);
  await readDocument(listingPath,other,403);
  assert.equal((await feed()).length,0);
  console.log('PASS A/B publish, retry, cover, hide, restore, sold, soft delete, deny foreign writes');
  const eventPath = `${path}/appointments/test`;
  const appointment = {
    id: 'test', status: 'scheduled', title: 'Tin kiểm thử', price: '100.000đ',
    image: 'assets/v2/lamp.webp', seller: 'ReLoop', location: 'Thư viện',
    when: '10:00', payment: 'Tiền mặt', mode: 'Mua',
  };
  await commit(recovered, writeDocument(eventPath, appointment, []));
  await readDocument(eventPath, recovered);
  await readDocument(eventPath, other, 403);
  await commit(other, writeDocument(eventPath, { ...appointment, status: 'cancelled' }, []), 403);
  const listingPhoto = `${path}/listingPhotos/test/smoke.png`;
  await uploadAvatar(recovered, listingPhoto);
  await uploadAvatar(other, listingPhoto, 'image/png', 403);
  console.log('PASS Public-profile privacy and per-UID listings, favorites, appointments and listing photos');

  const reportPath = `reports/smoke-${owner.uid}`;
  const report = {
    reporterId: owner.uid,
    targetType: 'listing',
    targetId: 'demo-listing',
    reason: 'other',
    details: 'Kiểm tra Firebase Emulator',
    status: 'pending',
  };
  await commit(recovered, writeDocument(reportPath, report, ['createdAt']));
  const storedReport = await (await readDocument(reportPath, recovered)).json();
  assert.equal(storedReport.fields.reporterId.stringValue, owner.uid);
  await readDocument(path, other, 403);
  await readDocument(reportPath, other, 403);
  await commit(other, update, 403);
  await commit(other, writeDocument(`reports/forged-${other.uid}`, report, ['createdAt']), 403);
  await commit(recovered, writeDocument(`listings/smoke-${owner.uid}`, {}, []), 403);
  const foreignAvatar = `${path}/avatar/foreign.png`;
  await uploadAvatar(other, foreignAvatar, 'image/png', 403);
  await uploadAvatar(recovered, foreignAvatar, 'application/octet-stream', 403);
  console.log('PASS Firestore and Storage Rules reject unauthorized writes and profile/report reads');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
