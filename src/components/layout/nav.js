import { LayoutDashboard, Video, Target, History, ChartLine, User, Settings } from 'lucide-react'

export const NAV = [
  { to: '/dashboard', label: 'Dashboard', icon: LayoutDashboard },
  { to: '/live', label: 'Live Analysis', short: 'Live', icon: Video },
  { to: '/results', label: 'Delivery Results', short: 'Results', icon: Target },
  { to: '/history', label: 'Session History', short: 'History', icon: History },
  { to: '/reports', label: 'Performance Reports', short: 'Reports', icon: ChartLine },
  { to: '/profile', label: 'Bowler Profile', short: 'Profile', icon: User },
  { to: '/settings', label: 'Settings', icon: Settings },
]
