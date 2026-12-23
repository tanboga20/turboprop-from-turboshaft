# Dişlilerin boyutlandırılması

Diş sayıları oranı verir, ama dişlinin büyüklüğünü vermez. Büyüklüğü **modül** belirler. Modül, taksimat dairesi çapının diş sayısına bölümüdür ve birimi milimetredir. Diş sayısı aynı kalıp modül iki katına çıkarsa dişli de dişleri de iki kat büyür.

## En küçük modül nasıl bulunur?

Uygulama her diş sayısı seçeneği için modülleri küçükten büyüğe dener. Bütün dayanım koşullarını sağlayan ilk modülü alır, çünkü daha büyük bir modül daha ağır bir dişli kutusu demektir. Denediği modüller ISO 54'ün standart değerleridir. Listenin ilk değeri {{param m_min_mm}} girdisidir.

Diş genişliği modülle birlikte bulunur. Paralel kademede pinyon çapının belirli bir katıdır. Planet kademesinde güneş ile planetten küçük olanın çapı kullanılır:

{{formula study.stage1 2}}

{{formula study.stage2 3}}

## Emniyet katsayısı nedir?

Emniyet katsayısı, malzemenin dayanabildiği gerilmenin hesaplanan gerilmeye oranıdır. Bu sayı 1 ise parça tam sınırdadır. 1'den küçükse koşul sağlanmaz. Uygulama 1'den büyük bir değer ister, çünkü gerçek yük, malzeme ve imalat hesaptakiyle tam aynı olmaz.

Dişler iki ayrı biçimde hasar görür. Uygulama ikisini ayrı ayrı kontrol eder:

| Hasar | Ne olur? | Emniyet katsayısı | Girdi |
| --- | --- | --- | --- |
| Çukurlaşma | İki diş yanağı birbirine bastırır. Yük milyonlarca kez tekrarlanınca yüzeyden küçük parçalar kopar. | $S_{H}$ | {{param SH_min}} |
| Diş dibi kırılması | Yük dişi dibinden eğer. Dipte bir çatlak başlar ve büyür, sonunda diş kopar. | $S_{F}$ | {{param SF_min}} |

İki katsayı yüke aynı biçimde bağlı değildir. Temas gerilmesi yükün kareköküyle artar. $S_{H}$ = 1,2 olan bir dişli, yük 1,2 × 1,2 = 1,44 katına çıkınca sınıra gelir. Diş dibi gerilmesi yükle doğru orantılıdır. $S_{F}$ = 1,5 olan bir dişli, yük 1,5 katına çıkınca sınıra gelir.

Emniyet katsayısı bir ömür ya da olasılık değildir. Yalnız hesaba giren yükler ve hasar türleri için geçerlidir.

## Çukurlaşma

Dişin taşıdığı teğetsel kuvvet, torkun taksimat dairesi yarıçapına bölümüdür:

{{formula study.stage1 1}}

Temas gerilmesi bu kuvvetten, dişlinin ölçülerinden ve birkaç katsayıdan bulunur (ISO 6336-2:2019):

{{formula study.stage1 3}}

İlk dört katsayı dişin biçimini ve malzemesini anlatır. Diğerleri gerçek yükün hesaptakinden ne kadar büyük olabileceğini anlatır:

| Sembol | Neyi anlatır? |
| --- | --- |
| $Z_{H}$ | Diş yanağının temas noktasındaki eğriliği |
| $Z_{E}$ | İki malzemenin esnekliği |
| $Z_{\varepsilon}$ | Yükü aynı anda taşıyan diş çiftlerinin sayısı |
| $Z_{\beta}$ | Dişlerin eğikliği (helis açısı) |
| $K_{A}$ | Motordan ve pervaneden gelen yük dalgalanması |
| $K_{\gamma}$ | Yükün planetlere ya da güç yollarına eşit bölünmemesi |
| $K_{v}$ | Dönerken doğan titreşimin eklediği yük |
| $K_{H\beta}$ | Yükün diş genişliğine eşit yayılmaması |
| $K_{H\alpha}$ | Yükün aynı anda kavrayan dişlere eşit bölünmemesi |

Emniyet katsayısı, malzemenin dayandığı temas gerilmesinin bu gerilmeye oranıdır:

{{formula study.stage1 4}}

| Sembol | Neyi anlatır? |
| --- | --- |
| $\sigma_{Hlim}$ | Seçilen dişli çeliğinin temas yorulma sınırı |
| $Z_{NT}$ | Ömür boyunca yükün kaç kez tekrarlandığı |
| $Z_{LvR}$ | Yağın, çevre hızının ve yüzey pürüzlülüğünün ortak etkisi |
| $Z_{B}$, $Z_{D}$ | Yükü tek bir diş çiftinin taşıdığı an (pinyon ve çark için) |

## Diş dibi kırılması

Uygulama diş dibini en kötü an için hesaplar. O anda yük dişin ucundadır:

{{formula study.stage1 5}}

{{formula study.stage1 6}}

$Y_{FS}$ dişin biçimini ve diş dibi yuvarlatmasının etkisini tek sayıda toplar. Diş sayısı azaldıkça büyür. $Y_{\varepsilon}$ ve $Y_{\beta}$, temas hesabındaki benzer katsayıların diş dibi için karşılığıdır. $\sigma_{Flim}$ çeliğin eğilme yorulma sınırıdır. Bu yol DIN 3990-3'ün C yöntemi türündendir. Katsayıların bir bölümü ISO 6336-3:2019'dan alınır.

## Görev ve dişlilerin ömrü

Bir uçak kalkış gücüne yalnız kısa bir süre ihtiyaç duyar. Görev profili varsa uygulama bunu dişlilerde de hesaba katar:

1. Her dişlinin bir dişinin bütün ömürde kaç kez yüklendiğini sayar.
2. Görevin bütün basamaklarındaki yorulmayı toplar (ISO 6336-6:2019).
3. Bu toplamdan her dişlinin $Z_{NT}$ ve $Y_{NT}$ ömür katsayılarını bulur.

Küçük tork dişleri çok daha az yorar. Bu katsayılar bu yüzden, bütün ömrün tam torkta geçtiği duruma göre daha büyüktür. T700 örneğinde pinyonun $Z_{NT}$ değeri {{value study.stage1.Z_NT,1}} olur. Bütün ömür tam torkta geçseydi {{value study.stage1.Z_NT,full}} olurdu.

Hesap adımları iki emniyet katsayısı gösterir: biri görev profiliyle, biri bütün ömür tam torkta. **Kararı görev profiliyle bulunan değer verir.** T700 örneğinin birinci kademesinde çukurlaşma emniyet katsayısı görev profiliyle {{value study.stage1.S_H}}, tam torkta {{value study.stage1.S_H,full}} çıkar. Uçağın tam güçte görevin söylediğinden uzun uçuyorsa önce görev profilini düzelt.

Görev profili yoksa uygulama dişlileri bütün ömür tam torkta hesaplar.

## Planet kademesinde ne farklıdır?

**Yük planetlere tam eşit bölünmez.** En çok yüklenen planetin payı $K_{\gamma}$ ile hesaba girer (AGMA 6123-C16, Tablo 7). Üç planette uygulama 1,05 alır. Bu, bir helikopter dişli kutusundaki ölçümü kapsayan bir varsayımdır (NASA TM-105651).

**Planetin dişi iki yöne eğilir.** Planetin dişi bir yandan güneşle, diğer yandan halkayla kavrar. Bu yüzden diş her turda iki yöne de eğilir. Bu onu daha çok yorar. $Y_{M}$ katsayısı planetin eğilme sınırını bu nedenle düşürür (ISO 6336-3:2019, Ek B).

**Planetlerin arasına taşıyıcı girer.** Taşıyıcının iki plakasını birleştiren direklere yer kalmalıdır. Modül çok küçükse komşu planetler arasındaki boşluk da küçük kalır. Uygulama o modülü geçer ve bir büyüğünü dener:

{{formula study.stage2 8}}

Planet rulmanı da planetin içine sığmalıdır. Bir modül ancak planet rulmanı da koşullarını sağlarsa alınır: {{ref method_bearings}}.

## Kısa süreli tork

Uygulama aynı hesabı bir kez de kısa süreli tork için yapar. Bu tork az tekrarlanır, malzeme bu yüzden daha büyük bir gerilmeye dayanır. $Z_{NT}$ ve $Y_{NT}$ katsayıları burada statik değerlerini alır. İstenen en küçük emniyet katsayıları değişmez.

## Çevre hızı

Dişlerin çevre hızı uçak dişlileri için yayımlanmış bir sınırla karşılaştırılır. Sınır helisel kademede 200 m/s, düz kademede 100 m/s'dir (NASA RP-1152, Tablo 1, PDF s. 9, dipnot a). Bu sınırı aşan seçenek sıralamaya girmez. Bu kontrol yağlamayı ve yenmeyi hesaplamaz.

## Sonucu okumak

T700 örneğinin seçilen tasarımında sonuçlar şöyledir:

| Kademe | Modül | Çukurlaşma emniyet katsayısı | İstenen en küçük değer |
| --- | --: | --: | --: |
| Birinci kademe | {{value study.stage1.m_n}} | {{value study.stage1.S_H}} | {{value study.stage1.S_H,min}} |
| Planet kademesi (güneş ve planet) | {{value study.stage2.m}} | {{value study.stage2.S_H,sp}} | {{value study.stage1.S_H,min}} |

İki kademede de sınırına en yakın kontrol çukurlaşmadır. Diş dibinin dayanım payı daha büyüktür.

- **Çukurlaşma** sınıra en yakınsa daha dayanıklı bir dişli çeliği seç. Modülü büyütmen gerekmez, çünkü uygulama yeterli olanı kendisi arar.
- **Diş dibi** sınıra en yakınsa yine daha dayanıklı bir çelik seç. Diş sayısı az, modülü büyük seçenekler de diş dibinde daha dayanıklıdır.

Dişli hesabının varsayımları: {{ref app_assumptions}}. Hesaplanmayan hasar türleri: {{ref method_limits}}. Tek bir dişli çiftini daha ayrıntılı hesaplamak istersen {{tool calc.gearpair}} sayfasını aç.
