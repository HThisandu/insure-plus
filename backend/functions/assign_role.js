
const { initializeApp, applicationDefault, getApps } =
  require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');

if (getApps().length === 0) {
  initializeApp({
    credential: applicationDefault(),
  });
}

const auth = getAuth();

async function assignRole(uid, role) {
  const allowedRoles = [
    'Policyholder',
    'OperationsStaff',
    'Admin',
  ];

  if (!uid || !allowedRoles.includes(role)) {
    throw new Error('Invalid UID or role.');
  }

  const user = await auth.getUser(uid);

  const existingClaims = user.customClaims || {};

  await auth.setCustomUserClaims(uid, {
    ...existingClaims,
    role: 'authenticated',
    app_role: role,
  });

  console.log(`Successfully assigned ${role} to ${uid}`);
}

const uid = process.argv[2];
const role = process.argv[3];

assignRole(uid, role).catch((error) => {
  console.error('Role assignment failed:', error.message);
  process.exitCode = 1;
});
