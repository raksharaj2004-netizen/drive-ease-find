// ── Supabase client ──────────────────────────────────────────────
const { createClient } = window.supabase;
const SUPA_URL = 'https://nmhfmnedwlhqyxkpqxdq.supabase.co';
const SUPA_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im5taGZtbmVkd2xocXl4a3BxeGRxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczNjA2NDEsImV4cCI6MjA5MjkzNjY0MX0.dtN-XeX29udbPEvvXD8KuYsBCcUxvVS8g867UrFXTZo';
window.sb = createClient(SUPA_URL, SUPA_KEY);

// ── Auth helpers ──────────────────────────────────────────────────
window.getCurrentUser = async () => (await window.sb.auth.getUser()).data.user;

window.requireAuth = async (redirect = '/auth.html') => {
  const user = await window.getCurrentUser();
  if (!user) { location.href = redirect; return null; }
  return user;
};

window.signOut = async () => { await window.sb.auth.signOut(); location.href = '/home.html'; };

window.getUserProfile = async (uid) => {
  const { data } = await window.sb.from('profiles').select('*').eq('user_id', uid).maybeSingle();
  return data;
};

window.getUserRole = async (uid) => {
  const { data } = await window.sb.from('user_roles').select('role').eq('user_id', uid).maybeSingle();
  return data?.role || 'driver';
};

window.updateNavAuth = async () => {
  const user = await window.getCurrentUser();
  const btn = document.querySelector('a[href="/auth.html"]');
  if (!btn) return;
  if (user) {
    const profile = await window.getUserProfile(user.id);
    const name = profile?.full_name || user.email?.split('@')[0] || 'Me';
    btn.textContent = '👤 ' + name;
    btn.href = '#';
    const nav = document.querySelector('header.nav');
    nav.style.position = 'relative';
    const drop = document.createElement('div');
    drop.id = 'udrop';
    drop.style.cssText = 'display:none;position:absolute;right:1rem;top:3.5rem;background:var(--card);border:1px solid var(--border);border-radius:.5rem;padding:.4rem;min-width:160px;z-index:999;box-shadow:0 6px 20px rgba(0,0,0,.2)';
    const li = (href, icon, label) => `<a href="${href}" style="display:block;padding:.45rem .7rem;color:var(--text);text-decoration:none;border-radius:.3rem" onmouseover="this.style.background='var(--border)'" onmouseout="this.style.background=''">${icon} ${label}</a>`;
    drop.innerHTML = li('/dashboard.html','🚗','My Bookings') + li('/owner.html','🏢','My Listings') + li('/admin.html','⚙️','Admin') + `<hr style="margin:.3rem 0;border-color:var(--border)"><button onclick="window.signOut()" style="width:100%;text-align:left;padding:.45rem .7rem;background:none;border:none;color:#ef4444;cursor:pointer;border-radius:.3rem" onmouseover="this.style.background='var(--border)'" onmouseout="this.style.background=''">🚪 Sign out</button>`;
    nav.appendChild(drop);
    btn.onclick = e => { e.preventDefault(); drop.style.display = drop.style.display === 'none' ? 'block' : 'none'; };
    document.addEventListener('click', e => { if (!btn.contains(e.target) && !drop.contains(e.target)) drop.style.display = 'none'; });
  }
};

// ── Utilities ─────────────────────────────────────────────────────
window.formatINR = n => '₹' + Number(n || 0).toLocaleString('en-IN');

window.toast = (msg, type) => {
  let t = document.querySelector('.toast');
  if (!t) { t = document.createElement('div'); t.className = 'toast'; document.body.appendChild(t); }
  t.textContent = msg;
  t.style.background = type === 'error' ? '#ef4444' : type === 'success' ? '#16a34a' : '';
  t.classList.add('show');
  clearTimeout(window.__tt);
  window.__tt = setTimeout(() => t.classList.remove('show'), 2800);
};

window.openModal = html => {
  let ov = document.getElementById('__modal');
  if (!ov) {
    ov = document.createElement('div');
    ov.id = '__modal';
    ov.style.cssText = 'position:fixed;inset:0;background:rgba(0,0,0,.6);z-index:500;display:flex;align-items:center;justify-content:center;padding:1rem';
    ov.onclick = e => { if (e.target === ov) window.closeModal(); };
    document.body.appendChild(ov);
  }
  ov.innerHTML = `<div class="card" style="max-width:480px;width:100%;max-height:90vh;overflow-y:auto">${html}</div>`;
  ov.style.display = 'flex';
};
window.closeModal = () => { const o = document.getElementById('__modal'); if (o) o.style.display = 'none'; };

// ── Mock fallback data ────────────────────────────────────────────
window.MOCK_SLOTS = [
  { id:'p1', location_name:'Connaught Place Premium Lot', city:'Delhi', address:'Block A, Connaught Place, New Delhi', latitude:28.6328, longitude:77.2197, hourly_rate:60, vehicle_types:['four_wheeler'], slot_count:20, is_verified:true, owner_id:'mock', _available:12, _rating:4.6 },
  { id:'p2', location_name:'Bandra Station Covered Parking', city:'Mumbai', address:'SV Road, Bandra West, Mumbai', latitude:19.0544, longitude:72.8402, hourly_rate:50, vehicle_types:['four_wheeler'], slot_count:15, is_verified:true, owner_id:'mock', _available:8, _rating:4.4 },
  { id:'p3', location_name:'MG Road Metro Parking', city:'Bengaluru', address:'MG Road Metro, Bengaluru', latitude:12.9756, longitude:77.6068, hourly_rate:40, vehicle_types:['four_wheeler'], slot_count:25, is_verified:true, owner_id:'mock', _available:15, _rating:4.7 },
  { id:'p4', location_name:'Hitech City Tech Park', city:'Hyderabad', address:'HITEC City, Madhapur, Hyderabad', latitude:17.4485, longitude:78.3908, hourly_rate:35, vehicle_types:['four_wheeler'], slot_count:40, is_verified:true, owner_id:'mock', _available:20, _rating:4.5 },
  { id:'p5', location_name:'T Nagar Bike Parking', city:'Chennai', address:'Ranganathan Street, T Nagar, Chennai', latitude:13.0418, longitude:80.2341, hourly_rate:15, vehicle_types:['two_wheeler'], slot_count:50, is_verified:true, owner_id:'mock', _available:30, _rating:4.3 },
  { id:'p6', location_name:'Koregaon Park Garden Slot', city:'Pune', address:'Lane 5, Koregaon Park, Pune', latitude:18.5362, longitude:73.8939, hourly_rate:45, vehicle_types:['four_wheeler'], slot_count:10, is_verified:true, owner_id:'mock', _available:6, _rating:4.8 },
  { id:'p7', location_name:'Saket Mall Adjacent Lot', city:'Delhi', address:'Saket District Centre, New Delhi', latitude:28.5286, longitude:77.2199, hourly_rate:55, vehicle_types:['four_wheeler'], slot_count:30, is_verified:false, owner_id:'mock', _available:18, _rating:4.2 },
  { id:'p8', location_name:'Andheri East Office Slot', city:'Mumbai', address:'MIDC, Andheri East, Mumbai', latitude:19.1136, longitude:72.8697, hourly_rate:65, vehicle_types:['four_wheeler'], slot_count:12, is_verified:true, owner_id:'mock', _available:4, _rating:4.5 },
  { id:'p9', location_name:'Indiranagar 100ft Road', city:'Bengaluru', address:'100 Feet Road, Indiranagar, Bengaluru', latitude:12.9719, longitude:77.6412, hourly_rate:50, vehicle_types:['four_wheeler'], slot_count:18, is_verified:true, owner_id:'mock', _available:10, _rating:4.6 },
  { id:'p10', location_name:'Banjara Hills Bike Slot', city:'Hyderabad', address:'Road No 12, Banjara Hills, Hyderabad', latitude:17.4126, longitude:78.4391, hourly_rate:12, vehicle_types:['two_wheeler'], slot_count:35, is_verified:true, owner_id:'mock', _available:25, _rating:4.4 },
];

// Load parking slots: try Supabase first, fall back to mock
window.loadSlots = async (filters = {}) => {
  try {
    let q = window.sb.from('parking_slots').select('*');
    if (filters.city) q = q.eq('city', filters.city);
    if (filters.verified !== false) q = q.eq('is_verified', true);
    const { data, error } = await q;
    if (error || !data || data.length === 0) throw new Error('empty');
    return data;
  } catch {
    let slots = window.MOCK_SLOTS;
    if (filters.city) slots = slots.filter(s => s.city === filters.city);
    if (filters.verified !== false) slots = slots.filter(s => s.is_verified);
    return slots;
  }
};

// Mock in-memory bookings for demo (when not authed or Supabase fails)
window.LOCAL_BOOKINGS = [
  { id:'b1', slot_id:'p1', user_id:'demo', starts_at:'2026-05-08T10:00:00', ends_at:'2026-05-08T13:00:00', total_price:180, status:'confirmed', vehicle_type:'four_wheeler', vehicle_plate:'DL01AB1234', pricing_unit:'hourly' },
  { id:'b2', slot_id:'p3', user_id:'demo', starts_at:'2026-05-10T09:00:00', ends_at:'2026-05-10T14:00:00', total_price:200, status:'pending', vehicle_type:'four_wheeler', vehicle_plate:'DL01AB1234', pricing_unit:'hourly' },
  { id:'b3', slot_id:'p6', user_id:'demo', starts_at:'2026-04-28T08:00:00', ends_at:'2026-04-28T16:00:00', total_price:360, status:'completed', vehicle_type:'four_wheeler', vehicle_plate:'DL01AB1234', pricing_unit:'hourly' },
  { id:'b4', slot_id:'p2', user_id:'demo', starts_at:'2026-04-22T12:00:00', ends_at:'2026-04-22T14:00:00', total_price:100, status:'cancelled', vehicle_type:'four_wheeler', vehicle_plate:'DL01AB1234', pricing_unit:'hourly' },
];
