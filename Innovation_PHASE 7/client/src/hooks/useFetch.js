import { useCallback, useEffect, useState } from 'react';
import { api } from '../api.js';

/** GET a URL, expose { data, loading, error, reload }. */
export function useFetch(url) {
  const [state, setState] = useState({ data: null, loading: true, error: '' });
  const load = useCallback(async () => {
    setState((s) => ({ ...s, loading: true, error: '' }));
    try { setState({ data: await api.get(url), loading: false, error: '' }); }
    catch (e) { setState({ data: null, loading: false, error: e.message }); }
  }, [url]);
  useEffect(() => { load(); }, [load]);
  return { ...state, reload: load };
}
