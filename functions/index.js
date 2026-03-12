// functions/index.js
// Firebase Cloud Functions v2 — Node.js 20
// Deploy: firebase deploy --only functions

const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const { initializeApp }     = require("firebase-admin/app");
const { getFirestore }      = require("firebase-admin/firestore");
const { getMessaging }      = require("firebase-admin/messaging");

initializeApp();

exports.notificarAlertaPanico = onDocumentCreated(
  {
    document: "alertas_panico/{alertaId}",
    region:   "southamerica-east1",
  },
  async (event) => {
    const alerta   = event.data?.data();
    const alertaId = event.params.alertaId;

    if (!alerta) {
      console.error("Documento vazio:", alertaId);
      return;
    }

    const {
      nomeAssistida  = "Assistida",
      guarnicao      = "",
      latitude       = null,
      longitude      = null,
      precisaoMetros = null,
    } = alerta;

    console.log(`[PMP] Alerta de ${nomeAssistida} | Guarnição: ${guarnicao}`);

    // ── 1. Busca TODOS os policiais ativos com token FCM ─────────────────────
    const db = getFirestore();

    const usersSnap = await db
      .collection("users")
      .where("ativo", "==", true)
      .get();

    if (usersSnap.empty) {
      console.warn("Nenhum usuário ativo encontrado.");
      return;
    }

    const tokens = usersSnap.docs
      .map((d) => d.data().fcmToken)
      .filter(Boolean);

    if (tokens.length === 0) {
      console.warn(`${usersSnap.size} usuário(s) ativo(s) mas nenhum com fcmToken.`);
      return;
    }

    console.log(`Enviando push para ${tokens.length} dispositivo(s)...`);

    // ── 2. Corpo da notificação ──────────────────────────────────────────────
    let bodyText = `👤 ${nomeAssistida} acionou o botão de pânico!`;
    if (guarnicao) bodyText += `\n🚔 Guarnição: ${guarnicao}`;
    if (latitude && longitude) {
      bodyText += `\n📍 Lat: ${Number(latitude).toFixed(6)}, Lng: ${Number(longitude).toFixed(6)}`;
      if (precisaoMetros) bodyText += ` (±${Math.round(precisaoMetros)}m)`;
    } else {
      bodyText += "\n📍 Localização GPS não disponível";
    }

    const mapsUrl = latitude && longitude
      ? `https://maps.google.com/?q=${latitude},${longitude}`
      : null;

    // ── 3. Mensagem FCM ──────────────────────────────────────────────────────
    const message = {
      tokens,
      notification: {
        title: "🆘 ALERTA DE PÂNICO — PMP",
        body:  bodyText,
      },
      data: {
        alertaId,
        nomeAssistida,
        guarnicao,
        latitude:       latitude       != null ? String(latitude)       : "",
        longitude:      longitude      != null ? String(longitude)      : "",
        precisaoMetros: precisaoMetros != null ? String(precisaoMetros) : "",
        mapsUrl:        mapsUrl ?? "",
        tipo:           "alerta_panico",
      },
      android: {
        priority: "high",
        notification: {
          channelId:             "alerta_panico_channel",
          sound:                 "alarme",
          priority:              "max",
          visibility:            "public",
          color:                 "#D42B2B",
          defaultVibrateTimings: false,
          vibrateTimingsMillis:  [0, 500, 200, 500, 200, 500],
          icon:                  "@mipmap/ic_launcher",
        },
      },
      apns: {
        payload: {
          aps: {
            sound:                "alarme.caf",
            "interruption-level": "critical",
            badge: 1,
          },
        },
      },
    };

    // ── 4. Envia e remove tokens inválidos ───────────────────────────────────
    try {
      const response = await getMessaging().sendEachForMulticast(message);
      console.log(`Enviados: ${response.successCount} | Falhas: ${response.failureCount}`);

      const invalidTokens = [];
      response.responses.forEach((resp, idx) => {
        if (!resp.success) {
          const code = resp.error?.code;
          console.error(`Token[${idx}] erro: ${code}`);
          if (
            code === "messaging/invalid-registration-token" ||
            code === "messaging/registration-token-not-registered"
          ) {
            invalidTokens.push(tokens[idx]);
          }
        }
      });

      if (invalidTokens.length > 0) {
        const batch = db.batch();
        usersSnap.docs.forEach((doc) => {
          if (invalidTokens.includes(doc.data().fcmToken)) {
            batch.update(doc.ref, { fcmToken: null });
          }
        });
        await batch.commit();
        console.log(`${invalidTokens.length} token(s) inválido(s) removido(s).`);
      }
    } catch (err) {
      console.error("Erro ao enviar FCM:", err);
    }
  }
);