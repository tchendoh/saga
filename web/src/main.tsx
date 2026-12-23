import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import App from './App.tsx'
import { EditPage } from './components/EditPage.tsx'

// La page /edit n'existe qu'en développement : son API vient du serveur Vite (scripts/editor.ts).
const editing = import.meta.env.DEV && location.pathname === '/edit'

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    {editing ? <div className="wrap"><EditPage /></div> : <App />}
  </StrictMode>,
)
