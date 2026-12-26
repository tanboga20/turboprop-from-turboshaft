# {{tool calc.special}}

## Ne işe yarar

Olağan uçuşun dışında kalan yükleri inceler. Pervanenin kumandası bozulursa, motor fazla tork verirse, devir yükselirse ya
da bir planet yük taşımazsa hangi parça önce zorlanır?

Bir soruyu daha yanıtlar. Yağ biterse bu kutu kaç dakika çalışabilir?

## Ne zaman kullanılır

- Dişler, miller ve rulmanlar olağan yüklerde uygun çıktıktan sonra.
- Motorun aşırı devir ya da aşırı tork sınırını yeni öğrendiğinde.
- Yağsız uçuş için bir koşul koymak istediğinde.

Bu sayfa uçuşa elverişlilik vermez. Kuralların istediği deneylerin yerini tutmaz.

## Girdiler

{{inputs calc.special}}

### Boş gelen iki alan

| Alan | Boşsa ne olur |
| --- | --- |
| {{ui special_in_nover_pct}} | Aşırı devir yargılanmaz. Sayfa yalnız ilk parçanın hangi devirde aktığını yazar |
| {{ui special_in_need_min}} | Yağsız süre yargılanmaz. Sayfa yine de kutunun en çok kaç dakika çalışacağını yazar |

### Tablolar

İlk altı tablo parçaları anlatır. Son beş tablo {{tool calc.thermal}} sayfasındaki tabloların aynısıdır.
{{ui page_from_design}} düğmesi hepsini doldurur.

## Adım adım

1. {{ui page_from_design}} düğmesine bas. Tabloların dolması bir iki saniye sürer.
2. Motorun aşırı devir sınırını ve en sıcak yağ girişini üreticinin belgesinden gir.
3. Yağ bitince hangi torkla uçulacağını gir.
4. {{ui page_compute}} düğmesine bas. Ana sonuç, bütün durumların en küçük emniyet oranıdır.
5. Birinci çizimde her durumun en zayıf parçasını gör.
6. İkinci çizimde yağ bittikten sonra sıcaklıkların nasıl yükseldiğini izle.

## Sonucu okumak

{{results calc.special headline}}

{{results calc.special checks}}

### Durumlar

| Durum | Yük | Kaynağı |
| --- | --- | --- |
| Pervane arızası | kalkış torku × 1,25 × 1,6, düz uçuş | 14 CFR 25.361(a)(1)(iii), (a)(2)(i) |
| Kırılma yükü | bunun 1,5 katı | 14 CFR 25.303 |
| Aşırı tork | motorun en büyük torku, 15 dakika | 14 CFR 33.84, CS-E 820 |
| Aşırı devir | motorun sınırı | CS-E 830 |
| Bir planet boşta | kalkış torku, bir planet eksik | kural yoktur, bilgi içindir |
| Yağsız çalışma | senin girdiğin tork | helikopterde 14 CFR 29.927(c), turboprop için kural bulunamadı |

### Yağsız çalışma süresi

Sayfa üç süre verir: en çok, orta ve en kötü. Özet “en çok” ile başlar ve önce neyin bozulduğunu yazar.

Yağ kesilince olanlar sırayla şunlardır.

1. Yağın soğutması biter. Isı yalnız metalden ve havadan çıkar, kutu ısınmaya başlar.
2. Dişlerde kalan ince yağ filmi bir süre daha dayanır. Bu süre hesaplanamaz, NASA’nın deneylerinden alındı: en kötü hesapta
   0, orta hesapta 8, en iyi hesapta 40 dakika.
3. Film tükenir. Dişler kuru sürtünür, yenme (scuffing) başlar ve sıcaklık çok daha hızlı yükselir.
4. Isınan çelik yumuşar. Dişin çukurlaşma ve diş dibi emniyet katsayıları azalır. Bunu üçüncü çizim gösterir.
5. Rulmanların ve dişlerin boşluğu kapanır. Bunu dördüncü çizim gösterir.

Süre, aşağıdakilerden ilki olunca biter.

- Bir rulmanın boşluğu kapanır ve rulman sıkışmaya başlar.
- Bir diş çiftinin arasındaki boşluk kapanır ve dişliler sıkışır.
- Isınan diş torku ya da ısınan rulman yolu yükü taşıyamaz.
- Bir diş ya da rulman, çeliğinin ölçüldüğü en yüksek sıcaklığı aşar. Sonrası hesaplanamaz.

Yenme süreyi bitirmez. Helikopter kuralı bu hasara izin verir, yeter ki kutu dönmeye devam etsin.

{{ui special_in_need_min}} alanına bir süre yazarsan bu bir koşul olur. Koşul, en kötü hesap bile bu süreyi geçerse
sağlanır. Yalnız “en çok” süresi yeterse sonuç kesin değildir ve sayfa bunu söyler.

### Formüller

{{panel calc.special formulas}}

## Örnek

Örnek dişli kutusunun tek planet kademesi vardır.

{{drawing calc.special default 1}}

Ana sonuç {{value default.headline}}. En zayıf yer, aşırı torkta ilk kademenin dişleridir.

Burada sonuç kesin değildir. En iyi tahminde dişler yenmez. En kötü hesapta ise dişler çok ısınır ve yenebilir.
Denemede bu torkla dişin sıcaklığını ölçersen hangisinin doğru olduğunu öğrenirsin.

### Daha büyük bir arıza torku

Pervane üreticisi daha büyük bir katsayı vermiş olsun.

{{given bigfault}}

{{results calc.special bigfault warnings}}

Uyarı en zayıf parçayı ve ne yapman gerektiğini söyler.

### 30 dakika yağsız çalışma istersen

Yağ bitince düşük torkla uçmayı ve kutunun 30 dakika dayanmasını iste.

{{given wish}}

{{results calc.special wish warnings}}

## Sınırlar ve sık sorunlar

{{coverage calc.special}}

{{panel calc.special scope}}

### Sık sorulanlar

- **Yağsız süre neden sıfır çıktı?** Bir rulman yağ varken bile boşluksuz kalıyordur ya da planetlerde
  kaymalı yatak vardır. Uyarı hangisi olduğunu yazar.
- **30 dakika şart mı?** Yalnız helikopterlerde şarttır. İstersen {{ui special_in_need_min}} alanına yazıp koşul yaparsın.
- **Bir planet boşta kalınca bulgu çıktı, tasarım kötü mü?** Hayır. Bunu isteyen bir kural yoktur, sonuç bilgi içindir.
