import { Navigate, Route, Routes, useLocation } from 'react-router-dom'
import { useApp } from './context/AppContext'
import AppLayout from './components/layout/AppLayout'
import Toasts from './components/ui/Toasts'
import Splash from './pages/Splash'
import Login from './pages/auth/Login'
import Signup from './pages/auth/Signup'
import ForgotPassword from './pages/auth/ForgotPassword'
import Dashboard from './pages/Dashboard'
import LiveAnalysis from './pages/LiveAnalysis'
import DeliveryResults from './pages/DeliveryResults'
import SessionHistory from './pages/SessionHistory'
import SessionDetail from './pages/SessionDetail'
import Reports from './pages/Reports'
import Profile from './pages/Profile'
import Settings from './pages/Settings'
import NotFound from './pages/NotFound'

function RequireAuth({ children }) {
  const { isAuthed } = useApp()
  const loc = useLocation()
  if (!isAuthed) return <Navigate to="/login" replace state={{ from: loc.pathname }} />
  return children
}
function GuestOnly({ children }) {
  const { isAuthed } = useApp()
  return isAuthed ? <Navigate to="/dashboard" replace /> : children
}

export default function App() {
  return (
    <>
      <Routes>
        <Route path="/" element={<Splash />} />
        <Route path="/login" element={<GuestOnly><Login /></GuestOnly>} />
        <Route path="/signup" element={<GuestOnly><Signup /></GuestOnly>} />
        <Route path="/forgot-password" element={<GuestOnly><ForgotPassword /></GuestOnly>} />
        <Route element={<RequireAuth><AppLayout /></RequireAuth>}>
          <Route path="/dashboard" element={<Dashboard />} />
          <Route path="/live" element={<LiveAnalysis />} />
          <Route path="/results" element={<DeliveryResults />} />
          <Route path="/results/:sessionId/:deliveryNo" element={<DeliveryResults />} />
          <Route path="/history" element={<SessionHistory />} />
          <Route path="/history/:sessionId" element={<SessionDetail />} />
          <Route path="/reports" element={<Reports />} />
          <Route path="/profile" element={<Profile />} />
          <Route path="/settings" element={<Settings />} />
          <Route path="*" element={<NotFound />} />
        </Route>
      </Routes>
      <Toasts />
    </>
  )
}
