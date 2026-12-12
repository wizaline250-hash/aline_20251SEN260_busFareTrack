import oracledb from 'oracledb';
import { config } from './config.js';

oracledb.outFormat = oracledb.OUT_FORMAT_OBJECT;   // rows as objects
oracledb.fetchAsString = [];                       // numbers stay numbers
export { oracledb };

const pools = {};

export async function initPools() {
  const common = { connectString: config.db.connectString, poolMin: 1, poolMax: 8, poolIncrement: 1, poolTimeout: 60 };
  pools.admin = await oracledb.createPool({ ...common, user: config.db.admin.user, password: config.db.admin.password, poolAlias: 'admin' });
  pools.emp = await oracledb.createPool({ ...common, user: config.db.emp.user, password: config.db.emp.password, poolAlias: 'emp' });
}

export async function closePools() {
  await Promise.all(Object.values(pools).map((p) => p.close(5).catch(() => {})));
}

const lowerKeys = (row) => Object.fromEntries(Object.entries(row).map(([k, v]) => [k.toLowerCase(), v]));

async function prepare(conn, kind) {
  // objects live in ALINE_ADMIN; privileges still belong to the real login user
  await conn.execute(`ALTER SESSION SET CURRENT_SCHEMA = ${config.db.schema}`);
  if (kind === 'emp') {
    if (config.db.testDate) {
      await conn.execute(`BEGIN pkg_bft_calendar.set_test_date(TO_DATE(:d, 'YYYY-MM-DD')); END;`, { d: config.db.testDate });
    } else {
      // harmless when Phase VI is not installed yet
      await conn.execute(`BEGIN pkg_bft_calendar.clear_test_date; END;`).catch(() => {});
    }
  }
}

/**
 * Run work on one connection.
 * `kind` = 'admin' (owner account) or 'emp' (least-privilege account bound by the weekday/holiday rule).
 * fn receives { q, run } helpers. Every call uses bind variables only.
 */
export async function withConn(kind, fn) {
  const conn = await pools[kind].getConnection();
  try {
    await prepare(conn, kind);
    return await fn(conn);
  } finally {
    await conn.close();
  }
}

/** SELECT -> array of lower-case-key objects */
export async function query(kind, sql, binds = {}) {
  return withConn(kind, async (conn) => {
    const r = await conn.execute(sql, binds);
    return (r.rows || []).map(lowerKeys);
  });
}

/** Single DML statement, auto-committed. Returns the raw result (rowsAffected, outBinds). */
export async function execute(kind, sql, binds = {}) {
  return withConn(kind, (conn) => conn.execute(sql, binds, { autoCommit: true }));
}

/** Several statements as ONE unit of work: all succeed or none. */
export async function transaction(kind, work) {
  return withConn(kind, async (conn) => {
    const step = (sql, binds = {}) => conn.execute(sql, binds, { autoCommit: false });
    const rows = async (sql, binds = {}) => ((await step(sql, binds)).rows || []).map(lowerKeys);
    try {
      const out = await work({ step, rows });
      await conn.commit();
      return out;
    } catch (e) {
      await conn.rollback().catch(() => {});
      throw e;
    }
  });
}

export const kindFor = (user) => (user.role === 'ADMIN' ? 'admin' : 'emp');
