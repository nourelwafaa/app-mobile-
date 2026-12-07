const rateLimit = require("express-rate-limit");

// 20 messages LupIA par patient et par 10 minutes (protège le quota gratuit de Gemini)
exports.limiteLupia = rateLimit({
    windowMs: 10 * 60 * 1000,
    limit: 20,
    keyGenerator: (req) => String(req.user.id),
    standardHeaders: true,
    legacyHeaders: false,
    message: { message: "Vous envoyez beaucoup de messages. Réessayez dans quelques minutes." }
});