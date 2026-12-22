// 빛 계산 (Metal 광선 추적). 난로·등불·문틈 빛이 방 안에서 여러 번 튕기는 것까지 계산한다.
let SHADER = """
#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal; using namespace raytracing;
struct V { packed_float3 p, n, q; };
struct Tr { float mat, seed; packed_float3 tint; };
struct Li { packed_float3 p; float r; packed_float3 c; float type; packed_float3 u; float skip; packed_float3 v; float pad; };
struct Card { packed_float3 p; float w; float h; int off, tw, th; packed_float3 col; float pad; };
struct U { float4 cam, view, env, fog; uint frame, nl, nc, mode, spp, W, H, pad; };
inline uint pcg(thread uint &s) { s = s * 747796405u + 2891336453u; uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
inline float rnd(thread uint &s) { return float(pcg(s) >> 8) / 16777216.0; }
inline float h3(float3 p) { p = fract(p * float3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(float3 p) { float3 i = floor(p), f = p - i; f = f * f * (3 - 2 * f); return mix(mix(mix(h3(i), h3(i + float3(1,0,0)), f.x), mix(h3(i + float3(0,1,0)), h3(i + float3(1,1,0)), f.x), f.y), mix(mix(h3(i + float3(0,0,1)), h3(i + float3(1,0,1)), f.x), mix(h3(i + float3(0,1,1)), h3(i + float3(1,1,1)), f.x), f.y), f.z); }
float fbm(float3 p) { return vn(p) * .55 + vn(p * 2.1 + 7) * .28 + vn(p * 4.3 + 19) * .17; }
struct S { float3 alb, emi; float ks, rough, metal; float3 n; bool portal; };
S surf(int m, float seed, float3 tint, float3 q, float3 p, float3 n) {
  S s; s.alb = tint; s.emi = 0; s.ks = .04; s.rough = .6; s.metal = 0; s.n = n; s.portal = false; float3 o = seed * float3(17.3, 9.1, 23.7);
  if (m == 1) { float g = fbm(float3(q.x * 1.3, q.y * 16, q.z * 16) + o), st = vn(float3(q.x * 3, q.y * 70, q.z * 70) + o), k = vn(float3(q.x * 2.2, q.y * 5, q.z * 5) + o); float v = (.45 + 1.0 * g) * (.82 + .36 * st) * (.72 + .56 * fract(seed * 7.77)); if (k > .83) v *= .45; s.alb = tint * v; s.alb = mix(s.alb, s.alb * float3(1.12, .94, .78), fract(seed * 3.3)); s.ks = .09; s.rough = .45; s.n = normalize(n + (float3(vn(q * float3(4, 60, 60) + o), vn(q * float3(4, 60, 60) + o + 5), vn(q * float3(4, 60, 60) + o + 9)) - .5) * .35); }
  else if (m == 2) { float g = fbm(q * 5 + o), f = vn(q * 40 + o); s.alb = tint * (.45 + .9 * g) * (.8 + .4 * f) * (.7 + .6 * fract(seed * 5.13)); s.alb *= mix(float3(1.06, .98, .9), float3(.92, .98, 1.1), fract(seed * 11.7)); s.n = normalize(n + (float3(fbm(q * 9 + o), fbm(q * 9 + o + 4), fbm(q * 9 + o + 8)) - .5) * .9); s.ks = .05; }
  else if (m == 3) { float g = fbm(p * 1.1 + 3), f = fbm(p * 7), c = abs(vn(p * float3(1.6, 1.2, 1.6) + 11) - .5); s.alb = tint * (.62 + .55 * g) * (.86 + .28 * f) * (c < .004 ? .8 : 1); s.n = normalize(n + (float3(fbm(p * 6), fbm(p * 6 + 4), fbm(p * 6 + 8)) - .5) * .5); }
  else if (m == 4) { s.metal = 1; s.ks = .7; s.rough = .32; s.alb = tint * (.6 + .6 * fbm(q * 14 + o)); }
  else if (m == 5) { float2 a = float2(q.x, q.z), b = float2(seed, tint.x); float2 e = (b - abs(a)); float d = min(e.x, e.y); float3 red = tint.y > 1.5 ? float3(.16, .06, .26) : tint.y > .5 ? float3(.05, .20, .16) : float3(.42, .045, .05), nav = tint.y > 1.5 ? float3(.05, .04, .14) : tint.y > .5 ? float3(.02, .07, .08) : float3(.05, .05, .2), gol = float3(.62, .36, .1); float2 c = a / .42; float dia = abs(fract(c.x) - .5) + abs(fract(c.y) - .5); s.alb = d < .05 ? gol : d < .17 ? nav : d < .2 ? gol : dia < .16 ? gol : dia < .27 ? nav : red; if (d > .05 && d < .17 && abs(fract((e.x < e.y ? a.y : a.x) / .16) - .5) < .16) s.alb = gol * .8; s.alb *= .7 + .6 * vn(p * 50) * (.7 + .6 * vn(p * 3)); s.ks = 0; }
  else if (m == 6) { float k = abs(q.x) / .13; s.alb = tint * (.7 + .5 * vn(q * 40 + o)); if (fract(seed * 9.7) > .35 && ((k > .62 && k < .74) || (fract(seed * 4.3) > .5 && k < .2 && abs(q.z) < .02))) { s.alb = float3(.75, .48, .14); s.ks = .3; } s.rough = .4; }
  else if (m == 7) { s.alb = tint * (.6 + .8 * fract(seed * 13.1)) * (.8 + .4 * vn(q * 30)); s.ks = .06; s.rough = .4; }
  else if (m == 8) { s.emi = tint; s.alb = 0; }
  else if (m == 9) { s.portal = true; s.alb = 0; }
  else if (m == 10) { s.alb = tint; s.ks = .5; s.rough = .02; float2 w = float2(vn(float3(p.x * 5, p.z * 9, 1)) - .5, vn(float3(p.x * 5, p.z * 9, 7)) - .5); s.n = normalize(n + float3(w.x, 0, w.y) * .10); }
  else if (m == 11) { s.alb = tint * (.75 + .5 * fract(seed * 7.1)) * (.85 + .3 * vn(q * 20 + o)); s.ks = .16; s.rough = .15; }
  else if (m == 12) { s.alb = tint * (.7 + .6 * vn(q * float3(90, 90, 90))) * (.75 + .5 * vn(q * 5 + o)); s.ks = 0; s.n = normalize(n + (float3(vn(q * 30 + o), 0, vn(q * 30 + o + 3)) - .5) * .2); }
  else if (m == 13) { s.alb = tint; s.ks = .5; s.rough = .08; }
  else if (m == 14) { float k = clamp((p.y - 1.0) / 2.6, 0.0, 1.0), h = 1.35 + .35 * vn(float3(p.x * 1.1, 3, 1)) + .16 * vn(float3(p.x * 4, 5, 1)), cl = fbm(float3(p.x * .8, p.y * 2.6, 2)); float3 c = mix(float3(.30, .26, .55), float3(.035, .06, .22), k) + max(0.0, cl - .5) * float3(.5, .42, .7); float3 g = floor(p * 46); if (h3(g + 3) > .991) c += float3(1.1, 1.0, .8); if (p.y < h) c = float3(.02, .035, .09); s.alb = 0; s.emi = c * tint * .42; }
  else if (m == 15) { float g = fbm(q * 14 + o); s.alb = .04; s.emi = tint * smoothstep(.42, .7, g) * 2.2; }
  s.alb = clamp(s.alb, 0.0, .92); return s; }
struct Hit { float t; uint tri; float2 b; int card; };
inline float2 cardUV(constant Card &c, float3 o, float3 d, thread float &t) { t = (c.p.z - o.z) / d.z; float3 h = o + d * t; return float2((h.x - c.p.x) / c.w, 1 - (h.y - c.p.y) / c.h); }
inline bool cardHit(constant Card &c, const device float *al, float3 o, float3 d, float tmax, thread float &t) { if (abs(d.z) < 1e-5) return false; float2 uv = cardUV(c, o, d, t); if (t < .02 || t > tmax || any(uv < 0) || any(uv >= 1)) return false; return al[c.off + int(uv.y * c.th) * c.tw + int(uv.x * c.tw)] > .5; }
typedef intersector<triangle_data> IS;
bool blocked(primitive_acceleration_structure acc, constant Card *cards, const device float *al, uint nc, float3 o, float3 d, float tmax, int skipCard) { for (uint i = 0; i < nc; i++) { float t; if (int(i) != skipCard && cardHit(cards[i], al, o, d, tmax, t)) return true; } if (tmax <= .01) return false; ray r; r.origin = o; r.direction = d; r.min_distance = .002; r.max_distance = tmax; IS is; is.assume_geometry_type(geometry_type::triangle); is.force_opacity(forced_opacity::opaque); is.accept_any_intersection(true); return is.intersect(r, acc).type != intersection_type::none; }
/// 등 하나를 골라 그 빛이 이 점에 얼마나 닿는지. 돌려주는 l은 빛 쪽 방향
float3 light(primitive_acceleration_structure acc, const device Li *li, constant U &u, constant Card *cards, const device float *al, float3 p, float3 n, bool vol, int skipCard, thread uint &sd, thread float3 &l) {
  float tot = 0, pick = 0; float3 best = 0; uint bi = 0; for (uint i = 0; i < u.nl; i++) { float3 c = li[i].c; float w = dot(c, float3(.3, .6, .1)) * (li[i].type > .5 ? 2.5 : 1) / (length_squared(float3(li[i].p) - p) + .6); tot += w; if (rnd(sd) * tot < w) { bi = i; pick = w; } } if (tot <= 0) return 0; const device Li &L = li[bi]; float pdf = pick / tot; float3 x, e; 
  if (L.type > .5) { x = float3(L.p) + float3(L.u) * (rnd(sd) * 2 - 1) + float3(L.v) * (rnd(sd) * 2 - 1); float3 nn = normalize(cross(float3(L.u), float3(L.v))); l = x - p; float d2 = max(length_squared(l), .1); l = normalize(l); float cl = max(0.0, dot(-l, nn)); e = float3(L.c) * cl * 4 * length(float3(L.u)) * length(float3(L.v)) / d2; }
  else { float3 j = float3(rnd(sd), rnd(sd), rnd(sd)) * 2 - 1; x = float3(L.p) + j * L.r; l = x - p; float d2 = max(length_squared(l), .05); l = normalize(l); e = float3(L.c) / d2; }
  if (!vol && dot(n, l) <= 0) return 0; float d = length(x - p); if (blocked(acc, cards, al, u.nc, p + (vol ? float3(0) : n * .004), l, d - L.skip, skipCard)) return 0; return e / pdf; }
kernel void render(primitive_acceleration_structure acc [[buffer(0)]], const device V *vs [[buffer(1)]], const device Tr *tr [[buffer(2)]], const device Li *li [[buffer(3)]], constant Card *cards [[buffer(4)]], const device float *al [[buffer(5)]], constant U &u [[buffer(6)]], device float4 *out [[buffer(7)]], device float4 *aux [[buffer(8)]], uint2 px [[thread_position_in_grid]]) {
  uint idx = px.y * u.W + px.x; uint sd = (idx * 9781u + u.frame * 6271u) * 26699u + 77u; pcg(sd); float4 acc4 = 0; IS is; is.assume_geometry_type(geometry_type::triangle); is.force_opacity(forced_opacity::opaque);
  for (uint k = 0; k < u.spp; k++) {
    bool first = u.frame == 0 && k == 0 && u.mode == 0; float2 jt = first ? float2(.5) : float2(rnd(sd), rnd(sd)); float3 o = u.cam.xyz, d = normalize(float3((px.x + jt.x - u.W * .5 - u.view.x) / u.cam.w, -(px.y + jt.y - u.H * .5 - u.view.y) / u.cam.w, -1)), L = 0, T = 1; float al4 = 1; int startCard = -1; bool spec = true;
    if (u.mode > 0) { int ci = u.mode - 1; float t; if (!cardHit(cards[ci], al, o, d, 1e9, t)) continue; ray r; r.origin = o; r.direction = d; r.min_distance = .01; r.max_distance = t; if (is.intersect(r, acc).type != intersection_type::none) continue; float2 uv = cardUV(cards[ci], o, d, t); float3 p = o + d * t, n = normalize(float3((uv.x - .5) * 1.7, .35 - uv.y * .3, .8)), l; float3 E = light(acc, li, u, cards, al, p, n, false, ci, sd, l); E *= max(0.0, dot(n, l)); E += u.env.xyz * 3; acc4 += float4(E, 1); continue; }
    for (int b = 0; b < 6; b++) { ray r; r.origin = o; r.direction = d; r.min_distance = .002; r.max_distance = 1000; auto h = is.intersect(r, acc); float ht = h.type == intersection_type::none ? 60.0 : h.distance;
      if (b > 0) { int hc = -1; for (uint i = 0; i < u.nc; i++) { float t; if (cardHit(cards[i], al, o, d, ht, t)) { ht = t; hc = i; } } if (hc >= 0) { float3 p = o + d * ht, n = float3(0, 0, d.z > 0 ? -1 : 1), l; float3 e = light(acc, li, u, cards, al, p, n, false, hc, sd, l); L += T * float3(cards[hc].col) * e * max(0.0, dot(n, l)) / 3.14159; break; } }
      if (u.fog.x > 0 && b < 2) { float tf = min(ht, 14.0) * rnd(sd); float3 p = o + d * tf, l; float3 e = light(acc, li, u, cards, al, p, 0, true, -1, sd, l); float g = .55, ct = dot(d, l), ph = .0796 * (1 - g * g) / pow(1 + g * g - 2 * g * ct, 1.5); L += T * min(e, 40.0) * u.fog.x * (.5 + 1.0 * vn(p * 1.4)) * min(ht, 14.0) * (ph + .04); }
      if (h.type == intersection_type::none) { L += T * u.env.xyz; break; }
      uint t = h.primitive_id; float2 bc = h.triangle_barycentric_coord; float w0 = 1 - bc.x - bc.y; const device V &A = vs[t * 3], &B = vs[t * 3 + 1], &C = vs[t * 3 + 2]; float3 p = o + d * ht, n = normalize(float3(A.n) * w0 + float3(B.n) * bc.x + float3(C.n) * bc.y), q = float3(A.q) * w0 + float3(B.q) * bc.x + float3(C.q) * bc.y; if (dot(n, d) > 0) n = -n;
      S s = surf(int(tr[t].mat), tr[t].seed, float3(tr[t].tint), q, p, n); if (dot(s.n, d) > -.02) s.n = n;
      if (first && b == 0) aux[idx] = float4(ht, n.x, n.y, tr[t].seed + tr[t].mat * 10); if (first && b == 0) aux[idx + u.W * u.H] = float4(p, n.z);
      if (s.portal) { if (b == 0) al4 = 0; break; } if (any(s.emi > 0)) { if (b == 0 || spec) L += T * s.emi; if (int(tr[t].mat) == 8) break; }
      float3 l, e = light(acc, li, u, cards, al, p, s.n, false, -1, sd, l); float nl = max(0.0, dot(s.n, l)); if (nl > 0) { float3 hv = normalize(l - d); float a = max(4.0, 2 / (s.rough * s.rough + .01)); float sp = pow(max(0.0, dot(s.n, hv)), a) * (a + 2) * .08; float3 f0 = s.metal > 0 ? s.alb : float3(s.ks); float3 c = (s.alb * (1 - s.metal * .75) / 3.14159 + f0 * sp) * e * nl; L += T * (b == 0 ? min(c, 24.0) : min(c, 5.0)); }
      float fr = s.ks + (1 - s.ks) * pow(1 - max(0.0, dot(-d, s.n)), 5.0) * (s.rough < .3 ? 1.0 : .15); if (rnd(sd) < clamp(fr, 0.0, .9)) { d = normalize(reflect(d, s.n) + (float3(rnd(sd), rnd(sd), rnd(sd)) - .5) * s.rough * 1.2); if (dot(d, n) <= 0) break; T *= s.metal > 0 ? s.alb : float3(1); spec = s.rough < .2; }
      else { float z = rnd(sd) * 2 - 1, ph = rnd(sd) * 6.2831853, rr = sqrt(1 - z * z); d = normalize(s.n + float3(rr * cos(ph), rr * sin(ph), z) * .999); T *= s.alb * (1 - s.metal * .7); spec = false; }
      o = p + n * .004; if (b > 1) { float m = max(T.x, max(T.y, T.z)); if (rnd(sd) > m) break; T /= m; } }
    acc4 += float4(min(L, 30.0), al4); }
  out[idx] += acc4; }
"""
