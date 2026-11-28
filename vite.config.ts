import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'
import { editorPlugin } from './scripts/editor.ts'

// https://vite.dev/config/
// editorPlugin : la page /edit et son API, en développement seulement.
export default defineConfig({
  plugins: [react(), editorPlugin()],
})
