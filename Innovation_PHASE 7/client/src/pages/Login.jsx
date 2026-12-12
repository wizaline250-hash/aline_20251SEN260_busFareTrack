import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../AuthContext.jsx';
import { ErrorBanner, Field } from '../components/ui.jsx';

export default function Login() {
  const { login } = useAuth();
  const navigate = useNavigate();
  const [form, setForm] = useState({ email: '', password: '' });
  const [error, setError] = useState('');
  const [fields, setFields] = useState({});
  const [busy, setBusy] = useState(false);
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });

  async function submit(e) {
    e.preventDefault();
    setBusy(true); setError(''); setFields({});
    try { await login(form.email, form.password); navigate('/'); }
    catch (err) { setError(err.message); setFields(err.fields); }
    finally { setBusy(false); }
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-gradient-to-br from-brand-900 to-brand-600 p-4">
      <div className="card w-full max-w-md p-8">
        <h1 className="text-2xl font-bold text-slate-900">Welcome back</h1>
        <p className="mb-6 mt-1 text-sm text-slate-500">Sign in to busFareTrack</p>
        <ErrorBanner message={error} />
        <form onSubmit={submit} className="space-y-4" noValidate>
          <Field label="Email" error={fields.email}><input className="input" type="email" autoComplete="email" value={form.email} onChange={set('email')} required /></Field>
          <Field label="Password" error={fields.password}><input className="input" type="password" autoComplete="current-password" value={form.password} onChange={set('password')} required /></Field>
          <button className="btn-primary w-full" disabled={busy}>{busy ? 'Signing in...' : 'Sign in'}</button>
        </form>
        <p className="mt-6 text-center text-sm text-slate-500">New here? <Link className="font-semibold text-brand-600 hover:underline" to="/signup">Create an account</Link></p>
      </div>
    </div>
  );
}
