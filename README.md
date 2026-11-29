# Turboprop Dişli Kutusu Ön Tasarımı

*Turboprop Gearbox Preliminary Design*

[Türkçe](#türkçe) · [English](#english)

<p align="center">
  <img src="docs/screenshots/1_inputs_summary.png" width="48%" alt="Girdiler ve Özet sekmesi / Inputs and the Summary tab">
  <img src="docs/screenshots/2_view_3d.png" width="48%" alt="3B görünüm / 3-D view">
  <img src="docs/screenshots/3_trace.png" width="48%" alt="Hesap izi, birinci kademe / Calculation trace, first stage">
  <img src="docs/screenshots/4_fea_t700.png" width="48%" alt="FEA (T700) sekmesinde FE-06 / FE-06 in the FEA (T700) tab">
  <br><em>Üstte: girdiler ve Özet, 3B görünüm. Altta: Hesap izi (birinci kademe), FEA (T700) sekmesinde FE-06.</em>
  <br><em>Top: the inputs and the summary, the 3-D view. Bottom: the calculation trace (first stage), FE-06 in the FEA (T700) tab. Turkish interface.</em>
</p>

## Türkçe

Turboprop redüksiyon dişli kutularının (RGB) ön tasarımı için bir MATLAB masaüstü uygulaması. Güç aktarımı mühendisleri için yazıldı: motor ve pervane verileri adım adım girilir, uygulama bağımlı büyüklükleri kendisi hesaplar, dişli kutusunu boyutlandırır ve hesabın her adımını formülleri, birimleri ve kaynaklarıyla gösterir. Arayüz Türkçe; İngilizce ikinci dil.

**Bu sürüm (Plan 1)**

- **Kademeli girdi:** tasarım sürücüleri, ikincil veriler, kısıtlar ve hedef. Her sayı alanının yanında birimi ve canlı izinli aralığı durur; bir adım, öncekiler tamamlanmadan açılmaz. Kütüphanede önceki çalışmanın T700 sınıfı motoru ve pervanesi var; başka bir motor "Kendi motorum" ile girilir.
- **Bağımlılıklar ve çelişkiler:** tork, dişli oranı, pervane uç Mach sayısı gibi türetilen büyüklükler formülleriyle gösterilir ve değiştirilemez. Çelişen bir girdi işaretlenir, mesajı hangi parametreyle çeliştiğini ve izinli aralığı söyler; çelişki giderilene kadar Hesapla kapalı kalır.
- **M1 mimarisi** (kaçık helisel birinci kademe + planet kademesi), önceki projenin ([turboprop-from-turboshaft](https://github.com/tanboga20/turboprop-from-turboshaft)) test edilmiş adım 1.3 aramasıyla boyutlandırılır: bütün geçerli diş sayısı takımları taranır, dişliler sadeleştirilmiş ISO 6336 ile değerlendirilir, miller, rulmanlar, kritik hızlar ve kütle hesaplanır, seçim en hafif tasarımlar arasından yapılır.
- **Hesap izi:** her adımın formülü, girdileri (değer, birim, kaynak), çıktıları ve kontrolleri; salt okunur.
- **Çıktılar:** aynı sonucu veren açıklamalı MATLAB betiği, HTML rapor ve görseller (PNG).
- **FEA (T700) sekmesi:** önceki projenin T700 örneğinin ayrıntılı tasarımından (uygulamanın bulduğu ön tasarımdan farklı bir geometri), o projenin düzeltilmiş sürümüne (commit 1d3a208) göre, bağımsız denetimin güvenilir ya da koşullu bulduğu, ya da denetimin bulduğu hatası düzeltilip yeniden koşulduktan sonra bağımsız bir kontrolle sınanan sonlu eleman sonuçları; her biri değeri, varsa analitik karşılığı ve şekli, kaynağı ve denetim notuyla. Gösterilmeyen sonuçlar gerekçeleriyle listelenir; kaynaklar [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md) dosyasında.

Uygulama, önceki çalışmanın Faz 1 aramasını birebir yeniden üretir: aynı 6.367 diş sayısı takımı ve 5.733 geçerli tasarım, aynı seçilen tasarım (5 planet, 78,71 kg). Kabul testi bunu arayüz üzerinden denetler. Gerçek dişli kutularıyla karşılaştırma, diğer mimariler ve CAD sonraki planlarda.

**Çalıştırma.** MATLAB'da depo klasöründe:

```matlab
gbd_setup          % klasörleri MATLAB yoluna ekler
GearboxDesigner    % uygulamayı açar
```

**Gereksinim:** MATLAB R2023b. Araç kutusu ve internet bağlantısı gerekmez.

**Testler:** `run_tests` bütün testleri çalıştırır (yaklaşık 10 dakika) ve bir test geçmezse hata verir. `make_screenshots` yukarıdaki ekran görüntülerini yeniden üretir.

**Deneme .exe (Windows).** Derlemek için MATLAB Compiler gerekir (uygulamanın kendisi gerektirmez): MATLAB'da depo klasöründe `build_exe` yaklaşık yarım dakikada `out/exe/GearboxDesigner.exe` dosyasını yazar; `out/` depoya girmez, .exe dağıtılmaz. MATLAB R2023b kurulu ve kurulum klasöründeki `runtime\win64` PATH'te olan bir bilgisayarda (`where.exe mclmcrrt23_2.dll` bunu gösterir) .exe çift tıklanınca ayrı bir MATLAB Runtime kurmadan açılır; yanında bir komut penceresi de açılır. MATLAB R2023b'si olmayan bir bilgisayarda ücretsiz MATLAB Runtime R2023b gerekir; bu yol denenmedi. Kurulum paketi ve indirme sayfası Plan 6'da.

**Yol haritası**

- Plan 2: M0 (tek kademe kaçık helisel), M2 (iki kademe planet), M3 (kaçık bileşik, güç iki yola bölünür), M4 (tek kademe planet), M1'e düz birinci kademe seçeneği ve mimari eleme.
- Plan 3: kütle modeli kalibrasyonu, gerçek dişli kutularıyla karşılaştırma, duyarlılık, pervane ataleti tahmini, isteğe bağlı "FEA ile doğrula".
- Plan 4: CAD parça ve montaj makroları.
- Plan 5: teknik resim ve 3D GD&T.
- Plan 6: paketleme: .mlappinstall, .exe, indirme sayfası.

**Yöntem notu:** gereksinimler ve kararlar Hamit Tanboğa'ya aittir. Kod bir yapay zekâ asistanının yardımıyla geliştirildi ve yazar tarafından incelendi. Boyutlandırma testlerle doğrulanır (`tests/` klasörü, `run_tests`); bunların arasında önceki projenin doğrulanmış Faz 1 aramasıyla birebir karşılaştırma da vardır. FEA (T700) sekmesindeki sonlu eleman sonuçları uygulamaya alınmadan önce bağımsız olarak denetlendi: denetim notları her kartta, gösterilmeyen sonuçların gerekçeleri sekmedeki listede, kaynaklar [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md) dosyasında.

## English

A MATLAB desktop app for the preliminary design of turboprop reduction gearboxes (RGB). It is written for power transmission engineers: the engine and propeller data are entered step by step, and the app computes the dependent quantities itself, sizes the gearbox and shows every step of the calculation with its formulas, units and sources. The interface is in Turkish, with English as the second language.

**This version (Plan 1)**

- **Staged inputs:** design drivers, secondary data, constraints and objective. Every number field shows its unit and its live allowed range; a step opens only when the steps before it are complete. The library holds the earlier study's T700-class engine and its propeller; any other engine is entered as a custom engine.
- **Dependencies and conflicts:** derived quantities such as the torque, the gear ratio and the propeller tip Mach number are shown with their formulas and cannot be edited. A conflicting input is marked, its message names the parameter it conflicts with and the allowed range, and Compute stays off until the conflict is resolved.
- **M1 architecture** (offset helical first stage + planetary stage), sized by the tested step 1.3 search of the earlier project ([turboprop-from-turboshaft](https://github.com/tanboga20/turboprop-from-turboshaft)): every valid tooth-count set is scanned, the gears are rated with a simplified ISO 6336, the shafts, bearings, critical speeds and mass are computed, and the design is selected among the lightest ones.
- **Calculation trace:** the formula, inputs (value, unit, source), outputs and checks of every step; read-only.
- **Outputs:** an annotated MATLAB script that gives the same result, an HTML report and figures (PNG).
- **FEA (T700) tab:** finite-element results from the detailed design of the earlier project's T700 example (a different geometry from the preliminary design the app finds), as of that project's corrected version (commit 1d3a208), that an independent audit found reliable or conditional, or whose audit defect was fixed, rerun and then checked independently, each with its value, its analytic counterpart and figure where there is one, its source and the audit note. The results not shown are listed with their reasons; the sources are in [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md).

The app reproduces the earlier study's Phase 1 search exactly: the same 6,367 tooth-count sets and 5,733 valid designs, the same selected design (5 planets, 78.71 kg). The acceptance test checks this through the interface. Comparison with real gearboxes, other architectures and CAD come in later plans.

**Running it.** In MATLAB, in the repository folder:

```matlab
gbd_setup          % adds the folders to the MATLAB path
GearboxDesigner    % opens the app
```

**Requirements:** MATLAB R2023b. No toolbox or internet connection is needed.

**Tests:** `run_tests` runs every test (about 10 minutes) and raises an error if one fails. `make_screenshots` makes the screenshots above again.

**Trial .exe (Windows).** Building it needs MATLAB Compiler (the app itself does not): in MATLAB, in the repository folder, `build_exe` writes `out/exe/GearboxDesigner.exe` in about half a minute; `out/` is not part of the repository and the .exe is not distributed. On a computer with MATLAB R2023b installed and the `runtime\win64` folder of the installation on the PATH (`where.exe mclmcrrt23_2.dll` shows it), a double click opens the .exe without a separate MATLAB Runtime; a command window opens beside it. A computer without MATLAB R2023b needs the free MATLAB Runtime R2023b; this has not been tried. The installer and the download page come in Plan 6.

**Roadmap**

- Plan 2: M0 (single-stage offset helical), M2 (two-stage planetary), M3 (offset compound, power split into two paths), M4 (single-stage planetary), a spur first-stage option for M1 and architecture screening.
- Plan 3: mass model calibration, comparison with real gearboxes, sensitivity, propeller inertia estimate, an optional "Verify with FEA" step.
- Plan 4: CAD part and assembly macros.
- Plan 5: drawings and 3D GD&T.
- Plan 6: packaging: .mlappinstall, .exe, download page.

**Method note:** the requirements and decisions are Hamit Tanboğa's. The code was developed with the help of an AI assistant and reviewed by the author. The sizing is verified by tests (the `tests/` folder, `run_tests`), among them an exact comparison with the earlier project's verified Phase 1 search. The finite-element results of the FEA (T700) tab were audited independently before they were included: the audit notes are on each card, the reasons for the results not shown in the tab's list and the sources in [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md).
