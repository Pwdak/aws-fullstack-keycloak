const API_BASE = 'http://localhost:3000'
const KC_URL = 'http://localhost:8081'
const KC_REALM = 'app'
const KC_CLIENT = 'frontend'

const keycloak = new Keycloak({ url: KC_URL, realm: KC_REALM, clientId: KC_CLIENT })

function setStatus(text) {
  document.getElementById('status').textContent = text
}

async function fetchItems() {
  const r = await fetch(`${API_BASE}/api/items`, {
    headers: { Authorization: `Bearer ${keycloak.token}` }
  })
  const j = await r.json()
  document.getElementById('items').textContent = JSON.stringify(j, null, 2)
}

async function addItem() {
  const name = document.getElementById('itemName').value
  const r = await fetch(`${API_BASE}/api/items`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${keycloak.token}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({ name })
  })
  if (r.ok) {
    await fetchItems()
  }
}

keycloak
  .init({ onLoad: 'check-sso', pkceMethod: 'S256' })
  .then(async (auth) => {
    if (auth) {
      setStatus('Connecté')
      await fetchItems()
    } else {
      setStatus('Non authentifié')
    }
  })

document.getElementById('login').addEventListener('click', () => keycloak.login())
document.getElementById('logout').addEventListener('click', () => keycloak.logout())
document.getElementById('addItem').addEventListener('click', addItem)
