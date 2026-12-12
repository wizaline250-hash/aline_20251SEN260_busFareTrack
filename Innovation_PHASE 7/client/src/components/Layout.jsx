import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import { useState } from 'react';
import { useAuth } from '../AuthContext.jsx';
import { Badge } from './ui.jsx';

const link = ({ isActive }) =>
  `flex items-center gap-3 rounded-lg px-3 py-2 text-sm font-medium transition ${isActive ? 'bg-brand-600 text-white' : 'text-slate-300 hover:bg-white/10 hover:text-white'}`;

export default function Layout() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const [open, setOpen] = useState(false);
  const isAdmin = user.role === 'ADMIN';

  const nav = (
    <nav className="mt-6 flex flex-col gap-1" onClick={() => setOpen(false)}>
      <NavLink to="/" end className={link}>Dashboard</NavLink>
      <NavLink to="/vehicles" className={link}>Vehicles</NavLink>
      <NavLink to="/alerts" className={link}>Revenue alerts</NavLink>
      {isAdmin && <NavLink to="/fares" className={link}>Fare tiers</NavLink>}
      {isAdmin && <NavLink to="/audit" className={link}>Audit log</NavLink>}
    </nav>
  );

  return (
    <div className="min-h-screen lg:flex">
      <aside className="hidden w-64 shrink-0 bg-brand-900 p-5 lg:block">
        <div className="text-xl font-bold text-white">busFareTrack</div>
        <div className="text-xs text-blue-200">Kigali fare and revenue monitor</div>
        {nav}
      </aside>

      <div className="flex min-w-0 flex-1 flex-col">
        <header className="flex items-center justify-between border-b border-slate-200 bg-white px-4 py-3 sm:px-6">
          <button className="rounded p-2 text-slate-600 hover:bg-slate-100 lg:hidden" onClick={() => setOpen(!open)} aria-label="Menu">☰</button>
          <div className="hidden text-sm text-slate-500 lg:block">Signed in</div>
          <div className="flex items-center gap-3">
            <div className="text-right">
              <div className="text-sm font-semibold text-slate-800">{user.fullName}</div>
              <div className="text-xs text-slate-500">{user.email}</div>
            </div>
            <Badge value={user.role} />
            <button className="btn-secondary" onClick={async () => { await logout(); navigate('/login'); }}>Sign out</button>
          </div>
        </header>
        {open && <div className="bg-brand-900 p-4 lg:hidden">{nav}</div>}
        <main className="flex-1 p-4 sm:p-6"><Outlet /></main>
      </div>
    </div>
  );
}
