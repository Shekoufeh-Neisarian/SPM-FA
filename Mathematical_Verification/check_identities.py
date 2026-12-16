"""Numerical verification of TMVP identities and polynomial multiplication."""
import random
print("\n=== RANDOMIZED MATHEMATICAL VERIFICATION ===")
def mat_vec_mul(A, B, q):
    n = len(A)
    return [sum(A[i][j] * B[j] for j in range(n)) % q for i in range(n)]

def tmvp2_block(A, B, q):
    m = len(A) // 2
    A0 = [[A[i][j] for j in range(m)] for i in range(m)]
    A1 = [[A[m + i][j] for j in range(m)] for i in range(m)]
    A2 = [[A[i][m + j] for j in range(m)] for i in range(m)]
    B0 = B[:m]
    B1 = B[m:]
    M1 = mat_vec_mul(A0, [(B0[i] + B1[i]) % q for i in range(m)], q)
    A2_m_A0 = [[(A2[i][j] - A0[i][j]) % q for j in range(m)] for i in range(m)]
    A1_m_A0 = [[(A1[i][j] - A0[i][j]) % q for j in range(m)] for i in range(m)]
    M2 = mat_vec_mul(A2_m_A0, B1, q)
    M3 = mat_vec_mul(A1_m_A0, B0, q)
    W0 = [(M1[i] + M2[i]) % q for i in range(m)]
    W1 = [(M1[i] + M3[i]) % q for i in range(m)]
    return W0 + W1

def tmvp3_block(A, B, q):
    m = len(A) // 3
    def blk(r, c):
        return [[A[r * m + i][c * m + j] for j in range(m)] for i in range(m)]
    A0 = blk(0, 2); A1 = blk(0, 1); A2 = blk(0, 0); A3 = blk(1, 0); A4 = blk(2, 0)
    B0, B1, B2 = B[:m], B[m:2*m], B[2*m:]
    def add_mat(*mats):
        return [[sum(M[i][j] for M in mats) % q for j in range(m)] for i in range(m)]
    P1 = mat_vec_mul(A1, [(B1[i] - B2[i]) % q for i in range(m)], q)
    P2 = mat_vec_mul(add_mat(A0, A1, A2), B2, q)
    P3 = mat_vec_mul(add_mat(A1, A2, A3), B1, q)
    P4 = mat_vec_mul(A2, [(B0[i] - B2[i]) % q for i in range(m)], q)
    P5 = mat_vec_mul(A3, [(B0[i] - B1[i]) % q for i in range(m)], q)
    P6 = mat_vec_mul(add_mat(A2, A3, A4), B0, q)
    W0 = [(P2[i] + P1[i] + P4[i]) % q for i in range(m)]
    W1 = [(P3[i] - P1[i] + P5[i]) % q for i in range(m)]
    W2 = [(P6[i] - P4[i] - P5[i]) % q for i in range(m)]
    return W0 + W1 + W2

def build_toeplitz(col, row):
    n = len(col)
    assert len(row) == n and col[0] == row[0]
    return [[col[i - j] if i >= j else row[j - i] for j in range(n)] for i in range(n)]

rng = random.Random(1397771600)
dims = [1, 2, 3, 5, 8, 12, 16]
moduli = [2, 16, 256, 8192, 65536, 4591]
t2_cases = t2_coeffs = t2_err = 0
t3_cases = t3_coeffs = t3_err = 0
for d in dims:
    for q in moduli:
        for _ in range(20):
            n2 = 2 * d
            col2 = [rng.randrange(q) for _ in range(n2)]
            row2 = [col2[0]] + [rng.randrange(q) for _ in range(n2 - 1)]
            B2 = [rng.randrange(q) for _ in range(n2)]
            A2 = build_toeplitz(col2, row2)
            r_ref = mat_vec_mul(A2, B2, q)
            r_t2 = tmvp2_block(A2, B2, q)
            t2_cases += 1; t2_coeffs += n2
            t2_err += sum(x != y for x, y in zip(r_ref, r_t2))

            n3 = 3 * d
            col3 = [rng.randrange(q) for _ in range(n3)]
            row3 = [col3[0]] + [rng.randrange(q) for _ in range(n3 - 1)]
            B3 = [rng.randrange(q) for _ in range(n3)]
            A3 = build_toeplitz(col3, row3)
            r_ref3 = mat_vec_mul(A3, B3, q)
            r_t3 = tmvp3_block(A3, B3, q)
            t3_cases += 1; t3_coeffs += n3
            t3_err += sum(x != y for x, y in zip(r_ref3, r_t3))

print(f"TMVP-2 check: cases={t2_cases}, coeffs={t2_coeffs}, mismatches={t2_err}")
print(f"TMVP-3 check: cases={t3_cases}, coeffs={t3_coeffs}, mismatches={t3_err}")

# Negacyclic arithmetic checks at q=3329 and q=8380417, n=256
neg_cases = neg_coeffs = neg_err = 0
for q in [3329, 8380417]:
    for _ in range(32):
        n = 256
        f = [rng.randrange(q) for _ in range(n)]
        g = [rng.randrange(q) for _ in range(n)]
        # Direct polynomial mul mod x^256 + 1
        c_poly = [0] * n
        for i in range(n):
            for j in range(n):
                if i + j < n:
                    c_poly[i + j] = (c_poly[i + j] + f[i] * g[j]) % q
                else:
                    c_poly[i + j - n] = (c_poly[i + j - n] - f[i] * g[j]) % q
        # Negacyclic Toeplitz matrix from Eq. (2)
        col = f[:]
        row = [f[0]] + [(-f[n - k]) % q for k in range(1, n)]
        A = build_toeplitz(col, row)
        c_mat = mat_vec_mul(A, g, q)
        c_t2 = tmvp2_block(A, g, q)
        neg_cases += 1; neg_coeffs += n
        neg_err += sum(not (a == b == c) for a, b, c in zip(c_poly, c_mat, c_t2))
print(f"Negacyclic multiplication check: cases={neg_cases}, coeffs={neg_coeffs}, mismatches={neg_err}")

# Numerical check of zero-padding for the retained cyclic output coefficients.
pad_err = 0
for n, N in [(509, 512), (677, 720), (701, 720), (761, 768), (821, 864)]:
    f = [rng.randrange(8192) for _ in range(n)]
    g = [rng.randrange(8192) for _ in range(n)]
    c_cyc = [sum(f[(i - j) % n] * g[j] for j in range(n)) % 8192 for i in range(n)]
    colN = f + [0] * (N - n)
    rowN = [f[0]] + f[:0:-1] + [0] * (N - n)
    gN = g + [0] * (N - n)
    AN = build_toeplitz(colN, rowN)
    c_N = mat_vec_mul(AN, gN, 8192)
    pad_err += sum(c_cyc[i] != c_N[i] for i in range(n))
print(f"Zero-padding check across (509,677,701,761,821): mismatches={pad_err}")

