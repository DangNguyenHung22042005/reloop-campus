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
  const response = await request(
    `${auth}/accounts:signUp?key=demo-reloop-campus-api-key`,
    postJson({ returnSecureToken: true }),
  );
  const { localId, idToken } = await response.json();
  assert.ok(localId && idToken, 'Auth Emulator returned a UID and ID token');
  return {
    uid: localId,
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
    postJson({ writes: [write] }, user.firestore),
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
  await commit(owner, update);

  const saved = (await (await readDocument(path, owner)).json()).fields;
  assert.equal(saved.displayName.stringValue, updated.displayName);
  assert.equal(saved.avatarUrl.stringValue, avatarUrl);
  assert.equal(saved.createdAt.timestampValue, original.createdAt.timestampValue);
  const downloaded = await request(saved.avatarUrl.stringValue);
  assert.deepEqual(Buffer.from(await downloaded.arrayBuffer()), image);
  console.log('PASS Profile and avatar persisted and read back');

  const reportPath = `reports/smoke-${owner.uid}`;
  const report = {
    reporterId: owner.uid,
    targetType: 'listing',
    targetId: 'demo-listing',
    reason: 'other',
    details: 'Kiểm tra Firebase Emulator',
    status: 'pending',
  };
  await commit(owner, writeDocument(reportPath, report, ['createdAt']));
  const storedReport = await (await readDocument(reportPath, owner)).json();
  assert.equal(storedReport.fields.reporterId.stringValue, owner.uid);
  await readDocument(path, other, 403);
  await readDocument(reportPath, other, 403);
  await commit(other, update, 403);
  await commit(other, writeDocument(`reports/forged-${other.uid}`, report, ['createdAt']), 403);
  await commit(owner, writeDocument(`listings/smoke-${owner.uid}`, {}, []), 403);
  const foreignAvatar = `${path}/avatar/foreign.png`;
  await uploadAvatar(other, foreignAvatar, 'image/png', 403);
  await uploadAvatar(owner, foreignAvatar, 'application/octet-stream', 403);
  console.log('PASS Firestore and Storage Rules reject unauthorized writes and profile/report reads');
}

main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
