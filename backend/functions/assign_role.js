
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

// Initialize Firebase Admin SDK
initializeApp({
  credential: applicationDefault(),
});

const auth = getAuth();

async function assignRole(uid, role) {
  const allowedRoles = ['Admin', 'OperationsStaff'];

  if (!allowedRoles.includes(role)) {
    throw new Error('Invalid role');
  }

  const user = await auth.getUser(uid);

  await auth.setCustomUserClaims(uid, {
    ...user.customClaims,
    role: 'authenticated',
    app_role: role,
  });

  console.log(`${role} role assigned successfully to ${uid}`);
}

// User details
const uid = 'FIREBASE_USER_UID';
const role = 'Admin';

assignRole(uid, role).catch((error) => {
  console.error('Role assignment failed:', error);
  process.exitCode = 1;
});
