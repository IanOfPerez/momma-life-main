import { getMessaging } from 'firebase-admin/messaging';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';
import { firestore } from '../admin';

/**
 * Sends a push notification when a staff member creates an appointment for
 * a patient. Reads the patient's FCM token from their `users/<uid>` doc.
 * Triggered on `patients/{patientId}/appointments/{appointmentId}`.
 */
export const notifyPatientOnAppointment =
  onDocumentCreated('patients/{patientId}/appointments/{appointmentId}', async (event) => {
    const appointment = event.data!.data();
    const tokenSnapshot = await firestore
      .collection('users')
      .doc(event.params.patientId)
      .get();

    const fcmToken = tokenSnapshot.data()?.fcmToken as string | undefined;
    if (!fcmToken) return;

    await getMessaging().send({
      token: fcmToken,
      notification: {
        title: 'New appointment',
        body: `Your appointment has been confirmed.`,
      },
      data: { appointmentId: event.params.appointmentId },
    });
  });