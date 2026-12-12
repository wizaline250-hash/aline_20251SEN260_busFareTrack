// Offline self-check (no database needed): validation rules and Oracle error mapping.
import assert from 'node:assert/strict';
import { mapOracleError } from '../src/errors.js';

const cases = [
  ['ORA-20100: DENIED: INSERT on VEHICLES is not allowed on weekdays (Monday-Friday).\nORA-06512: at line 1', 403],
  ['ORA-20101: DENIED: public holiday', 403],
  ['ORA-20006: Invalid status "X".', 422],
  ['ORA-00001: unique constraint (ALINE_ADMIN.UQ_VEHICLES_PLATE_NUMBER) violated', 409],
  ['ORA-02292: integrity constraint (ALINE_ADMIN.FK_X) violated - child record found', 409],
  ['ORA-02291: integrity constraint (ALINE_ADMIN.FK_X) violated - parent key not found', 400],
  ['ORA-02290: check constraint (ALINE_ADMIN.CK_X) violated', 400],
  ['ORA-01400: cannot insert NULL', 400],
  ['ORA-01031: insufficient privileges', 403],
];
for (const [msg, status] of cases) assert.equal(mapOracleError(new Error(msg))?.status, status, msg);
assert.equal(mapOracleError(new Error('plain JS error')), null);
assert.match(mapOracleError(new Error('ORA-20100: DENIED: x\nORA-06512: at')).message, /^DENIED: x$/);
console.log(`selfcheck passed (${cases.length + 2} checks)`);
