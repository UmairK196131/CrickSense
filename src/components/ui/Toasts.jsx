import { CircleCheck, Info, TriangleAlert, X } from 'lucide-react'
import { useApp } from '../../context/AppContext'

const ICON = { success: CircleCheck, info: Info, error: TriangleAlert }
const TONE = { success: 'text-accent', info: 'text-info', error: 'text-danger' }

export default function Toasts() {
  const { toasts, dismissToast } = useApp()
  return (
    <div className="pointer-events-none fixed inset-x-0 bottom-24 z-[70] flex flex-col items-center gap-2 px-4 lg:bottom-6 lg:items-end lg:pr-6" aria-live="polite">
      {toasts.map((t) => {
        const Icon = ICON[t.type] || Info
        return (
          <div key={t.id} className="card pointer-events-auto flex w-full max-w-sm items-start gap-3 px-4 py-3 animate-fade-up">
            <Icon size={18} className={`mt-0.5 shrink-0 ${TONE[t.type]}`} />
            <p className="flex-1 text-sm">{t.message}</p>
            <button onClick={() => dismissToast(t.id)} className="text-subtle hover:text-fg" aria-label="Dismiss">
              <X size={16} />
            </button>
          </div>
        )
      })}
    </div>
  )
}
