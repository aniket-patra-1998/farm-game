// Quadric edge-collapse simplification (Garland & Heckbert): fewer triangles where the surface is flat, the
// silhouette kept. Built and loaded by qem.py; offline only (the art tool).
#include <stdlib.h>
#include <string.h>
#include <math.h>

typedef struct { double q[10]; } Quad;          // symmetric 4x4: a2 ab ac ad b2 bc bd c2 cd d2
typedef struct { double cost; int a, b, va, vb; double p[3]; } Item;
typedef struct { int *f; int n, cap; } List;

static double *P; static int *F; static int *dead_f; static int *dead_v, *ver;
static Quad *Q; static List *vf;
static Item *heap; static int hn, hcap;

static void push_list(List *l, int x) {
    if (l->n == l->cap) { l->cap = l->cap ? l->cap * 2 : 8; l->f = realloc(l->f, sizeof(int) * l->cap); }
    l->f[l->n++] = x;
}
static void qadd(Quad *a, const Quad *b) { for (int i = 0; i < 10; i++) a->q[i] += b->q[i]; }
static double qeval(const Quad *q, const double *v) {
    double x = v[0], y = v[1], z = v[2]; const double *a = q->q;
    return a[0]*x*x + 2*a[1]*x*y + 2*a[2]*x*z + 2*a[3]*x + a[4]*y*y + 2*a[5]*y*z + 2*a[6]*y + a[7]*z*z + 2*a[8]*z + a[9];
}
static void hswap(int i, int j) { Item t = heap[i]; heap[i] = heap[j]; heap[j] = t; }
static void hpush(Item it) {
    if (hn == hcap) { hcap = hcap ? hcap * 2 : 1024; heap = realloc(heap, sizeof(Item) * hcap); }
    int i = hn++; heap[i] = it;
    while (i > 0 && heap[(i - 1) / 2].cost > heap[i].cost) { hswap(i, (i - 1) / 2); i = (i - 1) / 2; }
}
static Item hpop(void) {
    Item top = heap[0]; heap[0] = heap[--hn]; int i = 0;
    for (;;) {
        int l = 2 * i + 1, r = l + 1, m = i;
        if (l < hn && heap[l].cost < heap[m].cost) m = l;
        if (r < hn && heap[r].cost < heap[m].cost) m = r;
        if (m == i) break; hswap(i, m); i = m;
    }
    return top;
}
static void fnormal(int f, const double *pa, int va, double *n) {   // a face's normal, with va moved to pa
    double p[3][3];
    for (int k = 0; k < 3; k++) { int v = F[3*f+k]; const double *s = (v == va) ? pa : P + 3*v; memcpy(p[k], s, 24); }
    double u[3] = {p[1][0]-p[0][0], p[1][1]-p[0][1], p[1][2]-p[0][2]}, w[3] = {p[2][0]-p[0][0], p[2][1]-p[0][1], p[2][2]-p[0][2]};
    n[0] = u[1]*w[2]-u[2]*w[1]; n[1] = u[2]*w[0]-u[0]*w[2]; n[2] = u[0]*w[1]-u[1]*w[0];
}
static void plan(int a, int b) {
    Quad q = Q[a]; qadd(&q, &Q[b]); const double *m = q.q; Item it; it.a = a; it.b = b; it.va = ver[a]; it.vb = ver[b];
    // the best point: solve the 3x3 system; fall back to the ends and the middle
    double A[9] = {m[0], m[1], m[2], m[1], m[4], m[5], m[2], m[5], m[7]}, B[3] = {-m[3], -m[6], -m[8]};
    double det = A[0]*(A[4]*A[8]-A[5]*A[7]) - A[1]*(A[3]*A[8]-A[5]*A[6]) + A[2]*(A[3]*A[7]-A[4]*A[6]);
    double best[3], bc = 1e300, c;
    if (fabs(det) > 1e-12) {
        double x[3];
        x[0] = (B[0]*(A[4]*A[8]-A[5]*A[7]) - A[1]*(B[1]*A[8]-A[5]*B[2]) + A[2]*(B[1]*A[7]-A[4]*B[2])) / det;
        x[1] = (A[0]*(B[1]*A[8]-A[5]*B[2]) - B[0]*(A[3]*A[8]-A[5]*A[6]) + A[2]*(A[3]*B[2]-B[1]*A[6])) / det;
        x[2] = (A[0]*(A[4]*B[2]-B[1]*A[7]) - A[1]*(A[3]*B[2]-B[1]*A[6]) + B[0]*(A[3]*A[7]-A[4]*A[6])) / det;
        // keep it near the edge (a far point is a sign of a nearly flat quadric)
        double mid[3], len = 0, d = 0;
        for (int k = 0; k < 3; k++) { mid[k] = 0.5*(P[3*a+k]+P[3*b+k]); len += pow(P[3*a+k]-P[3*b+k], 2); d += pow(x[k]-mid[k], 2); }
        if (d < 4 * len) { bc = qeval(&q, x); memcpy(best, x, 24); }
    }
    double cand[3][3];
    for (int k = 0; k < 3; k++) { cand[0][k] = P[3*a+k]; cand[1][k] = P[3*b+k]; cand[2][k] = 0.5*(P[3*a+k]+P[3*b+k]); }
    for (int j = 0; j < 3; j++) { c = qeval(&q, cand[j]); if (c < bc) { bc = c; memcpy(best, cand[j], 24); } }
    it.cost = bc; memcpy(it.p, best, 24); hpush(it);
}
static int shares(int f, int v) { return F[3*f] == v || F[3*f+1] == v || F[3*f+2] == v; }
// Collapsing a-b keeps the surface whole: their only shared neighbours are the two faces' third corners.
static int link_ok(int a, int b) {
    int common = 0;
    for (int i = 0; i < vf[a].n; i++) { int f = vf[a].f[i]; if (dead_f[f]) continue;
        for (int k = 0; k < 3; k++) { int v = F[3*f+k]; if (v == a || v == b) continue;
            int seen = 0; for (int j = 0; j < vf[b].n && !seen; j++) { int g = vf[b].f[j]; if (!dead_f[g] && shares(g, v)) seen = 1; }
            if (seen) common++; } }
    return common <= 4;   // (each shared neighbour counted once per face of a it lies in: two faces, two each)
}
static int flips(int a, int b, const double *p) {
    for (int s = 0; s < 2; s++) { int v = s ? b : a;
        for (int i = 0; i < vf[v].n; i++) { int f = vf[v].f[i]; if (dead_f[f] || (shares(f, a) && shares(f, b))) continue;
            double n0[3], n1[3]; fnormal(f, P + 3*v, v, n0); fnormal(f, p, v, n1);
            double l0 = sqrt(n0[0]*n0[0]+n0[1]*n0[1]+n0[2]*n0[2]), l1 = sqrt(n1[0]*n1[0]+n1[1]*n1[1]+n1[2]*n1[2]);
            if (l1 < 1e-14 || (n0[0]*n1[0]+n0[1]*n1[1]+n0[2]*n1[2]) < 0.3 * l0 * l1) return 1; } }
    return 0;
}

// V: nv*3, T: nt*3 (changed in place); returns the triangles left. Dead points are marked in vkeep (0/1).
// hold (or NULL): for each triangle's three sides (first to second corner and so on), how strongly the line is held
// where it is (a border between two colours). src: which triangle each one left was.
int simplify(double *V, int nv, int *T, int nt, int target, int *vkeep, const double *hold, int *src) {
    P = V; F = T; Q = calloc(nv, sizeof(Quad)); vf = calloc(nv, sizeof(List));
    dead_f = calloc(nt, sizeof(int)); dead_v = calloc(nv, sizeof(int)); ver = calloc(nv, sizeof(int)); hn = 0;
    for (int f = 0; f < nt; f++) {
        double n[3]; fnormal(f, NULL, -1, n); double l = sqrt(n[0]*n[0]+n[1]*n[1]+n[2]*n[2]);
        for (int k = 0; k < 3; k++) push_list(&vf[F[3*f+k]], f);
        if (l < 1e-14) continue;
        double area = 0.5 * l; for (int k = 0; k < 3; k++) n[k] /= l;
        double d = -(n[0]*P[3*F[3*f]] + n[1]*P[3*F[3*f]+1] + n[2]*P[3*F[3*f]+2]);
        double pl[4] = {n[0], n[1], n[2], d}; Quad q; int i = 0;
        for (int r = 0; r < 4; r++) for (int c = r; c < 4; c++) q.q[i++] = pl[r] * pl[c] * area;
        for (int k = 0; k < 3; k++) qadd(&Q[F[3*f+k]], &q);
        if (hold) for (int k = 0; k < 3; k++) if (hold[3*f+k] > 0) {   // a wall standing on the side, square to the skin
            const double *a = P + 3*F[3*f+k], *b = P + 3*F[3*f+(k+1)%3]; double e[3] = {b[0]-a[0], b[1]-a[1], b[2]-a[2]}, m[3];
            m[0] = e[1]*n[2]-e[2]*n[1]; m[1] = e[2]*n[0]-e[0]*n[2]; m[2] = e[0]*n[1]-e[1]*n[0];
            double ml = sqrt(m[0]*m[0]+m[1]*m[1]+m[2]*m[2]); if (ml < 1e-14) continue;
            for (int j = 0; j < 3; j++) m[j] /= ml;
            double w[4] = {m[0], m[1], m[2], -(m[0]*a[0]+m[1]*a[1]+m[2]*a[2])}; Quad h; int c0 = 0;
            for (int r = 0; r < 4; r++) for (int c = r; c < 4; c++) h.q[c0++] = w[r] * w[c] * ml * ml * hold[3*f+k];
            qadd(&Q[F[3*f+k]], &h); qadd(&Q[F[3*f+(k+1)%3]], &h);
        }
    }
    for (int f = 0; f < nt; f++) for (int k = 0; k < 3; k++) { int a = F[3*f+k], b = F[3*f+(k+1)%3]; if (a < b) plan(a, b); }
    int alive = nt;
    while (alive > target && hn > 0) {
        Item it = hpop(); int a = it.a, b = it.b;
        if (dead_v[a] || dead_v[b] || ver[a] != it.va || ver[b] != it.vb) continue;
        if (!link_ok(a, b) || flips(a, b, it.p)) continue;
        memcpy(P + 3*a, it.p, 24); qadd(&Q[a], &Q[b]); dead_v[b] = 1; ver[a]++;
        for (int i = 0; i < vf[b].n; i++) { int f = vf[b].f[i]; if (dead_f[f]) continue;
            if (shares(f, a)) { dead_f[f] = 1; alive--; continue; }
            for (int k = 0; k < 3; k++) if (F[3*f+k] == b) F[3*f+k] = a;
            push_list(&vf[a], f); }
        // fresh plans for a's edges (its old ones are stale: its version moved on)
        for (int i = 0; i < vf[a].n; i++) { int f = vf[a].f[i]; if (dead_f[f]) continue;
            for (int k = 0; k < 3; k++) { int v = F[3*f+k]; if (v != a) plan(a < v ? a : v, a < v ? v : a); } }
    }
    int w = 0;
    for (int f = 0; f < nt; f++) if (!dead_f[f]) { memmove(T + 3*w, T + 3*f, 12); if (src) src[w] = f; w++; }
    for (int v = 0; v < nv; v++) vkeep[v] = !dead_v[v];
    for (int v = 0; v < nv; v++) free(vf[v].f);
    free(vf); free(Q); free(dead_f); free(dead_v); free(ver); free(heap); heap = NULL; hcap = 0;
    return w;
}
