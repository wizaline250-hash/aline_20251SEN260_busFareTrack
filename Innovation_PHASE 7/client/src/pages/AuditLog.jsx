import { useState } from 'react';
import { fmtDateTime } from '../api.js';
import { useFetch } from '../hooks/useFetch.js';
import { Badge, Empty, ErrorBanner, PageHeader, Spinner } from '../components/ui.jsx';

export default function AuditLog() {
  const [result, setResult] = useState('');
  const { data, loading, error, reload } = useFetch(`/audit?limit=200${result ? `&result=${result}` : ''}`);
  return (
    <>
      <PageHeader title="Audit log" subtitle="Every attempt, allowed or denied (read only)" action={<button className="btn-secondary" onClick={reload}>Refresh</button>} />
      <div className="card">
        <div className="border-b border-slate-200 p-4">
          <select className="input max-w-[12rem]" value={result} onChange={(e) => setResult(e.target.value)}>
            <option value="">All results</option><option>ALLOWED</option><option>DENIED</option>
          </select>
        </div>
        <ErrorBanner message={error} />
        {loading ? <Spinner /> : !data?.items.length ? <Empty>No audit rows yet.</Empty> : (
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200">
              <thead className="bg-slate-50"><tr>{['When', 'User', 'Object', 'Action', 'Key', 'Result', 'Detail'].map((h) => <th key={h} className="th">{h}</th>)}</tr></thead>
              <tbody className="divide-y divide-slate-100">
                {data.items.map((a) => (
                  <tr key={a.audit_id} className="hover:bg-slate-50">
                    <td className="td">{fmtDateTime(a.event_time)}</td>
                    <td className="td font-semibold">{a.db_user}</td>
                    <td className="td">{a.object_name}</td>
                    <td className="td">{a.action_type}</td>
                    <td className="td">{a.target_key}</td>
                    <td className="td"><Badge value={a.result} /></td>
                    <td className="td max-w-md truncate" title={a.detail_message}>{a.detail_message}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </>
  );
}
