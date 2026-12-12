import { useCallback, useEffect, useState } from 'react';
import { api } from '../api.js';
import { useFetch } from '../hooks/useFetch.js';
import { useToast } from '../components/Toast.jsx';
import Modal from '../components/Modal.jsx';
import { Badge, ConfirmDialog, Empty, ErrorBanner, Field, PageHeader, Spinner } from '../components/ui.jsx';

const STATUSES = ['IN_SERVICE', 'MAINTENANCE', 'OUT_OF_SERVICE'];
const blank = { agencyId: '', plateNumber: '', capacity: 30, status: 'IN_SERVICE' };

export default function Vehicles() {
  const toast = useToast();
  const { data: lookups } = useFetch('/lookups');
  const [filters, setFilters] = useState({ search: '', status: '' });
  const [page, setPage] = useState(1);
  const [list, setList] = useState({ items: [], total: 0, pageSize: 10 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [editing, setEditing] = useState(null);      // null | 'new' | vehicle row
  const [removing, setRemoving] = useState(null);

  const load = useCallback(async () => {
    setLoading(true); setError('');
    try {
      const qs = new URLSearchParams({ page, pageSize: 10, ...(filters.search && { search: filters.search }), ...(filters.status && { status: filters.status }) });
      setList(await api.get(`/vehicles?${qs}`));
    } catch (e) { setError(e.message); } finally { setLoading(false); }
  }, [page, filters]);
  useEffect(() => { const t = setTimeout(load, 250); return () => clearTimeout(t); }, [load]);

  const pages = Math.max(1, Math.ceil(list.total / list.pageSize));

  async function confirmDelete() {
    try { await api.del(`/vehicles/${removing.vehicle_id}`); toast('Vehicle deleted'); setRemoving(null); load(); }
    catch (e) { toast(e.message, 'error'); setRemoving(null); }
  }

  return (
    <>
      <PageHeader title="Vehicles" subtitle="Register and manage buses" action={<button className="btn-primary" onClick={() => setEditing('new')}>+ Add vehicle</button>} />
      <div className="card">
        <div className="flex flex-wrap gap-3 border-b border-slate-200 p-4">
          <input className="input max-w-xs" placeholder="Search plate number..." value={filters.search} onChange={(e) => { setPage(1); setFilters({ ...filters, search: e.target.value }); }} />
          <select className="input max-w-[12rem]" value={filters.status} onChange={(e) => { setPage(1); setFilters({ ...filters, status: e.target.value }); }}>
            <option value="">All statuses</option>
            {STATUSES.map((s) => <option key={s} value={s}>{s.replaceAll('_', ' ')}</option>)}
          </select>
        </div>
        <ErrorBanner message={error} />
        {loading ? <Spinner /> : list.items.length === 0 ? <Empty>No vehicles found.</Empty> : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200">
              <thead className="bg-slate-50"><tr>{['ID', 'Plate', 'Operator', 'Capacity', 'Status', ''].map((h) => <th key={h} className="th">{h}</th>)}</tr></thead>
              <tbody className="divide-y divide-slate-100">
                {list.items.map((v) => (
                  <tr key={v.vehicle_id} className="hover:bg-slate-50">
                    <td className="td">{v.vehicle_id}</td>
                    <td className="td font-semibold">{v.plate_number}</td>
                    <td className="td">{v.agency_name}</td>
                    <td className="td">{v.capacity}</td>
                    <td className="td"><Badge value={v.status} /></td>
                    <td className="td text-right">
                      <button className="mr-3 font-medium text-brand-600 hover:underline" onClick={() => setEditing(v)}>Edit</button>
                      <button className="font-medium text-red-600 hover:underline" onClick={() => setRemoving(v)}>Delete</button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        <div className="flex items-center justify-between border-t border-slate-200 px-4 py-3 text-sm text-slate-500">
          <span>{list.total} vehicle(s)</span>
          <div className="flex items-center gap-2">
            <button className="btn-secondary" disabled={page <= 1} onClick={() => setPage(page - 1)}>Previous</button>
            <span>Page {page} of {pages}</span>
            <button className="btn-secondary" disabled={page >= pages} onClick={() => setPage(page + 1)}>Next</button>
          </div>
        </div>
      </div>

      {editing && <VehicleForm initial={editing === 'new' ? blank : { agencyId: editing.agency_id, plateNumber: editing.plate_number, capacity: editing.capacity, status: editing.status }}
        id={editing === 'new' ? null : editing.vehicle_id} agencies={lookups?.agencies || []} onClose={() => setEditing(null)}
        onSaved={() => { setEditing(null); toast('Vehicle saved'); load(); }} />}
      {removing && <ConfirmDialog title="Delete vehicle" message={`Delete ${removing.plate_number}? This cannot be undone.`} onConfirm={confirmDelete} onCancel={() => setRemoving(null)} />}
    </>
  );
}

function VehicleForm({ initial, id, agencies, onClose, onSaved }) {
  const [form, setForm] = useState(initial);
  const [error, setError] = useState('');
  const [fields, setFields] = useState({});
  const [busy, setBusy] = useState(false);
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });

  async function save() {
    setBusy(true); setError(''); setFields({});
    try { id ? await api.put(`/vehicles/${id}`, form) : await api.post('/vehicles', form); onSaved(); }
    catch (e) { setError(e.message); setFields(e.fields); } finally { setBusy(false); }
  }

  return (
    <Modal title={id ? 'Edit vehicle' : 'Add vehicle'} onClose={onClose}
      footer={<><button className="btn-secondary" onClick={onClose}>Cancel</button><button className="btn-primary" disabled={busy} onClick={save}>{busy ? 'Saving...' : 'Save'}</button></>}>
      <ErrorBanner message={error} />
      <div className="space-y-4">
        <Field label="Operator" error={fields.agencyId}>
          <select className="input" value={form.agencyId} onChange={set('agencyId')}>
            <option value="">Choose...</option>
            {agencies.map((a) => <option key={a.agency_id} value={a.agency_id}>{a.agency_name}</option>)}
          </select>
        </Field>
        <Field label="Plate number" error={fields.plateNumber}><input className="input" value={form.plateNumber} onChange={set('plateNumber')} placeholder="RAD 401B" /></Field>
        <div className="grid grid-cols-2 gap-4">
          <Field label="Capacity" error={fields.capacity}><input className="input" type="number" min="1" max="200" value={form.capacity} onChange={set('capacity')} /></Field>
          <Field label="Status" error={fields.status}>
            <select className="input" value={form.status} onChange={set('status')}>{STATUSES.map((s) => <option key={s} value={s}>{s.replaceAll('_', ' ')}</option>)}</select>
          </Field>
        </div>
      </div>
    </Modal>
  );
}
