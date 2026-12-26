# {{tool calc.blade}}

## Ne işe yarar

Bu sayfa bir pervane palının motorunla ne kadar itki vereceğini hesaplar. Pal iki yoldan gelir.

- **Uygulama hesaplar:** Uygulama motorun gücüne, çapa ve hıza göre en az kayıplı palı bulur.
- **Deney pervanesi:** NACA'nın rüzgâr tünelinde ölçtüğü bir pervanenin palı senin çapına ölçeklenir.

Her iki yolda da itkiyi, verimi, pal ucunun hızını, pervanenin kütlesini ve göbeğe gelen yükü görürsün. Sonucun ölçümden ne kadar saptığı da tabloda yazar.

## Ne zaman kullanılır

- Pervanen belli değilse nasıl bir pal gerektiğini görmek için kullan.
- Üreticinin kütle ya da atalet momenti değerini bulamadıysan bir tahmin almak için kullan.
- Çapın, pal sayısının ve devrin itkiye etkisini görmek için kullan.
- Uçağının istediği itkinin yetip yetmediğini anlamak için kullan.

Bu sayfa dişli kutusunun girdilerini değiştirmez. Beğendiğin değerleri {{tool design.engine}} sayfasına sen yazarsın.

## Girdiler

{{inputs calc.blade}}

### Pal nereden gelsin?

| Seçenek | Ne zaman uygundur? |
| --- | --- |
| {{ui choice_bl_way_own}} | Pervanen daha belli değilse seç. Uygulama genişliği ve burulmayı senin uçuşuna göre bulur. |
| {{ui choice_bl_way_clark}} | Ölçülmüş, bilinen bir pal istiyorsan seç. Kesiti Clark Y'dir ve düşük hızda iyidir. 3 ve 4 palla ölçülmüştür. |
| {{ui choice_bl_way_high}} | Hızlı uçak için ölçülmüş bir pal istiyorsan seç. Kesiti NACA 16'dır. 2 palla ölçülmüştür. |

### En çok hangi uçuş için?

Bir pal bütün uçuşlarda en iyi olamaz. Hızlı seyir dar ve çok burulmuş bir pal ister, yavaş uçuş geniş bir pal. {{ui blade_in_bl_use}} alanı hangi uçuşun önemli olduğunu söyler. {{ui choice_bl_use_mixed}} seçeneğinde uygulama uçuşları süre paylarına göre tartar.

### Uçağın değerleri

{{ui blade_in_bl_LD}} alanı isteğe bağlıdır. Doldurursan uygulama itkinin uçağa yetip yetmediğini de söyler. {{ui blade_in_bl_span_m}} de doluysa aynı soruya tırmanış ve bekleme için de yanıt verir.

## Adım adım

1. {{ui page_from_design}} düğmesine bas. Uygulama güçleri, çapı, devri, uçağın hızını ve kütlesini getirir.
2. {{ui blade_in_bl_way}} alanında palın kaynağını seç.
3. {{ui blade_in_bl_use}} alanında en önemli uçuşu seç. Tırmanış ya da bekleme için hızı da gir.
4. {{ui page_compute}} düğmesine bas. Ana sonuç, seçtiğin uçuştaki verimdir.
5. Son çizime bak. Çizim, pal sayısını ya da çapı değiştirmenin ne kazandırdığını gösterir.
6. Pervanenin kütlesini, atalet momentini ve pal genişliğini gerekirse {{tool design.engine}} sayfasına yaz.
7. Palı CATIA'da görmek istersen {{ui page_cad}} düğmesine bas ve bir klasör seç. Klasördeki not, betiğin nasıl çalıştırılacağını anlatır.

{{shot calc_blade_page}}

## Sonucu okumak

{{results calc.blade headline}}

{{results calc.blade checks}}

### Hesap ne kadar iyi?

Uygulama, NACA'nın ölçtüğü pervaneleri aynı güçte yeniden hesaplar ve itkileri karşılaştırır. Tablonun son dört satırı farkı verir. Eksi değer, hesabın ölçülenden az itki verdiğini gösterir. Bu güvenli yöndür. Artı değerde gerçek pervane daha az itki verir. NACA 16 kesitlerinde ortalama artıdır, bu yüzden itkide pay bırak. Hiçbir katsayı farkı kapatmak için değiştirilmedi.

En büyük farklar, palın yüzeyinden hava ayrılınca çıkar. Pervane düşük hızda ve yüksek güçte bu bölgeye girer. Clark Y palında hesap orada {{value tested.row.acc_lo}} saptı. NACA 16 kesitli pervane bu kadar zorlanarak ölçülmedi. Onun orada ne kadar saptığı bilinmiyor. Uçuşlarından biri bu bölgedeyse uygulama seni uyarır.

### Çizimler

| Çizim | Ne gösterir? |
| --- | --- |
| {{ui blade_fig_blade_title}} | Palın önden biçimidir. Altında beş kesit ve seyirdeki açıları durur. |
| {{ui blade_fig_thrust_title}} | İtkinin hız arttıkça nasıl azaldığıdır. Noktalı çizgi bu çapta hiçbir pervanenin aşamayacağı itkidir. İnce kesikli çizgide pal, kesit ölçümlerinin dışında çalışır. Oradaki itki kesin değildir. |
| {{ui blade_fig_measured_title}} | Ölçülen verimler çizgidir, hesaplananlar dairedir. |
| {{ui blade_fig_choices_title}} | Bir pal eksik ya da fazla olsa, çap biraz değişse ne olurdu. |

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui blade_check_power}} | Pal sayısını ya da çapı artır. |
| {{ui blade_check_width}} | Pal sayısını ya da çapı artır. |
| {{ui blade_check_tip}} | Çapı ya da pervane devrini azalt. |
| {{ui blade_check_stress}} | Daha dayanıklı bir malzeme seç ya da devri azalt. İçi boş pal burada hiçbir zaman “uygun” sayılmaz, onu ANSYS’te çöz. |
| {{ui blade_check_thrust}} | Uçuştaki gücü ya da çapı artır. |

Son kontrol yalnız {{ui blade_in_bl_LD}} alanı doluysa görünür. Genişlik yalnız uygulamanın hesapladığı palda denetlenir. Kompozit palın gerilmesi hesaplanır ama değerlendirilmez.

### Gerilmeye ne kadar güvenebilirsin?

Uygulama palı bir çubuk gibi hesaplar. Aynı palı üç malzemeyle ANSYS’te de çözdük. Pal NACA 5868-9’dur, çapı 3,048 m, devri 1000 dev/dk. Karşılaştırmanın türü: {{ui compare_same_inputs}}.

| Pal | Yer | Uygulama | ANSYS |
| --- | --- | --- | --- |
| Dolu alüminyum | En büyük gerilme | 37 MPa | 28 MPa |
| Köpük dolgulu cam elyafı | En büyük gerilme | 46 MPa | 32 MPa |
| İçi boş çelik | Pal kökü | 66 MPa | 83 MPa |
| İçi boş çelik | Yarıçapın %39’u | 83 MPa | 106 MPa |
| İçi boş çelik | Sapın pal kesitine döndüğü yer | 60 MPa | 240 MPa |
| İçi boş çelik | Bu geçişin sonu, yarıçapın %20’si | 54 MPa | 80 MPa |

- **Dolu ve köpük dolgulu pal:** Hesap güvenli tarafta kalır. Merkezkaç kuvveti eğilen palı doğrultur ve gerilmeyi azaltır. Uygulama bunu katmaz.
- **İçi boş pal:** Hesap güvenli tarafta kalmayabilir. İnce duvar ayrıca kendi içinde eğilir, çubuk hesabı bunu bilmez. Gerilme sınırı aşarsa pal uygun değildir. Sınırın altında kalırsa sonuç kesin değildir ve palı ANSYS’te çözmen gerekir. {{ui blade_next}} düğmesi seni o sayfaya götürür.
- **Sapın pal kesitine döndüğü yer:** Bu yerin biçimi uygulamanın varsayımıdır. Oradaki gerilme gerçek bir palın gerilmesi değildir. Ama uygulama gerçek biçimin daha iyi olduğunu da gösteremez.

Bunlar tek bir uçuş noktasının sayılarıdır, senin palında fark başka çıkar.

### Formüller

{{panel calc.blade formulas}}

## Örnek

Kalkışta {{value default.in.bl_to_P}} alan bir pervane düşünelim. Çapı {{value default.in.bl_D_m}}, devri {{value default.in.bl_n_rpm}} ve 5 palı var. Palı uygulama hesaplasın.

Seyirdeki verim {{value default.headline}} olur. Pervane kalkışta {{value default.row.T_to}}, seyirde {{value default.row.T_cr}} itki verir. Bütün pervane yaklaşık {{value default.row.m}} ağırlığındadır.

{{drawing calc.blade default 1}}

{{drawing calc.blade default 2}}

### Daha hafif bir malzeme

Alüminyum palda sürekli gerilme {{value default.row.sigma}} çıkar. Bu, izin verilenden büyüktür. {{ui blade_check_stress}} kontrolü bu yüzden uygun değildir. Palı bu kez cam elyaflı kompozitten yapalım.

{{given glass}}

Pervane yaklaşık {{value glass.row.m}} ağırlığında olur. İtki ve verim değişmez. Bu malzemenin gerilmesini uygulama değerlendirmez, dayanımını üreticiye sormalısın.

### Ölçülmüş bir pal

Aynı motora bu kez NACA 5868-9 pervanesinin palını takalım.

{{given tested}}

Seyirdeki verim {{value tested.headline}} olur. Kalkış itkisi {{value tested.row.T_to}} çıkar. Bu pal daha yavaş uçaklar için yapılmıştır.

{{drawing calc.blade tested 3}}

### Az pal, küçük çap

{{given small}}

Bu gücü iki kısa palın alması için palın çok geniş olması gerekir. Etkinlik katsayısı {{value small.row.AF}} çıkar, yapılan pallarda ise en çok 230 olur. {{ui blade_check_width}} kontrolü bu yüzden uygun değildir. Pal sayısını ya da çapı artırmak gerekir.

## Sınırlar ve sık sorunlar

{{coverage calc.blade}}

{{panel calc.blade scope}}

### Sık sorulanlar

- **Bu palı üretebilir miyim?** Hayır, bu bir ön tasarımdır. Titreşim, yorulma, kuş çarpması ve buzlanma hesaplanmadı. Bir pal bunlar için deneyle belgelendirilir.
- **CATIA parçası neyi gösterir?** Palın dış biçimini ve göbeğe giren yuvarlak sapını gösterir. İçi doludur. Boş ya da köpük dolu bir palın iç yapısı çizilmez.
- **Üreticinin verisi varsa hangisini kullanmalıyım?** Üreticinin verisini kullan. Bu sayfa verisi olmayan bir pervane için tahmin verir.
- **Kalkışın ilk anındaki itki nerede?** Uçak dururken pal en ağır yüklenir. Bu durum ölçümle karşılaştırılmadı, bu yüzden verilmez. {{ui blade_in_bl_to_V}} alanına kalkış koşusundaki bir hızı yaz.
- **Neden bütün pervanenin kütlesi palların iki katı?** Göbek ve palları döndüren mekanizma, eski metal pervanelerde yaklaşık palların kendisi kadar ağırdır. Kompozit palda bu oran bir varsayımdır.
