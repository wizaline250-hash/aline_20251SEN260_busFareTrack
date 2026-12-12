import { useFetch } from '../hooks/useFetch.js';
import { rwf, fmtDate } from '../api.js';
import { ErrorBanner, PageHeader, Spinner, Badge } from '../components/ui.jsx';

function Stat({ label, value, hint, tone = 'text-slate-900' }) {
  return (
    <div className="card p-5">
      <div className="text-sm text-slate-500">{label}</div>
      <div className={`mt-1 text-2xl font-bold ${tone}`}>{value}</div>
      {hint && <div className="mt-1 text-xs text-slate-400">{hint}</div>}
    </div>
  );
}

export default function Dashboard() {
  const { data, loading, error } = useFetch('/dashboard');
  if (loading) return <Spinner />;
  if (error) return <ErrorBanner message={error} />;

  const { totals, openAlerts, fleet, days, topRoutes } = data;
  const gap = totals.actual - totals.expected;
  const collection = totals.expected ? Math.round((totals.actual / totals.expected) * 100) : 0;
  const max = Math.max(1, ...days.map((d) => Math.max(d.expected, d.actual)));

  return (
    <>
      <PageHeader title="Dashboard" subtitle="Expected versus collected fare revenue" />
      <div className="grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <Stat label="Expected revenue" value={rwf(totals.expected)} hint={`${totals.days} operating days`} />
        <Stat label="Collected revenue" value={rwf(totals.actual)} hint={`${collection}% of expected`} />
        <Stat label="Difference" value={rwf(gap)} tone={gap < 0 ? 'text-red-600' : 'text-emerald-600'} hint="negative = money not collected" />
        <Stat label="Open alerts" value={openAlerts} tone={openAlerts ? 'text-red-600' : 'text-emerald-600'} />
      </div>

      <div className="mt-6 grid gap-6 xl:grid-cols-3">
        <section className="card p-5 xl:col-span-2">
          <h2 className="mb-1 font-semibold text-slate-900">Last {days.length} operating days</h2>
          <div className="mb-4 flex gap-4 text-xs text-slate-500">
            <span className="flex items-center gap-1"><i className="inline-block h-2.5 w-2.5 rounded-sm bg-slate-300" /> Expected</span>
            <span className="flex items-center gap-1"><i className="inline-block h-2.5 w-2.5 rounded-sm bg-brand-500" /> Collected</span>
          </div>
          {days.length === 0 ? <p className="text-sm text-slate-500">No data loaded yet.</p> : (
            <div className="flex h-48 items-end gap-2 overflow-x-auto">
              {days.map((d) => (
                <div key={d.run_date} className="flex min-w-[2.25rem] flex-1 flex-col items-center gap-1">
                  <div className="flex h-40 w-full items-end gap-0.5" title={`${fmtDate(d.run_date)}: expected ${rwf(d.expected)}, collected ${rwf(d.actual)}`}>
                    <div className="w-1/2 rounded-t bg-slate-300" style={{ height: `${(d.expected / max) * 100}%` }} />
                    <div className="w-1/2 rounded-t bg-brand-500" style={{ height: `${(d.actual / max) * 100}%` }} />
                  </div>
                  <div className="text-[10px] text-slate-500">{new Date(d.run_date).toLocaleDateString('en-GB', { day: '2-digit', month: 'short' })}</div>
                </div>
              ))}
            </div>
          )}
        </section>

        <div className="space-y-6">
          <section className="card p-5">
            <h2 className="mb-3 font-semibold text-slate-900">Fleet</h2>
            <ul className="space-y-2 text-sm">
              {fleet.map((f) => <li key={f.status} className="flex items-center justify-between"><Badge value={f.status} /><span className="font-semibold">{f.n}</span></li>)}
            </ul>
          </section>
          <section className="card p-5">
            <h2 className="mb-3 font-semibold text-slate-900">Top routes by revenue</h2>
            <ol className="space-y-2 text-sm">
              {topRoutes.map((r, i) => <li key={r.route_short_name} className="flex justify-between"><span>{i + 1}. Route {r.route_short_name}</span><span className="font-semibold">{rwf(r.total)}</span></li>)}
            </ol>
          </section>
        </div>
      </div>
    </>
  );
}
