require('dotenv').config()
const express = require('express')
const cors = require('cors')
const session = require('express-session')
const Keycloak = require('keycloak-connect')
const { Pool } = require('pg')

const app = express()
app.use(express.json())
app.use(cors({ origin: '*', credentials: false }))

const memoryStore = new session.MemoryStore()
app.use(
  session({
    secret: process.env.SESSION_SECRET || 'change_me',
    resave: false,
    saveUninitialized: true,
    store: memoryStore
  })
)

const keycloak = new Keycloak(
  { store: memoryStore },
  {
    realm: process.env.KEYCLOAK_REALM || 'app',
    'auth-server-url': process.env.KEYCLOAK_URL || 'http://localhost:8081',
    resource: process.env.KEYCLOAK_CLIENT_ID || 'backend',
    'ssl-required': 'none',
    'bearer-only': true,
    'confidential-port': 0
  }
)
app.use(keycloak.middleware())

const pool = new Pool({
  connectionString:
    process.env.DATABASE_URL ||
    'postgresql://postgres:postgres@localhost:5432/appdb'
})

async function ensureSchema() {
  try {
    await pool.query(
      'CREATE TABLE IF NOT EXISTS items (id SERIAL PRIMARY KEY, name TEXT NOT NULL)'
    )
  } catch (e) {}
}

app.get('/api/health', (_, res) => {
  res.json({ status: 'ok' })
})

app.get('/api/items', keycloak.protect(), async (_, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name FROM items ORDER BY id ASC'
    )
    res.json(result.rows)
  } catch (e) {
    res.status(500).json({ error: 'db_error' })
  }
})

app.post('/api/items', keycloak.protect(), async (req, res) => {
  const { name } = req.body || {}
  if (!name || typeof name !== 'string') {
    res.status(400).json({ error: 'invalid_name' })
    return
  }
  try {
    const result = await pool.query(
      'INSERT INTO items(name) VALUES($1) RETURNING id, name',
      [name]
    )
    res.status(201).json(result.rows[0])
  } catch (e) {
    res.status(500).json({ error: 'db_error' })
  }
})

const port = parseInt(process.env.PORT || '3000', 10)
ensureSchema().finally(() => {
  app.listen(port, () => {})
})
