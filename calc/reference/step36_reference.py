"""Expected values for the step 3.6 MATLAB tests (calc/tests/step36_test_cases.csv).

    python calc/reference/step36_reference.py        (standard library only)

An independent Python implementation of the closed forms of step 3.6 (calc/dynamics). Inputs are copied from
gd_inputs.m, hs_inputs.m and dy_inputs.m. Where a closed form takes a finite element result as its input, that
result is copied from the run, in the block between the "copied" markers:
- the mesh stiffnesses (ISO 6336-1 c_gamma_alpha b, from the step 2.4 gear design);
- the in-band families of the web with their input energies and groove slips for both shuttle brackets;
- the chosen ring;
- the stresses.

Test cases:
TC93  Mesh frequencies and bands (planetary TE: TE2 0.15 um design value); static mesh force from the torque (F_t, F_r = F_t tan alpha_wt, F_a = F_t tan beta);
      dynamic forces k TE_h along the transverse line of action. The shuttle of the contact-line centroid is counted
      strip by strip across the face (number of contact lines crossing each strip), not by line segments as in
      dy_shuttle. Planet and ring dynamic mesh forces.
TC94  Gear blank: mass by Pappus (bare and teeth-as-mass models have the same mass); the out-of-plane 1x families
      of the harmonic model against the step 2.8 3-D model (teeth as mass, 4 mm tetrahedra, 2% tolerance).
TC95  Check of the harmonic element: bending modes of a slender free steel ring (R 100 mm, 4 x 4 mm) against the
      thin-ring closed forms, in-plane n^2 (n^2 - 1)^2 / (n^2 + 1) and out-of-plane n^2 (n^2 - 1)^2 / (n^2 + EI/GJ).
TC96  Modal superposition plus the static residual against the direct solve, in the harmonic model and in the 3-D
      toolbox model (Hmax 8 mm); the 3-D model against the harmonic one (axial TE load on the bare blank).
TC97  Ring, from the copied families:
      - resonance speeds x = f / (h f_mesh +- n f_rot) inside the band;
      - the macroslip limit mu rho (x Omega)^2 R^3 / (E n^2) at the highest crossing;
      - the families that slip, standing (mean slip) and in rotation (mean slip x pi / 4);
      - E_f / W_in = 4 mu q I / W_in at the lowest crossing (the worse bracket);
      - the travelling-wave amplitude ratio: energy balance with W_in / 2 and a uniform slip, a quadratic, the
        larger of both brackets and both crossings;
      - the ring mass and preload, the rim ratio under the groove and the full rim beyond it.
TC98  Planetary case: mass against the CATIA volume, the lowest modes of the bare case against step 2.8. Goodman
      factors (casting factor, gigacycle knock-down, steady bound and the 1P amplitude at each node) of the planetary case per band and
      of the first-stage case, from their copied peak stresses; the Goodman factor at the web roots, bare and with the
      ring.
TC99  Planet: the modes (rx, y, ry, spin) of the study idealisation (smeared teeth, rollers over the face, zero
      clearance, rigid pin; solved beside the planet as built) against an independent hexahedral model (1%); the tooth-root
      safety factors rescaled with K_v,FE (S_F K_v of the step 3.5 back-check with the 3-D pin tilt, over K_v,FE);
      K_v at the TE2 sensitivity value; the cycle
      maximum of von Mises against a sweep of the cycle; the coupling of the planet to the ring and case by receptance
      against a direct solve of a two-DOF planet-mesh-case system.
TC126 Load balance of the models: the web patch nodal loads, the static planet mesh forces and the share of the
      pin in the carrier, the thrust, 1 g and 1P loads of the case; and the planet rating of dy_inputs against the
      step 3.5 back-check with the 3-D carrier pin tilt.
TC127 Planet as built: the involute teeth (mass against the CATIA volume of the planet less its annulus, polar
      inertia), the polar inertia of the planet model, the load zone of the planet bearing with the operating
      clearance (Stribeck-Harris line contact, solved by bisection), the roller mass against the CATIA volume.

Source: Phase 3 report, Section 3.6 ("Tests").
"""
import csv
import math
import os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tests', 'step36_test_cases.csv')

# gd_inputs, hs_inputs, dy_inputs
P_SHP, N_PT, SR = 1200.0, 22000.0, (0.90, 1.01)
Z1, Z2, MN, BETA, ALPHA_N, B1 = 31, 110, 2.0, 15.0, 20.0, 52.0
G_ALPHA = 9.5213                                       # mm, length of the path of contact (gd_meshes, step 2.4)
F_BANDS_P = ((2733.0, 3749.0), (5466.0, 7497.0))
TE = (0.5, 0.2, 0.1)                                   # um, first stage
TE_P, TE2_SENS = (0.5, 0.15, 0.1), 0.2                 # um, planetary meshes (TE2 <= 0.15 um derived requirement)
# planet rating at MCT, K_gamma P99: the step 3.5 back-check with the 3-D carrier pin tilt and the drawn helix
# correction (dy_inputs planet24; TC126 checks it against step35.mat)
KV24, SF24, KA = (1.150113466, 1.156977452), (1.047488864, 0.9967157316), 1.25
# case Goodman inputs (dy_inputs): steady bounds from step 3.5 at limit load, the planetary case R5 flange root
# (converged, flange fixed) and the first-stage case (flange support, both PT senses); the 1P amplitude is per node
K_GC, SM_CASE, SU_A357, SM_FS = 0.7, 42.2, 310.0, 53.3
# hot, cycle-consistent check: 12 % endurance loss at 150 degC; a factor 0.9 per decade beyond 1e8 cycles (0.70 at
# 2.4e11, the k_gc of the coded check) at 8.2e9 (planet pass), 7.3e11 (mesh only) and 8.2e11 (first-stage mesh)
# cycles; hot ultimate 310 x 200 / 240 MPa
K_T, SU_HOT = 0.88, 310.0 * 200 / 240
K_PASS, K_MESH, K_FS = [0.9 ** math.log10(n / 1e8) for n in (8.2e9, 7.3e11, 8.2e11)]
# planet modes of an independent model with the same assumptions: 20-node hexahedra on a structured mesh with the
# load patches and the edges of the roller zone on element boundaries, the same spring tensors and smeared teeth,
# everything integrated with Gauss points (a second independent code agrees within 0.03%)
F_PLANET_EXACT = {'rx': 3298.5, 'y': 3987.1, 'ry': 6621.4, 'spin': 7345.4}
VM_SAMPLE = ((10, -4, 2, 3, -1, 0.5), (-3, 6, 1, -2, 2, 1))
RHO, NU = 7830.0, 0.3
SIG_E = {'P53': 550.0, 'A357': 60.0}
SU_P53, KT, K_CAST = 1220.0, 1.4, 1.25
U_PRE = 0.1e-6                              # m, ring pre-sliding displacement at mu 0.15 (TBR)
RING = dict(rho=7830.0, E=205e9, mu=0.15, w=4.0, d_groove=1.0, c_ax=0.05)
R_BORE, R_HUB, T_WEB, L_HUB = 25.0, 35.0, 8.0, 40.0
R_ROOT = 221.9608 / 2                                  # mm, first-stage gear root circle
R_RIM, R_OUT = R_ROOT - 3.5 * MN, R_ROOT + 0.25 * 4.5
RIM, H_T = 3.5 * MN, 4.5
F28 = {0: 9923.0, 4: 10100.0, 1: 10106.0, 6: 10321.0, 2: 10864.0, 3: 12459.0, 7: 12628.0, 5: 13069.0}
F28_CASE = (915.0, 977.0, 1684.0, 1726.0)              # lowest case modes (pairs counted once), step 2.8
N28_CASE_1X = 9
V_CASE_CATIA = 4096549.8e-9                            # m^3, cad/assy/part_volumes.csv
# planet as built (TC127): cad/params/planet.txt, rollers.txt, sb_inputs (Dw 7.5, L_ends 14, full complement of 18),
# cad/assy/part_volumes.csv; the planet bearing load of run_step36 is 2 F_t x 1.22 (F_t of the sun-planet mesh at
# the rated torque, four planets); operating diametral clearance of dy_inputs (TBR)
PL = dict(z=37, m=2.0, x=0.0, alpha=20.0, da=78.0, df=69.0, b=70.0, bore=53.0, rho=7830.0)
V_PLANET_CATIA, V_ROLLERS_CATIA = 143673.7, 44413.4       # mm^3
Z_ROLL, DW, L_WE, PD_OP = 18, 7.5, 56.0, 15e-3           # mm
Z_SUN, Z_PLANETS = 45, 4

# --- copied from the run (dump36) ---
K1 = 884125907                       # N/m, first stage
K_SP = 1413885677                     # N/m, sun-planet
K_RP = 1623053542                     # N/m, planet-ring
BARE_OOP_1X = (0, 1, 2, 3, 4, 5, 6, 7)
RING_H, RING_E = 8, 20             # mm, chosen ring thickness and groove offset
N_RULE = 4                                  # families the s <= 0.6 rule was applied to
FAMS = [                                    # in-band families: n, mesh harmonic, plane, f, W_in and I (both brackets)
    dict(n=0, h=1, oop=True, f=9302.739603, Win=(0.008383676124, 0.004785716997), I=(5.200740434e-07, 4.364223433e-07)),
    dict(n=0, h=1, oop=False, f=10921.49085, Win=(6.26687274e-05, 0.003880512857), I=(1.577676497e-07, 1.803930655e-07)),
    dict(n=1, h=1, oop=True, f=9563.663422, Win=(0.01418223418, 0.01225570705), I=(6.936857895e-06, 6.531297598e-06)),
    dict(n=1, h=1, oop=False, f=12408.09979, Win=(0.006152789938, 0.008842174395), I=(4.412310998e-06, 5.288683577e-06)),
    dict(n=2, h=1, oop=True, f=10370.89613, Win=(0.008438997895, 0.01401526191), I=(1.960641939e-06, 2.351048625e-06)),
    dict(n=3, h=1, oop=True, f=9128.546471, Win=(0.002523264669, 0.005549538418), I=(3.151949104e-07, 2.451526078e-07)),
    dict(n=3, h=1, oop=True, f=11960.00331, Win=(0.005343762661, 0.009520731776), I=(9.278555284e-07, 1.243869424e-06)),
    dict(n=4, h=1, oop=True, f=9867.530917, Win=(0.004471232827, 0.004390731257), I=(7.030227772e-07, 6.954591403e-07)),
    dict(n=4, h=1, oop=True, f=10349.20976, Win=(0.00478987086, 0.01087889241), I=(1.386010329e-06, 1.660266061e-06)),
    dict(n=5, h=1, oop=False, f=11370.67453, Win=(0.0007609132685, 0.003391424901), I=(2.417804123e-07, 3.364685487e-07)),
    dict(n=5, h=1, oop=True, f=12935.36497, Win=(0.002012718873, 0.003087558656), I=(3.943997247e-07, 4.742320271e-07)),
    dict(n=6, h=1, oop=True, f=9667.879363, Win=(0.02876123232, 0.01180678773), I=(3.31911756e-06, 2.34890424e-06)),
    dict(n=6, h=1, oop=False, f=12652.25883, Win=(0.0003072134751, 0.003839684575), I=(4.581018423e-07, 6.72892304e-07)),
    dict(n=7, h=1, oop=True, f=11733.79636, Win=(0.01904007081, 0.007338183996), I=(2.383846305e-06, 1.499545702e-06)),
    dict(n=0, h=2, oop=False, f=18992.19302, Win=(2.622966485e-06, 6.178414214e-06), I=(3.275034791e-08, 3.410629221e-08)),
    dict(n=0, h=2, oop=False, f=23267.17088, Win=(8.60978259e-05, 9.220726592e-05), I=(3.456493812e-08, 2.690300055e-08)),
    dict(n=1, h=2, oop=True, f=19220.24706, Win=(3.190732565e-06, 1.132337479e-05), I=(2.946676919e-08, 3.856370119e-08)),
    dict(n=2, h=2, oop=True, f=20084.58296, Win=(2.520745999e-06, 1.231529057e-05), I=(1.960150028e-08, 2.381192718e-08)),
    dict(n=3, h=2, oop=False, f=18373.75872, Win=(5.525504692e-05, 1.980140358e-05), I=(1.298015151e-07, 8.186956662e-08)),
    dict(n=3, h=2, oop=True, f=21643.47545, Win=(5.199107553e-06, 1.003503417e-05), I=(1.928854123e-08, 1.985571216e-08)),
    dict(n=3, h=2, oop=False, f=24341.85762, Win=(0.0006904320043, 0.0006826522075), I=(5.416616536e-07, 5.385471539e-07)),
    dict(n=4, h=2, oop=False, f=21486.97022, Win=(1.173572063e-05, 1.328423453e-05), I=(2.231590941e-08, 2.248642582e-08)),
    dict(n=4, h=2, oop=True, f=23950.59483, Win=(1.510783577e-05, 1.806960813e-05), I=(6.944316656e-08, 6.782660928e-08)),
    dict(n=5, h=2, oop=False, f=24817.64459, Win=(1.719166955e-05, 1.404417592e-05), I=(5.498823447e-08, 5.514821857e-08)),
    dict(n=6, h=2, oop=True, f=21368.97238, Win=(3.523012923e-05, 7.505206774e-05), I=(4.220637213e-08, 5.432012907e-08)),
    dict(n=7, h=2, oop=True, f=19884.50205, Win=(1.602493924e-05, 1.740891028e-05), I=(2.588084577e-08, 2.751157703e-08)),
    dict(n=7, h=2, oop=True, f=25393.81116, Win=(2.89674789e-05, 5.410376285e-05), I=(3.814729685e-08, 4.605853322e-08)),
    dict(n=8, h=2, oop=True, f=23659.80943, Win=(3.215325553e-05, 1.914752475e-05), I=(7.198047045e-08, 4.41744775e-08)),
    dict(n=9, h=2, oop=True, f=18227.08218, Win=(5.147095266e-05, 0.0001747435536), I=(1.186878131e-07, 1.218177469e-07)),
    dict(n=10, h=2, oop=True, f=18440.56185, Win=(0.0001983277196, 2.297869291e-05), I=(2.393682713e-07, 9.324840082e-08)),
    dict(n=10, h=2, oop=True, f=20693.97238, Win=(2.171770621e-05, 0.0001285045986), I=(3.786965723e-08, 2.82238853e-08)),
    dict(n=11, h=2, oop=True, f=20921.73312, Win=(0.000152718652, 1.872834025e-05), I=(1.91638002e-07, 6.042282088e-08)),
    dict(n=11, h=2, oop=True, f=23409.44409, Win=(3.214742951e-05, 0.0001134328129), I=(5.778871229e-08, 3.415745621e-08)),
    dict(n=12, h=2, oop=True, f=23546.71382, Win=(0.0001265639472, 2.942716469e-05), I=(1.66729583e-07, 6.54181642e-08)),
    dict(n=12, h=2, oop=True, f=26337.36967, Win=(8.111663908e-05, 9.140326897e-05), I=(1.207200752e-07, 4.382316507e-08)),
    dict(n=13, h=2, oop=True, f=26310.45325, Win=(9.935873796e-05, 7.668843172e-05), I=(1.356217421e-07, 4.902941043e-08)),
]
CHECK = {'sig0_direct_2d': 39.621394, 'Win_direct_2d': 0.00698196001, 'I_direct_2d': 4.712049197e-06,
         'sig0_direct_3d': 12.47805222, 'Win_direct_3d': 0.000598102932,
         'f_2d': 10258.8051, 'sig0_2d': 13.3206679, 'Win_2d': 0.0005762207419}
KV = ((1.023122906, 1.022963903), (1.142136607, 1.135622705), (1.273724676, 1.259350685))   # K_v,FE sun-planet / planet-ring, 1x 2x 3x
SIG_CASE = (5.020468963, 5.138777249, 2.474621798)            # MPa, case peak over the brackets, 1x 2x 3x
SIG_PASS = 12.21783804                             # MPa, largest planet-pass amplitude, slide bracket
SIG_1P = 11.99066996                               # MPa, largest 1P amplitude, slide bracket
SF_WORST_PARTS = ((2.022865715, 9.70871988, 12.88931533, 11.99066996), (1.10231322, 9.70871988, 12.88931533, 11.99066996), (0.7315805848, 9.70871988, 12.88931533, 11.99066996))   # MPa, slide shell minimum: mesh, pass, mean, 1P
SF_FLANGE_PARTS = ((2.107309473, 9.964261011, 12.73801344, 11.75983023), (1.18224015, 9.964261011, 12.73801344, 11.75983023), (0.7557053222, 9.964261011, 12.73801344, 11.75983023))  # MPa, slide flange minimum
FS_SIG = 10.83864033                               # MPa, first-stage case peak
ROOT = (40.18322212, 101.0380206)                      # MPa, web roots nominal mean and once-per-rev alternating
SIG_VIB = (100.1400939, 53.60363547)                   # MPa, largest vibratory stress, bare and with the ring
# --- end copied ---


def shuttle(n_phase=720, n_strip=4000):
    # contact lines x - z tan(beta_b) = c0 + k p_et in the plane of action; count the lines crossing each axial strip
    at = math.atan(math.tan(math.radians(ALPHA_N)) / math.cos(math.radians(BETA)))
    tbb = math.tan(math.atan(math.tan(math.radians(BETA)) * math.cos(at)))
    p_et = math.pi * MN / math.cos(math.radians(BETA)) * math.cos(at)
    zs = [(i + 0.5) / n_strip * B1 for i in range(n_strip)]
    zc = []
    for j in range(n_phase):
        c0 = j / n_phase * p_et
        num = den = 0.0
        for z in zs:
            lo = math.ceil((0 - z * tbb - c0) / p_et)
            hi = math.floor((G_ALPHA - z * tbb - c0) / p_et)
            cnt = max(hi - lo + 1, 0)
            num += cnt * z
            den += cnt
        zc.append(num / den)
    def harm(k):
        re = sum(v * math.cos(2 * math.pi * k * j / n_phase) for j, v in enumerate(zc)) / n_phase
        im = sum(v * math.sin(2 * math.pi * k * j / n_phase) for j, v in enumerate(zc)) / n_phase
        return 2 * math.hypot(re, im)
    return harm(1), harm(2)


def teeth():
    # involute teeth of the planet: transverse thickness 2 r (s / d + inv a - inv a_r), held at the base circle below
    # it; area and polar moment per section (midpoint rule)
    a = math.radians(PL['alpha']);  rp = PL['z'] * PL['m'] / 2;  rb = rp * math.cos(a)
    s_p = PL['m'] * (math.pi / 2 + 2 * PL['x'] * math.tan(a))
    inv = lambda u: math.tan(u) - u
    n = 200000;  r0, r1 = PL['df'] / 2, PL['da'] / 2;  h = (r1 - r0) / n
    area = j2 = 0.0
    for i in range(n):
        r = r0 + (i + 0.5) * h;  rr = max(r, rb)
        s = 2 * rr * (s_p / (2 * rp) + inv(a) - inv(math.acos(min(rb / rr, 1.0))))
        area += PL['z'] * s * h;  j2 += PL['z'] * s * r * r * h
    return area, j2


def load_zone(F, Pd):
    # line contact: Q = Qmax (1 - (1 - cos psi) / (2 eps))^(10/9), Qmax = F / (Z J_r), delta_r = delta_max + Pd / 2,
    # eps = (1 - Pd / (2 delta_r)) / 2, delta_max = 2 x 3.84e-5 Qmax^0.9 / L^0.8 (two contacts) [mm]; bisection on eps
    def jr(e):
        pl = math.acos(1 - 2 * e);  n = 4000;  h = 2 * pl / n;  s = 0.0
        for i in range(n + 1):
            u = -pl + i * h
            v = max(1 - (1 - math.cos(u)) / (2 * e), 0.0) ** (10 / 9) * math.cos(u)
            s += v * (1 if i in (0, n) else (4 if i % 2 else 2))
        return s * h / 3 / (2 * math.pi)
    def g(e):
        dmax = 2 * 3.84e-5 * (F / (Z_ROLL * jr(e))) ** 0.9 / L_WE ** 0.8
        return e - (1 - Pd / (2 * (dmax + Pd / 2))) / 2
    lo, hi = 1e-3, 0.5
    for _ in range(60):
        mid = (lo + hi) / 2
        if g(mid) > 0: hi = mid
        else: lo = mid
    e = (lo + hi) / 2
    return e, F / (Z_ROLL * jr(e)), math.acos(1 - 2 * e)


def keys(fams):
    # n<n>_<o|i><h>, 'b' for a second family alike (as test_step36)
    out = []
    for fm in fams:
        k = 'n%d_%s%d' % (fm['n'], 'o' if fm['oop'] else 'i', fm['h'])
        out.append(k + 'b' if k in out else k)
    return out


def main():
    rows = []
    add = lambda tc, q, v, tol=1e-3: rows.append((tc, q, float(v), tol))
    fm1 = N_PT * Z1 / 60
    frot2 = fm1 / Z2
    at = math.atan(math.tan(math.radians(ALPHA_N)) / math.cos(math.radians(BETA)))
    T1 = P_SHP * 745.7 / (N_PT * math.pi / 30)
    dw1 = Z1 * MN / math.cos(math.radians(BETA))
    Ft = 2000 * T1 / dw1
    add('TC93', 'fm1', fm1)
    add('TC93', 'frot2', frot2)
    add('TC93', 'band1_lo', 0.9 * SR[0] * fm1)
    add('TC93', 'band1_hi', 1.1 * SR[1] * fm1)
    fmP = F_BANDS_P[0][0] / (0.9 * SR[0]) / 2 + F_BANDS_P[0][1] / (1.1 * SR[1]) / 2
    add('TC93', 'fmP', fmP)
    add('TC93', 'bandP3_lo', 3 * fmP * 0.9 * SR[0])      # the 3x planetary band
    add('TC93', 'bandP3_hi', 3 * fmP * 1.1 * SR[1])
    add('TC93', 'Fb1', K1 * TE[0] * 1e-6)
    add('TC93', 'Fb2', K1 * TE[1] * 1e-6)
    add('TC93', 'F_t', Ft, 2e-3)
    add('TC93', 'F_r', Ft * math.tan(at), 2e-3)
    add('TC93', 'F_a', Ft * math.tan(math.radians(BETA)), 2e-3)
    dz1, dz2 = shuttle()
    add('TC93', 'dZ1', dz1, 0.01)
    add('TC93', 'dZ2', dz2, 0.05)
    for h, lab in enumerate(('1x', '2x', '3x')):
        add('TC93', 'F_dyn_' + lab, K_SP * TE_P[h] * 1e-6)
        add('TC93', 'Fp_' + lab, K_RP * TE_P[h] * 1e-6)

    # TC94 blank mass by Pappus (three annuli); bare out-of-plane 1x families against step 2.8
    ann = lambda r1, r2, L: math.pi * (r2 ** 2 - r1 ** 2) * L * 1e-9
    m = RHO * (ann(R_BORE, R_HUB, L_HUB) + ann(R_HUB, R_RIM, T_WEB) + ann(R_RIM, R_OUT, B1))
    add('TC94', 'm_blank', m)
    add('TC94', 'm_teeth', m)
    for n in sorted(BARE_OOP_1X):
        add('TC94', 'f_n%d' % n, F28[n], 0.02)

    # TC95 thin free ring, square 4 x 4 mm, R 100 mm
    R, t = 0.100, 0.004
    A, I = t * t, t ** 4 / 12
    J = 0.1406 * t ** 4                                # square section torsion constant
    G = 205e9 / (2 * (1 + NU))
    for n in (2, 3, 4):
        base = 205e9 * I / (RHO * A * R ** 4) * n ** 2 * (n ** 2 - 1) ** 2
        add('TC95', 'f_in_n%d' % n, math.sqrt(base / (n ** 2 + 1)) / (2 * math.pi), 0.02)
        add('TC95', 'f_out_n%d' % n, math.sqrt(base / (n ** 2 + 205e9 * I / (G * J))) / (2 * math.pi), 0.02)

    # TC96 modal against direct, 3-D against 2-D
    add('TC96', 'sig0_modal_2d', CHECK['sig0_direct_2d'], 0.005)
    add('TC96', 'Win_modal_2d', CHECK['Win_direct_2d'], 0.005)
    add('TC96', 'I_modal_2d', CHECK['I_direct_2d'], 0.005)
    add('TC96', 'sig0_modal_3d', CHECK['sig0_direct_3d'], 0.005)
    add('TC96', 'Win_modal_3d', CHECK['Win_direct_3d'], 0.005)
    add('TC96', 'f_3d', CHECK['f_2d'], 0.05)
    add('TC96', 'sig0_3d', CHECK['sig0_2d'], 0.15)
    add('TC96', 'Win_3d', CHECK['Win_2d'], 0.10)

    # TC97 ring
    Om = 2 * math.pi * frot2
    Rg = R_RIM / 1000
    x_band = (0.9 * SR[0], 1.1 * SR[1])
    u_st = lambda x, n: RING['mu'] * RING['rho'] * (x * Om) ** 2 * Rg ** 3 / (RING['E'] * max(n, 1) ** 2) + U_PRE * RING['mu'] / 0.15
    Ar = RING_H * RING['w'] * 1e-6
    q = lambda x: RING['rho'] * Ar * (x * Om) ** 2 * Rg
    add('TC97', 'ring_mass', RING['rho'] * Ar * 2 * math.pi * Rg)
    add('TC97', 'q100', q(1.0))
    add('TC97', 'sR_ht', (RIM - RING['d_groove']) / H_T)
    add('TC97', 'rim_beyond', B1 / 2 - RING_E - (RING['w'] + 2 * RING['c_ax']) / 2)
    n_slip = n_trav = 0
    for k, fm in zip(keys(FAMS), FAMS):
        n, h, f = fm['n'], fm['h'], fm['f']
        xs = [f / (h * fm1 + n * frot2)] + ([f / (h * fm1 - n * frot2)] if n > 0 else [])
        xs = [x for x in xs if x_band[0] <= x <= x_band[1]] or [1.0]
        x_lo, x_hi = min(xs), max(xs)
        u_slip = max(fm['I']) / (2 * math.pi * Rg)
        slips = n > 0 and u_slip > u_st(x_hi, n)
        n_trav += n > 0 and u_slip * math.pi / 4 > u_st(x_hi, n)
        if not slips:
            continue
        n_slip += 1
        add('TC97', 'x_lo_' + k, x_lo)
        add('TC97', 'x_hi_' + k, x_hi)
        add('TC97', 'u_stick_hi_' + k, u_st(x_hi, n) * 1e6)
        add('TC97', 'Ef_Win_' + k, min(4 * RING['mu'] * q(x_lo) * Ii / Wi for Wi, Ii in zip(fm['Win'], fm['I'])))
        s_t = 0.0
        for Wi, Ii in zip(fm['Win'], fm['I']):
            # travelling wave: s W_t (1 - s) = 4 mu q R 2 pi (s u_t - u_stick), W_t = W_in / 2, u_t = mean slip x pi / 4
            Wt, ut = Wi / 2, Ii / (2 * math.pi * Rg) * math.pi / 4
            for x in {x_lo, x_hi}:
                a = 4 * RING['mu'] * q(x) * Rg * 2 * math.pi * ut
                b = 4 * RING['mu'] * q(x) * Rg * 2 * math.pi * u_st(x, n)
                sx = 1.0 if a <= b else min(1.0, ((Wt - a) + math.sqrt((Wt - a) ** 2 + 4 * Wt * b)) / (2 * Wt))
                s_t = max(s_t, sx)
        add('TC97', 's_trav_' + k, s_t, 2e-3)
    add('TC97', 'n_slip', n_slip, 0)
    add('TC97', 'n_slip_trav', n_trav, 0)
    add('TC97', 'n_rule', N_RULE, 0)

    # TC98 case and margins
    # the 3.6 design change on the CATIA case: flange OD 307 -> 325 mm (ring r 153.5-162.5, z 0-12) and the R10 outer /
    # R5 inner fillets at z 12 (spandrel area R^2 (1 - pi / 4), centroid 0.2234 R from each face; Pappus)
    v_fl = math.pi * (162.5 ** 2 - 153.5 ** 2) * 12e-9
    spandrel = lambda Rf, rc, s: Rf ** 2 * (1 - math.pi / 4) * 1e-6 * 2 * math.pi * (rc + s * (10 - 3 * math.pi) / (3 * (4 - math.pi)) * Rf) * 1e-3
    add('TC98', 'm_case', 2680 * (V_CASE_CATIA + v_fl + spandrel(10, 137.5, 1) + spandrel(5, 129.5, -1)), 0.01)
    for k, f in enumerate(F28_CASE):
        add('TC98', 'f_case_%d' % (k + 1), f, 0.02)
    se = SIG_E['A357'] * K_GC
    for h, lab in enumerate(('1x', '2x', '3x')):
        # the steady bound in place of the steady stress; the planet-pass amplitude (slide) and the 1P on the alternating
        add('TC98', 'sf_bound_' + lab, 1 / (K_CAST * ((SIG_CASE[h] + SIG_PASS + SIG_1P) / se + SM_CASE / SU_A357)))
        # slide bracket, node by node: Goodman recomputed from the stresses where the shell and flange minima are set
        # (mesh, planet pass, mean, 1P [MPa]); 0.1% (the parts are printed to 10 digits)
        for q, parts in (('sf_worst_', SF_WORST_PARTS[h]), ('sf_flange_', SF_FLANGE_PARTS[h])):
            sa, sp, sm, s1 = parts
            add('TC98', q + lab, 1 / (K_CAST * ((sa + sp + s1) / se + sm / SU_A357)))
            # hot: the full amplitude at the planet-pass cycles, the mesh amplitude alone at the mesh cycles
            se0 = SIG_E['A357']
            hot = min(1 / (K_CAST * ((sa + sp + s1) / (K_T * K_PASS * se0) + sm / SU_HOT)),
                      1 / (K_CAST * (sa / (K_T * K_MESH * se0) + sm / SU_HOT)))
            add('TC98', 'hot_' + q + lab, hot, 2e-3)
        sa, sp, sm, s1 = SF_FLANGE_PARTS[h]
        add('TC98', 'kT_star_' + lab, (sa + sp + s1) / (K_PASS * SIG_E['A357'] * (1 / K_CAST - sm / SU_HOT)), 2e-3)
    add('TC98', 'sf_fscase', 1 / (K_CAST * (FS_SIG / se + SM_FS / SU_A357)))
    add('TC98', 'hot_sf_fscase', 1 / (K_CAST * (FS_SIG / (K_T * K_FS * SIG_E['A357']) + SM_FS / SU_HOT)), 2e-3)
    # two-DOF coupling benchmark: the coupled mesh force solved directly (independent of the receptance formula)
    m1, k1, km, m2, k2, zt = 1.2, 4e8, 1.5e9, 3.0, 2e9, 0.02
    c1, c2 = 2 * zt * math.sqrt(k1 * m1), 2 * zt * math.sqrt(k2 * m2)
    for f in (3000, 5000, 6500, 7500, 9000, 12000):
        w = 2 * math.pi * f
        za, zb = complex(k1 - m1 * w * w, w * c1), complex(k2 - m2 * w * w, w * c2)
        a11, a12, a22 = za + km, km, zb + km
        det = a11 * a22 - a12 * a12
        x1 = (km * a22 - a12 * km) / det
        x2 = (a11 * km - a12 * km) / det
        F = abs(km * (1 - x1 - x2))
        add('TC99', 'couple_formula_%d' % f, F, 1e-6)
        add('TC99', 'couple_direct_%d' % f, F, 1e-6)
    gm = lambda v: 1 / ((KT * ROOT[1] + v) / SIG_E['P53'] + KT * ROOT[0] / SU_P53)
    add('TC98', 'sf_root_bare', gm(SIG_VIB[0]))
    add('TC98', 'sf_root_ring', gm(SIG_VIB[1]))

    # TC99 planet: modes against the independent exact-tensor model; S_F rescaled with K_v; TE2 sensitivity;
    # the cycle maximum of von Mises by sweeping the cycle
    for k, f in F_PLANET_EXACT.items():
        add('TC99', 'f_' + k, f, 0.01)
    for h, lab in enumerate(('1x', '2x', '3x')):
        add('TC99', 'SF_sp_' + lab, SF24[0] * KV24[0] / KV[h][0])
        add('TC99', 'SF_pr_' + lab, SF24[1] * KV24[1] / KV[h][1])
    add('TC99', 'Kv2_sens_sp', 1 + (KV[1][0] - 1) * TE2_SENS / TE_P[1])
    add('TC99', 'Kv2_sens_pr', 1 + (KV[1][1] - 1) * TE2_SENS / TE_P[1])
    sr, si = VM_SAMPLE
    vm = lambda c: math.sqrt(0.5 * ((c[0] - c[1]) ** 2 + (c[1] - c[2]) ** 2 + (c[2] - c[0]) ** 2) + 3 * (c[3] ** 2 + c[4] ** 2 + c[5] ** 2))
    vmax = max(vm([a * math.cos(t) - b * math.sin(t) for a, b in zip(sr, si)])
               for t in (2 * math.pi * j / 200000 for j in range(200000)))
    add('TC99', 'vm_cycle', vmax, 1e-6)
    # planet-pass amplitude, half the longest chord, by brute force over the point pairs of one period
    tp = [j * (math.pi / 2) / 30 for j in range(30)]
    pts = [[10 * math.cos(4 * t) + 3 * math.cos(8 * t), 0, 0, 4 * math.sin(4 * t), 0, 0] for t in tp]
    add('TC99', 'pass_amp', max(vm([(a - b) / 2 for a, b in zip(p1, p2)]) for p1 in pts for p2 in pts), 1e-9)
    # self-checks of the MATLAB models (expected 0): u equal at the slide ties (relative), first-stage case reaction
    add('TC98', 'tie_slide', 0, 1e-9)
    # (the bolt-face reaction, K u at the fixed nodes, against the nominal pinion force: the bearing-width load bands
    # cut the coarse 12 mm elements, so the applied total is within a few percent of nominal; gravity checks to 0.1%)
    add('TC98', 'fs_reaction', 0, 0.04)
    # load balance of the models (expected 0): the web patch nodal loads against the patch area and its second
    # moment (exact for the quadratic edges), the static planet mesh forces against the bearing load 2 F_t (the
    # face asymmetry leaves a small residue) and the share of the pin (the weak spin restraint takes almost
    # nothing), the case loads against the thrust, the 1 g pair, the 1P pair and the 1P moment
    add('TC126', 'web_patch_force', 0, 1e-9)
    add('TC126', 'web_patch_moment', 0, 1e-9)
    add('TC126', 'planet_static_load', 0, 0.01)
    add('TC126', 'planet_static_pin', 0, 1e-3)
    for k in ('case_thrust', 'case_1g', 'case_1P_force', 'case_1P_moment'):
        add('TC126', k, 0, 1e-3)
    # the planet tooth-root rating of dy_inputs (planet24) is the step 3.5 back-check with the 3-D pin tilt
    for k in ('planet24_SF_sp', 'planet24_SF_pr', 'planet24_Kv_sp', 'planet24_Kv_pr'):
        add('TC126', k, 1.0, 1e-6)

    # TC127 planet as built: teeth against CATIA, polar inertia, load zone with the clearance, roller mass
    area, j2 = teeth()
    rho, b = PL['rho'], PL['b']
    v_ann = math.pi / 4 * (PL['df'] ** 2 - PL['bore'] ** 2) * b
    add('TC127', 'teeth_m', rho * (V_PLANET_CATIA - v_ann) * 1e-9, 2e-3)        # the CAD teeth (chamfers: 0.05 %)
    add('TC127', 'teeth_J', rho * j2 * b * 1e-15, 1e-4)
    ri, ro = PL['bore'] / 2e3, PL['df'] / 2e3
    # (the tetrahedral annulus holds its polar inertia within about 1 % of the exact cylinder)
    add('TC127', 'planet_J', rho * math.pi / 2 * (ro ** 4 - ri ** 4) * b * 1e-3 + rho * j2 * b * 1e-15, 1e-2)
    T_sun = T1 * 110 / 31                                    # first-stage ratio z2 / z1 (gd_inputs)
    Ft_p = 2000 * T_sun / Z_PLANETS / (Z_SUN * PL['m'])      # sun-planet tangential force, standard centre distance
    eps, qmax, psi_l = load_zone(2 * Ft_p * 1.22, PD_OP)
    add('TC127', 'zone_eps', eps, 2e-3)
    add('TC127', 'zone_Qmax', qmax, 2e-3)
    add('TC127', 'zone_psi_l', psi_l, 2e-3)
    add('TC127', 'm_roller', rho * V_ROLLERS_CATIA / Z_ROLL * 1e-9, 5e-3)

    with open(OUT, 'w', newline='') as f:
        w = csv.writer(f)
        w.writerow(['tc', 'quantity', 'expected', 'tol'])
        for tc, q_, v, tol in rows:
            w.writerow([tc, q_, '%.10g' % v, tol])
    print('%d test values written to %s' % (len(rows), os.path.normpath(OUT)))


if __name__ == '__main__':
    main()
