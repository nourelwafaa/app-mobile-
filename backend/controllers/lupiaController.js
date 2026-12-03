const db = require("../config/db");

const AI_URL = process.env.AI_SERVICE_URL || "http://127.0.0.1:8000";
const NB_MESSAGES_CONTEXTE = 10; // derniers messages envoyés à l'IA

// POST /api/patients/me/lupia/chat : { message } -> { message, reponse, sources }
exports.envoyerMessage = async (req, res) => {
    const texte = typeof req.body.message === "string" ? req.body.message.trim() : "";
    if (!texte) {
        return res.status(400).json({ message: "Le message est vide" });
    }
    if (texte.length > 2000) {
        return res.status(400).json({ message: "Le message est trop long (2000 caractères maximum)" });
    }

    const userId = req.user.id;

    try {
        // 1. Derniers messages de la conversation (du plus ancien au plus récent)
        const recents = await db.query(
            `SELECT emetteur, contenu FROM lupia_messages
             WHERE user_id = $1
             ORDER BY id DESC
             LIMIT $2`,
            [userId, NB_MESSAGES_CONTEXTE]
        );
        const history = recents.rows.reverse().map((m) => ({
            role: m.emetteur === "user" ? "user" : "assistant",
            content: m.contenu.slice(0, 4000)
        }));
        // La conversation envoyée à l'IA doit commencer par un message du patient
        while (history.length > 0 && history[0].role !== "user") {
            history.shift();
        }

        // 2. Appel au service IA (Python)
        let reponse;
        let sources = [];
        try {
            const r = await fetch(`${AI_URL}/chat`, {
                method: "POST",
                headers: {
                    "Content-Type": "application/json",
                    "X-Internal-Key": process.env.AI_INTERNAL_KEY || "",
                    "X-Patient-Token": (req.headers.authorization || "").replace("Bearer ", "")
                },
                body: JSON.stringify({ message: texte, history }),
                signal: AbortSignal.timeout(50000)
            });
            if (r.status === 429) {
                return res.status(429).json({
                    message: "LupIA est très sollicitée en ce moment. Réessayez dans une minute. En cas d'urgence, appelez le 14 ou le 115."
                });
            }
            if (!r.ok) throw new Error(`Service IA : HTTP ${r.status}`);
            const data = await r.json();
            reponse = data.reponse;
            sources = Array.isArray(data.sources) ? data.sources : [];
            if (!reponse) throw new Error("Réponse vide du service IA");
        } catch (erreurIA) {
            console.error("Erreur service IA :", erreurIA.message);
            return res.status(503).json({
                message: "LupIA est momentanément indisponible. Réessayez dans un instant. En cas d'urgence, appelez le 14 ou le 115."
            });
        }

        // 3. Sauvegarde de l'échange (seulement si l'IA a répondu)
        await db.query(
            `INSERT INTO lupia_messages (user_id, emetteur, contenu, sources)
             VALUES ($1, 'user', $2, NULL), ($1, 'lupia', $3, $4::jsonb)`,
            [userId, texte, reponse, sources.length ? JSON.stringify(sources) : null]
        );

        res.json({ message: "Réponse de LupIA", reponse, sources });
    } catch (error) {
        console.error("Erreur LupIA :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};

// GET /api/patients/me/lupia/historique : 50 derniers messages, du plus ancien au plus récent
exports.historique = async (req, res) => {
    try {
        const result = await db.query(
            `SELECT id, emetteur, contenu, sources,
                    to_char(created_at, 'YYYY-MM-DD"T"HH24:MI:SS') AS date
             FROM (SELECT * FROM lupia_messages
                   WHERE user_id = $1 ORDER BY id DESC LIMIT 50) dernier
             ORDER BY id`,
            [req.user.id]
        );
        res.json({
            message: "Historique LupIA",
            messages: result.rows.map((m) => ({
                id: m.id,
                de_moi: m.emetteur === "user",
                texte: m.contenu,
                sources: m.sources || [],
                date: m.date
            }))
        });
    } catch (error) {
        console.error("Erreur historique LupIA :", error.message);
        res.status(500).json({ message: "Erreur serveur" });
    }
};