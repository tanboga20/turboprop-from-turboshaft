# {{tool calc.bolt}}

## Ne işe yarar

Bu sayfa bir cıvatanın hangi torkla sıkılacağını bulur. Cıvatanın işletme yükünü taşıyıp taşımadığını da kontrol eder. Ana sonuç {{ui bolt_headline}} değeridir. Altında montaj ön yükü ($F_{M}$) ve statik kontroller bulunur.

## Ne zaman kullanılır

Gövde kapağı, yatak kapağı ya da flanş gibi bir parçanın cıvatasını seçerken kullan. Uygulamanın tasarımında cıvata yoktur. Bu yüzden sayfada {{ui page_from_design}} düğmesi bulunmaz, yükü sen girersin.

> Not: Kritik bir bağlantının son hesabını bu sayfayla yapma. Yorulma ve oturma kaybı hesaplanmaz.

## Girdiler

{{inputs calc.bolt}}

İki yükleme durumu vardır:

- {{ui choice_bolt_mode_axial}}: yük cıvatanın ekseni boyuncadır ve cıvata başına girilir.
- {{ui choice_bolt_mode_flange}}: moment, yüzeylerin sürtünmesiyle geçer.

## Adım adım

1. {{ui group_calc}} grubundan {{tool calc.bolt}} sayfasını aç. Alanlarda varsayılan değerler yazar.
2. {{ui bolt_in_thread}}, {{ui bolt_in_strength_class}} ve {{ui bolt_in_friction_class}} listelerinden birer değer seç.
3. {{ui bolt_in_FA_N}} alanına bir cıvataya düşen yükü yaz.
4. {{ui page_compute}} düğmesine bas (1). Sağda ana sonuç (2), altında {{ui page_results}} ve {{ui page_checks}} tabloları görünür.

{{shot calc_bolt_page}}

## Sonucu okumak

{{results calc.bolt}}

| Kontrol | Sınır aşılırsa |
| --- | --- |
| {{ui bolt_check_bolt_load}} | Daha büyük bir cıvata ya da daha yüksek bir dayanım sınıfı seç. |
| {{ui bolt_check_separation}} | İşletme yükünü azalt ya da ön yükü artır. |

Kalan sıkma kuvveti şöyle bulunur:

$F_{KR} = F_{M,min} - (1 - \Phi)\,F_{A}$

### Formüller

{{panel calc.bolt formulas}}

## Örnek

Bir kapağın cıvatasına eksenel yük geliyor. Önce şu girdilerle hesapla:

{{given m12}}

Ek cıvata kuvveti {{value m12.FSA}} çıkar. İzin verilen değer {{value m12.limit.bolt_load}} olduğu için kontrol uygun değildir. Kalan sıkma kuvveti {{value m12.FKR}} olur, yani kapak ayrılır.

Vida dişini {{value m16.in.thread}} yap ve yeniden hesapla:

{{results calc.bolt m16 checks}}

Sıkma torku şimdi {{value m16.headline}} olur ve iki kontrol de uygundur.

{{drawing calc.bolt m16 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.bolt}}

> Dikkat: Sürtünme sınıfını bilmiyorsan en düşük sürtünmeyi seç. Gerçekte olandan yüksek bir sürtünme torku büyütür ve cıvatayı akmaya götürebilir.

**Tork neden katalogdakinden farklı?** Katalog değerleri tek bir sürtünme katsayısı içindir. {{ui bolt_in_friction_class}} listesinden kataloğun sınıfını seçersen değerler yaklaşır.
