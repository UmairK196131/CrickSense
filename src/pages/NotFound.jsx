import { Link } from 'react-router-dom'
import { Target } from 'lucide-react'
import { EmptyState } from '../components/ui'

export default function NotFound() {
  return (
    <div className="card">
      <EmptyState icon={Target} title="Wide! Page not found" text="That page doesn’t exist. Let’s get you back on line and length." action={<Link to="/dashboard" className="btn-primary">Back to dashboard</Link>} />
    </div>
  )
}
