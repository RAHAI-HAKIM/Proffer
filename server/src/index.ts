import { getAuth } from "firebase-admin/auth";
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { onRequest } from "firebase-functions/v2/https";
import { createApp } from "./app.js";
import {
  FirebaseDevicePushSender,
  FirebasePushNotifier,
} from "./notifications/push_notifier.js";
import { FirestoreSyncRepository } from "./sync/firestore_sync_repository.js";

initializeApp();
const repository = new FirestoreSyncRepository(getFirestore());

export const api = onRequest(
  { cors: true },
  createApp({
    verifier: {
      verifyIdToken: async (token) => {
        const decoded = await getAuth().verifyIdToken(token);
        return { uid: decoded.uid };
      },
    },
    repository,
    notifier: new FirebasePushNotifier(
      repository,
      new FirebaseDevicePushSender(getMessaging()),
    ),
  }),
);
