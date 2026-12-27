// Érosion par gouttes : creuse des ravines et dépose des cônes. usage : erosion fichier N gouttes graine
// g++ -O3 -march=native -o /tmp/erosion pc/tools/monde/erosion.cpp
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <vector>
#include <cstdint>
using namespace std;
int main(int c, char **v) {
  int N = atoi(v[2]); long G = atol(v[3]); uint32_t s = atoi(v[4]) * 2654435761u + 1;
  vector<float> h((size_t)N * N), m((size_t)N * N);
  FILE *f = fopen(v[1], "rb"); if (fread(h.data(), 4, h.size(), f) != h.size() || fread(m.data(), 4, m.size(), f) != m.size()) return 1; fclose(f);
  auto al = [&] { s ^= s << 13; s ^= s >> 17; s ^= s << 5; return (s >> 8) * (1.f / 16777216.f); };
  const int R = 3; vector<int> bx, by; vector<float> bw; float tot = 0;
  for (int y = -R; y <= R; y++) for (int x = -R; x <= R; x++) { float d = sqrtf(x * x + y * y); if (d < R) { bx.push_back(x); by.push_back(y); bw.push_back(R - d); tot += R - d; } }
  for (auto &w : bw) w /= tot;
  for (long g = 0; g < G; g++) {
    float x = 4 + al() * (N - 9), y = 4 + al() * (N - 9), dx = 0, dy = 0, vit = 1, eau = 1, sed = 0;
    for (int t = 0; t < 90; t++) {
      int ix = x, iy = y; float u = x - ix, w = y - iy; size_t k = (size_t)iy * N + ix;
      if (m[k] < .01f) break;
      float a = h[k], b = h[k + 1], d = h[k + N], e = h[k + N + 1];
      float gx = (b - a) * (1 - w) + (e - d) * w, gy = (d - a) * (1 - u) + (e - b) * u;
      float h0 = a * (1 - u) * (1 - w) + b * u * (1 - w) + d * (1 - u) * w + e * u * w;
      dx = dx * .08f - gx * .92f; dy = dy * .08f - gy * .92f; float l = sqrtf(dx * dx + dy * dy); if (l < 1e-6f) break; dx /= l; dy /= l;
      float nx = x + dx, ny = y + dy; if (nx < 4 || ny < 4 || nx >= N - 5 || ny >= N - 5) break;
      int jx = nx, jy = ny; float p = nx - jx, q = ny - jy; size_t z = (size_t)jy * N + jx;
      float h1 = h[z] * (1 - p) * (1 - q) + h[z + 1] * p * (1 - q) + h[z + N] * (1 - p) * q + h[z + N + 1] * p * q, dh = h1 - h0;
      float cap = fmaxf(-dh, .02f) * vit * eau * 3.2f;
      if (sed > cap || dh > 0) { float dep = dh > 0 ? fminf(dh, sed) : (sed - cap) * .25f; sed -= dep; h[k] += dep * (1 - u) * (1 - w); h[k + 1] += dep * u * (1 - w); h[k + N] += dep * (1 - u) * w; h[k + N + 1] += dep * u * w; }
      else { float er = fminf((cap - sed) * .28f, -dh) * m[k]; for (size_t i = 0; i < bw.size(); i++) h[k + by[i] * N + bx[i]] -= er * bw[i]; sed += er; }
      vit = sqrtf(fmaxf(0, vit * vit - dh * 1.2f)); if (vit > 6) vit = 6; eau *= .985f; x = nx; y = ny;
    }
  }
  f = fopen(v[1], "wb"); fwrite(h.data(), 4, h.size(), f); fclose(f);
}
