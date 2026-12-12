import { useState } from 'react';
import { api, rwf } from '../api.js';
import { useFetch } from '../hooks/useFetch.js';
import { useToast } from '../components/Toast.jsx';
import Modal from '../components/Modal.jsx';
import { ConfirmDialog, Empty, ErrorBanner, Field, PageHeader, Spinner } from '../components/ui.jsx';

const PAYMENT = { 0: 'Pay on board', 1: 'Pay before boarding' };

export default function FareTiers() {
  const toast = useToast();
  const { data, loading, error, reload } = useFetch('/fares');
  const { data: lookups } = useFetch('/lookups');
  const [editing, setEditing] = useState(null);
  const [removing, setRemoving] = useState(null);

  async function confirmDelete() {
    try { await api.del(`/fares/${removing.fare_id}`); toast('Fare tier deleted'); reload(); }
    catch (e) { toast(e.message, 'error'); }
    setRemoving(null);
  }

  return (
    <>
      <PageHeader title="Fare tiers" subtitle="Official prices. Updates go through the audited tariff procedure." action={<button className="btn-primary" onClick={() => setEditing('new')}>+ Add fare tier</button>} />
      <div className="card">
        <ErrorBanner message={error} />
        {loading ? <Spinner /> : !data?.items.length ? <Empty>No fare tiers.</Empty> : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200">
              <thead className="bg-slate-50"><tr>{['Fare', 'Operator', 'Price', 'Payment', 'Transfers', 'Routes', ''].map((h) => <th key={h} className="th">{h}</th>)}</tr></thead>
              <tbody className="divide-y divide-slate-100">
                {data.items.map((f) => (
                  <tr key={f.fare_id} className="hover:bg-slate-50">
                    <td className="td">{f.fare_id}</td>
                    <td className="td">{f.agency_name}</td>
                    <td className="td font-semibold">{rwf(f.price)}</td>
                    <td className="td">{PAYMENT[f.payment_method]}</td>
                    <td className="td">{f.transfers}</td>
                    <td className="td">{f.routes_using}</td>
                    <td className="td text-right">
                      <button className="mr-3 font-medium text-brand-600 hover:underline" onClick={() => setEditing(f)}>Edit</button>
                      <button className="font-medium text-red-600 hover:underline" onClick={() => setRemoving(f)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
      {editing && <FareForm fare={editing === 'new' ? null : editing} agencies={lookups?.agencies || []} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); toast('Fare tier saved'); reload(); }} />}
      {removing && <ConfirmDialog title="Delete fare tier" message={`Delete fare ${removing.fare_id} (${rwf(removing.price)})? It is refused if fares were already charged with it.`} onConfirm={confirmDelete} onCancel={() => setRemoving(null)} />}
    </>
  );
}

function FareForm({ fare, agencies, onClose, onSaved }) {
  const [form, setForm] = useState(fare ? { agencyId: fare.agency_id, price: fare.price, paymentMethod: fare.payment_method, transfers: fare.transfers } : { agencyId: '', price: '', paymentMethod: 0, transfers: 0 });
  const [error, setError] = useState('');
  const [fields, setFields] = useState({});
  const [busy, setBusy] = useState(false);
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });

  async function save() {
    setBusy(true); setError(''); setFields({});
    try { fare ? await api.put(`/fares/${fare.fare_id}`, form) : await api.post('/fares', form); onSaved(); }
    catch (e) { setError(e.message); setFields(e.fields); } finally { setBusy(false); }
  }

  return (
    <Modal title={fare ? `Edit fare ${fare.fare_id}` : 'Add fare tier'} onClose={onClose}
      footer={<><button className="btn-secondary" onClick={onClose}>Cancel</button><button className="btn-primary" disabled={busy} onClick={save}>{busy ? 'Saving...' : 'Save'}</button></>}>
      <ErrorBanner message={error} />
      <div className="space-y-4">
        <Field label="Operator" error={fields.agencyId}>
          <select className="input" value={form.agencyId} onChange={set('agencyId')}><option value="">Choose...</option>{agencies.map((a) => <option key={a.agency_id} value={a.agency_id}>{a.agency_name}</option>)}</select>
        </Field>
        <Field label="Price (RWF)" error={fields.price}><input className="input" type="number" min="1" step="1" value={form.price} onChange={set('price')} /></Field>
        <div className="grid grid-cols-2 gap-4">
          <Field label="Payment" error={fields.paymentMethod}><select className="input" value={form.paymentMethod} onChange={set('paymentMethod')}><option value={0}>Pay on board</option><option value={1}>Pay before boarding</option></select></Field>
          <Field label="Transfers" error={fields.transfers}><select className="input" value={form.transfers} onChange={set('transfers')}>{[0, 1, 2].map((n) => <option key={n} value={n}>{n}</option>)}</select></Field>
        </div>
      </div>
    </Modal>
  );
}
