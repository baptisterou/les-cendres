// Calcul de la lumière d'une carte : soleil, ciel, lampes et rebonds (lancer de rayons avec Embree).
// Produit la lightmap, la lumière par sommet, le volume de lumière dans l'air et la visibilité par case.
// g++ -std=c++17 -O3 -march=native -o /tmp/lumiere tools/batir/lumiere.cpp -lembree4 -pthread
#include <embree4/rtcore.h>
#include <atomic>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <algorithm>
#include <functional>
#include <map>
#include <string>
#include <thread>
#include <vector>
using namespace std;

struct V { float x = 0, y = 0, z = 0; };
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static V operator*(V a, V b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static V norm(V a) { float l = sqrtf(dot(a, a)); return l > 1e-12f ? a * (1 / l) : V{0, 1, 0}; }
static float lum(V a) { return a.x * .3f + a.y * .55f + a.z * .15f; }
struct Rng {
  uint32_t s;
  explicit Rng(uint32_t k) { s = k * 747796405u + 2891336453u; next(); next(); }
  uint32_t next() { s = s * 747796405u + 2891336453u; uint32_t w = ((s >> ((s >> 28) + 4)) ^ s) * 277803737u; return (w >> 22) ^ w; }
  float f() { return (next() >> 8) * (1.f / 16777216.f); }
};
static void base(V n, V &t, V &b) {
  float s = n.z >= 0 ? 1.f : -1.f, a = -1 / (s + n.z), c = n.x * n.y * a;
  t = {1 + s * n.x * n.x * a, s * c, -s * n.x};
  b = {c, s + n.y * n.y * a, -n.y};
}

static map<string, vector<float>> conf;
static float cf(const char *k, float d, size_t i = 0) { auto it = conf.find(k); return it == conf.end() || it->second.size() <= i ? d : it->second[i]; }
static V cv(const char *k, V d) { return {cf(k, d.x, 0), cf(k, d.y, 1), cf(k, d.z, 2)}; }

static vector<float> S, P, D, G, CH, LA;
static vector<int> Si, Pi, Di, Gi, cS, cP, cD;
static int nS, nSi, nP, nPi, nD, nDi, nG, nGi, nC, nL;
static const int LS = 21, LP = 18, LD = 17, LG = 16;
static vector<uint8_t> alpha_;
static vector<float> albedo;
static V soleil, csol, zenith, horizon, sol_, lueur;
static float douceur, gainCiel = 1, gainAlb = 1;
static RTCDevice dev;
static RTCScene scene;

struct Chart { int x, y, w, h; float d; V o, u, v, n; float u0, v0; };
static vector<Chart> charts;
static int AW = 4096, AH = 0;
static vector<V> lm, lmDirect, lmDir;
static vector<uint8_t> couvert;
static vector<V> eP, eD, eG;       // lumière par sommet
static vector<V> dP, dD, dG;

template <class F> static void para(int64_t n, int lot, F f) {
  atomic<int64_t> k{0};
  vector<thread> th;
  int nt = max(1u, thread::hardware_concurrency());
  for (int t = 0; t < nt; t++) th.emplace_back([&] {
    for (;;) { int64_t a = k.fetch_add(lot); if (a >= n) break; for (int64_t i = a; i < min(n, a + lot); i++) f(i); }
  });
  for (auto &x : th) x.join();
}
static chrono::steady_clock::time_point t0_ = chrono::steady_clock::now();
static void dire(const char *m) { printf("%6.1f s  %s\n", chrono::duration<float>(chrono::steady_clock::now() - t0_).count(), m); fflush(stdout); }

static void filtre(const RTCFilterFunctionNArguments *a) {
  if (a->N != 1 || a->valid[0] != -1) return;
  RTCHit *h = (RTCHit *)a->hit;
  if (h->geomID != 2) return;
  const int *t = &Di[h->primID * 3];
  float u = h->u, v = h->v, w = 1 - u - v;
  float x = D[t[0] * LD + 9] * w + D[t[1] * LD + 9] * u + D[t[2] * LD + 9] * v;
  float y = D[t[0] * LD + 10] * w + D[t[1] * LD + 10] * u + D[t[2] * LD + 10] * v;
  int ix = min(1023, max(0, int(x * 1024))), iy = min(1023, max(0, int(y * 1024)));
  if (alpha_[iy * 1024 + ix] < 110) a->valid[0] = 0;
}
struct Touche { bool ok; int g, p; float u, v, t; bool dos; };
static Touche lance(V o, V d, float tmax = 1e9f) {
  RTCRayHit r;
  r.ray = {o.x, o.y, o.z, 1e-4f, d.x, d.y, d.z, 0, tmax, 0xffffffffu, 0, 0};
  r.hit.geomID = RTC_INVALID_GEOMETRY_ID; r.hit.instID[0] = RTC_INVALID_GEOMETRY_ID;
  RTCIntersectArguments a; rtcInitIntersectArguments(&a); a.filter = filtre;
  rtcIntersect1(scene, &r, &a);
  if (r.hit.geomID == RTC_INVALID_GEOMETRY_ID) return {false, 0, 0, 0, 0, 0, false};
  float nd = r.hit.Ng_x * d.x + r.hit.Ng_y * d.y + r.hit.Ng_z * d.z;
  return {true, (int)r.hit.geomID, (int)r.hit.primID, r.hit.u, r.hit.v, r.ray.tfar, r.hit.geomID != 2 && nd > 0};
}
static bool libre(V o, V d, float tmax = 1e9f) {
  RTCRay r = {o.x, o.y, o.z, 1e-4f, d.x, d.y, d.z, 0, tmax, 0xffffffffu, 0, 0};
  RTCOccludedArguments a; rtcInitOccludedArguments(&a); a.filter = filtre;
  rtcOccluded1(scene, &r, &a);
  return r.tfar >= 0;
}
static V ciel(V d) {
  float h = d.y;
  if (h < 0) { float k = min(1.f, -h * 6); return (horizon * (1 - k) + sol_ * k) * gainCiel; }
  float k = powf(h, .55f);
  V c = horizon * (1 - k) + zenith * k;
  float s = max(0.f, dot(d, soleil));
  return c * gainCiel + lueur * (powf(s, 6) * .35f + powf(s, 48) * .8f);
}
static V melAlb(const float *q, int ia) {
  int a = q[ia], b = q[ia + 1]; float m = min(1.f, q[ia + 2] * .9f);
  V A = {albedo[a * 3] * q[ia + 3], albedo[a * 3 + 1] * q[ia + 4], albedo[a * 3 + 2] * q[ia + 5]};
  V B = {albedo[b * 3], albedo[b * 3 + 1], albedo[b * 3 + 2]};
  V r = (A * (1 - m) + B * m) * gainAlb;
  return {min(.86f, r.x), min(.86f, r.y), min(.86f, r.z)};
}
// lumière renvoyée par le point touché
static V sortie(const Touche &h) {
  float w = 1 - h.u - h.v;
  if (h.g == 0) {
    const int *t = &Si[h.p * 3];
    const float *a = &S[(size_t)t[0] * LS], *b = &S[(size_t)t[1] * LS], *c = &S[(size_t)t[2] * LS];
    const Chart &k = charts[(int)a[17]];
    float x = (a[18] * w + b[18] * h.u + c[18] * h.v - k.u0) * k.d + 1, y = (a[19] * w + b[19] * h.u + c[19] * h.v - k.v0) * k.d + 1;
    int ix = k.x + min(k.w - 1, max(0, (int)x)), iy = k.y + min(k.h - 1, max(0, (int)y));
    return lm[(size_t)iy * AW + ix] * melAlb(a, 11);
  }
  if (h.g == 1) {
    const int *t = &Pi[h.p * 3];
    return (eP[t[0]] * w + eP[t[1]] * h.u + eP[t[2]] * h.v) * melAlb(&P[(size_t)t[0] * LP], 11);
  }
  const int *t = &Di[h.p * 3];
  const float *q = &D[(size_t)t[0] * LD];
  return (eD[t[0]] * w + eD[t[1]] * h.u + eD[t[2]] * h.v) * V{.34f * q[11], .37f * q[12], .27f * q[13]};
}
static V versSoleil(Rng &r) {
  V t, b; base(soleil, t, b);
  float a = r.f() * 6.2831853f, k = sqrtf(r.f()) * douceur;
  return norm(soleil + t * (cosf(a) * k) + b * (sinf(a) * k));
}
static V direct(V p, V n, Rng &r, int ns, V &dir, bool deuxFaces) {
  V e;
  float c = dot(n, soleil);
  if (deuxFaces) c = .35f + .4f * fabsf(c);
  if (c > 0 && lum(csol) > 0) {
    int v = 0;
    int pre = min(ns, 4);
    for (int i = 0; i < pre; i++) v += libre(p, versSoleil(r));
    int tot = pre;
    if (ns > pre && v > 0 && v < pre) { for (int i = pre; i < ns; i++) v += libre(p, versSoleil(r)); tot = ns; }
    V a = csol * (c * v / tot);
    e = e + a; dir = dir + soleil * lum(a);
  }
  for (int i = 0; i < nL; i++) {
    const float *q = &LA[i * 8];
    V l = V{q[0], q[1], q[2]} - p;
    float d2 = dot(l, l);
    if (d2 > q[7] * q[7]) continue;
    float d = sqrtf(d2) + 1e-6f;
    V u = l * (1 / d);
    float nl = deuxFaces ? .5f : dot(n, u);
    if (nl <= 0) continue;
    int v = 0, tot = q[6] > .05f ? min(ns, 6) : 1;
    for (int j = 0; j < tot; j++) {
      V g = norm(V{r.f() - .5f, r.f() - .5f, r.f() - .5f}) * q[6];
      V w = l + g; float dw = sqrtf(dot(w, w));
      v += libre(p, w * (1 / dw), dw - .12f);
    }
    float f = 1 - d2 / (q[7] * q[7]);
    V a = V{q[3], q[4], q[5]} * (nl * f * f * v / tot / (d2 + .15f));
    e = e + a; dir = dir + u * lum(a);
  }
  return e;
}
static V recolte(V p, V n, uint32_t graine, int N, float &dos, V &dir, bool deuxFaces) {
  Rng r(graine);
  float ox = r.f(), oy = r.f();
  V t, b; base(n, t, b);
  V e; int d = 0;
  for (int i = 0; i < N; i++) {
    float u = ox + (i + .5f) / N, v = oy + i * .61803399f;
    u -= floorf(u); v -= floorf(v);
    V w;
    if (deuxFaces) { float z = 1 - 2 * u, s = sqrtf(max(0.f, 1 - z * z)); w = {s * cosf(6.2831853f * v), z, s * sinf(6.2831853f * v)}; }
    else { float s = sqrtf(u); w = norm(t * (s * cosf(6.2831853f * v)) + b * (s * sinf(6.2831853f * v)) + n * sqrtf(1 - u)); }
    Touche h = lance(p, w);
    if (h.ok && h.dos) { d++; continue; }
    V L = h.ok ? sortie(h) : ciel(w);
    // écrête les lucioles
    float m = lum(L); if (m > 6) L = L * (6 / m);
    e = e + L; dir = dir + w * lum(L);
  }
  dos = float(d) / N;
  dir = dir * (1.f / N);
  return e * (1.f / N);
}

static void range_() {
  vector<int> o(nC);
  for (int i = 0; i < nC; i++) o[i] = i;
  double aire = 0;
  charts.resize(nC);
  for (int i = 0; i < nC; i++) {
    const float *q = &CH[i * 14];
    Chart &c = charts[i];
    c.o = {q[0], q[1], q[2]}; c.u = {q[3], q[4], q[5]}; c.v = {q[6], q[7], q[8]}; c.n = cross(c.u, c.v);
    c.u0 = q[9]; c.v0 = q[10]; c.d = q[13];
    float mx = max(q[11] - q[9], q[12] - q[10]);
    if (mx * c.d > 1500) c.d = 1500 / mx;
    c.w = int(ceilf((q[11] - q[9]) * c.d)) + 3; c.h = int(ceilf((q[12] - q[10]) * c.d)) + 3;
    aire += double(c.w) * c.h;
  }
  AW = aire > 7e6 ? 4096 : aire > 1.8e6 ? 4096 : 2048;
  sort(o.begin(), o.end(), [](int a, int b) { return charts[a].h > charts[b].h; });
  int x = 0, y = 0, hh = 0;
  // étagères, avec comblement des fins de rangée par les petites charts
  size_t a = 0, b = o.size();
  while (a < b) {
    Chart &c = charts[o[a]];
    if (x + c.w > AW) {
      int yy = y;
      size_t k = b;
      while (k > a) {  // colonne de fin de rangée
        Chart &p = charts[o[k - 1]];
        if (x + p.w <= AW && yy + p.h <= y + hh) { p.x = x; p.y = yy; yy += p.h; k--; b = k; } else break;
      }
      if (a >= b) break;
      y += hh; x = 0; hh = 0;
      continue;
    }
    c.x = x; c.y = y; x += c.w; hh = max(hh, c.h); a++;
  }
  AH = (y + hh + 3) & ~3;
  printf("          lightmap %d x %d, remplie à %.0f %%\n", AW, AH, 100 * aire / (double(AW) * AH));
}
static void couvre() {
  couvert.assign((size_t)AW * AH, 0);
  for (int i = 0; i < nSi; i++) {
    const int *t = &Si[i * 3];
    const Chart &c = charts[(int)S[(size_t)t[0] * LS + 17]];
    float x[3], y[3];
    for (int k = 0; k < 3; k++) { x[k] = (S[(size_t)t[k] * LS + 18] - c.u0) * c.d + 1; y[k] = (S[(size_t)t[k] * LS + 19] - c.v0) * c.d + 1; }
    float A = (x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0]);
    if (fabsf(A) < 1e-9f) continue;
    int x0 = max(0, (int)floorf(min({x[0], x[1], x[2]}) - .5f)), x1 = min(c.w - 1, (int)ceilf(max({x[0], x[1], x[2]})));
    int y0 = max(0, (int)floorf(min({y[0], y[1], y[2]}) - .5f)), y1 = min(c.h - 1, (int)ceilf(max({y[0], y[1], y[2]})));
    for (int py = y0; py <= y1; py++) for (int px = x0; px <= x1; px++) {
      float qx = px + .5f, qy = py + .5f;
      float a = ((x[1] - qx) * (y[2] - qy) - (x[2] - qx) * (y[1] - qy)) / A;
      float b = ((x[2] - qx) * (y[0] - qy) - (x[0] - qx) * (y[2] - qy)) / A;
      float g = 1 - a - b;
      if (a >= -1e-4f && b >= -1e-4f && g >= -1e-4f) couvert[(size_t)(c.y + py) * AW + c.x + px] = 1;
    }
  }
}
static void etale(vector<V> &im, vector<uint8_t> valide, int tours) {
  para(nC, 16, [&](int64_t i) {
    const Chart &c = charts[i];
    vector<pair<size_t, V>> aj;
    for (int t = 0; t < tours; t++) {
      aj.clear();
      for (int y = 0; y < c.h; y++) for (int x = 0; x < c.w; x++) {
        size_t k = (size_t)(c.y + y) * AW + c.x + x;
        if (valide[k]) continue;
        V s; int n = 0;
        for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) {
          int nx = x + dx, ny = y + dy;
          if (nx < 0 || ny < 0 || nx >= c.w || ny >= c.h) continue;
          size_t q = (size_t)(c.y + ny) * AW + c.x + nx;
          if (valide[q]) { s = s + im[q]; n++; }
        }
        if (n) aj.push_back({k, s * (1.f / n)});
      }
      if (aj.empty()) break;
      for (auto &a : aj) { im[a.first] = a.second; valide[a.first] = 1; }
    }
  });
}
static void lisse(vector<V> &im, const vector<uint8_t> &valide, int passes, float sigma) {
  for (int p = 0; p < passes; p++) {
    vector<V> av = im;
    int pas = 1 << p;
    para(nC, 16, [&](int64_t i) {
      const Chart &c = charts[i];
      static const float k[3] = {.375f, .25f, .0625f};
      for (int y = 0; y < c.h; y++) for (int x = 0; x < c.w; x++) {
        size_t q = (size_t)(c.y + y) * AW + c.x + x;
        if (!valide[q]) continue;
        float l0 = lum(av[q]); V s; float ps = 0;
        for (int dy = -2; dy <= 2; dy++) for (int dx = -2; dx <= 2; dx++) {
          int nx = x + dx * pas, ny = y + dy * pas;
          if (nx < 0 || ny < 0 || nx >= c.w || ny >= c.h) continue;
          size_t r = (size_t)(c.y + ny) * AW + c.x + nx;
          if (!valide[r]) continue;
          float dl = (lum(av[r]) - l0) / (sigma * (l0 + .02f));
          float w = k[abs(dx)] * k[abs(dy)] * expf(-dl * dl);
          s = s + av[r] * w; ps += w;
        }
        im[q] = s * (1 / ps);
      }
    });
  }
}
static void sommets(const vector<float> &Q, int L, const vector<int> &I, int nv, vector<V> &E, vector<V> &Dir, int N, int passe, bool deux) {
  vector<V> sortieE(nv); vector<V> sd(nv); vector<uint8_t> ok(nv);
  para(nv, 256, [&](int64_t i) {
    const float *q = &Q[i * L];
    V n = {q[3], q[4], q[5]}, p = V{q[0], q[1], q[2]} + n * .015f;
    Rng r(i * 31 + passe * 977 + 5);
    float dos; V d, d2;
    V e = recolte(p, n, i * 7919 + passe * 104729 + 13, N, dos, d, deux);
    V s = direct(p, n, r, 8, d2, deux);
    ok[i] = dos < .35f;
    sortieE[i] = e + s; sd[i] = d + d2;
  });
  // les sommets enfouis prennent la lumière de leurs voisins
  for (int t = 0; t < 3; t++) {
    vector<V> s(nv), sD(nv); vector<int> n(nv, 0);
    for (size_t k = 0; k + 2 < I.size(); k += 3) for (int a = 0; a < 3; a++) {
      int v = I[k + a]; if (ok[v]) continue;
      for (int b = 0; b < 3; b++) { int w = I[k + b]; if (ok[w]) { s[v] = s[v] + sortieE[w]; sD[v] = sD[v] + sd[w]; n[v]++; } }
    }
    for (int v = 0; v < nv; v++) if (!ok[v] && n[v]) { sortieE[v] = s[v] * (.8f / n[v]); sd[v] = sD[v] * (1.f / n[v]); ok[v] = 1; }
  }
  E.swap(sortieE); Dir.swap(sd);
}
static uint8_t code(float v, float bruit) {  // puissance 1/4, échelle 0..8
  float x = powf(min(1.f, max(0.f, v) / 8.f), .25f) * 255 + bruit;
  return (uint8_t)min(255.f, max(0.f, x));
}
static void ecris(const string &f, const void *d, size_t n) { FILE *o = fopen(f.c_str(), "wb"); fwrite(d, 1, n, o); fclose(o); }
static void ecrisSommets(const string &f, const vector<V> &E, const vector<V> &Dir) {
  vector<uint8_t> o(E.size() * 8);
  for (size_t i = 0; i < E.size(); i++) {
    Rng r(i + 3);
    uint8_t *q = &o[i * 8];
    q[0] = code(E[i].x, r.f()); q[1] = code(E[i].y, r.f()); q[2] = code(E[i].z, r.f()); q[3] = 255;
    float l = lum(E[i]) + 1e-5f;
    V d = Dir[i] * (1 / l); float m = sqrtf(dot(d, d)); if (m > 1) d = d * (1 / m);
    q[4] = uint8_t(d.x * 127 + 128); q[5] = uint8_t(d.y * 127 + 128); q[6] = uint8_t(d.z * 127 + 128); q[7] = 255;
  }
  ecris(f, o.data(), o.size());
}

int main(int argc, char **argv) {
  string dos = argv[1];
  { FILE *f = fopen((dos + "/conf.txt").c_str(), "r"); char l[4096];
    while (fgets(l, sizeof l, f)) { char *p = strtok(l, " \n"); if (!p) continue; string k = p; vector<float> v; while ((p = strtok(nullptr, " \n"))) v.push_back(atof(p)); conf[k] = v; }
    fclose(f); }
  { FILE *f = fopen((dos + "/monde.bin").c_str(), "rb"); int h[10]; if (fread(h, 4, 10, f) != 10) return 1;
    nS = h[0]; nSi = h[1]; nP = h[2]; nPi = h[3]; nD = h[4]; nDi = h[5]; nG = h[6]; nGi = h[7]; nC = h[8]; nL = h[9];
    auto lf = [&](vector<float> &v, size_t n) { v.resize(n); if (n && fread(v.data(), 4, n, f) != n) exit(1); };
    auto li = [&](vector<int> &v, size_t n) { v.resize(n); if (n && fread(v.data(), 4, n, f) != n) exit(1); };
    lf(S, (size_t)nS * LS); li(Si, (size_t)nSi * 3); lf(P, (size_t)nP * LP); li(Pi, (size_t)nPi * 3); lf(D, (size_t)nD * LD); li(Di, (size_t)nDi * 3);
    lf(G, (size_t)nG * LG); li(Gi, (size_t)nGi * 3); lf(CH, (size_t)nC * 14); lf(LA, (size_t)nL * 8); fclose(f); }
  { alpha_.resize(1024 * 1024); FILE *f = fopen((dos + "/alpha.bin").c_str(), "rb"); if (fread(alpha_.data(), 1, alpha_.size(), f) != alpha_.size()) return 1; fclose(f); }
  { auto li = [&](const char *n, vector<int> &v, size_t k) { v.resize(k); FILE *f = fopen((dos + n).c_str(), "rb"); if (k && fread(v.data(), 4, k, f) != k) exit(1); fclose(f); };
    li("/cS.bin", cS, nSi); li("/cP.bin", cP, nPi); li("/cD.bin", cD, nDi); }
  albedo = conf["albedo"];
  soleil = norm(cv("soleil", {.4f, .5f, .3f})); csol = cv("couleur_soleil", {4, 3.4f, 2.6f});
  zenith = cv("zenith", {.3f, .45f, .75f}); horizon = cv("horizon", {.8f, .8f, .8f}); sol_ = cv("sol", {.1f, .1f, .08f}); lueur = cv("lueur", {1, .8f, .5f});
  douceur = cf("douceur", .012f);
  gainCiel = cf("gain_ciel", 2.2f); gainAlb = cf("gain_rebond", 1.6f);
  float ql = cf("qualite", 1);
  printf("          S %d tri, P %d tri, D %d tri, G %d tri, %d charts, %d lampes\n", nSi, nPi, nDi, nGi, nC, nL);

  dev = rtcNewDevice(nullptr);
  scene = rtcNewScene(dev);
  auto geo = [&](int id, const vector<float> &v, int L, int nv, const vector<int> &ix, int nt) {
    RTCGeometry g = rtcNewGeometry(dev, RTC_GEOMETRY_TYPE_TRIANGLE);
    float *q = (float *)rtcSetNewGeometryBuffer(g, RTC_BUFFER_TYPE_VERTEX, 0, RTC_FORMAT_FLOAT3, 12, max(1, nv));
    for (int i = 0; i < nv; i++) memcpy(q + i * 3, &v[(size_t)i * L], 12);
    unsigned *t = (unsigned *)rtcSetNewGeometryBuffer(g, RTC_BUFFER_TYPE_INDEX, 0, RTC_FORMAT_UINT3, 12, max(1, nt));
    if (nt) memcpy(t, ix.data(), (size_t)nt * 12);
    if (id == 2) rtcSetGeometryEnableFilterFunctionFromArguments(g, true);
    rtcCommitGeometry(g); rtcAttachGeometryByID(scene, g, id); rtcReleaseGeometry(g);
  };
  geo(0, S, LS, nS, Si, nSi); geo(1, P, LP, nP, Pi, nPi); geo(2, D, LD, nD, Di, nDi);
  rtcCommitScene(scene);
  dire("scène prête");
  range_(); couvre();
  size_t nt = (size_t)AW * AH;
  lm.assign(nt, {}); lmDirect.assign(nt, {}); lmDir.assign(nt, {});
  eP.assign(nP, {}); eD.assign(nD, {}); eG.assign(nG, {});
  vector<int> deQui(nt, -1);
  for (int i = 0; i < nC; i++) for (int y = 0; y < charts[i].h; y++) for (int x = 0; x < charts[i].w; x++) deQui[(size_t)(charts[i].y + y) * AW + charts[i].x + x] = i;
  auto lieu = [&](size_t k) { const Chart &c = charts[deQui[k]]; float x = (float(k % AW - c.x) - .5f) / c.d + c.u0, y = (float(k / AW - c.y) - .5f) / c.d + c.v0; return c.o + c.u * x + c.v * y + c.n * .012f; };
  vector<uint8_t> valide = couvert;
  vector<V> dirSol(nt);
  para(nt, 4096, [&](int64_t k) {
    if (!couvert[k]) return;
    const Chart &c = charts[deQui[k]]; Rng r(k * 13 + 7); V d, e;
    // quatre points par texel : ombres nettes sans crénelage
    V p = lieu(k);
    for (int j = 0; j < 4; j++) { V q = p + c.u * ((j % 2 - .5f) * .5f / c.d) + c.v * ((j / 2 - .5f) * .5f / c.d); e = e + direct(q, c.n, r, 6, d, false) * .25f; }
    lmDirect[k] = e; dirSol[k] = d * .25f;
  });
  dire("lumière directe");
  lm = lmDirect; etale(lm, valide, 2);
  sommets(P, LP, Pi, nP, eP, dP, max(4, int(12 * ql)), 0, false);
  sommets(D, LD, Di, nD, eD, dD, max(4, int(10 * ql)), 0, true);
  dire("sommets, passe 1");
  int R[3] = {max(8, int(32 * ql)), max(8, int(40 * ql)), max(16, int(160 * ql))};
  for (int passe = 0; passe < 3; passe++) {
    vector<V> ind(nt), dir(nt);
    valide = couvert;
    // les premières passes se calculent sur un damier : elles ne servent qu'aux rebonds
    para(nt, 2048, [&](int64_t k) {
      if (!couvert[k]) return;
      if (passe < 2 && ((k % AW) + (k / AW)) % 3) { valide[k] = 0; return; }
      const Chart &c = charts[deQui[k]]; float b; V d;
      ind[k] = recolte(lieu(k), c.n, uint32_t(k * 2654435761u + passe * 999983), R[passe], b, d, false);
      dir[k] = d;
      if (b > .3f) valide[k] = 0;
    });
    etale(ind, valide, passe < 2 ? 6 : 40);
    lisse(ind, couvert, passe < 2 ? 2 : 3, passe < 2 ? 1.0f : .45f);
    if (passe == 2) { etale(dir, valide, 40); lisse(dir, couvert, 2, 1.f); }
    for (size_t k = 0; k < nt; k++) { lm[k] = lmDirect[k] + ind[k]; if (passe == 2) lmDir[k] = dirSol[k] + dir[k]; }
    if (passe == 2) { // texels de bord : on étale aussi la lumière directe
      vector<uint8_t> v2 = couvert; etale(lm, v2, 4); etale(lmDir, v2, 4);
    } else etale(lm, couvert, 3);
    if (passe < 2) { sommets(P, LP, Pi, nP, eP, dP, max(4, int((passe ? 24 : 12) * ql)), passe + 1, false); sommets(D, LD, Di, nD, eD, dD, max(4, int(12 * ql)), passe + 1, true); }
    dire(passe == 0 ? "rebond 1" : passe == 1 ? "rebond 2" : "récolte finale");
  }
  sommets(P, LP, Pi, nP, eP, dP, max(8, int(80 * ql)), 9, false);
  sommets(D, LD, Di, nD, eD, dD, max(8, int(32 * ql)), 9, true);
  sommets(G, LG, Gi, nG, eG, dG, max(8, int(64 * ql)), 9, false);
  dire("sommets, finale");

  { vector<uint8_t> o(nt * 3); para(nt, 65536, [&](int64_t k) { Rng r(k + 11); float b = r.f(); o[k * 3] = code(lm[k].x, b); o[k * 3 + 1] = code(lm[k].y, r.f()); o[k * 3 + 2] = code(lm[k].z, r.f()); }); ecris(dos + "/lm.rgb", o.data(), o.size());
    int w = AW / 2, h = AH / 2; vector<uint8_t> q((size_t)w * h * 3);
    for (int y = 0; y < h; y++) for (int x = 0; x < w; x++) {
      V d; float l = 0; for (int j = 0; j < 4; j++) { size_t k = (size_t)(y * 2 + j / 2) * AW + x * 2 + j % 2; d = d + lmDir[k]; l += lum(lm[k]); }
      d = d * (1 / (l + 1e-5f)); float m = sqrtf(dot(d, d)); if (m > 1) d = d * (1 / m);
      uint8_t *p = &q[((size_t)y * w + x) * 3]; p[0] = uint8_t(d.x * 127 + 128); p[1] = uint8_t(d.y * 127 + 128); p[2] = uint8_t(d.z * 127 + 128); }
    ecris(dos + "/dir.rgb", q.data(), q.size()); }
  ecrisSommets(dos + "/eP.bin", eP, dP); ecrisSommets(dos + "/eD.bin", eD, dD); ecrisSommets(dos + "/eG.bin", eG, dG);
  { vector<float> uv((size_t)nS * 2); for (int i = 0; i < nS; i++) { const float *q = &S[(size_t)i * LS]; const Chart &c = charts[(int)q[17]];
      uv[i * 2] = (c.x + (q[18] - c.u0) * c.d + 1) / AW; uv[i * 2 + 1] = (c.y + (q[19] - c.v0) * c.d + 1) / AH; } ecris(dos + "/uv2.bin", uv.data(), uv.size() * 4); }

  // volume de lumière dans l'air
  V a = cv("vol_min", {}), b = cv("vol_max", {}); float pas = cf("vol_pas", 1);
  int vx = lroundf((b.x - a.x) / pas), vy = lroundf((b.y - a.y) / pas), vz = lroundf((b.z - a.z) / pas);
  vector<uint8_t> vol((size_t)vx * vy * vz * 4), plein((size_t)vx * vy * vz);
  vector<V> amb((size_t)vx * vy * vz); vector<float> sv((size_t)vx * vy * vz);
  int NV = max(12, int(40 * ql));
  para((int64_t)vx * vy * vz, 512, [&](int64_t k) {
    int x = k % vx, y = (k / vx) % vy, z = k / vx / vy; Rng r(k * 17 + 3);
    V e; int dosN = 0; float s = 0; int n = 0;
    for (int j = 0; j < 12; j++) s += libre(a + V{x + r.f(), y + r.f(), z + r.f()} * pas, versSoleil(r));
    V c = a + V{x + .5f, y + .5f, z + .5f} * pas;
    for (int j = 0; j < NV; j++) {
      V p = c + V{r.f() - .5f, r.f() - .5f, r.f() - .5f} * (pas * .6f);
      float q = 1 - 2 * (j + .5f) / NV, t = sqrtf(max(0.f, 1 - q * q)), g = j * 2.39996323f + r.f() * .3f;
      V d = {t * cosf(g), q, t * sinf(g)};
      Touche h = lance(p, d); if (h.ok && h.dos) { dosN++; continue; }
      V l = h.ok ? sortie(h) : ciel(d); float m = lum(l); if (m > 4) l = l * (4 / m);
      e = e + l; n++;
    }
    for (int i = 0; i < nL; i++) { const float *q = &LA[i * 8]; V l = V{q[0], q[1], q[2]} - c; float d2 = dot(l, l); if (d2 > q[7] * q[7]) continue; float d = sqrtf(d2) + 1e-4f;
      if (!libre(c, l * (1 / d), max(.01f, d - .12f))) continue; float f = 1 - d2 / (q[7] * q[7]); e = e + V{q[3], q[4], q[5]} * (n * .4f * f * f / (d2 + pas)); }
    plein[k] = dosN > NV * .35f; amb[k] = n ? e * (1.f / n) : V{}; sv[k] = s / 12;
  });
  for (int t = 0; t < 2; t++) { auto p2 = plein; auto a2 = amb; auto s2 = sv;
    para((int64_t)vx * vy * vz, 4096, [&](int64_t k) { if (!plein[k]) return; int x = k % vx, y = (k / vx) % vy, z = k / vx / vy; V e; float s = 0; int n = 0;
      for (int d = 0; d < 6; d++) { int nx = x + (d == 0) - (d == 1), ny = y + (d == 2) - (d == 3), nz = z + (d == 4) - (d == 5); if (nx < 0 || ny < 0 || nz < 0 || nx >= vx || ny >= vy || nz >= vz) continue;
        size_t q = ((size_t)nz * vy + ny) * vx + nx; if (!plein[q]) { e = e + amb[q]; s += sv[q]; n++; } }
      if (n) { a2[k] = e * (1.f / n); s2[k] = s / n; p2[k] = 0; } }); plein = p2; amb = a2; sv = s2; }
  para((int64_t)vx * vy * vz, 65536, [&](int64_t k) { Rng r(k); vol[k * 4] = code(amb[k].x, r.f()); vol[k * 4 + 1] = code(amb[k].y, r.f()); vol[k * 4 + 2] = code(amb[k].z, r.f()); vol[k * 4 + 3] = uint8_t(sv[k] * 255); });
  ecris(dos + "/vol.bin", vol.data(), vol.size());
  dire("volume");

  // visibilité : pour chaque case de vol, les blocs qu'on peut voir
  int nb = (int)cf("blocs", 1); float pc = cf("vis_pas", 8);
  int cx = ceilf((b.x - a.x) / pc), cy = ceilf((b.y - a.y) / pc), cz = ceilf((b.z - a.z) / pc);
  int oct = (nb + 7) / 8;
  vector<uint8_t> vis((size_t)cx * cy * cz * oct);
  int rayons = int(cf("vis_rayons", 24000));
  para((int64_t)cx * cy * cz, 8, [&](int64_t k) {
    int x = k % cx, y = (k / cx) % cy, z = k / cx / cy; Rng r(k * 101 + 1);
    uint8_t *m = &vis[k * oct];
    int pts = 20;
    for (int j = 0; j < pts; j++) {
      V p = a + V{x + r.f(), y + r.f(), z + r.f()} * pc; int dosN = 0;
      for (int i = 0; i < 24; i++) { V d = norm(V{r.f() - .5f, r.f() - .5f, r.f() - .5f}); Touche h = lance(p, d); dosN += h.ok && h.dos; }
      if (dosN > 9) continue;
      for (int i = 0; i < rayons / pts; i++) {
        float q = 1 - 2 * r.f(), t = sqrtf(max(0.f, 1 - q * q)), g = r.f() * 6.2831853f;
        V d = {t * cosf(g), q, t * sinf(g)}, o = p;
        for (int e = 0; e < 3; e++) {
          Touche h = lance(o, d); if (!h.ok) break;
          int c = h.g == 0 ? cS[h.p] : h.g == 1 ? cP[h.p] : cD[h.p]; m[c >> 3] |= 1 << (c & 7);
          if (h.g != 2) break;
          o = o + d * (h.t + .01f);
        }
      }
    }
  });
  ecris(dos + "/vis.bin", vis.data(), vis.size());
  dire("visibilité");
  FILE *f = fopen((dos + "/tailles.txt").c_str(), "w"); fprintf(f, "%d %d %d %d %d %d %d %d %d\n", AW, AH, vx, vy, vz, cx, cy, cz, oct); fclose(f);
}
