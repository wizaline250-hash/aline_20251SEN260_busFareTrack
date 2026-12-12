import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '../AuthContext.jsx';
import { ErrorBanner, Field } from '../components/ui.jsx';

export default function Signup() {
  const { signup } = useAuth();
  const navigate = useNavigate();
  const [form, setForm] = useState({ fullName: '', email: '', password: '', confirm: '' });
  const [error, setError] = useState('');
  const [fields, setFields] = useState({});
  const [busy, setBusy] = useState(false);
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });

  async function submit(e) {
    e.preventDefault();
    setError(''); setFields({});
    if (form.password !== form.confirm) { setFields({ confirm: 'Passwords do not match' }); return; }
    setBusy(true);
    try { await signup(form.fullName, form.email, form.password); navigate('/'); }
    catch (err) { setError(err.message); setFields(err.fields); }
    finally { setBusy(false); }
  }

  return (
    <div className="flex min-h-screen items-center justify-center bg-gradient-to-br from-brand-900 to-brand-600 p-4">
      <div className="card w-full max-w-md p-8">
        <h1 className="text-2xl font-bold text-slate-900">Create your account</h1>
        <p className="mb-6 mt-1 text-sm text-slate-500">New accounts get the Employee role.</p>
        <ErrorBanner message={error} />
        <form onSubmit={submit} className="space-y-4" noValidate>
          <Field label="Full name" error={fields.fullName}><input className="input" autoComplete="name" value={form.fullName} onChange={set('fullName')} required /></Field>
          <Field label="Email" error={fields.email}><input className="input" type="email" autoComplete="email" value={form.email} onChange={set('email')} required /></Field>
          <Field label="Password" error={fields.password}><input className="input" type="password" autoComplete="new-password" value={form.password} onChange={set('password')} required /></Field>
          <Field label="Confirm password" error={fields.confirm}><input className="input" type="password" autoComplete="new-password" value={form.confirm} onChange={set('confirm')} required /></Field>
          <p className="text-xs text-slate-500">At least 8 characters, with a letter and a number.</p>
          <button className="btn-primary w-full" disabled={busy}>{busy ? 'Creating...' : 'Sign up'}</button>
        </form>
        <p className="mt-6 text-center text-sm text-slate-500">Already registered? <Link className="font-semibold text-brand-600 hover:underline" to="/login">Sign in</Link></p>
      </div>
    </div>
  );
}
