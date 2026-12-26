# {{tool cad.flow}}

## Ne işe yarar

Bu sayfa, bir pervane palını Ansys’te çözen hazır bir klasör yazar. Klasörde iki hesap vardır:

- Ansys Fluent, palın etrafındaki akışı çözer ve itkiyi ile torku verir.
- ANSYS Mechanical APDL, palın gerilmesini, yük altında eğilmesini ve doğal frekanslarını verir.

İki sonuç da uygulamanın hesabıyla yan yana bir tabloda gelir.

## Ne zaman kullanılır

Palın hesabını başka bir yöntemle kontrol etmek istediğinde kullan. Pervane milinin ve dişli kutusunun dayanım hesabına hava yükü gerektiğinde de işine yarar.

Bilgisayarında Ansys yoksa klasörü Ansys olan bir bilgisayara taşı.

## Girdiler

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui flowpack_point}} | Palın hangi uçuş noktasında çözüleceğini seçtirir. Noktalar {{tool calc.blade}} sayfasından gelir. |
| {{ui flowpack_mesh}} | Havanın kaç hücreye bölüneceğini seçtirir. İnce ağ daha uzun sürer. |
| {{ui ui_out_folder}} | Paketin yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui flowpack_write}} | Klasörü yazar. |
| {{ui flowpack_open}} | Yazılan son klasörü açar. |
| {{ui flowpack_blade_page}} | Palı değiştirebileceğin sayfaya götürür. |

{{shot cad_flow_page}}

## Adım adım

1. Palı {{tool calc.blade}} sayfasında hesapla. Bu adımı atlarsan sayfa örnek palı kullanır.
2. {{ui flowpack_point}} listesinden (1) bir nokta seç.
3. İlk denemede {{ui flowpack_mesh}} listesini (2) değiştirme.
4. {{ui flowpack_write}} düğmesine (3) bas.
5. Yazılan klasörü aç ve `BENI_OKU.txt` dosyasını oku.
6. `1_FLUENT.bat` dosyasına çift tıkla ve bitmesini bekle.
7. Palın dayanımı için `3_PAL_GERILME.bat` dosyasına çift tıkla.

Fluent’in sonucu klasördeyse palı Fluent’in basıncı yükler. Değilse uygulamanın kendi hava yükü kullanılır.

## Sonucu okumak

Sonuçlar `sonuc` klasöründedir. Akış için `karsilastirma.txt` dosyasını aç.

| Satır | Ne anlatır? |
| --- | --- |
| İtki, tork, güç | Bütün pervanenin değerleri. Fark, Fluent sonucunun yüzde kaç büyük olduğudur. |
| Çözüm oturdu | İtki ve tork son 100 yinelemenin ortalamasıdır ve bu ortalama artık değişmiyor. Bu satır yerine DİKKAT yazıyorsa sayıları kullanma. |
| Göbeğe verilen moment | Bir palın pervane eksenindeki eğilme momentleri. |
| Pal boyunca yük | Yükün palın neresinde olduğu. |

Dayanım hesabı için yükler aynı klasördeki `pal_yuku.csv`, `gobek_yuku.csv` ve `yukler.inp` dosyalarındadır.

Palın dayanımı için `gerilme.txt` dosyasını aç.

| Satır | Ne anlatır? |
| --- | --- |
| Merkezkaç kuvveti | Dönen palın kökü dışarı çektiği kuvvet. |
| Eğilme momentleri | İtki palı öne, tork dönüşe karşı eğer. İkisi de kökteki değerdir. |
| Kök kesitinde en büyük gerilme | Uygulama kökü yuvarlak bir çubuk olarak hesaplar. ANSYS gerçek biçimle çözer. |
| Pal boyunca en büyük gerilme | Altındaki satır yerini söyler. |
| Doğal frekanslar | Her frekansın yanında, devir ne kadar değişirse palın titreşime gireceği yazar. 100 dev/dk’dan yakın olanların yanında ! vardır. |

Tablonun sonunda farkların nedenleri yazar.

Her tablonun başlığı altında karşılaştırmanın türü yazar:

- {{ui compare_own_model}}: girdilerin bir bölümünü Ansys kendisi bulur. Fluent’in tablosu böyledir. Fluent’in basıncı kullanıldıysa palın dayanımı da böyledir.
- {{ui compare_same_inputs}}: bütün girdiler uygulamadan gelir. Fluent’in basıncı yoksa palın dayanımı böyledir. Bu, girdilerin doğru olduğunu göstermez, yalnız çözümü kontrol eder.

### Ölçülmüş bir pervane

NACA 5868-9 pervanesinin rüzgâr tüneli ölçümü yayımlanmıştır (NACA TR 640).

{{ui compare_measured}}. Pervane 3 pallıdır, çapı 3,048 m, devri 1000 dev/dk, pal açısı 25°. Hava deniz seviyesindedir. Uygulama ve Fluent aynı noktaları çözdü, Fluent orta ağla.

| Uçuş hızı [m/s] | İtki [N]: ölçüm | uygulama | Fluent | Tork [Nm]: ölçüm | uygulama | Fluent |
| --: | --: | --: | --: | --: | --: | --: |
| 30,5 | 3965 | 4011 | 3953 | 1683 | 1713 | 1671 |
| 40,6 | 2957 | 3080 | 2969 | 1440 | 1494 | 1465 |
| 50,8 | 1765 | 1871 | 1775 | 1010 | 1055 | 1041 |

Fluent’in itkisi ölçümden %1’den az, torku en çok %3 ayrıldı. Uygulamada en büyük fark itkide %6, torkta %4 oldu.

Ölçümde pervanenin arkasında bir motor kaportası vardı. İki hesapta yoktur. Ölçülen katsayıları tablo için bu devirdeki kuvvete ve torka çevirdik.

Aynı palın dayanımını da çözdük: dolu alüminyum, 40,6 m/s. {{ui compare_same_inputs}}.

| | Uygulama | ANSYS |
| --- | --: | --: |
| Kökte itkiden gelen eğilme momenti [Nm] | 958 | 806 |
| Kök kesitinde en büyük gerilme [MPa] | 25,5 | 23,9 |
| Pal boyunca en büyük gerilme [MPa] | 37,3 | 27,8 |

Fark, merkezkaç kuvvetinin eğilen palı doğrultmasından gelir. ANSYS’te bu etkiyi kapatınca kökteki moment ve gerilme uygulamanınkinden %1’den az ayrıldı. Uygulama bu etkiyi katmadığı için burada daha büyük gerilme buldu, yani güvenli tarafta kaldı.

İçi boş çelik palda durum başka. İnce duvar kendi içinde de eğilir ve uygulamanın çubuk hesabı bunu bilmez. Aynı palın içi boş çelik olanında ANSYS, yuvarlak sapın pal kesitine döndüğü yerde 240 MPa buldu. Uygulamanın pal boyunca bulduğu en büyük gerilme 92 MPa. İçi boş palda ANSYS’in tablosuna mutlaka bak.

## Örnek

Bu sayfayı palı hiç değiştirmeden aç. Sayfa o zaman {{tool calc.blade}} sayfasının örnek palını kullanır. Listeden seyir noktasını seç, orta ağı bırak ve klasörü yaz.

`1_FLUENT.bat` bitince `karsilastirma.txt` dosyasında önce “Çözüm oturdu” satırını ara. Sonra itkinin ve torkun farkına bak. Fark, yukarıdaki ölçülmüş pervanedekine yakınsa iki yöntem aynı şeyi söylüyordur.

Fark çok büyükse kalkış ve tırmanma noktalarını da çöz. Yavaş uçuşta palın bir bölümü tutunma kaybına girebilir. Uygulamanın hesabı en çok orada yanılır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Pencere Ansys Fluent’in bulunmadığını yazıyor | Bu bilgisayarda Ansys yoktur ya da sürümü eskidir. | Klasörü 2023 R1 ya da daha yeni bir Ansys olan bilgisayara taşı. |
| Fluent başlamadı | Fluent bir hata kutusunda bekliyordur ve o kutu görünmez. | Fluent’i Başlat menüsünden aç, çıkan hatayı çöz ve yeniden dene. |
| Fluent çözümü bitiremedi | Lisansa ulaşılamadı ya da bellek yetmedi. | Okulunun ağına bağlan. Olmazsa kaba ağı seç. |
| Çözüm oturmadı | Pal o noktada tutunma kaybına yakındır ya da girmiştir. | Daha hızlı bir uçuş noktası seç. |

- Gövde, kanat ve motor kaportası modelde yoktur. Hava pervaneye tam karşıdan gelir.
- Akış bütün palda türbülanslı sayılır. Bu, torku biraz büyütür.
- Yük dosyalarında yalnız havanın yükü vardır. Kendi dayanım hesabını kurarsan merkezkaç kuvvetini ekle.
- `3_PAL_GERILME.bat` palı sert bir göbekte tutar. Göbek ve pal yatağı modelde yoktur, bunlar gerçek frekansları düşürür.
- Tablo sürekli gerilmeyi verir. Titreşim, rüzgâr darbesi, yorulma ve çırpınma (flutter) hesaplanmaz.
- Sonuç ön tasarım içindir. Uçuş için kanıt değildir.
