[English](README.md) | **Türkçe**

# Turboşafttan Turboproba: Güç Aktarımı

[![MATLAB tests](https://github.com/tanboga20/turboprop-from-turboshaft/actions/workflows/matlab-tests.yml/badge.svg)](https://github.com/tanboga20/turboprop-from-turboshaft/actions/workflows/matlab-tests.yml) [![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=tanboga20/turboprop-from-turboshaft&file=try_it.m)

Bir helikopter motoru nasıl uçak motoruna dönüştürülür? Turboşaftın güç türbini dakikada 22.000 devirle döner; pervanenin ise 1.700 devirle dönmesi gerekir. Bu depo, T700 sınıfı bir çekirdek üzerine kurulan 1.200 shp'lik (895 kW) bir turboprop için aradaki her şeyi tasarlıyor: çıkış mili, iki kademeli redüksiyon dişli kutusu (RGB), yataklar, aksesuar tahrikleri ve yağlama. Gereksinimlerden imalat resimlerine kadar.

<p align="center">
  <img src="docs/figures/readme/gear_train.gif" width="720" alt="Redüksiyon dişli kutusunun dişli takımı gerçek devir oranlarıyla dönerken">
  <br><em>Dişli takımı gerçek devir oranlarıyla: helisel pinyon (31 diş) birinci kademe dişlisini (110) döndürür; onun güneş dişlisi (45), sabit halka dişlinin (119) içindeki dört planeti (37) çevirir; taşıyıcı pervaneyi döndürür. Girişte 22.000 rpm, çıkışta 1.700 rpm.</em>
</p>

<p align="center">
  <img src="docs/figures/overview/cutaway_tr.png" width="820" alt="Tasarımın motordaki yeri">
  <br><em>Mavi kısımlar bu çalışmada tasarlandı; gri kısım hazır kabul edilen gaz üreteci.</em>
</p>

Bu, Hamit Tanboğa'nın bireysel bir tasarım çalışmasıdır. Bir uçak motoru tasarım sürecini dört gözden geçirmeyle (SRR, PDR, CDR, final) izler. Hiçbir parça üretilmedi; buradaki hiçbir şey gerçek bir uçakta kullanılmak için değildir.

## 30 saniyede sonuç

| | |
| --- | --- |
| Dişli kutusu | Kaçık eksenli helisel birinci kademe + dört planetli ikinci kademe, 31/110 \| 45/37/119, **12,93:1** |
| Tork | Girişte 389 N·m, çıkışta 5.030 N·m |
| Kütle | 110 kg sınırına karşı **109,72 kg** (pervane mili ve aksesuar tahrikleri dahil) |
| Verim | **%98,71** |
| Gereksinimler | 69 gereksinim izleniyor: 34'ü karşılandı, 19'u kısmen, 7'si açık (test gerekiyor), 9'u tedarikçi verisi bekliyor |
| Emniyet | Hata ağacı, 100 hata türlü FMEA, 7 kritik parça, hasar toleransı, yangın |
| Araçlar | 20 test paketiyle 238 MATLAB dosyası, Python çapraz kontrolleri, hesaplardan betikle kurulan CATIA V5 parçaları |
| Rapor | 53 sayfalık final raporu, [Türkçe](docs/final_report_tr.pdf) ve [İngilizce](docs/final_report_en.pdf) |

<p align="center">
  <img src="docs/figures/readme/rgb_internals.png" width="45%" alt="Dişli kutusunun içi">
  <img src="docs/figures/readme/modules.gif" width="45%" alt="Dişli kutusu modüllere ayrılıyor">
  <br><em>Solda: dişli kutusunun içi. Sağda: uçaktan ayrı ayrı sökülebilen modüller (sökme ve takma için planlanan süre 7,3 saat).</em>
</p>

## Kendin dene

**Yazılım gerekmeden**

- **Dişli kutusunu tarayıcında döndür:** [`cad/rgb_assembly_3d.stl`](cad/rgb_assembly_3d.stl) dosyasını aç; GitHub onu 3B görüntüleyicide gösterir.
- **Tasarımın hikâyesini oku:** [final raporu](docs/final_report_tr.pdf) ya da birer sayfalık [faz notları](docs/notes/).
- **CAD modelini ücretsiz bir programla aç:** bütün parçalar ve montajın tamamı [`cad/step/`](cad/step/) içinde STEP olarak duruyor (FreeCAD, eDrawings, CAD Assistant).

**MATLAB ile (R2023b ya da daha yeni)**, kendi bilgisayarında ya da yukarıdaki MATLAB Online düğmesiyle tarayıcıda

```matlab
% depo klasöründe
setup          % araçları MATLAB yoluna ekler
try_it         % kendi motorun için bir dişli kutusu boyutlandır (yaklaşık 15 s)
run_all_tests  % her aracı bağımsız referans değerleriyle karşılaştır
```

[`try_it.m`](try_it.m), çalışmanın boyutlandırma aracını senin değerlerinle çalıştırır. Gücü, türbin ve pervane devirlerini, planet sayısını, dişli çeliğini ya da rulman ömrünü değiştir. Araç geçerli bütün diş sayısı kombinasyonlarını tarar (temel tasarımda 6.000'den fazla), dişlileri basitleştirilmiş ISO 6336 ile değerlendirir, planet rulmanlarını boyutlandırır, milleri ve kritik hızları kontrol eder ve 3, 4 ve 5 planet için en hafif dişli kutusunu yazar. Dosyada hazır senaryolar var: daha güçlü bir motor, daha hızlı bir pervane, yalnızca üç planet, daha ucuz bir çelik.

[`run_all_tests.m`](run_all_tests.m), 20 test paketinin hepsini çalıştırıp tek bir tablo yazar. Gövde ve dinamik sonlu eleman adımları PDE Toolbox ister. En uzun iki adım (3.5 ve 3.6, toplam yaklaşık 1,5 saat) yalnızca `run_all_tests('full')` ile çalışır.

**CATIA V5 ile (R19 ya da daha yeni)**

Parçalar elle çizilmedi. MATLAB tasarım değerlerini yazar (`calc/cad_export/cx_export.m` → `cad/params/*.txt`); her parça için bir VBScript parçayı CATIA'da kurar, tartar ve kaydeder. Böylece model her zaman hesapla aynıdır. Bir değeri değiştir, betiği yeniden çalıştır, yeni parçayı al. Komutlar ve kurulum sırası [`cad/README.md`](cad/README.md) içinde.

<p align="center"><img src="docs/figures/readme/parts_from_calc.png" width="760" alt="Hesap değerlerinden CATIA'da kurulan parçalar"></p>

## Neden T700, neden bu güç sınıfı?

Çalışma şu soruyu soruyor: bir turboşafttan turboprop elde etmek için ne yapmak gerekir ve bunun için hangi redüksiyon dişli kutusu tasarlanmalı? Gösterim motoru T700 sınıfı bir çekirdek. Hedef, itici pervaneyi arkadan süren, 1.200 shp'de (895 kW) sabitlenmiş bir turboprop; bu, güç, pervane hızı ve kütlede referans motor olarak alınan PT6A-67A'nın güç sınıfı. Fikrin bir emsali var: GE'nin CT7 turboprop ailesi tam olarak bu dönüşüm. Bu da sonuçları karşılaştırmak için açık veri sağlıyor.

- **Fazla güç işe yarar.** T700-GE-700 yaklaşık 1.622 shp üretir; 1.200 shp'de sabitlemek (flat rating), kalkış gücünü sıcak havada ve çalışmanın varsaydığı en yüksek irtifa olan 45.000 ft'e kadar korur.
- **Yerli tedarik zinciri.** TEI, T700'ü Eskişehir'de lisansla üretiyor ([T700-TEI-701D](https://www.tei.com.tr/en/projects/ait-mro/t700-tei-701d-2584)); T-70 helikopter filosuyla ortak.
- **Dürüst bedel.** Dönüştürülen motor PT6A-67A'dan yaklaşık 85,3 kg daha ağır çıkıyor (adım 3.12). Daha iyi yakıt tüketiminin bunu uzun uçuşlarda geri kazandırıp kazandırmadığı, bu çalışmanın dışında kalan bir motor çevrimi analizi gerektiriyor.

## Tasarım nasıl kontrol edildi

- **İki bağımsız uygulama.** Her MATLAB aracının ayrı bir Python referansı var; 20 test paketi ikisini değer değer karşılaştırıyor (%0,1 içinde geçer). Bu, kodun yöntemin söylediğini yaptığını gösterir; yöntemin kendisinin doğru olduğunu tek başına göstermez. Bu yüzden:
- **Standartlara karşı ve elle kontroller.** [`docs/verification/`](docs/verification/), dişli ve rulman araçlarının ISO teknik raporlarındaki çözümlü örneklerle çalıştırılmasının sonuçlarını ve ana sayıların el hesaplarını içeriyor.
- **Bilinen sınırlar** saklanmadan yazıldı: kütle payı yalnızca 0,28 kg; yangın contaları (SAF-05) açık; motor bağlantısındaki tepki (7,45 kN·m) arayüz değeri olan 6,4 kN·m'nin üstünde ve yeniden kontrol edilmedi; CATIA modeli Faz 3'ün son ayrıntı değişikliklerini henüz içermiyor (açık madde OI-16: 308 mm flanş cıvata dairesi, sönüm halkası oluğu, P116–P120 burun parçaları).

## Teknik resimler ve GD&T: şu anki durum

Geometrik toleranslar tasarlandı ve analiz edildi: işleve göre seçilmiş datum şemaları, 9 parça için ASME Y14.5-2018'e göre 34 GD&T çağrısı ([`manufacturing/gdt_v1.csv`](manufacturing/gdt_v1.csv)) ve geçmelerden, kama millerinden, dişli kalitelerinden ve Monte Carlo tolerans zincirlerinden gelen 72 tolerans ([`manufacturing/tolerances_v1.csv`](manufacturing/tolerances_v1.csv)). Bunları dört temsilî pafta taşıyor: planet P107, pervane miliyle birlikte taşıyıcı P103, planet kademesi gövdesi P101 ve montaj ([`cad/drawings/`](cad/drawings/)). Bu paftalarda toleranslar görünüşlerin yanında bir tablo olarak veriliyor, henüz görünüşlerin üzerinde tolerans çerçevesi olarak değil. **Devam ediyor:** resim seti, semboller görünüşlerin üzerinde olacak şekilde yeniden çiziliyor ve imal edilen bütün parçalara genişletiliyor.

<p align="center"><img src="docs/figures/readme/assembly_section.png" width="760" alt="Montaj resminin numaralı kesiti"><br><em>Montaj resminin kesiti.</em></p>

## Depo yapısı

| Klasör | İçerik |
| --- | --- |
| [`docs/`](docs/) | Final rapor (Türkçe ve İngilizce), şekiller, birer sayfalık faz notları, doğrulama notları |
| [`requirements/`](requirements/) | Gereksinimler v1–v4, izlenebilirlik, uyum, doğrulama ve test planı |
| [`calc/`](calc/) | MATLAB tasarım araçları (her adım için bir klasör), testleri ve Python referansları |
| [`rotordynamics/`](rotordynamics/) | [ROSS](https://github.com/petrobras/ross) ile kurulan rotor dinamiği modelleri (Python) |
| [`cad/`](cad/) | CATIA parçaları, montaj, STEP dosyaları, teknik resimler ve bunları kuran betikler |
| [`manufacturing/`](manufacturing/) | Malzeme listesi, malzemeler, prosesler, imalat rotaları, GD&T ve toleranslar |
| [`safety/`](safety/) | Hata ağacı, FMEA, kritik parçalar, hasar toleransı, yangın |
| [`maintenance/`](maintenance/) | Bakım görevleri, boroskop erişimi, durum izleme eşikleri |
| [`comparison/`](comparison/) | CT7-9 ve PT6A-67A ile karşılaştırma |

## Veri ve yöntem

- Yalnızca açık kaynaklar: EASA tip sertifikası veri sayfaları, NASA teknik raporları, patentler, ABD Ordusu el kitapları ve üretici broşürleri; raporlardaki her sayı kaynağını gösterir. Lisanslı ISO standartları yazarın kendi kopyalarından kullanıldı ve depoda yer almıyor.
- Birimler SI; kaynakların kullandığı yerlerde shp ve rpm. Her rapor ve README Türkçe ve İngilizce.
- **Yöntem notu:** gereksinimler, ödünleşimler ve bütün tasarım kararları Hamit Tanboğa'ya aittir. Hesap araçları, CAD betikleri ve rapor taslakları bir yapay zekâ asistanının desteğiyle geliştirildi ve yazar tarafından incelendi; her MATLAB aracı bağımsız bir Python referansıyla kontrol edilir.

---

© 2026 Hamit Tanboğa. Bu çalışmayı okumak, çalıştırmak ve ondan öğrenmek serbesttir; başka bir yerde kullanmak için lütfen izin isteyin.
