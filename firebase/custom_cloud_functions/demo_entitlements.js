const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { getFirestore, FieldValue } = require("firebase-admin/firestore");

const { getApps, initializeApp } = require("firebase-admin/app");

function premium(profile, now) {
  return (
    ["monthly", "yearly"].includes(profile?.subscriptionPlan) &&
    profile.subscriptionExpiresAt?.toMillis?.() > now.getTime()
  );
}

function expiresAt(now, plan) {
  const end = new Date(now);
  end.setUTCDate(1);
  end.setUTCMonth(end.getUTCMonth() + (plan === "monthly" ? 1 : 12));
  const last = new Date(
    Date.UTC(end.getUTCFullYear(), end.getUTCMonth() + 1, 0),
  );
  end.setUTCDate(Math.min(now.getUTCDate(), last.getUTCDate()));
  return end;
}

exports.demoEntitlements = onCall(
  { region: "us-central1" },
  async ({ auth, data }) => {
    if (!auth) throw new HttpsError("unauthenticated", "Sign in first.");
    if (!getApps().some((app) => app.name === "[DEFAULT]")) initializeApp();
    const db = getFirestore();
    const user = db.collection("users").doc(auth.uid);
    await db.runTransaction(async (tx) => {
      const profile = (await tx.get(user)).data();
      const now = new Date();
      const payload = data.payload || {};
      const fail = (message) => {
        throw new HttpsError("failed-precondition", message);
      };
      const lock = db.collection("demo_entitlement_locks").doc(auth.uid);
      if (["share", "demoShare"].includes(data.operation)) {
        const state = (await tx.get(lock)).data() || {};
        let recipient = payload.recipient;
        if (data.operation === "share") {
          if (typeof payload.edge !== "string" || payload.edge.includes("/"))
            fail("Invalid connection.");
          const edge = (
            await tx.get(db.collection("connections").doc(payload.edge))
          ).data();
          if (edge?.status !== "accepted" || !edge.members.includes(auth.uid))
            fail("Choose an accepted connection.");
          recipient = edge.members.find((id) => id !== auth.uid);
        } else if (
          !["demo:maya", "demo:jordan", "demo:avery", "demo:casey"].includes(
            recipient,
          )
        )
          fail("Invalid demo connection.");
        if (!premium(profile, now) && state.freeRecipient !== recipient) {
          if (state.freeRecipient)
            fail(
              "Free includes one recipient. Upgrade to Premium to share with more people.",
            );
          const history = await tx.get(
            db
              .collection("shared_items")
              .where("senderId", "==", auth.uid)
              .limit(1),
          );
          if (
            !history.empty &&
            history.docs[0].get("recipientId") !== recipient
          )
            fail(
              "Free includes one recipient. Upgrade to Premium to share with more people.",
            );
        }
        if (!state.freeRecipient)
          tx.set(lock, { freeRecipient: recipient }, { merge: true });
        if (data.operation === "share")
          tx.create(db.collection("shared_items").doc(), {
            senderId: auth.uid,
            recipientId: recipient,
            connectionId: payload.edge,
            kind: payload.kind,
            snapshot: payload.snapshot,
            added: false,
            createdAt: now,
          });
        return;
      }
      if (["template", "importTemplate"].includes(data.operation)) {
        await tx.get(lock);
        const templates = user.collection("checklistTemplates");
        let content = payload;
        let share;
        if (data.operation === "importTemplate") {
          if (typeof payload.id !== "string" || payload.id.includes("/"))
            fail("Invalid share.");
          share = db.collection("shared_items").doc(payload.id);
          const entry = (await tx.get(share)).data();
          if (entry?.recipientId !== auth.uid || entry.kind !== "template")
            fail("Invalid template share.");
          if (entry.added) return;
          content = entry.snapshot;
        }
        if (typeof content.name !== "string" || !Array.isArray(content.items))
          fail("Invalid template.");
        const target = share
          ? templates.doc("shared_" + share.id)
          : templates.doc();
        if (
          !premium(profile, now) &&
          (await tx.get(templates.limit(3))).size >= 3
        )
          fail(
            "Free includes three templates. Upgrade to Premium to create another.",
          );
        tx.create(target, {
          name: content.name,
          activity: content.activity || "Custom",
          starterName: content.starterName || "",
          items: content.items,
          createdTime: now,
          updatedTime: now,
          finished: false,
        });
        if (share) tx.update(share, { added: true, addedAt: now });
        tx.set(lock, { lastTemplateAt: now }, { merge: true });
        return;
      }
      if (data.operation === "preference") {
        if (!premium(profile, now) || typeof data.enabled !== "boolean")
          throw new HttpsError(
            "permission-denied",
            "AI Suggestions requires Premium.",
          );
        tx.update(user, { aiSuggestionsEnabled: data.enabled });
        return;
      }
      const plan = data.plan;
      if (
        data.operation !== "activate" ||
        !["free", "monthly", "yearly"].includes(plan)
      )
        throw new HttpsError("invalid-argument", "Choose a demo plan.");
      const free = plan === "free";
      tx.set(
        user,
        {
          subscriptionPlan: plan,
          subscriptionStartedAt: free ? FieldValue.delete() : now,
          subscriptionExpiresAt: free
            ? FieldValue.delete()
            : expiresAt(now, plan),
          aiSuggestionsEnabled:
            !free &&
            premium(profile, now) &&
            profile.aiSuggestionsEnabled === true,
        },
        { merge: true },
      );
    });
    return true;
  },
);
