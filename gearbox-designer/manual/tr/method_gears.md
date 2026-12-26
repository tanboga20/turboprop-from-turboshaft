# Dişlilerin boyutlandırılması

Diş sayıları oranı verir, ama dişlinin büyüklüğünü vermez. Büyüklüğü **modül** belirler. Modül, taksimat dairesi çapının diş sayısına bölümüdür ve birimi milimetredir. Diş sayısı aynı kalıp modül iki katına çıkarsa dişli de dişleri de iki kat büyür.

## Modül ve diş genişliği nasıl bulunur?

Uygulama her diş sayısı seçeneği için modülleri ve diş genişliklerini dener. Bütün dayanım koşullarını sağlayan en hafif birleşimi alır. Denediği modüller ISO 54'ün standart değerleridir. Listenin ilk değeri {{param m_min_mm}} girdisidir.

Diş genişliği bir oranla bulunur. Paralel kademede bu oran pinyonun çapıyla çarpılır. Planet kademesinde güneş ile planetten küçük olanın çapı kullanılır. Uygulama 0,4 ile 1,0 arasındaki oranları 0,1 adımla dener. {{param face_width_ratio}} girdisine bir değer yazarsan yalnız o oranı kullanır:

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

## Dişli gövdesi titreşir mi?

Dişler kavramaya her girişte dişliyi iter. Bu itmenin frekansı dişlinin bir doğal frekansına denk gelirse dişli rezonansa girer. Titreşim o zaman büyür ve yorulma çatlağı başlatabilir. {{tool design.audit}} sayfası bunu ayrıntılı denetimde her dişli için hesaplar.

- **Titreşim biçimi.** İnce perdeli bir dişli titreşirken bir disk gibi dalgalanır. Yerinde duran çapların sayısına düğüm çapı denir. Şemsiye biçiminde duran çap yoktur, bütün kenar birlikte öne ve arkaya gider.
- **İten frekans.** Uygulama kavrama frekansına ve bunun iki katına bakar. Dişli dönerken dalga da onun üzerinde yürür. İten frekans bu yüzden düğüm çapı kadar devir frekansı kayar. Planet kademesinde bütün planetlerin itmesi toplanır.
- **Hız aralığı.** Hesap en düşük sürekli hızdan en yüksek hızın %103'üne kadar gider (CS-E 650(b)).
- **Yargı.** Yüksek hızlı bir dişli bu aralıkta birçok rezonanstan geçer. Bunların çoğu zararsızdır, çünkü dişler o biçimi çok az iter. Uygulama bu yüzden her rezonansta gerilmeyi ve yorulmaya karşı emniyeti bulur.
- **İki tahmin.** Titreşimin büyüklüğü sönüme bağlıdır. Çalışan bir dişli gövdesi için yayımlanmış bir sönüm ölçümü bulamadık. En kötü tahmin 0,0011 oranını alır. Duran bir dişli için bulduğumuz en düşük değer budur (El-Bayoumy, Gear Technology, Ağustos/Eylül 1984, Şekil 9). NASA başka bir dişlide 0,0023 ölçtü (NASA/TM-2012-217630, Tablo 3). Çalışan dişli kutusunda dişler, yağ ve mildeki oturma sönümü artırır. En olası tahmin 0,02 oranını alır. NASA'nın hesabı bu değerle, çalışan bir helikopter planet kademesinde ölçülen gerilmeye uydu (NASA TP-2789).
- **Sonuç.** En kötü tahmin bile yetiyorsa koşul sağlanır. Yalnız en olası tahmin yetiyorsa sonuç belirsizdir ve satırda {{ui auditpage_word_not_evaluated}} yazar. O da yetmiyorsa koşul sağlanmaz.
- **Pay.** Zararlı bir rezonans aralığın dışında ama %10'dan yakındaysa sonuç kesin sayılmaz (MIL-HDBK-1783B, A.4.13.3).

Sonuç belirsizse ya da koşul sağlanmazsa sayfa bu dişli için güvenli ölçüyü hesaplar. Daha kalın bir jant ya da perde, sönüm halkası ve başka bir diş sayısı denenir. Her önerinin yanında eklediği kütle yazar. Satır en zayıf dişliyi ve en hafif öneriyi yazar. Satırı açınca bütün dişlilerin listesini görürsün. Uygulama dişliyi kendiliğinden kalınlaştırmaz, karar senindir. Kalınlığı yazıp {{ui audit_gear_try}} düğmesine basarsın. Uygulama o kalınlığı önce aynı dişlerle dener. Olmazsa yeni bir dişli kutusu arar ve nedenini yazar. Örneğin planetin jantı kalınlaşınca deliği küçülür, rulmanının ömrü yetmeyebilir. Sonunda iki tasarımı yan yana görürsün.

> Dikkat: Uygulama dişlerin itmesini dinamik katsayıdan tahmin eder. Planet ve halka dişliyi de serbest duruyor sayar. Kesin sonucu ancak çalışan dişlide gerinim pulu ile yapılan bir ölçüm verir.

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
