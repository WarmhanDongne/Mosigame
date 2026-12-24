import assert from "node:assert/strict";
import test from "node:test";
import {initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore} from "firebase-admin/firestore";
import {deleteUserDocuments} from "../lib/auth/delete-account.js";
import {nicknameIndexId, nicknameKey} from "../lib/auth/nickname-index.js";
import {completeOnboardingProfile} from "../lib/auth/onboarding.js";
import {SIGNUP_TERMS_VERSION} from "../lib/auth/onboarding-types.js";
import {syncAppleUserProfile} from "../lib/auth/sync-apple-profile.js";
import {syncGoogleUserProfile} from "../lib/auth/sync-google-profile.js";
import {updateUserProfile} from "../lib/auth/update-user-profile.js";

initializeApp({projectId: "demo-profile-nickname"});

/**
 * 문서 경로는 진짜 Admin SDK가 만들고(잘못된 경로면 여기서 실패합니다) 읽고
 * 쓰는 값만 메모리에 둡니다.
 */
function stubFirestore(t, seed = {}) {
  const docs = new Map(Object.entries(seed));
  const snapshot = (path) => ({
    id: path.split("/").at(-1), exists: docs.has(path), data: () => docs.get(path),
  });
  const db = getFirestore();
  const collection = db.collection.bind(db);
  t.mock.method(db, "collection", (name) => Object.assign(collection(name), {
    where: (field, _, value) => ({limit: () => ({matches: () => [...docs.keys()]
      .filter((path) => path.startsWith(`${name}/`) && docs.get(path)[field] === value)})}),
  }));
  t.mock.method(db, "runTransaction", async (run) => run({
    get: async (ref) => ref.matches ? {docs: ref.matches().map(snapshot)} : snapshot(ref.path),
    set: (ref, data, options) => docs.set(ref.path,
      options?.merge ? {...docs.get(ref.path), ...data} : data),
    delete: (ref) => docs.delete(ref.path),
  }));
  docs.displayNames = [];
  t.mock.method(getAuth(), "updateUser", async (uid, {displayName}) => {
    docs.displayNames.push(`${uid}:${displayName}`);
  });
  return docs;
}

const save = (uid, data) => updateUserProfile.run({
  auth: {uid}, data: {profileCharacterId: "cat", ...data},
});
const indexPaths = (docs) =>
  [...docs.keys()].filter((path) => path.startsWith("nicknameIndex")).sort();

test("기존 닉네임의 예약 문서 ID는 바뀌지 않는다", () => {
  for (const name of ["철수", "Pony 12", "100%", "a.b", "_나_", "%2f"]) {
    assert.equal(nicknameIndexId(nicknameKey(name)), nicknameKey(name));
  }
});

test("문서 ID로 쓸 수 없는 닉네임도 서로 다른 한 칸짜리 ID가 된다", () => {
  const names = ["철/수", "철수", "//", "a/b/c", "a%2Fb", "a/b", "..", ". .",
    "__a__", "%5F_a__", "__a/b__", "%2E."];
  const ids = names.map((name) => nicknameIndexId(nicknameKey(name)));
  assert.equal(new Set(ids).size, names.length);
  for (const id of ids) {
    assert.ok(!id.includes("/") && id !== "." && id !== ".." && !/^__.*__$/.test(id), id);
    assert.equal(getFirestore().collection("nicknameIndex").doc(id).id, id);
  }
});

for (const nickname of ["철/수", "a/b/c", "//", "..", "__a__"]) {
  test(`닉네임 ${nickname}을 저장하고 다른 사람에게는 중복으로 알린다`, async (t) => {
    const docs = stubFirestore(t);
    assert.equal((await save("me", {nickname})).status, "saved");
    assert.equal(docs.get("users/me").nickname, nickname);
    assert.equal(indexPaths(docs).length, 1);
    assert.equal(indexPaths(docs)[0].split("/").length, 2);
    await assert.rejects(save("other", {nickname}),
      (error) => error.code === "already-exists");
  });
}

test("슬래시가 든 닉네임에서 다른 이름으로 바꾸면 예전 예약이 풀린다", async (t) => {
  const docs = stubFirestore(t);
  await save("me", {nickname: "철/수"});
  await save("me", {nickname: "영희"});
  assert.deepEqual(indexPaths(docs), ["nicknameIndex/영희"]);
  assert.equal((await save("other", {nickname: "철/수"})).status, "saved");
});

test("캐릭터만 바꿀 때는 함께 온 닉네임을 저장하거나 예약하지 않는다", async (t) => {
  const docs = stubFirestore(t, {"users/me": {uid: "me", nickname: "철수"}});
  await save("me", {nickname: "방/이름", nicknameChanged: false, profileCharacterId: "owl"});
  assert.equal(docs.get("users/me").nickname, "철수");
  assert.equal(docs.get("users/me").profileCharacterId, "owl");
  assert.deepEqual(indexPaths(docs), []);
});

test("가입할 때도 슬래시가 든 닉네임을 쓸 수 있다", async (t) => {
  const docs = stubFirestore(t, {"userOnboarding/me": {status: "settingProfile", provider: "google"}});
  t.mock.method(getAuth(), "getUser", async () => ({
    uid: "me", email: "me@example.com", emailVerified: true, providerData: [{providerId: "google.com"}],
  }));
  const result = await completeOnboardingProfile.run({auth: {uid: "me"}, data: {
    nickname: "철/수",
    consents: {version: SIGNUP_TERMS_VERSION, age14: true, terms: true, privacy: true},
  }});
  assert.equal(result.status, "complete");
  assert.deepEqual(indexPaths(docs), ["nicknameIndex/철%2F수"]);
});

/** 탈퇴 정리가 쓰는 만큼만 흉내 낸 Firestore입니다. */
function accountFirestore(seed) {
  const docs = new Map(Object.entries(seed));
  const ref = (path) => ({path, delete: async () => docs.delete(path)});
  return {docs, db: {
    collection: (name) => ({
      doc: (id) => ref(`${name}/${id}`),
      where: (field, _, value) => ({get: async () => ({
        docs: [...docs].filter(([path, data]) =>
          path.startsWith(`${name}/`) && data[field] === value)
          .map(([path]) => ({ref: ref(path)})),
      })}),
    }),
    batch: () => {
      const paths = [];
      return {
        delete: (target) => paths.push(target.path),
        commit: async () => paths.forEach((path) => docs.delete(path)),
      };
    },
  }};
}

test("회원탈퇴는 내 닉네임 예약까지 지우고 다른 사람 것은 남긴다", async () => {
  const {db, docs} = accountFirestore({
    "users/me": {uid: "me"}, "userOnboarding/me": {}, "playHistory/me": {},
    "pushDevices/phone": {uid: "me"}, "gameReleaseNotices/notice": {uid: "me"},
    "nicknameIndex/철수": {uid: "me", nickname: "철수"},
    "nicknameIndex/철%2F수": {uid: "me", nickname: "철/수"},
    "nicknameIndex/영희": {uid: "other", nickname: "영희"}, "users/other": {uid: "other"},
  });
  await deleteUserDocuments(db, "me");
  assert.deepEqual([...docs.keys()].sort(), ["nicknameIndex/영희", "users/other"]);
});

/** 가입을 마친 소셜 사용자입니다. */
const member = (nickname) => ({
  "users/me": {uid: "me", nickname, nicknameKey: nickname},
  "userOnboarding/me": {status: "complete", provider: "google"},
  [`nicknameIndex/${nickname}`]: {uid: "me", nickname},
});
const googleSync = (nickname, token = {}) =>
  syncGoogleUserProfile.run({auth: {uid: "me", token}, data: {nickname}});

test("소셜 로그인을 다시 해도 저장된 닉네임과 예약은 그대로다", async (t) => {
  const docs = stubFirestore(t, member("철수"));
  const result = await googleSync("철수", {email: "me@example.com", picture: "https://example.com/a.png"});
  assert.equal(result.status, "complete");
  assert.equal(result.nickname, "철수");
  assert.equal(docs.get("users/me").nickname, "철수");
  assert.equal(docs.get("users/me").profileImageUrl, "https://example.com/a.png");
  assert.deepEqual(indexPaths(docs), ["nicknameIndex/철수"]);
  assert.deepEqual(docs.displayNames, []);
});

test("예전 앱이 소셜 동기화로 닉네임을 바꾸면 예약도 함께 옮긴다", async (t) => {
  const docs = stubFirestore(t, member("철수"));
  assert.equal((await googleSync(" 새/이름 ")).nickname, "새/이름");
  assert.equal(docs.get("users/me").nickname, "새/이름");
  assert.equal(docs.get("users/me").nicknameKey, "새/이름");
  assert.deepEqual(indexPaths(docs), ["nicknameIndex/새%2F이름"]);
  await assert.rejects(save("other", {nickname: "새/이름"}), (error) => error.code === "already-exists");
});

for (const [why, nickname, others] of [
  ["예약된", "영희", {"nicknameIndex/영희": {uid: "other", nickname: "영희"}}],
  ["예약 없이 다른 사람이 쓰는", "영희", {"users/other": {uid: "other", nickname: "영희"}}],
  ["너무 긴", "Christopher Johnson", {}],
  ["너무 짧은", "A", {}],
]) {
  test(`소셜 동기화는 ${why} 닉네임으로 덮어쓰지 않고 로그인은 계속된다`, async (t) => {
    const docs = stubFirestore(t, {...member("철수"), ...others});
    const before = indexPaths(docs);
    const result = await googleSync(nickname);
    assert.equal(result.success, true);
    assert.equal(result.status, "complete");
    assert.equal(result.nickname, "철수");
    assert.equal(docs.get("users/me").nickname, "철수");
    assert.deepEqual(indexPaths(docs), before);
    assert.deepEqual(docs.displayNames, ["me:철수"]);
  });
}

test("가입을 마치지 않은 소셜 계정의 이름은 닉네임을 차지하지 않는다", async (t) => {
  const docs = stubFirestore(t);
  const result = await googleSync("홍길동", {email: "me@example.com"});
  assert.equal(result.status, "settingProfile");
  assert.equal(result.nickname, "홍길동");
  assert.equal(docs.get("users/me").nickname, undefined);
  assert.equal(docs.get("users/me").email, "me@example.com");
  assert.equal(docs.get("userOnboarding/me").status, "settingProfile");
  assert.deepEqual(indexPaths(docs), []);
  assert.deepEqual(docs.displayNames, []);
  assert.equal((await save("other", {nickname: "홍길동"})).status, "saved");
});

test("Apple이 이름을 주지 않아도 저장된 닉네임이 남는다", async (t) => {
  const docs = stubFirestore(t, member("철수"));
  const result = await syncAppleUserProfile.run({auth: {uid: "me", token: {}}, data: {nickname: null}});
  assert.equal(result.nickname, "철수");
  assert.equal(docs.get("users/me").nickname, "철수");
  assert.deepEqual(docs.displayNames, []);
});
