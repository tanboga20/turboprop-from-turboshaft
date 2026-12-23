# Turboprop Dişli Kutusu Ön Tasarımı

*Turboprop Gearbox Preliminary Design*

[Türkçe](#türkçe) · [English](#english)

<p align="center">
  <img src="docs/screenshots/1_inputs_summary.png" width="48%" alt="Tasarım sonucu / Design result">
  <img src="docs/screenshots/2_view_3d.png" width="48%" alt="3B görünüm ve hareket / 3D view and motion">
  <img src="docs/screenshots/3_trace.png" width="48%" alt="Hesap izi, birinci kademe / Calculation trace, first stage">
  <img src="docs/screenshots/4_fea.png" width="48%" alt="FEA sonuçları / FEA results">
  <img src="docs/screenshots/5_architectures.png" width="48%" alt="Düzen karşılaştırması, PT6A örneği / Architecture comparison, PT6A example">
  <br><em>T700 örneği: Tasarım sonucu, 3B görünüm, Hesap izi (birinci kademe), FEA sonuçları. Son görüntü: PT6A örneğinin serbest koşusunda (mimari otomatik, eksen serbest) Mimari karşılaştırma.</em>
  <br><em>The T700 example: the design result, the 3D view, the calculation trace (first stage), the FEA results. Last image: the architecture comparison of the free run of the PT6A example (architecture automatic, either axis). Turkish interface.</em>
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
- **Örnekler:** T700 ve yayımlanmış üç dişli kutusu: PT6A (1971 üretim standardı, SAE 710433), T56-A-1 (SAE 550075) ve CT7-9B/-9C (EASA TCDS IM.E.010). Her değer belgesi ve PDF sayfasıyla girer; yayımlanmamış bir değer "örnek varsayımı" olarak nedeniyle işaretlenir. Bir örnek tek seçimle bütün girdileri doldurur.
- **Doğrulama:** uygulamanın sonuçlarının gerçek dişli kutularından yüzde sapması, örnek ve büyüklük başına özeti ve her mimarinin etiketi (aşağıda).
- **Geçmiş:** önceki koşular; girdileri yeniden yüklenir ya da sonuçları yeniden gösterilir.
- **FEA sonuçları:** kütüphanedeki her motor ve açık tasarım için, seçilen dişli kutusunun uygulamanın kendi sonlu eleman analizleri: diş dibi, planet taşıyıcı, gövde, sıcaklıkla birlikte gövde ve hattın burulması. Her kartta renkli şekil, belirleyici değer, sınırı ve yargı vardır. Kütüphane motorlarının sonuçları uygulamayla gelir (`data/fea`); bunları `make_fea_results` yeniden üretir. Yeni bir hesap PDE Toolbox ister, burulma istemez.
- **Hesaplar:** on iki bağımsız hesap aracı: dişli çifti (ISO 6336), planet kademesi, rulman ömrü ve seçici (ISO 281), kaymalı yatak (ISO 7902), mil, mil–göbek bağlantıları, cıvatalı bağlantı ve sıkma torku, verim ve ısı dengesi, yağlama sistemi (memeler, borular, pompalar, soğutucu, tank), geçmeler ve toleranslar, geometrik toleranslar, tolerans yığılması. Çoğu, değerlerini tek tıkla seçilen tasarımdan alır.
- **Planet yatağı:** M1, M2 ve M4'ün planetleri makaralı (varsayılan, ISO 281 ömrü) ya da kaymalı yatakla (yağ filmi, ortalama basınç ve yağ sıcaklığı) boyutlandırılır. Kaymalı yatağa giren yağın sıcaklığı bir girdidir (varsayılan 70 °C); yağlama sayfası tasarımdan aynı değeri alır.
- **Duyarlılık:** seçilen girdiler tek tek değiştirilir, tasarım her seferinde yeniden aranır; kütledeki değişim çizim ve tabloyla gösterilir.
- **Montajlı kütle tahmini:** hesaplanan kütleden, montajı yapılmış dişli kutusunun beklenen kütlesi ve aralığı (giriş tahriki, yağ soğutucusu ve yağ deposu hariç). İki kütlenin neden farklı olduğu kartta yazar.
- **Raporlar:** hesap izinin şekilli HTML raporu ve PDF'i, bütün sonuçlar tek bir Excel çalışma kitabında (Excel kurulu olmadan), tasarımı yeniden hesaplayan açıklamalı MATLAB betiği ve görseller (PNG). Proje aracı tasarımın girdilerini ve araçların değerlerini tek bir dosyaya kaydeder ve açar.

Uygulama, önceki çalışmanın Faz 1 aramasını onun varsayımlarıyla birebir yeniden üretir: aynı 6.367 diş sayısı takımı, aynı 5.733 geçerli tasarım ve aynı seçilen tasarım (5 planet, 78,71 kg). Testler bunu denetler. Uygulamanın kendi hesabı üç yerde ayrılır. Dişlilerin ömrü görev profiliyle sayılır (ISO 6336-6:2019). Önceki çalışmada dişliler bütün ömür tam torkta çalışıyordu. Planet rulmanlarının ömrü, pimin eğikliği, rulmanın boşluğu ve sıcak yağ hesaba katılınca da yetmelidir (ISO 16281:2025). Üç planette yük paylaşımı katsayısı 1,00 yerine 1,05'tir. T700 örneği bugün M1'e zorlanmış koşuda 5.106 geçerli tasarım bulur ve 4 planetli, 76,88 kg'lık tasarımı seçer. Sonra millerini burulma titreşimine göre büyütür ve 79,36 kg gösterir. Kabul testi bunu arayüz üzerinden denetler. Hesaplanan kütle kaba bir modelin sonucudur: dişliler, miller, rulmanlar, gövde ve küçük parçalar için bir pay. Düzenler bu kütleyle sıralanır. Montajlı kütle ayrı bir satırdır ve kaba bir tahmindir. Dişlileri bütün ömür tam torkta hesaplanan T700 tasarımı 78,7 kg, aynı yolla hesaplanıp ayrıntılı çizilen dişli kutusu 109,7 kg'dır. Aradaki 31 kg'ın 22,4 kg'ı parçaların ayrıntılı çizilince ağırlaşmasından, 4,1 kg'ı aksesuar tahriklerinden, 4,5 kg'ı yağ donanımı ile bağlantı parçalarından gelir. Bu oran (1,394) yalnız T700 motorunda kullanılır. Yanındaki aralık (61,4–111,2 kg) yayımlanmış kütle bağıntılarını da kapsar. Diğer motorlarda yalnız bu bağıntıların aralığı, varsa motorun kendi dişli kutusunun yayımlanmış kütlesi gösterilir. Karşılaştırma için: T56-A-1 örneğinin tasarımı 281,7 kg, aynı aileden T56-A-14'ün kutusu 254,9 kg'dır (NASA CR-168115, PDF s. 105).

**Doğrulama ve etiketler**

Uygulama, yayımlanmış üç dişli kutusuyla iki koşuda karşılaştırılır. Serbest koşu (mimari otomatik, eksen serbest): gerçek mimari ilk ikide mi? Zorlanmış koşu: gerçek mimari ve gerçek kutunun planet sayısı hesaba verilir. Kademe oranları yüzde 10 içinde, güç yolu sayısı birebir mi? Uygulamanın kendi seçtiği planet sayısı ikinci satırda durur ve etiketi değiştirmez. Bir mimari, iki koşuyu en az bir gerçek örnekte geçerse "doğrulanmış", diğer her durumda "deneysel"dir. Bir sınırı varsayılandan gevşek alan örnek bunun için sayılmaz. Kayıt [data/validation.csv](data/validation.csv), etiketler [data/labels.csv](data/labels.csv) dosyasında; uygulama doğrulamayı kendisi koşmaz, kaydı gösterir.

| Mimari | Etiket | Neden |
|---|---|---|
| M1 | doğrulanmış | T56-A-1: serbest koşuda birinci. Zorlanmış koşuda 5 planet verildi: kademe oranları 3,114 (yayımlanmış 3,125) ve 4 (4) çıktı. Uygulamanın kendi seçtiği en hafif tasarım ise 4 planetlidir: oranları 2,852 ve 4,390, aramadaki kütlesi 262,0 kg. 5 planetle bu kütle 282,9 kg olur. Uygulama milleri ve planetleri tüm denetimlere göre büyüttükten sonra 4 planetli tasarım 283,8 kg gelir. Serbest koşuda yalnız iki mimari sıralandı, ilk ikide olmak bundan kendiliğinden çıkar. T56'nın planet sayısı bir patentten çıkarımdır: US 2,936,655 T56'yı anmaz. |
| M2 | deneysel | PT6A: iki koşu da geçti, ama etiket vermez. Serbest koşuda birinci (üç mimari sıralandı); zorlanmış koşuda kademe oranları 5,000 (yayımlanmış 5,333) ve 3,019 (2,826), planet sayıları 3 (3) ve 5 (5). Örnek, gerçek kutu gibi kaymalı planet yatağıyla ve 1,25 mm'den başlayan modüllerle koşar (birinci kademenin yayımlanan modülü 1,323 mm). Yağın yataktan çıkış sınırı 120 °C alınmıştır. Bu, 100 °C'lik varsayılandan gevşek bir varsayımdır, motorun verisi değildir. Varsayılan sınırla M2 tasarım vermez. |
| M3 | deneysel | CT7-9: serbest koşuda ikinci (yalnız iki mimari sıralandı); zorlanmış koşu geçemez, çünkü yayımlanmış kademe oranı yok (toplam oran 15,905, yayımlanmış 15,896). Tasarımın kütlesi 149,5 kg'dır, yayımlanmış üst sınır 170,5 kg. |
| M0 | deneysel | Gerçek bir örnek yok. |
| M4 | deneysel | Gerçek bir örnek yok. PT6 turboşaftının birinci kademesiyle yapılan kademe düzeyindeki sınama etiket vermez: penceredeki 14 diş takımının hiçbiri boyutlanmadı (en yakını: planet rulmanı ömrü 290 h, gereken 8.000 h). |

*PT6 ailesinin yatakları:* PT6A'nın planetleri kaymalı yataklarda (burç) döner (SAE 710433). Uygulama planetleri varsayılan olarak makaralı rulmanlarla hesaplar, PT6A örneği ise "kaymalı" planet yatağı girdisiyle gelir. O zaman ömrün yerini yağ filmi, ortalama basınç ve yağ sıcaklığı alır (ISO 7902-1/-3:2026). Belirleyici olan yağın sıcaklığıdır. Ortalama basıncı 7 MPa'nın altına indiren büyük yatakta yağ 100 °C'nin üstünde çıkar, bu yüzden basınç sınırını yükseltmek tek başına yetmez. Bu 100 °C genel makinelerin sınırıdır (ISO 7902-3:2026, Tablo 4). NASA'nın planet yatağı deneyinde yağ yaklaşık 120 °C'de girdi ve en çok 30 °C ısındı (NTRS 20010033258, PDF s. 6). Örnek bu yüzden 120 °C ile gelir ve tasarımda yağ 107,3 °C'de çıkar. 7 MPa sınırı değiştirilmemiştir. PT6 turboşaftının kademe sınaması makaralı yatakla kalır ve onu planet rulmanı ömrü durdurur.

*Örneklerin tasarımları:* her örnek kendi ekseniyle bir tasarım verir. PT6A (eş eksenli) M2 ile 38,3 kg, T56-A-1 (kaçık) M1 ile 283,8 kg, CT7-9 (kaçık) M1 ile 121,3 kg çıkar. T56-A-1 ve CT7-9'da M3 ikinci sıradadır (CT7-9'un gerçek mimarisi M3'tür). Üçünde de dişli kutusunu motorun tork sınırı boyutlandırır: kalkış gücünü %10 artırmak T56-A-1'in ve CT7-9'un tasarımını değiştirmez, çünkü kalkış torku tork sınırının altında kalır (T56-A-1'de 3.355 kW'a, CT7-9'da 1.594 kW'a kadar). Sonuç sayfası bunu söyler.

*Eksik veri:* hiçbir motor T700 örneğinin yüklerini kullanmaz. Uygulama önce motorun, uçağın ve pervanenin yayımlanmış verisini alır, yoksa yayımlanmış bir yöntemle tahmin eder ya da değeri sorar. Her değerin kaynağı hesap izinde yazar. Verisi olmayan kontrol "değerlendirilemedi" görünür, geçti sayılmaz: örneğin 1P momenti hesaba katılmayan bir tasarımda pervane milinin yorulması. Uygulamanın kendi tahminleri en küçük ve en büyük değerleriyle gösterilir; hesap güvenli taraftaki değeri kullanır.

**Çalıştırma.** MATLAB'da depo klasöründe:

```matlab
gbd_setup          % klasörleri MATLAB yoluna ekler
GearboxDesigner    % uygulamayı açar
```

**Gereksinim:** MATLAB R2023b. Araç kutusu ve internet bağlantısı gerekmez.

**Testler:** `run_tests` bütün testleri (1.000'i aşkın test) çalıştırır ve bir test geçmezse hata verir; tam paket yaklaşık 1 saat 30 dakika sürer (22 Aralık 2026, sınıfların toplamı: 5.397 s). `make_screenshots` yukarıdaki ekran görüntülerini yeniden üretir; `make_validation` doğrulama kaydını ve etiketleri yeniden yazar.

**Deneme .exe (Windows).** Derlemek için MATLAB Compiler gerekir (uygulamanın kendisi gerektirmez): MATLAB'da depo klasöründe `build_exe` `out/exe/GearboxDesigner.exe` dosyasını yazar; `out/` depoya girmez, .exe dağıtılmaz. MATLAB R2023b kurulu ve kurulum klasöründeki `runtime\win64` PATH'te olan bir bilgisayarda (`where.exe mclmcrrt23_2.dll` bunu gösterir) .exe çift tıklanınca ayrı bir MATLAB Runtime kurmadan açılır; yanında bir komut penceresi de açılır. MATLAB R2023b'si olmayan bir bilgisayarda ücretsiz MATLAB Runtime R2023b gerekir; bu yol denenmedi. Kurulum paketi ve indirme sayfası yol haritasında.

**Yol haritası**

- CATIA'da CAD ve montaj: her parçanın modeli, montaj ve montaj aşamaları.
- Teknik resimler: ölçülü resim sayfaları ve GD&T.
- Kütle kestiriminin daha çok ölçülmüş dişli kutusuyla kalibrasyonu.
- Burulma dinamiği: seçilen tasarımın burulma titreşimi ve ani yüklere yanıtı (isteğe bağlı, Simscape Driveline ile).
- Paketleme: kurulum paketi (.mlappinstall), .exe ve indirme sayfası.

**Lisans:** BSD 3-Clause ([LICENSE](LICENSE)). Uygulama bir ön tasarım aracıdır; çıktısı üretim onayı değildir.

**Yöntem notu:** gereksinimler ve kararlar Hamit Tanboğa'ya aittir. Boyutlandırma testlerle doğrulanır (`tests/` klasörü, `run_tests`); bunların arasında önceki projenin doğrulanmış Faz 1 aramasıyla birebir karşılaştırma ve doğrulama kaydının yayımlanmış dişli kutularıyla denetimi de vardır.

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
- **Examples:** the T700 and three published gearboxes: the PT6A (1971 production standard, SAE 710433), the T56-A-1 (SAE 550075) and the CT7-9B/-9C (EASA TCDS IM.E.010). Every value enters with its document and PDF page; a value that is not published is marked as an example assumption with its reason. One choice of an example fills every input.
- **Validation:** the percentage deviation of the app's results from real gearboxes, its summary per example and quantity, and the label of each architecture (below).
- **History:** previous runs; their inputs can be loaded again or their results shown again.
- **FEA results:** the app's own finite-element analyses of the chosen gearbox, for every engine of the library and for the design that is open: tooth root, planet carrier, housing, housing with temperature and torsion of the line. Each card has the coloured figure, the value that decides, its limit and the verdict. The results of the library engines come with the app (`data/fea`); `make_fea_results` makes them again. A new calculation needs the PDE Toolbox; the torsion does not.
- **Calculations:** twelve stand-alone calculators: gear pair (ISO 6336), planetary stage, bearing life and selector (ISO 281), plain bearing (ISO 7902), shaft, shaft–hub connections, bolted joint and tightening torque, efficiency and heat balance, lubrication system (jets, pipes, pumps, cooler, tank), fits and tolerances, geometric tolerances, tolerance stack. Most of them take their values from the selected design with one click.
- **Planet bearing:** the planets of M1, M2 and M4 are sized on roller bearings (the default, ISO 281 life) or on plain bearings (oil film, mean pressure and oil temperature). The temperature of the oil fed to the plain bearings is an input (default 70 °C); the lubrication page takes the same value from the design.
- **Sensitivity:** the chosen inputs are changed one at a time and the design is searched again each time; the change in mass is shown as a drawing and a table.
- **Installed mass estimate:** from the calculated mass, the expected mass of the installed gearbox and its range (without the input drive, the oil cooler and the oil tank). The card says why the two masses differ.
- **Reports:** the HTML report of the calculation trace with its figures and its PDF, every result in one Excel workbook (without Excel installed), an annotated MATLAB script that computes the design again, and figures (PNG). The Project tool saves and opens the inputs of the design and the values of every tool in one file.

With the assumptions of the earlier example the app reproduces its Phase 1 search exactly: the same 6,367 tooth-count sets, 5,733 valid designs and the same selected design (5 planets, 78.71 kg). The tests check this. The app's own calculation differs in three places. The life of the gears is counted with the mission profile (ISO 6336-6:2019). In the earlier study the gears ran at full torque for the whole life. The planet bearings must also live long enough with the tilt of the pin, the clearance of the bearing and the hot oil (ISO 16281:2025). With three planets the load sharing factor is 1.05 instead of 1.00. The T700 study, a run forced to M1, now finds 5,106 valid designs and selects one with 4 planets and 76.88 kg. Then it makes the shafts of this design larger for the torsional vibration and shows 79.36 kg. The acceptance test checks this through the interface. The calculated mass is the result of a rough model: the gears, the shafts, the bearings, the housing and an allowance for small parts. The arrangements are ranked by it. The installed mass is a separate line and a rough estimate. The T700 design with its gears rated at full torque for the whole life has 78.7 kg. The gearbox rated in the same way and drawn in detail has 109.7 kg. Of the 31 kg between them, 22.4 kg come from parts that grow heavier once they are drawn in detail, 4.1 kg from the accessory drives and 4.5 kg from the oil hardware and the fasteners. This ratio (1.394) is used for the T700 engine only. The range beside it (61.4–111.2 kg) also covers the published mass relations. For other engines the app shows the range of these relations alone and, where there is one, the published mass of the engine's own gearbox. For comparison: the design of the T56-A-1 example has 281.7 kg, the gearbox of the T56-A-14, of the same family, 254.9 kg (NASA CR-168115, PDF p. 105).

**Validation and labels**

The app is compared with three published gearboxes in two runs. The free run (architecture automatic, either axis): is the real architecture among the first two? The forced run is given the real architecture and the planet number of the real gearbox: are the stage ratios within 10 per cent and the number of power paths exact? The planet number the app chooses itself stays in a second row and does not change the label. An architecture that passes both runs for at least one real example is "validated", in every other case "experimental". An example that sets a limit looser than its default does not count for this. The record is in [data/validation.csv](data/validation.csv), the labels in [data/labels.csv](data/labels.csv); the app does not run the validation itself, it shows the record.

| Architecture | Label | Reason |
|---|---|---|
| M1 | validated | T56-A-1: first in the free run. The forced run was given 5 planets: stage ratios 3.114 (published 3.125) and 4 (4). The lightest design, which the app chooses itself, has 4 planets: ratios 2.852 and 4.390, mass in the search 262.0 kg. With 5 planets that mass is 282.9 kg. After the app has made the shafts and planets larger for the full check, the design with 4 planets weighs 283.8 kg. Only two architectures were ranked in the free run, so a place among the first two follows from that alone. The planet count of the T56 is an inference from a patent: US 2,936,655 does not name the T56. |
| M2 | experimental | PT6A: both runs passed, but they give no label. First in the free run (three architectures were ranked); in the forced run stage ratios 5.000 (published 5.333) and 3.019 (2.826), planet counts 3 (3) and 5 (5). Like the real gearbox, the example runs with plain planet bearings, and its modules start at 1.25 mm (the published module of the first stage is 1.323 mm). The limit of the oil leaving the bearing is 120 °C. This assumption is looser than the default of 100 °C and is no data of the engine. With the default limit M2 gives no design. |
| M3 | experimental | CT7-9: second in the free run (only two architectures were ranked); the forced run cannot pass, as no stage ratio is published (total ratio 15.905, published 15.896). The mass of the design is 149.5 kg, the published upper bound 170.5 kg. |
| M0 | experimental | No real example. |
| M4 | experimental | No real example. The stage-level check with the first stage of the PT6 turboshaft gives no label: none of the 14 tooth sets within the window could be sized (the nearest: planet bearing life 290 h, 8,000 h required). |

*The bearings of the PT6 family:* the planets of the PT6A run on plain bearings (bushings, SAE 710433). The app sizes the planets on roller bearings by default, but the PT6A example comes with the planet bearing input on "plain". The oil film, the mean pressure and the oil temperature then take the place of the life (ISO 7902-1/-3:2026). The oil temperature decides. In a bearing large enough to bring the mean pressure below 7 MPa the oil leaves above 100 °C, so raising the pressure limit alone is not enough. These 100 °C are the limit of general machinery (ISO 7902-3:2026, Table 4). In a NASA test of a planet bearing the oil entered at about 120 °C and heated up by at most 30 °C (NTRS 20010033258, PDF p. 6). So the example comes with 120 °C, and in its design the oil leaves at 107.3 °C. The limit of 7 MPa is not changed. The stage-level check of the PT6 turboshaft stays on roller bearings, and their life stops it.

*The designs of the examples:* every example gives a design with its own axis. The PT6A (coaxial) gives M2 with 38.3 kg, the T56-A-1 (offset) M1 with 283.8 kg, the CT7-9 (offset) M1 with 121.3 kg. For the T56-A-1 and the CT7-9 M3 ranks second (the real architecture of the CT7-9 is M3). In all three the torque limit of the engine sizes the gearbox: 10 % more take-off power leaves the designs of the T56-A-1 and the CT7-9 unchanged, because the take-off torque stays below the torque limit (up to 3,355 kW for the T56-A-1 and 1,594 kW for the CT7-9). The result page says so.

*Missing data:* no engine uses the loads of the T700 example. The app first takes the published data of the engine, the aircraft and the propeller; without it, it estimates the value by a published method or asks for it. The calculation trace gives the source of every value. A check without its data reads "not evaluated", never passed: for example the fatigue of the propeller shaft of a design whose 1P moment is left out. The app shows its own estimates with their smallest and largest value; the calculation uses the value on the safe side.

**Running it.** In MATLAB, in the repository folder:

```matlab
gbd_setup          % adds the folders to the MATLAB path
GearboxDesigner    % opens the app
```

**Requirements:** MATLAB R2023b. No toolbox or internet connection is needed.

**Tests:** `run_tests` runs every test (over 1,000) and raises an error if one fails; the full suite takes about 1 h 30 min (22 Dec 2026, the sum of its classes: 5,397 s). `make_screenshots` makes the screenshots above again; `make_validation` writes the validation record and the labels again.

**Trial .exe (Windows).** Building it needs MATLAB Compiler (the app itself does not): in MATLAB, in the repository folder, `build_exe` writes `out/exe/GearboxDesigner.exe`; `out/` is not part of the repository and the .exe is not distributed. On a computer with MATLAB R2023b installed and the `runtime\win64` folder of the installation on the PATH (`where.exe mclmcrrt23_2.dll` shows it), a double click opens the .exe without a separate MATLAB Runtime; a command window opens beside it. A computer without MATLAB R2023b needs the free MATLAB Runtime R2023b; this has not been tried. The installer and the download page are on the roadmap.

**Roadmap**

- CAD and assembly in CATIA: a model of every part, the assembly and its stages.
- Technical drawings: dimensioned drawing sheets and GD&T.
- Calibration of the mass estimate with more weighed gearboxes.
- Torsional dynamics: the torsional vibration of the selected design and its response to sudden loads (optional, with Simscape Driveline).
- Packaging: an installer (.mlappinstall), the .exe and a download page.

**Licence:** BSD 3-Clause ([LICENSE](LICENSE)). The app is a preliminary design tool; its output is no approval for production.

**Method note:** the requirements and decisions are Hamit Tanboğa's. The sizing is verified by tests (the `tests/` folder, `run_tests`), among them an exact comparison with the earlier project's verified Phase 1 search and a check of the validation record against the published gearboxes.
