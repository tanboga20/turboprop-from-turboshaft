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

**What this does not cover.** The checks confirm that the tools apply their methods correctly. They do not replace the tests of the verification plan (requirements v4: 25 tests, 39 requirements that need a test), and they do not check the design inputs themselves (load spectrum, material data, supplier values marked TBD).

---

# Doğrulama notları

**TR.** MATLAB testleri her aracı aynı yöntemin bağımsız bir Python uygulamasıyla karşılaştırır. Bu, iki kodun aynı sonucu verdiğini gösterir; ikisinin de aynı yanlış okuduğu bir yöntemi yakalayamaz. Bu klasör, çalışmanın varsayımlarını paylaşmayan kontroller ekliyor:

- **El hesapları (bölüm 1):** oranlar (12,932, hedefin %0,07 altında), devirler, torklar, eksenler arası mesafe (145,97 mm), eş eksenlilik (45 + 2·37 = 119), eşit planet aralığı (164/4 = 41), planet uçları arasındaki boşluk (38,0 mm) ve hunting-tooth koşulu. Hepsi çalışmayla aynı.
- **Araçların baştan çalıştırılması (bölüm 2, 4):** temiz bir kopyada, 3.5 ve 3.6'nın tam koşularıyla birlikte 20 test paketinin 20'si geçiyor (1.699 değer, 0 hata). 1.3 boyutlandırma araması Faz 1 raporunu birebir tekrarlıyor (6.367 diş takımı, 5.733 geçerli tasarım). Tam koşular, commit edilmiş tabloları aynı sayılarla yeniden yazıyor; bulunan tek metin farkı (P109 rulman açıklaması) düzeltildi. Hızlı 18 paket GitHub Actions'ta (Linux, yalnızca PDE Toolbox) her gönderimde geçiyor; 3.5 ve 3.6 toplam 2,5 saat sürdüğü için yalnızca yerelde koşuyor. Adım 3.6'nın koşusu (88 dakika) 201 değerin 201'ini tutturuyor; planet modları ve sıcak durumda flanş bağlantısının Goodman emniyeti (1,21) Faz 3 notlarıyla aynı. Adım 3.5'in 3B sonlu eleman koşusu (48 dakika) 60 değerin 60'ını tutturuyor; planet kademesi gövdesi (sınır yükte 35–36 MPa, akma emniyeti 5,4), yatak yuvası rijitliği ve flanş kayma emniyeti (0,52) Faz 3 notlarıyla aynı. **Açık:** LD-08 yükünde taşıyıcının akma emniyeti notta 2,53, bu koşuda 2,15–2,25; 2'nin üstünde, nedeni (örneğin sonradan eklenen pim presi) doğrulanacak.
- **ISO çözümlü örnekleri (bölüm 3):** dişli aracı ISO/TR 6336-30'un iki örneğinde (helisel ve düz) temas gerilmesini %0,3, 2006 baskısının formları geri konunca diş dibi gerilmesini %0,35 içinde tutturuyor; formül hatası yok. Araç ISO 6336-3'ün güncel 2019 baskısını kullanıyor; örnekler 2006 baskısına göre hazırlanmış; helisel dişlide 2019 baskısı yaklaşık %12 daha düşük diş dibi gerilmesi verir. Rulman aracı ISO/TR 1281-1 formülleriyle birebir aynı.
- **Kapsam dışı:** bu kontroller doğrulama planındaki testlerin (25 test) yerini tutmaz ve tasarım girdilerini (yük spektrumu, malzeme verileri, TBD tedarikçi değerleri) kontrol etmez.
