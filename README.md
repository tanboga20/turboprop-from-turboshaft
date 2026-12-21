# Turboprop Dişli Kutusu Ön Tasarımı

*Turboprop Gearbox Preliminary Design*

[Türkçe](#türkçe) · [English](#english)

<p align="center">
  <img src="docs/screenshots/1_inputs_summary.png" width="48%" alt="Tasarım sonucu / Design result">
  <img src="docs/screenshots/2_view_3d.png" width="48%" alt="3B görünüm ve hareket / 3D view and motion">
  <img src="docs/screenshots/3_trace.png" width="48%" alt="Hesap izi, birinci kademe / Calculation trace, first stage">
  <img src="docs/screenshots/4_fea_t700.png" width="48%" alt="FEA (T700) aracında FE-06 / FE-06 in the FEA (T700) tool">
  <img src="docs/screenshots/5_architectures.png" width="48%" alt="Mimari karşılaştırma, PT6A örneği / Architecture comparison, PT6A example">
  <br><em>T700 çalışması: Tasarım sonucu, 3B görünüm, Hesap izi (birinci kademe), FEA (T700) aracında FE-06. Son görüntü: PT6A örneğinin serbest koşusunda (mimari otomatik, eksen serbest) Mimari karşılaştırma.</em>
  <br><em>The T700 study: the design result, the 3D view, the calculation trace (first stage), FE-06 in the FEA (T700) tool. Last image: the architecture comparison of the free run of the PT6A example (architecture automatic, either axis). Turkish interface.</em>
</p>

## Türkçe

Turboprop redüksiyon dişli kutularının (RGB) ön tasarımı için bir MATLAB masaüstü uygulaması. Güç aktarımı mühendisleri için yazıldı: motor ve pervane verileri adım adım girilir, uygulama bağımlı büyüklükleri kendisi hesaplar, uygun dişli kutusu mimarilerini eler, her birini boyutlandırıp karşılaştırır ve hesabın her adımını formülleri, birimleri ve kaynaklarıyla gösterir. Arayüz Türkçe; İngilizce ikinci dil.

**Bu sürüm**

- **Araç menüsü:** solda gruplanmış bir menü (Tasarım, Hesaplar, Raporlar ve proje), her araç kendi sayfasında. Ctrl+K araçları adlarında, özetlerinde ve anahtar sözcüklerinde arar; Ctrl+B menüyü daraltır.
- **Motor ve görev:** girdiler adım adım: tasarım sürücüleri, ikincil veriler, kısıtlar ve hedef. Her sayı alanının yanında birimi ve canlı izinli aralığı durur; bir adım, öncekiler tamamlanmadan açılmaz. Tork, dişli oranı, pervane uç Mach sayısı gibi türetilen büyüklükler formülleriyle gösterilir ve değiştirilemez. Çelişen bir girdi işaretlenir; mesajı değerin hangi yöne değişmesi gerektiğini, izinli aralığı ve çeliştiği parametreyi söyler, o parametreye tek tıkla gidilir. Çelişki giderilene kadar Hesapla kapalı kalır.
- **Beş mimari:**
  - M0: tek kaçık helisel kademe
  - M1: kaçık birinci kademe (helisel ya da düz) + planet kademesi
  - M2: eş eksenli iki planet kademesi
  - M3: iki yollu kaçık bileşik dişli (güç iki ara mile bölünür)
  - M4: eş eksenli tek planet kademesi

  Her mimari kendi diş sayısı aramasını yapar; dişliler sadeleştirilmiş ISO 6336 ile değerlendirilir, miller, rulmanlar (ISO 281), kritik hızlar ve kütle hesaplanır. M1, önceki projenin ([turboprop-from-turboshaft](https://github.com/tanboga20/turboprop-from-turboshaft)) test edilmiş adım 1.3 aramasıdır.
- **Otomatik ve zorlanmış koşu:** Mimari girdisi "otomatik" iken uygulama önce eler: her mimari oran penceresiyle, verdiği pervane ekseniyle (kaçık ya da eş eksenli) ve dönüş yönüyle sınanır. Pencereler her mimarinin diş sayısı arama aralıklarından çıkar ve kademe başına yayımlanmış oran sınırlarının içinde kalır (NASA RP-1152, Dudley, Lynwander); her eleme gerekçesini yazar. Elemeden geçen her mimari kendi aramasını yapar; tasarım verenler kütleye göre sıralanır, en hafifin 0,5 kg yakınındakiler arasında önce hunting, sonra oran hatası belirler. Tek bir mimari seçilirse yalnız o koşulur. Hesap sürerken ilerleme penceresi koşan mimariyi gösterir.
- **Mimari karşılaştırma:** her aday bir satırda: ekseni, dönüş yönü, durumu (sıralandı, düştü, elendi), sırası, kütlesi, seçilen tasarıma göre kütle farkı, doğrulama etiketi ve elenen ya da düşen adayın gerekçesi.
- **Tasarım sonucu ve 3B görünüm:** seçilen tasarımın diş sayıları, modülleri, oranı, kütlesi, uyarıları ve kapsamı (neyin hesaplandığı, neyin hesaplanmadığı); 3B görünümde dişliler gerçek oranlarıyla döner.
- **Hesap izi:** her adımın formülü, girdileri (değer, birim, kaynak), çıktıları ve kontrolleri; salt okunur.
- **Örnekler:** T700 çalışması ve yayımlanmış üç dişli kutusu: PT6A (1971 üretim standardı, SAE 710433), T56-A-1 (SAE 550075) ve CT7-9B/-9C (EASA TCDS IM.E.010). Her değer belgesi ve PDF sayfasıyla girer; yayımlanmamış bir değer "örnek varsayımı" olarak nedeniyle işaretlenir. Bir örnek tek seçimle bütün girdileri doldurur.
- **Doğrulama:** uygulamanın sonuçlarının gerçek dişli kutularından yüzde sapması ve her mimarinin etiketi (aşağıda).
- **Geçmiş:** önceki koşular; girdileri yeniden yüklenir ya da sonuçları yeniden gösterilir.
- **FEA (T700):** önceki projenin T700 örneğinin ayrıntılı tasarımından (uygulamanın bulduğu ön tasarımdan farklı bir geometri), o projenin düzeltilmiş sürümüne (commit 0c5336e) göre, bağımsız denetimin güvenilir ya da koşullu bulduğu, ya da denetimin bulduğu hatası düzeltilip yeniden koşulduktan sonra bağımsız bir kontrolle sınanan sonlu eleman sonuçları; her biri değeri, varsa analitik karşılığı ve şekli, kaynağı ve denetim notuyla. Gösterilmeyen sonuçlar gerekçeleriyle listelenir; kaynaklar [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md) dosyasında.
- **Hesaplar:** yedi bağımsız hesap aracı: dişli çifti (ISO 6336), planet kademesi, rulman ömrü ve seçici (ISO 281), kaymalı yatak (ISO 7902), mil, mil–göbek bağlantıları, cıvatalı bağlantı ve sıkma torku.
- **Raporlar:** hesap izinin şekilli HTML raporu ve PDF'i, bütün sonuçlar tek bir Excel çalışma kitabında (Excel kurulu olmadan), tasarımı yeniden hesaplayan açıklamalı MATLAB betiği ve görseller (PNG). Proje aracı tasarımın girdilerini ve araçların değerlerini tek bir dosyaya kaydeder ve açar.

Uygulama, önceki çalışmanın Faz 1 aramasını birebir yeniden üretir: T700 çalışması M1'e zorlanmış bir koşudur; aynı 6.367 diş sayısı takımı ve 5.733 geçerli tasarım, aynı seçilen tasarım (5 planet, 78,71 kg). Kabul testi bunu arayüz üzerinden denetler. Kütle modeli dişli, mil ve rulman çekirdeğine kaba bir gövde ekler ve henüz kalibre edilmemiştir; kütleler mimarileri karşılaştırmak içindir.

**Doğrulama ve etiketler**

Uygulama, yayımlanmış üç dişli kutusuyla iki koşuda karşılaştırılır. Serbest koşu (mimari otomatik, eksen serbest): gerçek mimari ilk ikide mi? Zorlanmış koşu (gerçek mimari, örneğin kendi ekseni): kademe oranları yüzde 10 içinde, sayılar birebir mi? Bir mimari, iki koşuyu en az bir gerçek örnekte geçerse "doğrulanmış", öteki her durumda "deneysel"dir. Kayıt [data/validation.csv](data/validation.csv), etiketler [data/labels.csv](data/labels.csv) dosyasında; uygulama doğrulamayı kendisi koşmaz, kaydı gösterir.

| Mimari | Etiket | Neden |
|---|---|---|
| M1 | doğrulanmış | T56-A-1: serbest koşuda birinci; zorlanmış koşuda kademe oranları 3,135 (yayımlanmış 3,125) ve 4 (4), planet sayısı 5 (5). Serbest koşuda yalnız iki mimari sıralandı, ilk ikide olmak bundan kendiliğinden çıkar. T56'nın planet sayısı bir patentten çıkarımdır: US 2,936,655 T56'yı anmaz. |
| M2 | deneysel | PT6A: iki koşu da kaldı. Serbest koşuda M2 sıralanmadı (M1 ve M3 sıralandı); zorlanmış koşu tasarım vermedi: 51.785 takım çiftinin hiçbiri birinci kademede planet rulmanı ömrünü (en iyisi 590 h, gereken 12.000 h) ya da planet boşluğunu sağlamadı. Uygulamanın modül serisi 2 mm'den başlar, PT6A'nın birinci kademesi 1,323 mm'dir. |
| M3 | deneysel | CT7-9: serbest koşuda ikinci (yalnız iki mimari sıralandı); zorlanmış koşu geçemez, çünkü yayımlanmış kademe oranı yok (toplam oran 15,905, yayımlanmış 15,896). |
| M0 | deneysel | Gerçek bir örnek yok. |
| M4 | deneysel | Gerçek bir örnek yok. PT6 turboşaftının birinci kademesiyle yapılan kademe düzeyindeki sınama etiket vermez: penceredeki 14 diş takımının hiçbiri boyutlanmadı (en yakını: planet rulmanı ömrü 437 h, gereken 12.000 h). |

*PT6 ailesinin sınırı:* uygulama planetleri makaralı rulmanlarla hesaplar; PT6A'nın planetleri ise kaymalı yataklarda (burç) döner (SAE 710433). Bu yüzden PT6A'da da PT6 turboşaftında da planet rulmanı ömrü bütün takımları durdurur; uygulamada kaymalı planet yatağı seçeneği yok.

*Tasarım vermeyen örnek:* PT6A örneği kendi ekseniyle (eş eksenli) tasarım vermez: elemeden yalnız M2 geçer (M4'ün penceresi 2,566 – 10, hedef oran 15,07) ve M2 yukarıdaki nedenle düşer. Eksen serbest bırakılınca M1 ve M3 sıralanır (son ekran görüntüsü). T56-A-1 ve CT7-9 örnekleri kendi eksenleriyle (kaçık) M1 ve M3'ü arar; ikisinde de M1 birinci, M3 ikinci sıradadır (CT7-9'un gerçek mimarisi M3'tür).

**Çalıştırma.** MATLAB'da depo klasöründe:

```matlab
gbd_setup          % klasörleri MATLAB yoluna ekler
GearboxDesigner    % uygulamayı açar
```

**Gereksinim:** MATLAB R2023b. Araç kutusu ve internet bağlantısı gerekmez.

**Testler:** `run_tests` bütün testleri (900'ü aşkın test) çalıştırır ve bir test geçmezse hata verir; tam paket yaklaşık 1 saat 35 dakika sürer (21 Aralık 2026, sınıfların toplamı: 5.632 s). `make_screenshots` yukarıdaki ekran görüntülerini yeniden üretir; `make_validation` doğrulama kaydını ve etiketleri yeniden yazar.

**Deneme .exe (Windows).** Derlemek için MATLAB Compiler gerekir (uygulamanın kendisi gerektirmez): MATLAB'da depo klasöründe `build_exe` `out/exe/GearboxDesigner.exe` dosyasını yazar; `out/` depoya girmez, .exe dağıtılmaz. MATLAB R2023b kurulu ve kurulum klasöründeki `runtime\win64` PATH'te olan bir bilgisayarda (`where.exe mclmcrrt23_2.dll` bunu gösterir) .exe çift tıklanınca ayrı bir MATLAB Runtime kurmadan açılır; yanında bir komut penceresi de açılır. MATLAB R2023b'si olmayan bir bilgisayarda ücretsiz MATLAB Runtime R2023b gerekir; bu yol denenmedi. Kurulum paketi ve indirme sayfası yol haritasında.

**Yol haritası**

- CATIA'da CAD ve montaj: her parçanın modeli, montaj ve montaj aşamaları.
- Teknik resimler: ölçülü resim sayfaları ve GD&T.
- Yeni hesap araçları.
- Kütle modelinin kalibrasyonu.
- Duyarlılık analizi: sonucun girdilere ve kabullere ne kadar bağlı olduğu.
- Sabit kabullerin ölçeklenmesi: T700 çalışmasından alınan sabit kabullerin (1P momenti, yatak açıklıkları, görev ve itki spektrumu, aksesuar kütlesi) motora göre ölçeklenmesi.
- Pervane ataleti tahmini.
- "FEA ile doğrula": seçilen tasarımın sonlu eleman analiziyle doğrulanması.
- Burulma dinamiği: seçilen tasarımın burulma titreşimi ve ani yüklere yanıtı (isteğe bağlı, Simscape Driveline ile).
- Paketleme: kurulum paketi (.mlappinstall), .exe ve indirme sayfası.

**Yöntem notu:** gereksinimler ve kararlar Hamit Tanboğa'ya aittir. Boyutlandırma testlerle doğrulanır (`tests/` klasörü, `run_tests`); bunların arasında önceki projenin doğrulanmış Faz 1 aramasıyla birebir karşılaştırma ve doğrulama kaydının yayımlanmış dişli kutularıyla denetimi de vardır. FEA (T700) aracındaki sonlu eleman sonuçları uygulamaya alınmadan önce bağımsız olarak denetlendi: denetim notları her kartta, gösterilmeyen sonuçların gerekçeleri araçtaki listede, kaynaklar [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md) dosyasında.

## English

A MATLAB desktop app for the preliminary design of turboprop reduction gearboxes (RGB). It is written for power transmission engineers: the engine and propeller data are entered step by step, and the app computes the dependent quantities itself, screens the gearbox architectures that fit, sizes and compares each of them, and shows every step of the calculation with its formulas, units and sources. The interface is in Turkish, with English as the second language.

**This version**

- **Tool menu:** a grouped menu on the left (Design, Calculations, Reports and project), each tool on its own page. Ctrl+K searches the tools by their names, summaries and keywords; Ctrl+B collapses the menu.
- **Engine and mission:** staged inputs: design drivers, secondary data, constraints and objective. Every number field shows its unit and its live allowed range; a step opens only when the steps before it are complete. Derived quantities such as the torque, the gear ratio and the propeller tip Mach number are shown with their formulas and cannot be edited. A conflicting input is marked; its message says in which direction the value must change, the allowed range and the parameter it conflicts with, and one click goes to that parameter. Compute stays off until the conflict is resolved.
- **Five architectures:**
  - M0: single offset helical stage
  - M1: offset first stage (helical or spur) + planetary stage
  - M2: two coaxial planetary stages
  - M3: offset compound gearbox with two paths (the power splits between two idler shafts)
  - M4: coaxial single planetary stage

  Each architecture runs its own tooth-count search; the gears are rated with a simplified ISO 6336, and the shafts, bearings (ISO 281), critical speeds and mass are computed. M1 is the tested step 1.3 search of the earlier project ([turboprop-from-turboshaft](https://github.com/tanboga20/turboprop-from-turboshaft)).
- **Automatic and forced runs:** with the Architecture input on "automatic", the app screens first: each architecture is checked against its ratio window, the propeller axis it gives (offset or coaxial) and its direction of rotation. The windows follow from the tooth-count search ranges of each architecture and lie within the published ratio limits per stage (NASA RP-1152, Dudley, Lynwander); every screening writes its reason. Each architecture that passes runs its own search; those that give a design are ranked by mass, and among those within 0.5 kg of the lightest the hunting ratio decides first, then the ratio error. When one architecture is chosen, only that one runs. While the run goes on, the progress dialog names the architecture running.
- **Architecture comparison:** one row per candidate: its axis, direction of rotation, state (ranked, failed, screened out), rank, mass, mass difference to the selected design, validation label and, for a candidate screened out or failed, the reason.
- **Design result and 3D view:** the tooth counts, modules, ratio, mass, warnings and coverage (what is computed and what is not) of the selected design; in the 3D view the gears turn at their true ratios.
- **Calculation trace:** the formula, inputs (value, unit, source), outputs and checks of every step; read-only.
- **Examples:** the T700 study and three published gearboxes: the PT6A (1971 production standard, SAE 710433), the T56-A-1 (SAE 550075) and the CT7-9B/-9C (EASA TCDS IM.E.010). Every value enters with its document and PDF page; a value that is not published is marked as an example assumption with its reason. One choice of an example fills every input.
- **Validation:** the percentage deviation of the app's results from real gearboxes and the label of each architecture (below).
- **History:** previous runs; their inputs can be loaded again or their results shown again.
- **FEA (T700):** finite-element results from the detailed design of the earlier project's T700 example (a different geometry from the preliminary design the app finds), as of that project's corrected version (commit 0c5336e), that an independent audit found reliable or conditional, or whose audit defect was fixed, rerun and then checked independently, each with its value, its analytic counterpart and figure where there is one, its source and the audit note. The results not shown are listed with their reasons; the sources are in [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md).
- **Calculations:** seven stand-alone calculators: gear pair (ISO 6336), planetary stage, bearing life and selector (ISO 281), plain bearing (ISO 7902), shaft, shaft–hub connections, bolted joint and tightening torque.
- **Reports:** the HTML report of the calculation trace with its figures and its PDF, every result in one Excel workbook (without Excel installed), an annotated MATLAB script that computes the design again, and figures (PNG). The Project tool saves and opens the inputs of the design and the values of every tool in one file.

The app reproduces the earlier study's Phase 1 search exactly: the T700 study is a run forced to M1, with the same 6,367 tooth-count sets and 5,733 valid designs and the same selected design (5 planets, 78.71 kg). The acceptance test checks this through the interface. The mass model adds a rough housing to the core of gears, shafts and bearings and is not calibrated yet; the masses serve to compare the architectures.

**Validation and labels**

The app is compared with three published gearboxes in two runs. The free run (architecture automatic, either axis): is the real architecture among the first two? The forced run (the real architecture, the example's own axis): are the stage ratios within 10 per cent and the counts exact? An architecture that passes both runs for at least one real example is "validated", in every other case "experimental". The record is in [data/validation.csv](data/validation.csv), the labels in [data/labels.csv](data/labels.csv); the app does not run the validation itself, it shows the record.

| Architecture | Label | Reason |
|---|---|---|
| M1 | validated | T56-A-1: first in the free run; in the forced run stage ratios 3.135 (published 3.125) and 4 (4), planet count 5 (5). Only two architectures were ranked in the free run, so a place among the first two follows from that alone. The planet count of the T56 is an inference from a patent: US 2,936,655 does not name the T56. |
| M2 | experimental | PT6A: both runs failed. In the free run M2 was not ranked (M1 and M3 were); the forced run gave no design: none of the 51,785 pairs of tooth sets met the planet bearing life of the first stage (best 590 h, 12,000 h required) or the planet gap. The module series of the app starts at 2 mm; the first stage of the PT6A has 1.323 mm. |
| M3 | experimental | CT7-9: second in the free run (only two architectures were ranked); the forced run cannot pass, as no stage ratio is published (total ratio 15.905, published 15.896). |
| M0 | experimental | No real example. |
| M4 | experimental | No real example. The stage-level check with the first stage of the PT6 turboshaft gives no label: none of the 14 tooth sets within the window could be sized (the nearest: planet bearing life 437 h, 12,000 h required). |

*The limit of the PT6 family:* the app sizes the planets on roller bearings, while the planets of the PT6A run on plain bearings (bushings, SAE 710433). This is why the planet bearing life stops every set both in the PT6A and in the PT6 turboshaft; the app has no plain planet bearing option.

*An example that gives no design:* the PT6A example with its own axis (coaxial) gives no design: only M2 passes the screening (the window of M4 is 2.566 – 10, the target ratio 15.07), and M2 fails for the reason above. With either axis, M1 and M3 are ranked (the last screenshot). The T56-A-1 and CT7-9 examples search M1 and M3 on their own (offset) axis; in both M1 ranks first and M3 second (the real architecture of the CT7-9 is M3).

**Running it.** In MATLAB, in the repository folder:

```matlab
gbd_setup          % adds the folders to the MATLAB path
GearboxDesigner    % opens the app
```

**Requirements:** MATLAB R2023b. No toolbox or internet connection is needed.

**Tests:** `run_tests` runs every test (over 900) and raises an error if one fails; the full suite takes about 1 h 35 min (21 Dec 2026, the sum of its classes: 5,632 s). `make_screenshots` makes the screenshots above again; `make_validation` writes the validation record and the labels again.

**Trial .exe (Windows).** Building it needs MATLAB Compiler (the app itself does not): in MATLAB, in the repository folder, `build_exe` writes `out/exe/GearboxDesigner.exe`; `out/` is not part of the repository and the .exe is not distributed. On a computer with MATLAB R2023b installed and the `runtime\win64` folder of the installation on the PATH (`where.exe mclmcrrt23_2.dll` shows it), a double click opens the .exe without a separate MATLAB Runtime; a command window opens beside it. A computer without MATLAB R2023b needs the free MATLAB Runtime R2023b; this has not been tried. The installer and the download page are on the roadmap.

**Roadmap**

- CAD and assembly in CATIA: a model of every part, the assembly and its stages.
- Technical drawings: dimensioned drawing sheets and GD&T.
- Further calculators.
- Calibration of the mass model.
- Sensitivity analysis: how much the result depends on the inputs and assumptions.
- Scaling of the fixed assumptions: the fixed assumptions taken from the T700 study (1P moment, bearing spans, duty and thrust spectrum, accessory mass) scaled to the engine.
- Propeller inertia estimate.
- "Verify with FEA": the selected design checked by a finite-element analysis.
- Torsional dynamics: the torsional vibration of the selected design and its response to sudden loads (optional, with Simscape Driveline).
- Packaging: an installer (.mlappinstall), the .exe and a download page.

**Method note:** the requirements and decisions are Hamit Tanboğa's. The sizing is verified by tests (the `tests/` folder, `run_tests`), among them an exact comparison with the earlier project's verified Phase 1 search and a check of the validation record against the published gearboxes. The finite-element results of the FEA (T700) tool were audited independently before they were included: the audit notes are on each card, the reasons for the results not shown in the tool's list and the sources in [data/fea_t700/KAYNAK.md](data/fea_t700/KAYNAK.md).
