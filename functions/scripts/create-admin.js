/**
 * Trusted Admin Account Setup Script
 *
 * Usage (from d:\placementprep\functions):
 *   set GOOGLE_APPLICATION_CREDENTIALS=path\to\serviceAccountKey.json
 *   node scripts/create-admin.js --email admin@example.com --name "Platform Admin"
 *
 * Or pass --password to create a new Firebase Auth user if it doesn't exist yet:
 *   node scripts/create-admin.js --email admin@example.com --name "Platform Admin" --password "StrongPassword!123"
 */

const admin = require("firebase-admin");

function getArg(flag) {
  const idx = process.argv.indexOf(flag);
  if (idx !== -1 && idx + 1 < process.argv.length) {
    return process.argv[idx + 1];
  }
  return null;
}

async function main() {
  const email = getArg("--email");
  const name = getArg("--name") || "Platform Admin";
  const password = getArg("--password");

  if (!email) {
    console.error("Error: --email is required.");
    process.exit(1);
  }

  admin.initializeApp();
  const auth = admin.auth();
  const db = admin.firestore();

  let userRecord;
  try {
    userRecord = await auth.getUserByEmail(email);
    console.log(`Found existing Firebase Auth user: ${userRecord.uid}`);
  } catch (err) {
    if (err.code === "auth/user-not-found") {
      if (!password) {
        console.error(
          "User does not exist in Firebase Auth. Provide --password to create the account, or create it in Firebase Console first.",
        );
        process.exit(1);
      }
      userRecord = await auth.createUser({
        email,
        password,
        displayName: name,
      });
      console.log(`Created new Firebase Auth user: ${userRecord.uid}`);
    } else {
      throw err;
    }
  }

  await auth.setCustomUserClaims(userRecord.uid, {
    role: "admin",
    status: "active",
  });

  const now = admin.firestore.FieldValue.serverTimestamp();
  await db.collection("users").doc(userRecord.uid).set(
    {
      uid: userRecord.uid,
      name,
      email,
      role: "admin",
      status: "active",
      permissions: ["all"],
      onboardingCompleted: true,
      updatedAt: now,
      createdAt: now,
    },
    {merge: true},
  );

  console.log(`Successfully assigned Admin role to ${email} (${userRecord.uid}).`);
}

main().catch((err) => {
  console.error("Failed to assign admin role:", err);
  process.exit(1);
});
