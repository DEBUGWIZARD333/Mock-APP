const fs = require("node:fs");
const path = require("node:path");
const { after, before, test } = require("node:test");
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require("@firebase/rules-unit-testing");
const {
  deleteDoc,
  doc,
  getDoc,
  serverTimestamp,
  setDoc,
} = require("firebase/firestore");
const {
  deleteObject,
  getBytes,
  listAll,
  ref,
  uploadBytes,
} = require("firebase/storage");

const projectId = "demo-breakfast-habit-streak";
let testEnvironment;

before(async () => {
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, "..", "..", "firestore.rules"), "utf8"),
    },
    storage: {
      host: "127.0.0.1",
      port: 9199,
      rules: fs.readFileSync(path.join(__dirname, "..", "..", "storage.rules"), "utf8"),
    },
  });
});

after(async () => {
  await testEnvironment.cleanup();
});

test("Firestore records and profile data stay private to their owner", async () => {
  const alice = testEnvironment.authenticatedContext("alice", {
    email: "alice@example.com",
  }).firestore();
  const bob = testEnvironment.authenticatedContext("bob", {
    email: "bob@example.com",
  }).firestore();
  const unauthenticated = testEnvironment.unauthenticatedContext().firestore();

  await assertSucceeds(
    setDoc(doc(alice, "users/alice"), {
      uid: "alice",
      name: "Alice",
      email: "alice@example.com",
      createdAt: serverTimestamp(),
      onboardingCompleted: false,
    }),
  );
  await assertFails(getDoc(doc(bob, "users/alice")));
  await assertFails(getDoc(doc(unauthenticated, "users/alice")));

  const breakfast = doc(
    alice,
    "users/alice/breakfastEntries/2026-06-08",
  );
  await assertSucceeds(
    setDoc(breakfast, {
      userId: "alice",
      date: "2026-06-08",
      completedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    getDoc(doc(bob, "users/alice/breakfastEntries/2026-06-08")),
  );
  await assertFails(
    setDoc(doc(bob, "users/alice/breakfastEntries/2026-06-09"), {
      userId: "alice",
      date: "2026-06-09",
      completedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(breakfast, {
      userId: "alice",
      date: "2026-06-08",
      completedAt: serverTimestamp(),
    }),
  );
  await assertSucceeds(deleteDoc(breakfast));
});

test("journal entries and images are user-scoped and deletable by their owner", async () => {
  const alice = testEnvironment.authenticatedContext("alice", {
    email: "alice@example.com",
  });
  const bob = testEnvironment.authenticatedContext("bob", {
    email: "bob@example.com",
  });

  const aliceDb = alice.firestore();
  const journal = doc(aliceDb, "users/alice/journalEntries/entry-1");
  await assertSucceeds(
    setDoc(journal, {
      userId: "alice",
      date: "2026-06-08",
      name: "Oatmeal",
      description: "Berries and yogurt",
      imagePath: null,
      createdAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
    }),
  );
  await assertFails(
    getDoc(doc(bob.firestore(), "users/alice/journalEntries/entry-1")),
  );

  const imageBytes = new Uint8Array([1, 2, 3]);
  const aliceImage = ref(alice.storage(), "users/alice/journalImages/entry.jpg");
  await assertSucceeds(
    uploadBytes(aliceImage, imageBytes, { contentType: "image/jpeg" }),
  );
  await assertFails(
    getBytes(
      ref(bob.storage(), "users/alice/journalImages/entry.jpg"),
    ),
  );
  await assertFails(
    uploadBytes(
      ref(bob.storage(), "users/alice/journalImages/other.jpg"),
      imageBytes,
      { contentType: "image/jpeg" },
    ),
  );
  await assertSucceeds(listAll(ref(alice.storage(), "users/alice")));
  await assertFails(listAll(ref(bob.storage(), "users/alice")));
  await assertSucceeds(deleteDoc(journal));
  await assertSucceeds(deleteObject(aliceImage));
});
