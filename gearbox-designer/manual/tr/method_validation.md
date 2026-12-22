# Doğrulama ve etiketler

Bir hesabın doğru yapılmış olması, gerçeği doğru anlattığı anlamına gelmez. Uygulama bu yüzden yayımlanmış gerçek dişli kutularıyla karşılaştırılmıştır. Bu bölüm karşılaştırmanın nasıl yapıldığını, nerede tuttuğunu ve nerede tutmadığını anlatır. Karşılaştırmaların hepsi satır satır {{tool design.validation}} aracındadır.

## Karşılaştırılan kutular

| Örnek | Gerçek mimari | Yayımlanan veri |
| --- | --- | --- |
| T56-A-1 | M1 | İki kademenin oranı, dişlilerin düz olması (SAE 550075, PDF s. 2). Planet sayısı bir patentten çıkarılmıştır (US 2,936,655, PDF s. 3–4); patent T56'yı adıyla anmaz. |
| CT7-9B/-9C | M3 | Toplam oran (EASA TCDS IM.E.010, PDF s. 15), güç yolu sayısı (ASME 84-GT-257, PDF s. 6), kütlenin üst sınırı. Kademe oranları yayımlanmamıştır. |
| PT6A (1971) | M2 | İki kademenin diş sayıları, planet sayıları, modülleri, kavrama açıları ve diş genişlikleri (SAE 710433, Tablo 2, PDF s. 5). |

M0 ve M4 için verisi yayımlanmış bir turboprop kutusu bulunamadı. M4'ün tek kademesi, PT6 turboşaftının birinci kademesiyle ayrıca sınanmıştır. Bu sınama yalnız bir kademeyi karşılaştırdığı için etiket vermez.

## İki koşu

Her örnek iki kez hesaplanır:

- **Serbest koşu.** Mimari, eksen ve dönüş yönü serbest bırakılır. Uygulama gerçek mimariyi ilk iki sıraya koyuyor mu?
- **Zorlanmış koşu.** Gerçek mimari zorlanır. Uygulamanın bulduğu kademe oranları yayımlanan değerlerden en çok yüzde 10 sapıyor mu? Planet ve güç yolu sayıları birebir aynı mı?

Yüzde 10 ve “ilk iki sıra” ölçütleri uygulamanın kendi kuralıdır, bir belgeden gelmez.

İki koşuyu en az bir gerçek örnekte geçen mimari {{ui arch_label_validated}} etiketi alır. Geçemeyen ya da hiç örneği olmayan mimarinin etiketi {{ui arch_label_experimental}} olur.

{{shot method_validation_page}}

## Sonuçlar

| Mimari | Etiket | Serbest koşu | Zorlanmış koşu |
| --- | --- | --- | --- |
| M0 | {{ui arch_label_experimental}} | örnek yok | örnek yok |
| M1 | {{ui arch_label_validated}} | geçti (T56-A-1) | geçti (T56-A-1) |
| M2 | {{ui arch_label_experimental}} | kaldı (PT6A) | kaldı (PT6A) |
| M3 | {{ui arch_label_experimental}} | geçti (CT7-9) | kaldı (CT7-9) |
| M4 | {{ui arch_label_experimental}} | örnek yok | örnek yok |

### T56-A-1: tuttu

| Büyüklük | Yayımlanan | Uygulama |
| --- | --: | --: |
| Birinci kademenin oranı | 3,125 | {{value t56.select.u_1}} |
| İkinci kademenin oranı | 4,0 | {{value t56.select.i_2}} |
| Planet sayısı | 5 | {{value t56.select.N}} |

Bu sonucun iki zayıf yanı vardır. Serbest koşuda yalnız {{value t56.arch.select.n_ranked}} mimari tasarım verdi, bu yüzden ilk ikiye girmek bir başarı sayılmaz. Planet sayısı da T56'nın kendi belgesinden değil, bir patentten gelir.

### CT7-9: oran tuttu, kütle tutmadı

Uygulama gerçek mimariyi serbest koşuda {{value ct7.arch.select.rank,M3}}. sıraya koyar. Zorlanmış koşu ise geçemez, çünkü karşılaştırılacak bir kademe oranı yayımlanmamıştır.

Bulunan M3 tasarımının toplam kütlesi {{value ct7.arch.select.m_total,M3}} olur. Gerçek kutu, aksesuar bağlantıları ve ön taşıyıcı yapısıyla birlikte bile en çok 170,5 kg'dır (EASA TCDS IM.E.010, sayı 10, s. 10). Uygulama bu kutuyu olduğundan ağır bulmaktadır.

### PT6A: tutmadı

PT6A'nın gerçek kutusu eş eksenli iki planet kademesidir. Uygulama bu mimariyle bir tasarım bulamaz. Takım çiftlerinin neredeyse hepsi aynı koşulda elenir: birinci kademenin kaymalı planet yatağında ortalama basınç, izin verilen {{value pt6a.in.p_plain_MPa}} sınırını aşar.

Bu, PT6A'nın yanlış tasarlandığını göstermez. Uygulamanın sınırı genel makineler içindir (ISO 7902-3:2026, Tablo 3). Deneyle kanıtlanmış bir yatak daha yüksek basınçta çalışabilir: NASA'nın 45 mm'lik deney yatağı 9,4 MPa'da çalıştı (NTRS 20010033258). Sınır örnekte bilerek değiştirilmemiştir: sonucu tutturmak için değiştirilen bir sınır, doğrulama değildir.

Uygulama ayrıca profil kaydırma yapmaz ve kavrama açısını 20° alır. PT6A'nın birinci kademesinde bu açı 22,5°, ikinci kademesinde 25° olur (SAE 710433, Tablo 2, PDF s. 5).

### PT6 turboşaftının birinci kademesi: tutmadı

M4'ün kademesi makaralı planet yatağıyla sınanır. Orana uyan diş takımlarının hiçbiri boyutlandırılamaz, çünkü planet rulmanının ömrü istenen ömrün çok altında kalır.

### Sıcaklıklar: planet rulmanı tuttu, dişliler tutmadı

Sıcaklık hesabı UH-60A helikopterinin ana dişli kutusunda ölçülen değerlerle karşılaştırıldı (NASA TP-2911). Sınır 15 K'dir ve uygulamanın kendi kuralıdır. Tam torkta planet rulmanı 6 K soğuk çıktı, yani sınırın içinde kaldı. Güneş dişli 16 K, halka dişli 21 K sıcak çıktı, yani ikisi de sınırın dışında kaldı. Ayrıntısı {{tool calc.thermal}} bölümündedir.

## Bu sonuçlar ne söyler

- **Kademe oranları ve planet sayısı** bir gerçek kutuyla tutmuştur (M1).
- **Kütle** hiçbir örnekte doğrulanmamıştır. Elde tartılmış bir kutu yoktur; tek üst sınırda uygulama yüksek kalmıştır.
- **Emniyet katsayıları ve ömürler** doğrulanmamıştır. Karşılaştırmada bu değerler için bir satır yoktur.
- **Dişli sıcaklıkları** doğrulanmamıştır. Uygulama bunları fazla sıcak bulur. Bu, kararların çoğunu sertleştirir. Yumuşattığı yerde uygulama aralığın kötü ucuna bakar.
- **Yüksek devirli planet kademelerinde** uygulama gerçek motorlardan daha tutucudur.

{{ui arch_label_validated}} etiketi bu yüzden “sonuç doğrudur” demek değildir. “Bu mimarinin temel ölçüleri bir gerçek örnekle karşılaştırıldı ve tuttu” demektir.

## Hesabın kendisi nasıl denetlendi

Doğrulama gerçekle, denetim ise hesabın kendisiyle ilgilidir. M1'in arama ve boyutlandırma adımları, önceki bir projenin (turboprop-from-turboshaft) test edilmiş hesabını kullanır. T700 çalışması her sürümde yeniden hesaplanır ve sonucu o projeninkiyle karşılaştırılır: aynı {{value study.teeth.rules.n_gap}} diş takımı, aynı {{value study.designs}} geçerli tasarım ve aynı kütle, {{value study.mass}}.

> Not: Sayfadaki karşılaştırmalar kayıtlı verilerdir. Yalnız sıcaklıklar sayfa açılırken yeniden hesaplanır. Kendi tasarımınız onlarla karşılaştırılmaz.
