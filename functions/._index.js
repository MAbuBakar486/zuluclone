'use strict';

const { setGlobalOptions } = require('firebase-functions/v2');
const { onDocumentCreated, onDocumentUpdated, onDocumentDeleted } = require('firebase-functions/v2/firestore');
const { onCall } = require('firebase-functions/v2/https');
const admin = require('firebase-admin');
const axios = require('axios');
const { GoogleAuth } = require('google-auth-library');
const { onSchedule } = require("firebase-functions/v2/scheduler");
const apn = require("apn");
const path = require("path");

// 🌍 Global settings
setGlobalOptions({
  region: 'us-central1',
  maxInstances: 2,
});

admin.initializeApp();
const voipDevProvider = new apn.Provider({
  cert: path.join(__dirname, "certs/voip-cert.pem"),
  key: path.join(__dirname, "certs/voip-key.pem"),
  production: false,
});

const voipProdProvider = new apn.Provider({
  cert: path.join(__dirname, "certs/voip-cert.pem"),
  key: path.join(__dirname, "certs/voip-key.pem"),
  production: true,
});




console.log("📞 VoIP APNs provider initialized");

const db = admin.firestore();

const PROJECT_ID = 'zullu-app';
const FCM_ENDPOINT = `https://fcm.googleapis.com/v1/projects/${PROJECT_ID}/messages:send`;

// -----------------------------------------------------------------------------
// 🔐 Access Token
// -----------------------------------------------------------------------------
async function getAccessToken() {
  const auth = new GoogleAuth({
    scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
  });
  const client = await auth.getClient();
  const tokenResponse = await client.getAccessToken();
  return tokenResponse.token;
}

// -----------------------------------------------------------------------------
// 🧹 REMOVE INVALID TOKENS (404 - NOT_FOUND)
// -----------------------------------------------------------------------------
async function removeInvalidToken(token) {
  try {
    const snap = await db
      .collection('users')
      .where('notificationTokens', 'array-contains', token)
      .get();

    snap.forEach((doc) => {
      const arr = doc.data().notificationTokens || [];
      const updated = arr.filter((t) => t !== token);
      doc.ref.update({ notificationTokens: updated });
    });

    console.log("🔥 Removed invalid FCM token:", token);
  } catch (err) {
    console.error("❌ Failed to remove invalid token:", err.message);
  }
}

// -----------------------------------------------------------------------------
// 📬 FCM SENDERS — FIXED + TOKEN CLEANUP
// -----------------------------------------------------------------------------
async function sendFCMv1(token, data = {}) {
  const accessToken = await getAccessToken();

  const payload = {
    message: {
      token,
      android: { priority: 'high' },
     apns: {
       headers: {
         'apns-priority': '5', // 🔑 silent push
       },
       payload: {
         aps: {
           'content-available': 1,
         },
       },
     },
      data, // ✅ DATA ONLY
    },
  };

  await axios.post(FCM_ENDPOINT, payload, {
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
  });
}


async function sendFCMv2(token, notification = null, data = {}) {
  const accessToken = await getAccessToken();
  const title = data.title || '';
  const body = data.body || '';

  const payload = {
    message: {
      token,
      android: {
        priority: 'high',
        notification: notification ? { title, body, sound: 'ringtone' } : undefined,
      },
      apns: {
        headers: { 'apns-priority': '10' },
        payload: {
          aps: {
            alert: { title, body },
            sound: 'ringtone.caf',
            badge: 1,
            contentAvailable: true,
            'mutable-content': 1,
          },
        },
      },
      ...(notification ? { notification: { title, body } } : {}),
      data,
    },
  };

  try {
    await axios.post(FCM_ENDPOINT, payload, {
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
    });
    console.log('📞 FCM v2 sent:', title);
  } catch (err) {
    console.error('💥 FCM v2 error:', err.response?.data || err.message);

    const e = err.response?.data?.error;
    if (e?.code === 404 || e?.status === 'NOT_FOUND') {
      await removeInvalidToken(token);
    }
  }
}

// -----------------------------------------------------------------------------
// 💬 NEW MESSAGE NOTIFICATION
// -----------------------------------------------------------------------------
exports.sendNewMessageNotification = onDocumentCreated(
  '/messages/{chatId}/{chat_id}/{timestamp}',
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const message = snap.data();
    if (message.isMuted) return;

    const { chatId, chat_id, timestamp } = event.params;

    const msgRef = db
      .collection('messages')
      .doc(chatId)
      .collection(chat_id)
      .doc(timestamp);

    try {
      const recipientSnap = await db.collection('users').doc(message.to).get();
      if (!recipientSnap.exists) return;

      const recipient = recipientSnap.data();
      const tokens = recipient.notificationTokens || [];
      if (!tokens.length) return;

      const map = recipient.notificationsMap || {};
      const bodyText =
        message.type === 0 ? map.ntm :
        message.type === 1 ? map.nim :
        message.type === 2 ? map.nvm :
        message.type === 3 ? map.ndm :
        message.type === 4 ? map.nlm :
        message.type === 5 ? map.ncm :
        message.type === 6 ? map.nam :
        map.ntm || 'New message';

      const peerId = message.peerId || message.from;
      const accessToken = await getAccessToken();
      let deliveredUpdated = false;

      for (const token of tokens) {
        const fcmPayload = {
          message: {
            token,



            apns: {
              headers: {
                'apns-priority': '10',
                'apns-push-type': 'alert',
                 'apns-topic': 'com.zullu.app', // Runner bundle id
              },
              payload: {
                aps: {
                  alert: {
                    title: message.from,
                    body: bodyText,
                  },
                  sound: 'whistle.caf',
                  badge: 1,
                  'mutable-content': 1,
                },
              },
            },

            data: {
              type: 'message',
              senderId: message.from,
              senderName: message.sname || '',
              peerid: peerId,
              body: bodyText,
            },
          },
        };

        try {
         const response = await axios.post(
           FCM_ENDPOINT,
           fcmPayload,
           {
             headers: {
               Authorization: `Bearer ${accessToken}`,
               'Content-Type': 'application/json',
             },
           }
         );
console.log(
  '📩 FCM PAYLOAD:',
  JSON.stringify(fcmPayload, null, 2)
);
         console.log(
           '✅ FCM SENT:',
           JSON.stringify(response.data)
         );

         deliveredUpdated = true;
        } catch (err) {
          console.error(
            '❌ FCM send error:',
            err.response?.data || err.message
          );
        }
      }

      if (deliveredUpdated) {
        await msgRef.update({ delivered: true });
        console.log(`✅ Message ${timestamp} marked delivered`);
      }
    } catch (err) {
      console.error('🔥 Message notification error:', err.message);
    }
  }
);

///clear stuck call
exports.cleanupStuckCalls = onSchedule(
  {
    schedule: "every 5 minutes",
    timeZone: "UTC",
    region: "us-central1",
  },
  async () => {
    const now = Date.now();
    const STALE_MS = 10 * 60 * 1000; // 10 minutes

    console.log("🧹 Running stuck call cleanup…");

    const usersSnap = await db
      .collection("users")
      .where("isOnCall", "==", true)
      .get();

    if (usersSnap.empty) {
      console.log("✅ No users stuck on call");
      return;
    }

    const batch = db.batch();

    for (const doc of usersSnap.docs) {
      const data = doc.data();
      const updatedAt = data.callUpdatedAt?.toMillis?.() ?? 0;

      // Still fresh → skip
      if (now - updatedAt < STALE_MS) continue;

      const callId = data.activeCallId;
      let activeCallExists = false;

      if (callId) {
        const callDoc = await db.collection("call").doc(callId).get();
        const status = callDoc.data()?.callStatus;

        if (status === "calling" || status === "pickedup") {
          activeCallExists = true;
        }
      }

      if (!activeCallExists) {
        console.log(`🧹 Clearing stuck call for user ${doc.id}`);

        batch.update(doc.ref, {
          isOnCall: false,
          activeCallId: null,
          callType: null,
        });
      }
    }

    await batch.commit();
    console.log("✅ Cleanup completed");
  }
);


// -----------------------------------------------------------------------------
// 👥 GROUP MESSAGE NOTIFICATION
// -----------------------------------------------------------------------------
exports.recieveGroupMsgNotification = onDocumentCreated(
  '/groups/{groupId}/groupChats/{chatId}',
  async (event) => {
    const message = event.data.data();
    if (!message) return;

    const senderId = message.sendby;
    const groupId = event.params.groupId;

    const groupSnap = await db.collection('groups').doc(groupId).get();
    if (!groupSnap.exists) return;

    const group = groupSnap.data();

    const members = [...new Set([...group.memberslist, ...group.adminlist])]
      .filter((id) => id && id !== senderId);

    const accessToken = await getAccessToken();

    for (const uid of members) {
      const userSnap = await db.collection('users').doc(uid).get();
      if (!userSnap.exists) continue;

      const user = userSnap.data();
      const tokens = user.notificationTokens || [];
      if (!tokens.length) continue;

      for (const token of tokens) {
        const fcmPayload = {
          message: {
            token,


            // 🔥 Android
            android: {
              priority: 'high',
            },

            // 🔥 iOS (silent)
            apns: {
              headers: {
                'apns-priority': '10',

              },
              payload: {
                aps: {

                  'content-available': 1,

                },
              },
            },

            // ✅ DATA ONLY (Flutter builds UI)
            data: {
              type: 'group_message',
              groupId: groupId,
              groupName: group.name || '',
              senderId: senderId,                // ✅ PHONE / UID
              msgType: String(message.type),
              click_action: 'FLUTTER_NOTIFICATION_CLICK',
            },
          },
        };

        try {
          await axios.post(FCM_ENDPOINT, fcmPayload, {
            headers: {
              Authorization: `Bearer ${accessToken}`,
              'Content-Type': 'application/json',
            },
          });
        } catch (err) {
          console.error(
            '❌ Group message FCM error:',
            err.response?.data || err.message
          );
        }
      }
    }

    console.log('✅ Group message notifications sent');
  }
);





// -----------------------------------------------------------------------------
// 📞 INCOMING CALL
// -----------------------------------------------------------------------------


// -----------------------------------------------------------------------------
// 📞 INCOMING CALL (PushKit for iOS + FCM for Android)
// NEW FUNCTION — does NOT affect old builds
// -----------------------------------------------------------------------------
// 🔥 MAIN FUNCTION
module.exports.newIncomingCallVoip = onDocumentCreated(
  "/users/{userId}/callhistory/{callId}",
  async (event) => {
    const message = event.data?.data();
    if (!message) return;

    if (message.TYPE === "OUTGOING") return;

    const receiverId = message.receiver_id || message.TARGET;
    if (!receiverId) return;

    const userSnap = await db.collection("users").doc(receiverId).get();
    if (!userSnap.exists) return;

    const user = userSnap.data();
    const voipTokens = user.voipTokens || [];

    if (!voipTokens.length) {
      console.log("📞 No VoIP tokens for user:", receiverId);
      return;
    }

    const callerPhone =
      message.caller_id ||
      message.CALLERID ||
      message.callerId ||
      event.params.userId ||
      "";

    const channelId =
      message.channel_id ||
      message.channelId ||
      event.params.callId ||
      message.timeepoch?.toString() ||
      message.TIME?.toString() ||
      "";

    if (!channelId) {
      console.error("❌ Missing channelId:", event.params.callId);
      return;
    }

    const notification = new apn.Notification();
    notification.topic = "com.zullu.app.voip";
    notification.pushType = "voip";
    notification.priority = 10;
    notification.expiry = Math.floor(Date.now() / 1000) + 35;

    notification.payload = {
      callerId: callerPhone,
      channelId: channelId,
     isVideo: message.isvideocall ? "true" : "false",
    };

    try {

      console.log("🚀 Sending VoIP via PROD APNs...");
      console.log("📱 Tokens:", voipTokens);

      const result = await voipProdProvider.send(notification, voipTokens);

      console.log(
        `📞 PROD Result → sent=${result.sent.length}, failed=${result.failed.length}`
      );

      // 🔴 LOG failure reason
      result.failed.forEach(f => {
        console.log("❌ VoIP failure:", f.response?.reason || f.error);
      });

      // 🔁 fallback ONLY for failed tokens
      if (result.failed.length > 0) {

        const failedTokens = result.failed.map(f => f.device);

        console.log(`🔁 Sending DEV fallback to ${failedTokens.length} tokens`);

        await new Promise(r => setTimeout(r, 1000));

        await sendVoipFallback(notification, failedTokens);
      }

      if (result.sent.length > 0) {
        console.log(
          `✅ VoIP push sent → receiver=${receiverId}, channelId=${channelId}`
        );
      }

    } catch (err) {

      console.error("❌ PROD VoIP error:", err);

      await new Promise(r => setTimeout(r, 1000));

      // 🔁 fallback if PROD crashed
      await sendVoipFallback(notification, voipTokens);
    }
  }
);

// 🔁 DEV FALLBACK
async function sendVoipFallback(notification, tokens) {

  try {

    console.log("🔁 Sending VoIP via DEV APNs fallback...");

    const result = await voipDevProvider.send(notification, tokens);

    console.log(
      `📞 DEV Result → sent=${result.sent.length}, failed=${result.failed.length}`
    );

    if (result.sent.length > 0) {
      console.log("✅ DEV fallback delivered VoIP push");
    } else {
      console.log("❌ DEV fallback also failed");
    }

  } catch (err) {
    console.error("❌ DEV VoIP error:", err);
  }
}





module.exports.newIncomingCall = onDocumentCreated(
  "/users/{userId}/callhistory/{callId}",
  async (event) => {
    const message = event.data.data();
    if (!message) return;

    // 🚫 Ignore outgoing entries
    if (message.TYPE === "OUTGOING") return;

    // ✅ Receiver
    const receiverId = message.receiver_id || message.TARGET;
    if (!receiverId) return;

    const userSnap = await db.collection("users").doc(receiverId).get();
    if (!userSnap.exists) return;

    const user = userSnap.data();
    if (user.platform?.toLowerCase() === "ios") return;


    const tokens = user.notificationTokens || [];
    if (!tokens.length) return;

    // 🔑 IMPORTANT: resolve caller PHONE (not name)
    const callerPhone =
      message.caller_id ||
      message.CALLERID ||
      message.callerId ||
      message.userId ||
      event.params.userId || ''; // fallback (very important)
 const channelId =
      message.channel_id ||
      message.channelId ||
      event.params.callId ||
      message.timeepoch?.toString() ||
      message.TIME?.toString() ||
      "";

      let photoUrl = "";

      try {
        const callerSnap = await db.collection("users").doc(callerPhone).get();

        if (callerSnap.exists) {
          const callerData = callerSnap.data() || {};
          photoUrl = callerData.photoUrl || "";
        }
      } catch (e) {
        console.error("❌ Caller profile lookup failed:", e);
      }
    const accessToken = await getAccessToken();

    for (const token of tokens) {
      const fcmPayload = {
        message: {
          token,

          // 🔥 Android
          android: {
            priority: "high",
          },

          // 🔥 iOS (VoIP-like silent push)
          apns: {
            headers: {
              "apns-priority": "10",
            },
            payload: {
              aps: {
                "content-available": 1,
              },
            },
          },

          // ✅ DATA ONLY — Flutter builds UI
          data: {
            type: "incoming_call",
            callerId: callerPhone,          // ✅ PHONE NUMBER
            receiverId: receiverId,
            channelId: channelId,
             photoUrl: photoUrl,
           isVideo: message.isvideocall ? "true" : "false",
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
        },
      };

      try {
        await axios.post(FCM_ENDPOINT, fcmPayload, {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            "Content-Type": "application/json",
          },
        });
      } catch (err) {
        console.error(
          "❌ Incoming call FCM error:",
          err.response?.data || err.message
        );
      }
    }
  }
);




// ---------------------------------------------------
// 2️⃣ INVITE PARTICIPANTS DURING ONGOING CALL
// ---------------------------------------------------
module.exports.callParticipantInvite = onDocumentCreated(
  "/call/{channelId}/invites/{userId}",
  async (event) => {
    const { channelId, userId } = event.params;

    const callDoc = await db.collection("call").doc(channelId).get();
    if (!callDoc.exists) return;

    const callData = callDoc.data();
    const {
      isvideocall,
      isGroup,
      status,
      participants = [],
      callerId,
      caller_id,
      CALLERID,
      createdBy,
    } = callData;

    // 🚫 Only group calls
    if (!isGroup) return;

    // 🚫 Only while ringing
    if (status !== "ringing") return;

    // 🚫 Skip if already in call
    if (participants.includes(userId)) return;

    // 🔑 Resolve caller PHONE / ID (never name)
    const resolvedCallerId =
      callerId ||
      caller_id ||
      CALLERID ||
      createdBy ||
      "";

    // Fetch invited user's tokens
    const userSnap = await db.collection("users").doc(userId).get();
    if (!userSnap.exists) return;

    const user = userSnap.data();
    const tokens = user.notificationTokens || [];
    if (!tokens.length) return;

    const accessToken = await getAccessToken();

    for (const token of tokens) {
      const fcmPayload = {
        message: {
          token,

          // 🔥 Android
          android: {
            priority: "high",
          },

          // 🔥 iOS (silent → Flutter handles UI)
          apns: {
            headers: {
              "apns-priority": "10",
            },
            payload: {
              aps: {
                "content-available": 1,
              },
            },
          },

          // ✅ DATA ONLY
          data: {
            type: "participant_invite",
            channelId: channelId,
            invitedUserId: userId,
            callerId: resolvedCallerId,      // ✅ PHONE / UID
            isVideo: isvideocall ? "true" : "false",
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
        },
      };

      try {
        await axios.post(FCM_ENDPOINT, fcmPayload, {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            "Content-Type": "application/json",
          },
        });
      } catch (err) {
        console.error(
          "❌ Participant invite FCM error:",
          err.response?.data || err.message
        );
      }
    }

    console.log("✅ Group invite notification sent");
  }
);



// -----------------------------------------------------------------------------
// ☎️ CALL ENDED (FIRST TIME)
// -----------------------------------------------------------------------------
exports.callRejectedFirstTime = onDocumentCreated(
  '/users/{userId}/recent/callended',
  async (event) => {
    const msg = event.data.data();
    if (!msg) return;

const userId = event.params.userId;
const userSnap = await db.collection('users').doc(userId).get();
    if (!userSnap.exists) return;

    const user = userSnap.data();
    const tokens = user.notificationTokens || [];
    if (!tokens.length) return;

    const title = 'Call Ended';
    const body = msg.CALLERNAME || user.nickname || 'Call ended';

    const accessToken = await getAccessToken();

    for (const token of tokens) {
      const fcmPayload = {
        message: {
          token,

          // 🔔 ANDROID (high priority)
          android: {
            priority: 'high',
          },

          // 🍎 iOS (silent push → Flutter builds notification)
          apns: {
            headers: {
              'apns-priority': '5',
            },
            payload: {
              aps: {
                'content-available': 1,
              },
            },
          },

          // ✅ SAFE DATA PAYLOAD
          data: {
            type: 'call_ended',
            callerId: msg.CALLERID || msg.caller_id || msg.id || '',
            callerName: msg.CALLERNAME || '',
            click_action: 'FLUTTER_NOTIFICATION_CLICK',
          }
,
        },
      };

      try {
        await axios.post(FCM_ENDPOINT, fcmPayload, {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
        });

        console.log('✅ Call ended notification sent');
      } catch (err) {
        console.error(
          '❌ Call ended FCM error:',
          err.response?.data || err.message
        );
      }
    }
  }
);

// -----------------------------------------------------------------------------
// 🧹 ORPHAN CALL ROOM CLEANUP (WHATSAPP STYLE)
// -----------------------------------------------------------------------------


// -----------------------------------------------------------------------------
// 🧹 ORPHAN CALL ROOM CLEANUP (ONCE PER DAY – WHATSAPP STYLE)
// -----------------------------------------------------------------------------



// -----------------------------------------------------------------------------
// ☎️ MISSED CALL (NOT FIRST TIME)
// -----------------------------------------------------------------------------
exports.callRejectedNotFirstTime = onDocumentUpdated(
  '/users/{userId}/recent/callended',
  async (event) => {
    const msg = event.data.after.data();
    if (!msg) return;

  const userId = event.params.userId;
  const userSnap = await db.collection('users').doc(userId).get();
    if (!userSnap.exists) return;

    const user = userSnap.data();
    const tokens = user.notificationTokens || [];
    if (!tokens.length) return;

    const body = msg.CALLERNAME || user.nickname || 'Missed call';

    const accessToken = await getAccessToken();

    for (const token of tokens) {
      const fcmPayload = {
        message: {
          token,

          // 🔔 ANDROID
          android: {
            priority: 'high',
          },

          // 🍎 iOS (silent push)
          apns: {
            headers: {
              'apns-priority': '5',
            },
            payload: {
              aps: {
                'content-available': 1,
              },
            },
          },

          // ✅ DATA ONLY (Flutter decides UI)
          data: {
            type: 'missed_call',
            callerId: msg.CALLERID || msg.caller_id || msg.id || '',
            callerName: msg.CALLERNAME || '',
            click_action: 'FLUTTER_NOTIFICATION_CLICK',
          },
        },
      };

      try {
        await axios.post(FCM_ENDPOINT, fcmPayload, {
          headers: {
            Authorization: `Bearer ${accessToken}`,
            'Content-Type': 'application/json',
          },
        });

        console.log('✅ Missed call notification sent');
      } catch (err) {
        console.error(
          '❌ Missed call FCM error:',
          err.response?.data || err.message
        );
      }
    }
  }
);


// -----------------------------------------------------------------------------
// 🧹 DELETE MESSAGE/GROUP/BROADCAST SUBCOLLECTIONS
// -----------------------------------------------------------------------------
exports.deleteMessageChatDocs = onDocumentDeleted(
  '/messages/{messageId}',
  async (event) => {
    const { messageId } = event.params;
    const col = await db.collection(`messages/${messageId}/${messageId}`).get();

    await Promise.all(col.docs.map((d) => d.ref.delete()));
    console.log('🗑️ Deleted message subcollection');
  }
);

['groups', 'broadcasts', 'status'].forEach((c) => {
  exports[`delete${c.charAt(0).toUpperCase() + c.slice(1)}ChatDocs`] =
    onDocumentDeleted(`/${c}/{id}`, async (event) => {
      const { id } = event.params;
      const sub = c === 'groups' ? 'groupChats' : `${c}Chats`;

      const col = await db.collection(`${c}/${id}/${sub}`).get();
      await Promise.all(col.docs.map((d) => d.ref.delete()));

      console.log("🗑️ Deleted ${c} subcollection");
    });
});

console.log('🔥 ZuluApp Cloud Functions v2 ready (WebRTC, FCM, optimized)');
