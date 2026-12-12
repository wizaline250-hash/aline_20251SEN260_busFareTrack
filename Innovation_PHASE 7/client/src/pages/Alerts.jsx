import { useState } from 'react';
import { api, rwf, fmtDate } from '../api.js';
import { useFetch } from '../hooks/useFetch.js';
import { useToast } from '../components/Toast.jsx';
import Modal from '../components/Modal.jsx';
import { Badge, ConfirmDialog, Empty, ErrorBanner, Field, PageHeader, Spinner } from '../components/ui.jsx';

const today = () => new Date().toISOString().slice(0, 10);
const blank = { alertDate: today(), routeId: '', vehicleId: '', expected: '', actual: '', severity: 'MEDIUM', notes: '' };

export default function Alerts() {
  const toast = useToast();
  const [status, setStatus] = useState('');
  const { data, loading, error, reload } = useFetch(`/alerts${status ? `?status=${status}` : ''}`);
  const { data: lookups } = useFetch('/lookups');
  const [editing, setEditing] = useState(null);
  const [removing, setRemoving] = useState(null);

  async function confirmDelete() {
    try { await api.del(`/alerts/${removing.alert_id}`); toast('Alert deleted'); reload(); }
    catch (e) { toast(e.message, 'error'); }
    setRemoving(null);
  }

  return (
    <>
      <PageHeader title="Revenue alerts" subtitle="Shortfalls between expected and collected fares" action={<button className="btn-primary" onClick={() => setEditing('new')}>+ New alert</button>} />
      <div className="card">
        <div className="border-b border-slate-200 p-4">
          <select className="input max-w-[12rem]" value={status} onChange={(e) => setStatus(e.target.value)}>
            <option value="">All statuses</option>
            {['OPEN', 'INVESTIGATING', 'RESOLVED'].map((s) => <option key={s}>{s}</option>)}
          </select>
        </div>
        <ErrorBanner message={error} />
        {loading ? <Spinner /> : !data?.items.length ? <Empty>No alerts.</Empty> : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200">
              <thead className="bg-slate-50"><tr>{['Date', 'Route', 'Bus', 'Expected', 'Collected', 'Shortfall', 'Severity', 'Status', ''].map((h) => <th key={h} className="th">{h}</th>)}</tr></thead>
              <tbody className="divide-y divide-slate-100">
                {data.items.map((a) => (
                  <tr key={a.alert_id} className="hover:bg-slate-50">
                    <td className="td">{fmtDate(a.alert_date)}</td>
                    <td className="td font-semibold">{a.route_short_name}</td>
                    <td className="td">{a.plate_number}</td>
                    <td className="td">{rwf(a.expected_revenue_rwf)}</td>
                    <td className="td">{rwf(a.actual_revenue_rwf)}</td>
                    <td className="td font-semibold text-red-600">{rwf(a.shortfall_rwf)}</td>
                    <td className="td"><Badge value={a.severity} /></td>
                    <td className="td"><Badge value={a.alert_status} /></td>
                    <td className="td text-right">
                      <button className="mr-3 font-medium text-brand-600 hover:underline" onClick={() => setEditing(a)}>Update</button>
                      <button className="font-medium text-red-600 hover:underline" onClick={() => setRemoving(a)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
      {editing === 'new' && <NewAlert lookups={lookups} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast('Alert created'); reload(); }} />}
      {editing && editing !== 'new' && <UpdateAlert alert={editing} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast('Alert updated'); reload(); }} />}
      {removing && <ConfirmDialog title="Delete alert" message={`Delete the alert of ${fmtDate(removing.alert_date)} for route ${removing.route_short_name}?`} onConfirm={confirmDelete} onCancel={() => setRemoving(null)} />}
    </>
  );
}

function useSave(action, onSaved) {
  const [state, setState] = useState({ error: '', fields: {}, busy: false });
  async function run() {
    setState({ error: '', fields: {}, busy: true });
    try { await action(); onSaved(); }
    catch (e) { setState({ error: e.message, fields: e.fields || {}, busy: false }); }
  }
  return [state, run];
}

function NewAlert({ lookups, onClose, onSaved }) {
  const [form, setForm] = useState(blank);
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });
  const [{ error, fields, busy }, save] = useSave(() => api.post('/alerts', form), onSaved);
  return (
    <Modal title="New revenue alert" onClose={onClose}
      footer={<><button className="btn-secondary" onClick={onClose}>Cancel</button><button className="btn-primary" disabled={busy} onClick={save}>{busy ? 'Saving...' : 'Save'}</button></>}>
      <ErrorBanner message={error} />
      <div className="space-y-4">
        <div className="grid grid-cols-2 gap-4">
          <Field label="Date" error={fields.alertDate}><input className="input" type="date" value={form.alertDate} onChange={set('alertDate')} /></Field>
          <Field label="Severity" error={fields.severity}><select className="input" value={form.severity} onChange={set('severity')}>{['LOW', 'MEDIUM', 'HIGH'].map((s) => <option key={s}>{s}</option>)}</select></Field>
        </div>
        <div className="grid grid-cols-2 gap-4">
          <Field label="Route" error={fields.routeId}>
            <select className="input" value={form.routeId} onChange={set('routeId')}><option value="">Choose...</option>{(lookups?.routes || []).map((r) => <option key={r.route_id} value={r.route_id}>{r.route_short_name} - {r.route_long_name}</option>)}</select>
          </Field>
          <Field label="Bus" error={fields.vehicleId}>
            <select className="input" value={form.vehicleId} onChange={set('vehicleId')}><option value="">Choose...</option>{(lookups?.vehicles || []).map((v) => <option key={v.vehicle_id} value={v.vehicle_id}>{v.plate_number}</option>)}</select>
          </Field>
        </div>
        <div className="grid grid-cols-2 gap-4">
          <Field label="Expected (RWF)" error={fields.expected}><input className="input" type="number" min="0" value={form.expected} onChange={set('expected')} /></Field>
          <Field label="Collected (RWF)" error={fields.actual}><input className="input" type="number" min="0" value={form.actual} onChange={set('actual')} /></Field>
        </div>
        <Field label="Notes" error={fields.notes}><textarea className="input" rows={2} value={form.notes} onChange={set('notes')} /></Field>
      </div>
    </Modal>
  );
}

function UpdateAlert({ alert, onClose, onSaved }) {
  const [form, setForm] = useState({ status: alert.alert_status, severity: alert.severity, notes: alert.notes || '' });
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });
  const [{ error, fields, busy }, save] = useSave(() => api.put(`/alerts/${alert.alert_id}`, form), onSaved);
  return (
    <Modal title={`Update alert #${alert.alert_id}`} onClose={onClose}
      footer={<><button className="btn-secondary" onClick={onClose}>Cancel</button><button className="btn-primary" disabled={busy} onClick={save}>{busy ? 'Saving...' : 'Save'}</button></>}>
      <ErrorBanner message={error} />
      <p className="mb-4 text-sm text-slate-500">Route {alert.route_short_name}, bus {alert.plate_number}, shortfall {rwf(alert.shortfall_rwf)}</p>
      <div className="space-y-4">
        <div className="grid grid-cols-2 gap-4">
          <Field label="Status" error={fields.status}><select className="input" value={form.status} onChange={set('status')}>{['OPEN', 'INVESTIGATING', 'RESOLVED'].map((s) => <option key={s}>{s}</option>)}</select></Field>
          <Field label="Severity" error={fields.severity}><select className="input" value={form.severity} onChange={set('severity')}>{['LOW', 'MEDIUM', 'HIGH'].map((s) => <option key={s}>{s}</option>)}</select></Field>
        </div>
        <Field label="Notes" error={fields.notes}><textarea className="input" rows={3} value={form.notes} onChange={set('notes')} placeholder="What was found / done?" /></Field>
      </div>
    </Modal>
  );
}
