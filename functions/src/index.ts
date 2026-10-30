import { setGlobalOptions } from "firebase-functions/v2";
import { onCall } from "firebase-functions/v2/https";
import { initializeApp } from "firebase-admin/app";

initializeApp();

// Every function runs in the EU, close to the household (PRD section 5).
setGlobalOptions({ region: "europe-west1", maxInstances: 5 });

/** Phase 0 health check so we can confirm the Functions emulator and the app can talk. */
export const ping = onCall(() => ({ ok: true, at: new Date().toISOString() }));
