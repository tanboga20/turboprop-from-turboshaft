# Verification notes

**EN.** The MATLAB tests compare each tool with an independent Python implementation of the same method. That shows the two codes agree; it cannot catch a method that both read the same wrong way. This folder adds checks that do not share the study's assumptions: hand calculations of the main numbers, a full rerun of the tools, and the gear and bearing tools run on the worked examples of the ISO technical reports. Licensed ISO texts were used from the author's copies; only the few numbers needed for a comparison are quoted.

## 1. Hand checks of the main numbers

Inputs: 895 kW, 22,000 rpm, gears 31/110 (m_n 2, β 15°) and 45/37/119 (m 2), four planets.

| Quantity | Hand calculation | Study | Status |
| --- | --- | --- | --- |
| First-stage ratio u1 = 110/31 | 3.5484 | 3.55 | matches |
| Planetary ratio i2 = 1 + 119/45 | 3.6444 | 3.64 | matches |
| Overall ratio | 12.932 (target 12.941, −0.07 %, SYS-02 tolerance 0.5 %) | 12.93 | matches |
| Speeds | sun 6,200 rpm, carrier (propeller) 1,701 rpm, planet relative to the carrier 5,471 rpm | same | matches |
| Torques (no losses) | power turbine 388.5 N·m, sun 1,378 N·m, propeller 5,024 N·m | 389 / 5,027 N·m (5,027 at exactly 1,700 rpm) | matches |
| Centre distance, first stage (x1 + x2 = 0) | 145.97 mm | 146 mm offset | matches |
| Coaxial rule z_r = z_s + 2 z_p | 45 + 2·37 = 119 | 119 | matches |
| Equal planet spacing (z_s + z_r)/N integer | 164/4 = 41 | — | matches |
| Gap between neighbouring planet tips | 38.0 mm | 38 mm (PDR) | matches |
| Hunting teeth (no common factor) | 31/110, 45/37, 37/119 all coprime | hunting in both planet meshes | matches |
| Pinion pitch line velocity | 73.9 m/s | — | below the 87 m/s architecture-stage estimate of step 1.2 (that used a larger pinion) |
| Loss at 98.71 % efficiency | 11.6 kW | — | consistent |

## 2. Full rerun of the tools

`run_all_tests` (this repository, MATLAB R2023b Update 7, PDE Toolbox 23.2) was run on a clean clone together with the full runs of steps 3.2, 3.4, 3.5 (48 min) and 3.6 (88 min). Results: see section 4.

The step 1.3 sizing search (`try_it` with the original inputs) reproduces the Phase 1 report exactly: 6,367 valid tooth sets, 5,733 valid designs, lightest five planets at 78.7 kg, 109 of 109 test values.

## 3. Gear and bearing tools on the ISO worked examples

**Gears, `calc/gear_detail/gd_rate.m` (ISO 6336).** The tool was run on two worked examples of ISO/TR 6336-30:2017: Example 1 (helical, z 17/103, m_n 8, β 15.8°) and Example 4 (spur, z 17/108), both case-carburized. Where the tool fixes a factor that the example sets differently (load factors, basic rack, size factor), the example's value was put back by hand after the run, so the core formulas are compared. Differences, tool against ISO example:

| Quantity | Example 1 (helical) | Example 4 (spur) |
| --- | --- | --- |
| Z_H, Z_E, Z_ε, Z_β, Z_B | within 0.5 % | within 0.5 % |
| Z_L, Z_v, Z_R | within 0.5 % | within 0.5 % |
| Y_S | +0.3 % | +0.1 % |
| Nominal contact stress σ_H0 | −0.05 % | −0.02 % |
| Contact stress σ_H (same K factors) | −0.20 % | +0.29 % |
| Permissible contact stress σ_HP | ±0.04 % | ±0.04 % |
| Pitting safety S_H | +0.01 / −0.13 % | +0.17 / −0.04 % |
| Root stress σ_F, 2006 form restored | −0.11 / −0.19 % | +0.35 / +0.33 % |
| Root safety S_F, 2006 form restored | −0.05 / +0.33 % | 0.00 / −0.32 % |
| Life factors Z_NT, Y_NT | within 0.2 % | within 0.33 % |

Verdict: **correct, no formula errors found.** Three differences are explained:

- **Edition.** The tool follows ISO 6336-3:2019; ISO/TR 6336-30:2017 is built on the 2006 edition. The 2019 edition puts a load factor f_ε into the form factor Y_F and changes the helix factor Y_β. For the helical example this gives about 12 % lower root stress than the 2006 form; with the 2006 forms restored the tool matches the example within 0.35 %. For spur gears the two editions agree (+1 %).
- **Basic rack.** `gd_rate.m` fixes the stiffness factor C_B for the study's hob (h_fP/m_n = 1.25); the example uses 1.4. This makes the mesh stiffness 8 % high and σ_H 0.5 % high for the example, on the safe side, and is exact for the study's gears.
- **Size factor.** `gd_rate.m` takes Y_X = 1, valid for m_n ≤ 5 mm. All gears of the study have m_n = 2 mm.

**Bearings, `calc/shafts_bearings/sb_rating.m` (ISO 281).** ISO/TR 1281-1 and 1281-2 explain the rating formulas but give no numerical example, so f_c and the basic dynamic load rating C were recomputed independently in Python from the TR formulas. f_c for ball and roller bearings at γ = 0.05 to 0.30, and C for three bearings of the study (a deep groove ball bearing 22,776 N, the input roller bearing 80,142 N, the four-point contact bearing 58,709 N), agree with the tool to better than 10⁻⁶ %. The L10 life formula has the ISO 281 form (exponent 3 for balls, 10/3 for rollers). Not checked, because ISO 281 itself was not at hand: the b_m factors, the two-row rating of the four-point contact bearing, and the fatigue load limit C_u.

## 4. Results

The rows of the full runs of steps 3.5 and 3.6 record the runs before the corrections of section 5.

| Check | Result |
| --- | --- |
| `run_all_tests` on a clean clone, with the full runs of steps 3.5 and 3.6 | **20 of 20 test suites pass, 1,699 values, 0 failures** |
| Reproducibility of the committed tables | The full runs rewrite the committed tables and parameter files with the same numbers. One text difference was found and fixed: the step 3.4 BOM writer still had the old description of the propeller shaft bearings P109 (`calc/manufacturing/mf_bom.m`) |
| Step 1.3 sizing search | identical to the Phase 1 report |
| Hand checks (section 1) | all match |
| ISO/TR 6336-30 examples (section 3) | contact within 0.3 %, root within 0.35 % with the 2006 forms; no formula errors |
| Bearing rating (section 3) | identical to the ISO/TR 1281-1 formulas |
| GitHub Actions (Linux, MATLAB R2023b + PDE Toolbox only) | the 18 quick suites pass on every push (3.5 and 3.6 need 2.5 h and run only locally) |
| Step 3.5 full run (3-D finite elements, 48 min) | test 60 of 60 values; the finite element results match the Phase 3 notes for the planetary case (35–36 MPa at limit load, yield safety 5.37–5.42), the seat stiffness (1.0–1.3e8 N/m) and the flange slip safety (0.52). **Open:** the carrier yield safety under LD-08 comes out 2.25 in the plates and 2.15 at the pin bores, against 2.53 in the note; still above 2, the cause (a later design change such as the pin press fit) is to be confirmed |
| Step 3.6 full run (forced response, 88 min) | test 201 of 201 values; planet modes 3,309 / 4,008 / 6,658 / 7,370 Hz and the hot Goodman safety at the planetary case flange junction 1.21, as in the Phase 3 notes |

## 5. Corrections to the finite element analyses

A later review rebuilt the finite element analyses of steps 2.8, 3.5 and 3.6 with independent models. The solvers and the custom elements were right: they reproduce exact or independent solutions within 0.002–1.2 %. Several load definitions and post-processing steps were wrong. They are fixed in the tools below, the affected steps were rerun, and each fix has a test that checks the load balance of the model, a check that would have caught it.

| Step | What was wrong | Fix | Before → after |
| --- | --- | --- | --- |
| 2.8 planetary case | The two propeller-bearing reactions of LD-05 acted in the same direction, so the flange moment was 15.48 kN·m instead of 8.03 kN·m | `hs_loads`: the reactions are a moment pair; TC122 checks the pair | R5 flange-root fillet at limit load 81 / 128 → 40.6 / 72.4 MPa (flange fixed / bolted-joint springs); first case section 226–252 → 198–220 MPa (still above 165, so the redesign stands) |
| 3.5 planetary case | The CATIA STEP file splits every bore into two half faces. One half per propeller seat was loaded, with the full-bore area: half the load, on half the circumference. The z > 20 mm filter hid the flange-root fillet | Both halves, each load over its meshed area; the liner pressure on both halves; the fillet meshed at 4 mm and converged in a submodel; reactions with the 283 mm seat spacing; TC123 checks the coverage, the resultants and the wall-section moment | outer seat 1.34e8 / 1.02e8 → 9.65e7 / 6.69e7 N/m (flange fixed / bolted-joint springs); limit stress 35.4 / 35.7 → 42.2 / 67.3 MPa, yield safety 5.42 / 5.37 → 4.55 / 2.85; 1P Goodman 5.24 → 4.52 |
| 3.5 NU1024 liner | The 3-D factor came from the half-face model | FE over Lamé on the same CATIA bore, carried to the liner seat | liner 179 → 157 MPa alone (n 1.07 → 1.22), 175 MPa with the limit load (n 1.10); the boss needed for n 1.25 alone: +3.8 mm / 0.436 kg → +0.5 mm / 0.06 kg |
| 3.5 gear rating | The 3-D carrier pin tilt (25.8 µm over the face) did not enter the gear rating | The tilt in f_sh at the rating load, with the drawn helix correction (`st_khb`, `gd_rate`); TC124 | sun-planet K_Hβ 1.26 → 2.29, S_H 1.34 → 0.99; planet S_F 1.84 → 1.05 (sun side), 1.77 → 1.00 (ring side). With a helix correction re-designed on the 3-D deflection: S_H 1.29, S_F 1.70 / 1.63 |
| 3.5 first-stage case | The gear forces sat 13 mm from the CAD rear bearing and their signs did not follow the helix hands | CAD bearing bands, the axial force on the four-point contact seats, signs from the helix hands for both senses of the PT rotation, an LD-08 case, both half faces of the mount holes; TC125 | flange support at limit 28.7 → 53.3 MPa (n_y 3.60); LD-08 183 MPa (n_u 0.90, at an unfilleted corner, not converged); alignment 1.9 → 9.2–9.5 µm, first-stage S_H in the back-check 1.53 → 1.48 |
| 3.6 gear web | One Gauss weight was wrong ([5 9 5]/9), so every web patch load was 19/18 too large; two mode families shared a key | weights [5 8 5]/9; keys with the plane; TC126 | web Goodman 1.84 → 1.94 bare |
| 3.6 planet rating | The static rim solve kept the mesh springs grounded; S_F was rescaled from the step 2.4 rating at K_γ 1.30 | springs taken out of the static solve; S_F from the step 3.5 rating with the 3-D tilt at K_γ 1.337; TC126 | with the idealised planet model below: dynamic S_F in the 2x band 1.58 / 1.55 → 0.88 / 0.85 (sun side / ring side) |
| 3.6 planet model | Teeth smeared into the annulus density (polar inertia 15 % low), rollers spread over the 70 mm face without their mass, zero clearance, a rigid pin | the planet as built: involute teeth (mass within 0.05 % of CATIA) as a surface mass with their polar inertia; rollers on z 7–63 mm with their rolling mass (radial m/4, tangential 3m/8); load zone ±59° with a 15 µm operating clearance (TBR); the pin on its support in the carrier from `st_pin_support` (four pins loaded + − + −, relative to the hub: 9.6e8 / 5.4e8 N/m, 1.4e6 / 2.0e6 N·m/rad; one pin alone about 4.5e8 N/m); the idealised model is still solved for TC99; TC127 | modes rx / y / ry / spin / x 3,309 / 4,008 / 6,658 / 7,370 / 11,096 → 1,891 / 1,802 / 5,556 / 5,582 / 8,370 Hz; K_v,FE (1x / 2x / 3x, sun side) 1.02 / 1.37 / 1.12 → 1.02 / 1.14 / 1.27; lowest dynamic S_F 0.85 (2x) → 0.92 (3x, ring side) |
| 3.6 planetary case | The 1P stress was one fixed 8.4 MPa amplitude; the steady bound came from the half-face model | The 1P moment solved on the case section (n = 1) node by node; bound 42.2 MPa from the corrected step 3.5; TC126 checks the static loads | with the planet as built: flange-junction Goodman on the DYN-03 basis (ring free to slip) 1.19 → 1.31, hot 1.21 → 1.33; bonded-rim bracket 1.02 → 1.03; with the 42.2 MPa bound 1.02 → 0.96 (with the idealised planet 1.20, 0.96 next to the bonded seat corner, 0.90) |
| 3.6 first-stage case | as in step 3.5 | the load model of step 3.5, both PT senses; steady bound 53.3 MPa from step 3.5 | peak vibratory stress 9.3 → 10.8 MPa; Goodman 2.54 → 1.86, hot 2.11 → 1.55 |
| 3.6 damping ring | The slip model uses thin-ring kinematics for an 8 mm thick ring | The ring results are printed and plotted as NOT VALID; the 8 × 4 mm ring stays as a design decision | with-ring web Goodman 2.04 → 2.15, not valid |
| Tests | TC54 compared the planet ring with Hoppe (6 %), TC55 the 3-D hole with Heywood (3 %) | TC54 with a thick Timoshenko ring (4,796 Hz, 1 %), TC55 with the 3-D mid-plane value 3.18 (1 %) | — |

"Before" is the stored run of the tools before these fixes. The final report and the Phase 3 notes are corrected to these values, with three decisions of the author recorded in Appendix A of the report: the NU1024 boss 0.5 mm thicker, the planetary helix correction re-designed on the 3-D carrier deflection (with TE3 ≤ 0.10 µm added to STR-11), and the first-stage case under LD-08 recorded as not verified until the 3.9 CAD update. With the 0.5 mm boss the mass roll-up is 109.72 kg against 110 kg TBR (margin 0.28 kg; the step 3.7 offsets are no longer needed).

After these fixes, `run_all_tests` on the new full runs of steps 3.5 and 3.6: **20 of 20 test suites pass, 1,763 values, 0 failures**.

**Still open.** These need a design decision or a better model, not a tool fix:

- With the drawn helix correction the planetary meshes miss STR-01: S_H 0.99 against 1.2, and a dynamic S_F of 0.92 against 1.5 (3x band, ring side, the planet as built). A correction re-designed on the 3-D carrier deflection gives S_H 1.29 and a lowest dynamic S_F of 1.50 (3x, ring side; 1.54 on the sun side), at the limit. The 2x and 3x peaks sit at 83 % speed, inside the ±10 % margin of the bands, below the 90–101 % steady range.
- The planet model takes the carrier as a static, massless support (the four pins loaded + − + −). The carrier's own modes and the coupling of the four planets through it are not modelled; with the 1x and 3x phasing the four pin forces add up to a rotating force on the carrier, which its inertia is taken to hold. The 15 µm operating clearance is TBR with the bearing supplier.
- The first-stage case: the PCD 308 flange is not in the CAD, the LD-08 peak sits at an unfilleted corner, and the core-to-gearbox load path at the PCD 140 ring is not decided.
- The damping ring needs a model with contact-face kinematics, lift-off and axial sliding before any claim on its effect.
- The carrier LD-08 yield safety (2.15–2.25) is still a peak at an unfilleted corner of the model.
- The first-stage liner fits (NU2209, NU2210) take boss radii of 58 / 60 mm; the review measured 51.5 / 54 mm on the CAD bosses.

**What this does not cover.** The checks confirm that the tools apply their methods correctly. They do not replace the tests of the verification plan (requirements v4: 25 tests, 39 requirements that need a test), and they do not check the design inputs themselves (load spectrum, material data, supplier values marked TBD).

---

# Doğrulama notları

**TR.** MATLAB testleri her aracı aynı yöntemin bağımsız bir Python uygulamasıyla karşılaştırır. Bu, iki kodun aynı sonucu verdiğini gösterir; ikisinin de aynı yanlış okuduğu bir yöntemi yakalayamaz. Bu klasör, çalışmanın varsayımlarını paylaşmayan kontroller ekliyor:

- **El hesapları (bölüm 1):** oranlar (12,932, hedefin %0,07 altında), devirler, torklar, eksenler arası mesafe (145,97 mm), eş eksenlilik (45 + 2·37 = 119), eşit planet aralığı (164/4 = 41), planet uçları arasındaki boşluk (38,0 mm) ve hunting-tooth koşulu. Hepsi çalışmayla aynı.
- **Araçların baştan çalıştırılması (bölüm 2, 4):** temiz bir kopyada, 3.5 ve 3.6'nın tam koşularıyla birlikte 20 test paketinin 20'si geçiyor (1.699 değer, 0 hata). 1.3 boyutlandırma araması Faz 1 raporunu birebir tekrarlıyor (6.367 diş takımı, 5.733 geçerli tasarım). Tam koşular, commit edilmiş tabloları aynı sayılarla yeniden yazıyor; bulunan tek metin farkı (P109 rulman açıklaması) düzeltildi. Hızlı 18 paket GitHub Actions'ta (Linux, yalnızca PDE Toolbox) her gönderimde geçiyor; 3.5 ve 3.6 toplam 2,5 saat sürdüğü için yalnızca yerelde koşuyor. Adım 3.6'nın koşusu (88 dakika) 201 değerin 201'ini tutturuyor; planet modları ve sıcak durumda flanş bağlantısının Goodman emniyeti (1,21) Faz 3 notlarıyla aynı. Adım 3.5'in 3B sonlu eleman koşusu (48 dakika) 60 değerin 60'ını tutturuyor; planet kademesi gövdesi (sınır yükte 35–36 MPa, akma emniyeti 5,4), yatak yuvası rijitliği ve flanş kayma emniyeti (0,52) Faz 3 notlarıyla aynı. **Açık:** LD-08 yükünde taşıyıcının akma emniyeti notta 2,53, bu koşuda 2,15–2,25; 2'nin üstünde, nedeni (örneğin sonradan eklenen pim presi) doğrulanacak.
- **ISO çözümlü örnekleri (bölüm 3):** dişli aracı ISO/TR 6336-30'un iki örneğinde (helisel ve düz) temas gerilmesini %0,3, 2006 baskısının formları geri konunca diş dibi gerilmesini %0,35 içinde tutturuyor; formül hatası yok. Araç ISO 6336-3'ün güncel 2019 baskısını kullanıyor; örnekler 2006 baskısına göre hazırlanmış; helisel dişlide 2019 baskısı yaklaşık %12 daha düşük diş dibi gerilmesi verir. Rulman aracı ISO/TR 1281-1 formülleriyle birebir aynı.
- **Sonlu eleman düzeltmeleri (bölüm 5):** adım 2.8, 3.5 ve 3.6'nın analizleri bağımsız modellerle yeniden kuruldu. Çözücüler ve özel elemanlar doğru çıktı; bazı yük tanımları ve son işlem adımları yanlıştı. Düzeltildi, adımlar yeniden koşuldu ve her düzeltmeye modelin yük dengesini kontrol eden bir test eklendi (TC122–TC126). Başlıcaları:
  - **Adım 2.8:** iki pervane yatağı tepkisi aynı yönde uygulanıyordu. R5 flanş kökü sınır yükte 81 / 128 MPa yerine 40,6 / 72,4 MPa.
  - **Adım 3.5, planet kademesi gövdesi:** CATIA her deliği iki yarım yüze bölüyor; her yatak yuvasının yalnızca bir yarısı, tam delik alanıyla yükleniyordu. Dış yuva rijitliği 9,65e7 / 6,69e7 N/m. Flanş kökünde sınır gerilme 42,2 / 67,3 MPa (akma emniyeti 4,55 / 2,85). NU1024 gömleği tek başına n 1,22; göbek için +3,8 mm yerine +0,5 mm yetiyor.
  - **Dişli derecelendirmesi:** 3-B taşıyıcı pim eğikliği (25,8 µm) hesaba girince çizilen helis düzeltmesiyle güneş-planet S_H 0,99'a, planet S_F 1,05 / 1,00'e düşüyor. STR-01 sağlanmıyor; bu bir tasarım kararı.
  - **Adım 3.6:** ağ yükünde bir Gauss ağırlığı yanlıştı (yük 19/18 fazla). Planet statik çözümünde kavrama yayları topraklıydı. 1P gerilmesi düğüm düğüm çözülüyor. Gövde Goodman katsayısı (DYN-03 esası) 1,31. Sönüm halkası modeli geçerli değil, sonuçları "GEÇERSİZ" diye işaretli.
  - **Planet modeli:** dişler involüt kütleleri ve ataletleriyle, makaralar 56 mm boyunda ve kütleleriyle, 15 µm işletme boşluğuyla (±59° yük bölgesi, TBR), pim de taşıyıcıdaki destek rijitliği üzerinde (taşıyıcı sonlu eleman modelinden, dört pim + − + −: 9,6e8 / 5,4e8 N/m). Modlar belirgin düşüyor (y 4.008 → 1.802 Hz, spin 7.370 → 5.582 Hz); en düşük dinamik S_F artık 3x bandında 0,92.
  - **Açık kalanlar:** planet kademesi S_H / S_F, birinci kademe gövdesinin LD-08 payı ve PCD 308 flanşı, taşıyıcının kendi modları ve dört planetin taşıyıcı üzerinden bağlaşımı, sönüm halkasının temas modeli.
  - "Araçların baştan çalıştırılması" maddesinde adım 3.5 ve 3.6 için verilen değerler bu düzeltmelerden önceki koşulara ait. Final raporu ve Faz 3 notları bu değerlere göre düzeltildi; yazarın üç kararı raporun Ek A'sında: NU1024 göbeği 0,5 mm kalın, planet kademesi helis düzeltmesi 3-B taşıyıcı sehimine göre yeniden tasarlandı (STR-11'e TE3 ≤ 0,10 µm eklendi), birinci kademe gövdesi LD-08 için 3.9 CAD güncellemesine kadar doğrulanmamış sayılır. 0,5 mm'lik göbekle kütle toplamı 110 kg TBR sınırına karşı 109,72 kg (pay 0,28 kg; adım 3.7 dengelemeleri artık gerekmiyor). Düzeltmelerden sonra 20 test paketinin 20'si geçiyor (1.763 değer, 0 hata).
- **Kapsam dışı:** bu kontroller doğrulama planındaki testlerin (25 test) yerini tutmaz ve tasarım girdilerini (yük spektrumu, malzeme verileri, TBD tedarikçi değerleri) kontrol etmez.
