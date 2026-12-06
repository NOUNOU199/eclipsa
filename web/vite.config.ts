import { existsSync, readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { parseEnv } from 'node:util'
import react from '@vitejs/plugin-react'
import { defineConfig, loadEnv } from 'vite'

const webRoot = fileURLToPath(new URL('.', import.meta.url))
const accountFile = new URL('.env.account.local', import.meta.url)
const accountKeys = [
  'VITE_SUPABASE_URL',
  'VITE_SUPABASE_PUBLISHABLE_KEY',
  'VITE_ASTROGAZE_API_BASE_URL',
] as const

function isHostedUrl(value: string | undefined) {
  try {
    const { protocol, hostname } = new URL(value ?? '')
    return protocol === 'https:' &&
      hostname !== 'localhost' &&
      !hostname.endsWith('.localhost') &&
      !hostname.startsWith('127.') &&
      hostname !== '[::1]' &&
      hostname !== '0.0.0.0'
  } catch {
    return false
  }
}

function checkAccountSettings() {
  const account = existsSync(accountFile)
    ? parseEnv(readFileSync(accountFile, 'utf8'))
    : {}
  const env = loadEnv('account', webRoot)
  const missing = accountKeys.filter(key =>
    !(process.env[key] ?? account[key])?.trim() || !env[key]?.trim()
  )
  if (missing.length) {
    throw new Error(
      `Hosted preview is missing ${missing.join(', ')}. Set these in web/.env.account.local. Use npm run dev:local to run with local services.`,
    )
  }
  if (!isHostedUrl(env.VITE_SUPABASE_URL) || !isHostedUrl(env.VITE_ASTROGAZE_API_BASE_URL)) {
    throw new Error(
      'Hosted preview requires HTTPS URLs for Supabase Auth and the AstroGaze API. Update web/.env.account.local, or run npm run dev:local for local services.',
    )
  }
}

export default defineConfig(({ mode, command, isPreview }) => {
  if (mode === 'account' && command === 'serve' && !isPreview) {
    checkAccountSettings()
  }
  return {
    devtools: { apply: 'serve' },
    plugins: [react()],
    server: {
      host: '127.0.0.1',
      port: 5174,
      strictPort: true,
    },
    build: {
      chunkSizeWarningLimit: 1600,
    },
  }
})
