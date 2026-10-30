// Emulator ports for tests (see firebase.test.json); separate from the dev server's ports.
export const ports = {
  auth: Number(process.env.TEST_AUTH_PORT ?? 9099),
  firestore: Number(process.env.TEST_FIRESTORE_PORT ?? 8080),
  functions: Number(process.env.TEST_FUNCTIONS_PORT ?? 5001),
};
