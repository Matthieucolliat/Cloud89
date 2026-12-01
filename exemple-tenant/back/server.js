// Back de démonstration des tenants Cloud89 — généré avec l'aide d'une IA (cf. docs/ia.md)
const http = require('node:http');
const fs = require('node:fs');
const os = require('node:os');
const { Pool } = require('pg');
const { S3Client, PutObjectCommand, GetObjectCommand } = require('@aws-sdk/client-s3');

// Toute la configuration vient des variables d'environnement fournies par la plateforme
const PORT = Number(process.env.PORT || 5001);
const INSTANCE = process.env.INSTANCE_NAME || os.hostname();
const TENANT = process.env.TENANT || 'inconnu';
const readSecret = (path) => (path ? fs.readFileSync(path, 'utf8').trim() : undefined);

// PostgreSQL : PGHOST, PGUSER, PGDATABASE sont lus automatiquement ; le mot de passe vient d'un fichier
const pool = new Pool({ password: readSecret(process.env.PGPASSWORD_FILE), max: 5, connectionTimeoutMillis: 3000 });
pool.on('error', (err) => console.error('[pg]', err.message));

// S3 : identifiants lus dans un fichier monté, point d'accès en HTTPS
function makeS3() {
  if (!process.env.S3_CREDENTIALS_FILE) return null;
  const creds = Object.fromEntries(
    readSecret(process.env.S3_CREDENTIALS_FILE).split('\n').map((line) => line.split('=')));
  return new S3Client({
    endpoint: process.env.S3_ENDPOINT,
    region: 'garage',
    forcePathStyle: true,
    credentials: { accessKeyId: creds.AWS_ACCESS_KEY_ID, secretAccessKey: creds.AWS_SECRET_ACCESS_KEY },
    requestChecksumCalculation: 'WHEN_REQUIRED',
    responseChecksumValidation: 'WHEN_REQUIRED',
  });
}
const s3 = makeS3();

let ready = false;
async function initDb() {
  for (;;) {
    try {
      await pool.query(`
        CREATE TABLE IF NOT EXISTS visits (id int PRIMARY KEY, total bigint NOT NULL);
        INSERT INTO visits VALUES (1, 0) ON CONFLICT (id) DO NOTHING;
        CREATE TABLE IF NOT EXISTS messages (
          id serial PRIMARY KEY, instance text NOT NULL, created_at timestamptz NOT NULL DEFAULT now());
      `);
      ready = true;
      console.log(`[${INSTANCE}] base prête`);
      return;
    } catch (err) {
      console.error(`[${INSTANCE}] base indisponible (${err.message}), nouvel essai dans 2 s`);
      await new Promise((r) => setTimeout(r, 2000));
    }
  }
}

function send(res, status, body) {
  res.writeHead(status, { 'Content-Type': 'text/plain; charset=utf-8', 'X-Instance': INSTANCE });
  res.end(body);
}

const server = http.createServer(async (req, res) => {
  const path = new URL(req.url, 'http://localhost').pathname;
  try {
    if (path === '/health') return ready ? send(res, 200, 'ok\n') : send(res, 503, 'base pas prête\n');
    if (!ready) return send(res, 503, 'base pas prête\n');

    // Compteur de visites partagé : incrémenté par PostgreSQL, donc commun à toutes les instances
    const { rows } = await pool.query('UPDATE visits SET total = total + 1 WHERE id = 1 RETURNING total');

    switch (path) {
      case '/':
        return send(res, 200, `Back de ${TENANT}, instance ${INSTANCE}\nPages : /instance /db /visits /s3 /crash /health\n`);
      case '/instance':
        return send(res, 200, `${INSTANCE}\n`);
      case '/visits':
        return send(res, 200, `Visites totales : ${rows[0].total}\n`);
      case '/db': {
        const ins = await pool.query('INSERT INTO messages (instance) VALUES ($1) RETURNING id', [INSTANCE]);
        const last = await pool.query('SELECT id, instance, created_at FROM messages ORDER BY id DESC LIMIT 5');
        return send(res, 200, `Écrit : message n°${ins.rows[0].id} par ${INSTANCE}\nRelu (5 derniers) :\n` +
          last.rows.map((m) => `  #${m.id}  ${m.instance}  ${m.created_at.toISOString()}`).join('\n') + '\n');
      }
      case '/s3': {
        if (!s3) return send(res, 501, 'S3 non configuré\n');
        const key = `visites/${INSTANCE}.txt`;
        await s3.send(new PutObjectCommand({ Bucket: process.env.S3_BUCKET, Key: key,
          Body: `écrit par ${INSTANCE} le ${new Date().toISOString()}` }));
        const obj = await s3.send(new GetObjectCommand({ Bucket: process.env.S3_BUCKET, Key: key }));
        return send(res, 200, `Écrit puis relu dans s3://${process.env.S3_BUCKET}/${key} :\n${await obj.Body.transformToString()}\n`);
      }
      case '/crash':
        send(res, 200, `Arrêt brutal de ${INSTANCE}\n`);
        return setTimeout(() => process.kill(process.pid, 'SIGKILL'), 100);
      default:
        return send(res, 404, 'introuvable\n');
    }
  } catch (err) {
    console.error(`[${INSTANCE}]`, err.message);
    return send(res, 500, `erreur : ${err.message}\n`);
  }
});

server.listen(PORT, () => console.log(`[${INSTANCE}] écoute sur ${PORT}`));
initDb();
