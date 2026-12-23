import type { Messaging } from "firebase-admin/messaging";
import type { SyncRepository } from "../sync/sync_repository.js";

const invalidTokenCodes = new Set([
  "messaging/invalid-registration-token",
  "messaging/registration-token-not-registered",
]);

export interface PushNotifier {
  notify(uid: string, sourceDeviceIds: Set<string>): Promise<void>;
}

export interface DevicePushSender {
  send(
    tokens: string[],
    message: {
      title: string;
      body: string;
      route: string;
    },
  ): Promise<string[]>;
}

export class FirebasePushNotifier implements PushNotifier {
  constructor(
    private readonly repository: SyncRepository,
    private readonly sender: DevicePushSender,
  ) {}

  async notify(uid: string, sourceDeviceIds: Set<string>): Promise<void> {
    const devices = await this.repository.getDeviceTokens(uid);
    const targets = devices.filter(
      (device) => !sourceDeviceIds.has(device.deviceId),
    );
    for (let index = 0; index < targets.length; index += 500) {
      const batch = targets.slice(index, index + 500);
      const invalidTokens = await this.sender.send(
        batch.map((device) => device.token),
        {
          title: "Proffer updated",
          body: "Your data has been synced on another device",
          route: "/overview",
        },
      );
      for (const token of invalidTokens) {
        try {
          await this.repository.removeDeviceToken(uid, token);
        } catch (error) {
          console.error("Could not remove an invalid FCM token", error);
        }
      }
    }
  }
}

export class FirebaseDevicePushSender implements DevicePushSender {
  constructor(private readonly messaging: Messaging) {}

  async send(
    tokens: string[],
    message: { title: string; body: string; route: string },
  ): Promise<string[]> {
    const result = await this.messaging.sendEachForMulticast({
      tokens,
      notification: { title: message.title, body: message.body },
      data: { route: message.route },
    });
    return result.responses.flatMap((response, index) => {
      const error = response.error;
      return error && invalidTokenCodes.has(error.code) ? [tokens[index]] : [];
    });
  }
}
