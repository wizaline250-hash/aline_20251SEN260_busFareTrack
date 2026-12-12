import Modal from './Modal.jsx';

export function PageHeader({ title, subtitle, action }) {
  return (
    <div className="mb-6 flex flex-wrap items-center justify-between gap-3">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">{title}</h1>
        {subtitle && <p className="mt-1 text-sm text-slate-500">{subtitle}</p>}
      </div>
      {action}
    </div>
  );
}

export function ErrorBanner({ message }) {
  if (!message) return null;
  return <div role="alert" className="mb-4 rounded-lg border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-800">{message}</div>;
}

export function Field({ label, error, children }) {
  return (
    <div>
      <label className="label">{label}</label>
      {children}
      {error && <p className="mt-1 text-xs text-red-600">{error}</p>}
    </div>
  );
}

const COLORS = {
  IN_SERVICE: 'bg-emerald-100 text-emerald-800', MAINTENANCE: 'bg-amber-100 text-amber-800', OUT_OF_SERVICE: 'bg-red-100 text-red-800',
  OPEN: 'bg-red-100 text-red-800', INVESTIGATING: 'bg-amber-100 text-amber-800', RESOLVED: 'bg-emerald-100 text-emerald-800',
  LOW: 'bg-slate-100 text-slate-700', MEDIUM: 'bg-amber-100 text-amber-800', HIGH: 'bg-red-100 text-red-800',
  ALLOWED: 'bg-emerald-100 text-emerald-800', DENIED: 'bg-red-100 text-red-800', ADMIN: 'bg-brand-100 text-brand-700', EMPLOYEE: 'bg-slate-100 text-slate-700',
};
export function Badge({ value }) {
  return <span className={`inline-flex rounded-full px-2.5 py-0.5 text-xs font-semibold ${COLORS[value] || 'bg-slate-100 text-slate-700'}`}>{String(value).replaceAll('_', ' ')}</span>;
}

export function ConfirmDialog({ title, message, confirmLabel = 'Delete', busy, onConfirm, onCancel }) {
  return (
    <Modal title={title} onClose={onCancel}
      footer={<><button className="btn-secondary" onClick={onCancel}>Cancel</button><button className="btn-danger" disabled={busy} onClick={onConfirm}>{busy ? 'Working...' : confirmLabel}</button></>}>
      <p className="text-sm text-slate-600">{message}</p>
    </Modal>
  );
}

export function Empty({ children }) {
  return <div className="px-4 py-10 text-center text-sm text-slate-500">{children}</div>;
}

export function Spinner() {
  return <div className="py-10 text-center text-sm text-slate-500">Loading...</div>;
}
