// Service worker de Firebase Cloud Messaging para Web Push (app web instalable).
// Reemplaza los valores con los de tu app web en Firebase (Configuración del proyecto → Tus apps).
// Debe estar en la raíz del sitio publicado (carpeta web/ de Flutter).
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.12.2/firebase-messaging-compat.js');

firebase.initializeApp({
  apiKey: 'TU_FIREBASE_WEB_API_KEY',
  appId: 'TU_FIREBASE_WEB_APP_ID',
  messagingSenderId: 'TU_SENDER_ID',
  projectId: 'TU_PROJECT_ID',
});

const messaging = firebase.messaging();

// Con la pestaña cerrada o en segundo plano el navegador muestra el aviso del servidor.
messaging.onBackgroundMessage((payload) => {
  const n = payload.notification || {};
  self.registration.showNotification(n.title || 'MediHora', {
    body: n.body || 'Tienes un nuevo aviso.',
    icon: '/icons/Icon-192.png',
    tag: (payload.data && payload.data.notification_id) || undefined,
    data: payload.data || {},
  });
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  event.waitUntil(clients.matchAll({ type: 'window' }).then((lista) => {
    for (const c of lista) {
      if ('focus' in c) return c.focus();
    }
    return clients.openWindow('/');
  }));
});
