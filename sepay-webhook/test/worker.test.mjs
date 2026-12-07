// Chạy: node --test test/   (không cần mạng, không đụng cơ sở dữ liệu thật)
import test from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { handle, bookingCode, money, hmacHex, expectedPrice, expireHolds, lockIds, geminiProxy } from '../src/worker.js';

const ACCOUNT = '0000000000';
const NOW = 1_800_000_000_000;
const env = { ACCOUNT_NUMBER: ACCOUNT, SEPAY_HMAC_SECRET: 'khoa-thu', FIRESTORE_PROJECT: 'du-an-thu' };

const doc = (collection, docId, values) => ({
  document: {
    name: `projects/p/databases/(default)/documents/${collection}/${docId}`,
    fields: Object.fromEntries(Object.entries(values).map(([k, v]) => [k, { stringValue: v }])),
  },
});

/** Firestore giả giữ dữ liệu trong bộ nhớ và ghi lại mọi lần sửa. */
function fakeStore({ bookings = [], payments = [], failPatch = false, price = '100k - 200k/h' } = {}) {
  const writes = [];
  const calls = [];
  const http = async (url, init) => {
    calls.push({ url, headers: init.headers });
    if (url.includes('accounts:signInWithPassword')) {
      return new Response(JSON.stringify({ idToken: 'token-may', expiresIn: '3600' }), { status: 200 });
    }
    if (init.method === 'GET') return new Response(JSON.stringify({ fields: { price: { stringValue: price } } }), { status: 200 });
    if (url.endsWith(':runQuery')) {
      const q = JSON.parse(init.body).structuredQuery;
      const name = q.from[0].collectionId;
      let rows = name === 'bookings' ? bookings : payments;
      if (name === 'payments') rows = rows.filter((p) => p.bookingId === q.where.fieldFilter.value.stringValue);
      return new Response(JSON.stringify(rows.map((r) => doc(name, r.docId ?? r.id, r))), { status: 200 });
    }
    if (failPatch) return new Response('{}', { status: 503 });
    const [path] = url.split('?');
    const fields = Object.fromEntries(Object.entries(JSON.parse(init.body).fields).map(([k, v]) => [k, v.stringValue]));
    writes.push({ doc: path.split('/documents/')[1], ...fields });
    return new Response('{}', { status: 200 });
  };
  return { http, writes, calls };
}

/** Đơn đang chờ của sân số 7, một giờ ngoài giờ vàng. */
const waiting = (id, amount) => ({ id, status: 'Chờ xác nhận', amount, venueId: '7', time: '10:00 - 11:00' });

const transfer = (over = {}) => ({
  id: 1, gateway: 'MBBank', accountNumber: ACCOUNT, code: null, content: 'BK123456', transferType: 'in',
  transferAmount: 200000, referenceCode: 'FT999', ...over,
});

async function post(body, { headers, store, settings = env } = {}) {
  const raw = JSON.stringify(body);
  const ts = String(NOW / 1000);
  const signed = { 'X-SePay-Timestamp': ts, 'X-SePay-Signature': `sha256=${await hmacHex('khoa-thu', `${ts}.${raw}`)}` };
  const request = new Request('https://x/', { method: 'POST', body: raw, headers: headers ?? signed });
  const res = await handle(request, settings, store.http, () => NOW);
  return { status: res.status, body: await res.json() };
}

const pendingOne = () => ({
  bookings: [waiting('BK-123456', '200.000 đ')],
  payments: [{ docId: 'PAY-1', bookingId: 'BK-123456', status: 'Đang xử lý' }],
});

test('tiền đủ, đúng mã: xác nhận đơn và phiếu thu, trả đúng {"success": true}', async () => {
  const store = fakeStore(pendingOne());
  const r = await post(transfer(), { store });
  assert.deepEqual(r, { status: 200, body: { success: true } });
  assert.deepEqual(store.writes, [
    { doc: 'payments/PAY-1', status: 'Thành công', bankRef: 'FT999' },
    { doc: 'bookings/BK-123456', status: 'Đã xác nhận' },
  ]);
});

test('đặt nhiều sân cùng một mã: phải đủ tổng tiền mới xác nhận tất cả', async () => {
  const data = {
    bookings: [
      waiting('BK-123456-1', '200.000 đ'),
      waiting('BK-123456-2', '100.000 đ'),
      waiting('BK-1234567', '100.000 đ'), // mã khác, không được đụng
    ],
  };
  const short = fakeStore(data);
  await post(transfer({ transferAmount: 200000 }), { store: short });
  assert.equal(short.writes.length, 0);

  const full = fakeStore(data);
  await post(transfer({ transferAmount: 300000 }), { store: full });
  assert.deepEqual(full.writes.map((w) => w.doc), ['bookings/BK-123456-1', 'bookings/BK-123456-2']);
});

test('chuyển thiếu, sai tài khoản, tiền ra, không có mã, đơn đã hủy: không sửa gì nhưng vẫn trả thành công', async () => {
  const cases = [
    transfer({ transferAmount: 199999 }),
    transfer({ accountNumber: '111' }),
    transfer({ transferType: 'out' }),
    transfer({ content: 'chuyen tien an trua' }),
  ];
  for (const body of cases) {
    const store = fakeStore(pendingOne());
    const r = await post(body, { store });
    assert.equal(r.status, 200);
    assert.equal(store.writes.length, 0, JSON.stringify(body));
  }
  const cancelled = fakeStore({ bookings: [{ id: 'BK-123456', status: 'Đã hủy', amount: '200.000 đ' }] });
  await post(transfer(), { store: cancelled });
  assert.equal(cancelled.writes.length, 0);
});

test('SePay gửi lại giao dịch đã xử lý thì không ghi lần nữa', async () => {
  const store = fakeStore({ bookings: [{ id: 'BK-123456', status: 'Đã xác nhận', amount: '200.000 đ' }] });
  const r = await post(transfer(), { store });
  assert.equal(r.status, 200);
  assert.equal(store.writes.length, 0);
});

test('không có chữ ký, chữ ký sai hoặc quá cũ thì bị từ chối', async () => {
  const body = transfer();
  const raw = JSON.stringify(body);
  const old = String(NOW / 1000 - 4000);
  const bad = [
    {},
    { 'X-SePay-Timestamp': String(NOW / 1000), 'X-SePay-Signature': 'sha256=00' },
    { 'X-SePay-Timestamp': old, 'X-SePay-Signature': `sha256=${await hmacHex('khoa-thu', `${old}.${raw}`)}` },
    { Authorization: 'Apikey doan-mo' },
  ];
  for (const headers of bad) {
    const store = fakeStore(pendingOne());
    const r = await post(body, { headers, store });
    assert.equal(r.status, 401, JSON.stringify(headers));
    assert.equal(store.writes.length, 0);
  }
});

test('xác thực kiểu API Key; chưa cấu hình khóa thì từ chối tất cả', async () => {
  const store = fakeStore(pendingOne());
  const settings = { ACCOUNT_NUMBER: ACCOUNT, SEPAY_API_KEY: 'abc', FIRESTORE_PROJECT: 'x' };
  assert.equal((await post(transfer(), { headers: { Authorization: 'Apikey abc' }, store, settings })).status, 200);
  assert.equal(store.writes.length, 2);
  assert.equal((await post(transfer(), { headers: { Authorization: 'Apikey abc' }, store, settings: { ACCOUNT_NUMBER: ACCOUNT } })).status, 500);
});

test('ghi cơ sở dữ liệu lỗi thì trả 500 để SePay gửi lại', async () => {
  const store = fakeStore({ ...pendingOne(), failPatch: true });
  assert.equal((await post(transfer(), { store })).status, 500);
});

test('đơn ghi giá thấp hơn bảng giá của sân thì không tự xác nhận', async () => {
  const cheat = fakeStore({ bookings: [waiting('BK-123456', '1.000 đ')], price: '100k - 200k/h' });
  const r = await post(transfer({ transferAmount: 1000 }), { store: cheat });
  assert.equal(r.status, 200);
  assert.equal(cheat.writes.length, 0);
  const unknownVenue = fakeStore({ bookings: [{ id: 'BK-123456', status: 'Chờ xác nhận', amount: '200.000 đ' }] });
  await post(transfer(), { store: unknownVenue });
  assert.equal(unknownVenue.writes.length, 0);
});

test('có tài khoản máy nhận thì đăng nhập một lần rồi gắn token vào mọi yêu cầu', async () => {
  const settings = { ...env, BOT_EMAIL: 'may@thu.vn', BOT_PASSWORD: 'p', FIREBASE_API_KEY: 'k' };
  const store = fakeStore(pendingOne());
  await post(transfer(), { store, settings });
  await post(transfer(), { store, settings });
  assert.equal(store.calls.filter((c) => c.url.includes('accounts:signInWithPassword')).length, 1);
  const data = store.calls.filter((c) => !c.url.includes('accounts:'));
  assert.ok(data.length > 0);
  assert.ok(data.every((c) => c.headers.Authorization === 'Bearer token-may'));
});

test('giá theo giờ giống ứng dụng', () => {
  assert.equal(expectedPrice('80k - 100k/h', '15:00 - 17:00'), 180000); // một giờ thường, một giờ vàng
  assert.equal(expectedPrice('100k - 80k/h', '18:00 - 19:00, 22:00 - 23:00'), 180000);
  assert.equal(expectedPrice('Liên hệ', '05:00 - 06:00'), 150000);
  assert.equal(expectedPrice('80k - 100k/h', '18:30 - 19:00'), null);
  assert.equal(expectedPrice('80k - 100k/h', ''), null);
});

test('số tiền máy nhận kiểm khớp bộ ví dụ dùng chung với ứng dụng', async () => {
  const file = new URL('../../alobooking/test/data/price_vectors.json', import.meta.url);
  const { cases } = JSON.parse(await readFile(file, 'utf8'));
  assert.ok(cases.length >= 10);
  for (const c of cases) assert.equal(expectedPrice(c.price, c.time), c.amount, `${c.price} ${c.time}`);
});

/** Đơn mới: có giờ, khóa giữ giờ; `locks` là mã đơn đang giữ từng khóa. */
const held = (id, extra = {}) => ({ id, status: 'Chờ xác nhận', amount: '200.000 đ', venueId: '7', time: '10:00 - 11:00', hours: ['10'], day: '2030-12-01', court: '2', ...extra });

function lockStore(booking, owner, writeStatus = 200) {
  const writes = [];
  const http = async (url, init) => {
    if (url.includes('/locks/') && init.method === 'GET') {
      return owner ? new Response(JSON.stringify({ fields: { bookingId: { stringValue: owner } } }), { status: 200 }) : new Response('{}', { status: 404 });
    }
    if (init.method === 'GET') return new Response(JSON.stringify({ fields: { price: { stringValue: '100k - 200k/h' } } }), { status: 200 });
    if (url.endsWith(':runQuery')) {
      const name = JSON.parse(init.body).structuredQuery.from[0].collectionId;
      if (name !== 'bookings') return new Response('[]', { status: 200 });
      const fields = Object.fromEntries(Object.entries(booking).map(([k, v]) => [k, Array.isArray(v) ? { arrayValue: { values: v.map((x) => ({ integerValue: x })) } } : { stringValue: v }]));
      return new Response(JSON.stringify([{ document: { name: `x/documents/bookings/${booking.id}`, fields, createTime: new Date(NOW - 20 * 60_000).toISOString() } }]), { status: 200 });
    }
    writes.push(`${init.method} ${decodeURIComponent(url.split('/documents/')[1])}`);
    return new Response('{}', { status: writeStatus });
  };
  return { http, writes };
}

test('đơn mới chỉ được xác nhận khi đang giữ đúng khóa giờ của mình', async () => {
  const mine = lockStore(held('BK-123456789'), 'BK-123456789');
  await post(transfer({ content: 'BK123456789' }), { store: mine });
  assert.ok(mine.writes.some((w) => w.startsWith('PATCH bookings/BK-123456789')));
  for (const [booking, owner] of [[held('BK-123456789'), 'BK-999999999'], [held('BK-123456789'), null], [held('BK-123456789', { time: '10:00 - 12:00' }), 'BK-123456789']]) {
    const store = lockStore(booking, owner);
    await post(transfer({ content: 'BK123456789' }), { store });
    assert.equal(store.writes.length, 0, JSON.stringify([booking.time, owner]));
  }
  assert.deepEqual(lockIds(held('x', { hours: ['10', '11'] })), ['7_2030-12-01_2_10', '7_2030-12-01_2_11']);
});

test('đơn quá hạn giữ chỗ bị hủy, mở lại giờ; đơn còn trong hạn thì giữ nguyên', async () => {
  const old = lockStore(held('BK-123456789', { holdMinutes: '15' }), 'BK-123456789');
  assert.equal(await expireHolds(env, old.http, () => NOW), 1);
  assert.deepEqual(old.writes.map((w) => w.split('?')[0]), ['PATCH bookings/BK-123456789', 'PATCH slots/BK-123456789', 'DELETE locks/7_2030-12-01_2_10']);

  const justPaid = lockStore(held('BK-123456789', { holdMinutes: '15' }), 'BK-123456789', 403);
  assert.equal(await expireHolds(env, justPaid.http, () => NOW), 0, 'đơn vừa đổi trạng thái thì luật từ chối, bỏ qua');
  assert.equal(justPaid.writes.length, 1);
  const fresh = lockStore(held('BK-123456789', { holdMinutes: '15' }), 'BK-123456789');
  assert.equal(await expireHolds(env, fresh.http, () => NOW - 10 * 60_000), 0);
  assert.equal(fresh.writes.length, 0);
});

test('cổng Gemini: chỉ người đã đăng nhập, đúng trang, đúng model; khóa không lộ ra ngoài', async () => {
  const settings = { GEMINI_API_KEY: 'khoa-gemini', FIREBASE_API_KEY: 'k', APP_ORIGIN: 'https://app.thu' };
  const calls = [];
  const http = async (url, init) => {
    calls.push({ url, init });
    if (url.includes('accounts:lookup')) {
      return JSON.parse(init.body).idToken === 'tot' ? new Response(JSON.stringify({ users: [{ localId: 'u1' }] }), { status: 200 }) : new Response('{}', { status: 400 });
    }
    return new Response('{"candidates":[]}', { status: 200 });
  };
  const ask = (over = {}, cfg = settings) => geminiProxy(new Request(`https://x/gemini?model=${over.model ?? 'gemini-3.5-flash-lite'}`, {
    method: 'POST', body: '{"contents":[]}', headers: { Origin: over.origin ?? 'https://app.thu', Authorization: `Bearer ${over.token ?? 'tot'}` },
  }), cfg, http, () => NOW);
  const good = await ask();
  assert.equal(good.status, 200);
  assert.equal(good.headers.get('Access-Control-Allow-Origin'), 'https://app.thu');
  assert.equal(calls.at(-1).init.headers['x-goog-api-key'], 'khoa-gemini');
  assert.ok(!(await good.text()).includes('khoa-gemini'));
  assert.equal((await ask({ token: 'xau' })).status, 401);
  assert.equal((await ask({ origin: 'https://ke-xau' })).status, 403);
  assert.equal((await ask({ model: '../x' })).status, 400);
  assert.equal((await ask({}, { ...settings, GEMINI_API_KEY: undefined })).status, 503);
  // GET: danh sách model cho trang quản trị, cùng điều kiện đăng nhập và đúng trang
  const list = (over = {}) => geminiProxy(new Request('https://x/gemini', {
    headers: { Origin: over.origin ?? 'https://app.thu', Authorization: `Bearer ${over.token ?? 'tot'}` },
  }), settings, http, () => NOW);
  const models = await list();
  assert.equal(models.status, 200);
  assert.ok(calls.at(-1).url.endsWith('/v1beta/models?pageSize=1000'));
  assert.equal(calls.at(-1).init.headers['x-goog-api-key'], 'khoa-gemini');
  assert.ok(!(await models.text()).includes('khoa-gemini'));
  assert.equal((await list({ token: 'xau' })).status, 401);
  assert.equal((await list({ origin: 'https://ke-xau' })).status, 403);
  for (let i = 0; i < 40; i++) await ask();
  assert.equal((await ask()).status, 429);
});

test('đọc mã đơn và số tiền', () => {
  assert.equal(bookingCode('MBVCB.88.BK123456.CT tu 0123'), 'BK-123456');
  assert.equal(bookingCode('bk 123456 thanh toan'), 'BK-123456');
  assert.equal(bookingCode('BK123456789 chuyen tien'), 'BK-123456789');
  assert.equal(bookingCode('BK12345'), null);
  assert.equal(bookingCode('BK12345678901'), null);
  assert.equal(bookingCode('xin chao'), null);
  assert.equal(money('1.200.000 đ'), 1200000);
});
