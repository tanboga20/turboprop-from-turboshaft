[English](README.md) · **Türkçe**

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/banner_tr_dark.svg">
    <img src="docs/images/banner_tr_light.svg" alt="Turboprop Gearbox Designer" width="100%">
  </picture>
</p>

<p align="center">
  Turboprop motor ile pervanesi arasındaki dişli kutusunun ön tasarımını yapan ücretsiz bir MATLAB uygulaması.<br>
  Havacılık okuyan öğrenciler ve bir projenin başındaki mühendisler içindir.
</p>

<p align="center">
  <a href="https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest"><img src="docs/images/badge_release_tr.svg" alt="Son sürüm" height="20"></a>
  <a href="#neler-gerekir"><img src="docs/images/badge_matlab.svg" alt="MATLAB R2023b" height="20"></a>
  <a href="LICENSE"><img src="docs/images/badge_licence_tr.svg" alt="Lisans: BSD 3-Clause" height="20"></a>
</p>

<p align="center">
  <a href="https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest"><b>İndir</b></a> &nbsp;·&nbsp;
  <a href="https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest/download/Kullanim_Kilavuzu-1.0.0.pdf"><b>Kullanım kılavuzu</b></a> &nbsp;·&nbsp;
  <a href="#adım-adım-ilk-dişli-kutun"><b>İlk örnek</b></a>
</p>

<p align="center">
  <img src="docs/images/hero.png" alt="CT7-9 örneği için tasarlanan dişli kutusu, gövdesi açık: solda motor tarafı, sağda pervane tarafı" width="880">
  <br>
  <sub>Uygulamanın CT7-9 örneği için tasarladığı dişli kutusu, gövdesi açık. Gerçek motorun dişli kutusunun kopyası değildir. Solda motor tarafını, sağda halka dişlisi ve planet taşıyıcısı çıkarılmış pervane tarafını görürsün. Bu modeli uygulamanın betikleri CATIA V5'te kurdu.</sub>
</p>

## Motor verisinden teknik resme

Turboprop bir motorun çıkış mili dakikada on binlerce kez dönebilir. Pervane ise çok daha yavaş dönmelidir. Aradaki dişli kutusu devri düşürür ve torku aynı oranda büyütür.

Motorun ve pervanenin verilerini girersin. Uygulama dişli kutusunu boyutlandırır ve hesabın her adımını gösterir. Sonra aynı tasarımın modelini, teknik resimlerini ve raporlarını hazırlar.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/steps_tr_dark.svg">
    <img src="docs/images/steps_tr_light.svg" alt="Altı adım: motor ve pervane verisi, düzen ve dişliler, miller, rulmanlar ve gövde, kontroller ve FEA, model ve teknik resimler, üretim ve raporlar" width="100%">
  </picture>
</p>

Menüler, raporlar ve kılavuz Türkçe ve İngilizcedir. Uygulamada <!-- sayi:pages -->67<!-- /sayi --> sayfa vardır. [Sayfaların listesi](docs/tr/pages.md) her grubun ne yaptığını anlatır.

## Neler yapar?

### Tasarım

Uygulama beş dişli düzenini dener ve uyanları hafiften ağıra sıralar. Dişlileri, milleri, rulmanları ve gövdeyi boyutlandırır. Her adımda formül, girdiler, sonuç ve kaynak vardır.

![Tasarım sonucu: seçilen dişli kutusu, diş sayıları ve kütlesi](docs/screenshots/tr/1_result.png)

**3B görünüm ve hareket** sayfasında dişli kutusunu çevirir, dişlilerin dönüşünü izlersin.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/gears_dark.gif">
    <img src="docs/images/gears_light.gif" alt="Tasarlanan bir kutunun dişlileri dönüyor: arka arkaya iki planet kademesi pervane milini çeviriyor" width="560">
  </picture>
  <br>
  <sub>PT6A örneğinin dişli kutusu. Dişliler gerçek oranlarıyla döner.</sub>
</p>

### Kontroller

**Tam denetim** sayfası tasarımı havacılıkta aranan <!-- sayi:conditions -->100<!-- /sayi --> koşulla karşılaştırır. Hangisi sağlanıyor, hangisi sağlanmıyor ve neden, tek sayfada okursun. Uygulamanın hesaplayamadığı koşul açık kalır, geçilmiş sayılmaz.

![Tam denetim: en üstte yanıt, altında koşullar](docs/screenshots/tr/6_audit.png)

### Sonlu elemanlar

Diş dibi, planet taşıyıcı ve gövde sonlu elemanlar yöntemiyle (FEA) hesaplanır. Bu yöntem parçayı küçük elemanlara böler ve her birinin gerilmesini bulur. Örnek motorların sonuçları uygulamayla birlikte gelir.

![FEA sonuçları: bir diş dibindeki gerilme](docs/screenshots/tr/4_fea.png)

### CATIA ve teknik resimler

Parçalar ve montaj CATIA V5'te kurulur. CATIA yoksa uygulama onları kuran betikleri yazar. Ölçülü ve toleranslı teknik resimleri uygulamada görür, PDF olarak kaydedersin. **Aktarım** sayfası parçaların dış hatlarını ölçüsüz DXF olarak yazar.

<p align="center">
  <img src="docs/images/exploded.png" alt="CT7-9 örneğinin dişli kutusundaki bütün parçalar, eksen boyunca ayrılmış" width="880">
  <br>
  <sub>Yukarıdaki dişli kutusunun parçaları, eksen boyunca ayrılmış. Uygulama bu ikinci montajı da yazar.</sub>
</p>

![Teknik resimler: ölçüleriyle bir pafta](docs/screenshots/tr/7_drawings.png)

### Üretim

Uygulama parçalar için üretim rotası, muayene planı ve maliyet yazar. Isıl işlemi, çubuk kesim planını, üretim föylerini ve bakım planını da hazırlar.

![Bir parçanın üretim rotası](docs/screenshots/tr/8_route.png)

### Raporlar

Rapor HTML ve PDF olarak, bütün sonuçlar tek bir Excel dosyası olarak kaydedilir. Uygulama tasarımı yeniden hesaplayan bir MATLAB betiği de yazar. **Üretim paketi oluştur** sayfası bütün bu dosyaları tek klasörde toplar.

![Hesap adımları. Aynı adımlar raporda da vardır](docs/screenshots/tr/3_steps.png)

## Sonuçlar gerçek dişli kutularına ne kadar yakın?

Üç gerçek dişli kutusunun yayımlanmış değerleri uygulamanın sonuçlarıyla karşılaştırıldı. Bu hesaplarda gerçek düzen ve gerçek planet sayısı uygulamaya verildi.

<!-- sayi:compare_table -->

| Motor | Değer | Yayımlanan | Uygulama | Uygulamanın farkı |
| --- | --- | --- | --- | --- |
| PT6A (1971 üretim standardı, SAE 710433) | Kademe oranı (1. kademe) | 5,33 | 4,76 | %10,7 küçük |
| PT6A (1971 üretim standardı, SAE 710433) | Planet sayısı (1. kademe) | 3 | 3 | aynı |
| PT6A (1971 üretim standardı, SAE 710433) | Kademe oranı (2. kademe) | 2,83 | 3,16 | %11,7 büyük |
| PT6A (1971 üretim standardı, SAE 710433) | Planet sayısı (2. kademe) | 5 | 5 | aynı |
| T56-A-1 (SAE 550075) | Kademe oranı (1. kademe) | 3,12 | 3,13 | %0,2 büyük |
| T56-A-1 (SAE 550075) | Kademe oranı (2. kademe) | 4,00 | 4,00 | aynı |
| T56-A-1 (SAE 550075) | Planet sayısı (2. kademe) | 5 | 5 | aynı |
| T56-A-1 (SAE 550075) | Pervane milinin dış çapı | 125 mm | 140 mm | %12,0 büyük |
| T56-A-1 (SAE 550075) | Dişli kutusunun kütlesi (yayımlanan değer aynı aileden başka bir kutunundur) | 254,9 kg | 287,4 kg | %12,7 büyük |
| CT7-9B/-9C (TCDS) | Güç yolu sayısı | 2 | 2 | aynı |
| CT7-9B/-9C (TCDS) | Dişli kutusunun kütlesi (yayımlanan değer yalnız üst sınır) | 170,5 kg | 144,6 kg | yalnız üst sınır |

<!-- /sayi -->

**Hiçbir motorun dişli kutusu kütlesi henüz doğrulanmadı.** T56'nın kütlesi ve mil çapı aynı ailenin başka dişli kutularından gelir. CT7-9'un kütlesi yalnız bir üst sınırdır. [Sonuçlar ve doğrulama](docs/tr/results.md) sayfasında kaynaklar ve bütün örnek motorların tasarımları vardır.

### ANSYS ile karşılaştırma

Gövdenin hesabı ANSYS ile iki yoldan karşılaştırıldı. Önce iki program aynı ağı ve aynı yükleri aldı. Yer değiştirmeler, kuvvetler ve eğimler iki programda aynı çıktı. Sonra M601E'nin ve T700'ün gövdesi CATIA'da çizilip ANSYS'te çözüldü. Aşağıdaki gerilmeler limit yükte bulundu.

<!-- sayi:ansys_table -->

| Motor | Değer | Uygulama | ANSYS, çizilen gövde | Uygulamanın farkı |
| --- | --- | --- | --- | --- |
| M601E (TCDS) | Kaburga, köşeden 1 kalınlık uzakta, ters moment | 99,0 MPa | 99,9 MPa | %0,9 küçük |
| M601E (TCDS) | Kaburga, köşeden 1,4 kalınlık uzakta, ters moment | 93,1 MPa | 92,6 MPa | %0,5 büyük |
| T700 (turboşaft, 1.200 shp) | Kaburga, köşeden 1 kalınlık uzakta | 77,5 MPa | 72,8 MPa | %6,5 büyük |
| T700 (turboşaft, 1.200 shp) | Kaburga, köşeden 1 kalınlık uzakta, ters moment | 76,1 MPa | 77,0 MPa | %1,2 küçük |
| T700 (turboşaft, 1.200 shp) | Ön duvar, kaburgalardan uzakta | 26,7 MPa | 38,7 MPa | %31,0 küçük |

<!-- /sayi -->

Çizilen gövdenin kaburgası iki satırda biraz daha çok zorlandı. Uygulama kaburgada bulduğu gerilmeyi bu yüzden büyütür. Ön duvarda uygulama gerilmeyi az bulur. Oradaki gerilme çizilen gövdede de izin verilenin yarısından azdır.

Yalnız bu iki motor denendi. T700'ün de yalnız ön gövdesi çözüldü. Kılavuzdaki doğrulama bölümünde karşılaştırmanın tamamı vardır.

<p align="center">
  <img src="docs/images/ansys_housing.png" alt="M601E'nin CATIA'da çizilen gövdesi ANSYS'te. Renkler gerilmeyi gösterir. En büyük gerilmeler kaburgaların uçlarındadır" width="49%">
  <img src="docs/images/ansys_assembly.png" alt="Uygulamanın M601E için çizdirdiği dişli kutusu ANSYS'te açık" width="49%">
</p>

## Üç adımda başla

**1. Bilgisayarına uyan dosyayı indir.** Dosyalar [indirme sayfasındadır](https://github.com/tanboga20/turboprop-gearbox-designer/releases/latest).

| Bilgisayarında ne var? | Dosya |
| --- | --- |
| MATLAB yok | `GearboxDesigner-…-Kurulum.exe` |
| MATLAB Runtime R2023b | `GearboxDesigner-…-exe.zip` |
| MATLAB R2023b | `GearboxDesigner-….mltbx` |

**2. Aç.** Kurulum, MathWorks'ün ücretsiz MATLAB Runtime paketini de indirir. MATLAB'de `.mltbx` dosyasına çift tıkla, sonra komut satırına `GearboxDesigner` yaz.

**3. Bir örnek seç** ve **Hesapla** düğmesine bas.

Program imzalı değildir. Windows bu yüzden ilk açılışta mavi bir pencere gösterebilir. **Ek bilgi** yazısına, sonra **Yine de çalıştır** düğmesine bas.

Kaynak koduyla başlamak için MATLAB R2023b'yi bu deponun klasöründe aç ve şunu yaz:

```matlab
GearboxDesigner
```

### Adım adım ilk dişli kutun

1. **Motor ve görev** sayfasındaki **Örnek** listesinden PT6A satırını seç. Bütün alanlar dolar.
2. **Hesapla** düğmesine bas. Hesap yaklaşık 1–9 dakika sürer. Süre motora ve bilgisayara göre değişir.
3. **Tasarım sonucu** sayfası kendiliğinden açılır. Kartta düzeni, diş sayılarını ve kütleyi oku. Aşağıdaki uyarılara da bak.
4. **3B görünüm ve hareket** sayfasında dişli kutusunu döndür.
5. **Hesap adımları** sayfasında bir adım seç. Sonucun nereden geldiğini orada görürsün.
6. **Motor ve görev** sayfasına dön, bir girdiyi değiştir ve yeniden **Hesapla**. Kütle farkının yanındaki **Neden?** düğmesi farkı anlatır.
7. **Rapor** sayfasında bir PDF kaydet.

## Neler gerekir?

| İş | Hazır program (.exe) | MATLAB R2023b ile |
| --- | --- | --- |
| Tasarım, bütün hesap sayfaları, resim önizlemesi, üretim, raporlar | Ek ürün gerekmez | Ek ürün gerekmez |
| Diş dibi ve planet taşıyıcı için FEA, taşıyıcı plakalarının boyutlandırılması (gövdenin FEA’sı ek ürün istemez) | Ek ürün gerekmez | Partial Differential Equation Toolbox |
| Burulma titreşiminde ikinci yöntem | Ek ürün gerekmez | Simulink, Simscape ve Simscape Driveline |
| Raporun PDF dosyası | Microsoft Edge | Microsoft Edge |
| Parçaların, montajın ve paftaların CATIA dosyaları | CATIA V5 | CATIA V5 |

Windows 10 ya da Windows 11 (64 bit) gerekir. DXF dosyası için CATIA gerekmez.

## Neyi yapmaz?

- **Bir ön tasarımdır, üretim onayı değildir.** Uygulama sertifikalı değildir. Uçacak bir parça için ayrıntılı hesap, deney ve yetkili kurumun onayı gerekir.
- **Her koşulu hesaplayamaz.** Tam denetimdeki koşulların <!-- sayi:conditions_open -->17<!-- /sayi --> tanesi için bir hesabı yoktur. Pal kopması, kuş çarpması, yangın ve yıldırım bunlardandır.
- **Yalnız beş düzeni arar.** Konik dişli, diferansiyel düzen ve taşıyıcısı sabit planet kademesi yoktur.
- **Mil, rulman ve bağlantılar için FEA yapmaz.** Bunlar formüllerle hesaplanır.

Nedenler [sınırların tam listesindedir](docs/tr/limits.md).

## Ne nerede?

| Klasör ya da dosya | İçinde ne var? |
| --- | --- |
| `GearboxDesigner.m` | Uygulamanın penceresi. Uygulama buradan başlar. |
| `+gbd`, `sizing` | Hesaplar, sayfalar, teknik resimler ve raporlar |
| `data`, `cad_templates` | Motorlar, pervaneler, malzemeler ve metinler. Her değerin kaynağı yanındadır. |
| `manual` | Kullanım kılavuzunun kaynağı |
| `tests` | Otomatik testler |
| `docs` | [Belgeler](docs/README.md) ve bu sayfanın resimleri |
| `tools`, `build_exe.m` | Kılavuzu, resimleri ve indirilecek dosyaları hazırlayan betikler |

## Katkı, alıntı, lisans

**Hata mı buldun, fikrin ya da sorun mu var?** [Bir kayıt aç](https://github.com/tanboga20/turboprop-gearbox-designer/issues/new/choose). Hatayı nasıl bildireceğin ve kodu nasıl değiştireceğin [CONTRIBUTING.md](CONTRIBUTING.md) dosyasındadır.

**Alıntı.** Bir çalışmada kullanırsan şöyle anabilirsin. GitHub'daki **Cite this repository** düğmesi aynısını BibTeX olarak verir.

> Hamit Tanboğa, *Turboprop Dişli Kutusu Ön Tasarımı (GearboxDesigner)*, sürüm <!-- sayi:version -->1.0.0<!-- /sayi -->, <https://github.com/tanboga20/turboprop-gearbox-designer>

**Lisans.** Kaynak kodu [BSD 3-Clause lisansıyla](LICENSE) dağıtılır. Hazır programın içinde MathWorks'ün MATLAB Runtime parçaları da vardır. Onların koşulları indirmedeki `LICENSE-exe.txt` dosyasındadır.

**Kaynaklar.** Hesaplar ISO 6336, ISO 281, ISO 7902, ISO 286, DIN 3990 ve AGMA 6123 gibi standartların yöntemlerini kullanır. Standartların metni uygulamada yoktur. Motorların verileri SAE bildirilerinden, NASA raporlarından ve EASA belgelerinden gelir. Her sayının kaynağı uygulamada sayının yanında yazar.

**Yazan.** Hamit Tanboğa, İstanbul Teknik Üniversitesi uzay mühendisliği öğrencisi. Her sürümde nelerin değiştiği [CHANGELOG](CHANGELOG.md) dosyasındadır.
