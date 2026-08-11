/**
 * Cloud Function de ejemplo para enviar FCM cuando se crea una notificación.
 *
 * Despliegue (Node.js):
 *   cd functions && npm i && firebase deploy --only functions
 *
 * Este archivo es documentación/referencia; no forma parte del build Flutter.
 */

/*
const functions = require('firebase-functions');
const admin = require('firebase-admin');
admin.initializeApp();

exports.onNotificationCreated = functions.firestore
  .document('notifications/{id}')
  .onCreate(async (snap) => {
    const data = snap.data();
    const payload = {
      notification: { title: data.title, body: data.body },
      data: {
        type: data.type || 'general',
        propertyId: data.propertyId || '',
      },
    };

    if (data.userId) {
      const user = await admin.firestore().collection('users').doc(data.userId).get();
      const tokens = user.data()?.fcmTokens || [];
      if (tokens.length) await admin.messaging().sendEachForMulticast({ tokens, ...payload });
      return;
    }

    // Broadcast a topic (suscribir clientes a "all_users")
    await admin.messaging().send({ topic: 'all_users', ...payload });
  });
*/
