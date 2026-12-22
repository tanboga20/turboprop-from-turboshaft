# Dişlilerin boyutlandırılması

Diş sayıları oranı verir, dişlinin büyüklüğünü vermez. Büyüklüğü **modül** belirler: bölüm dairesi çapının diş sayısına bölümüdür ve milimetreyle yazılır. Aynı diş sayısında modül iki katına çıkarsa dişli de dişleri de iki katına çıkar.

## En küçük modülü aramak

Uygulama her takım için modülleri küçükten büyüğe dener. Bütün dayanım koşullarını sağlayan ilk modül alınır, çünkü daha büyük bir modül daha ağır bir kutu demektir. Denenen modüller ISO 54'ün standart değerleridir. Listenin ilk değeri {{param m_min_mm}} girdisidir.

Diş genişliği modülle birlikte bulunur: pinyonun çapının belirli bir katıdır, planet kademesinde güneş ile planetin küçük olanı esas alınır:

{{formula study.stage1 2}}

{{formula study.stage2 3}}

## Emniyet katsayısı nedir

Emniyet katsayısı, malzemenin taşıyabildiği gerilmenin hesaplanan gerilmeye oranıdır. 1 ise parça tam sınırdadır, 1'den küçükse koşul sağlanmaz. Uygulama 1'den büyük bir değer ister, çünkü yük, malzeme ve imalat hiçbir zaman hesaptaki gibi değildir.

Dişler iki ayrı biçimde hasar görür ve ikisi ayrı denetlenir:

| Hasar | Ne olur | Emniyet katsayısı | Girdi |
| --- | --- | --- | --- |
| Çukurlaşma | Diş yanağı, birbirine bastıran iki silindir gibi ezilir. Milyonlarca tekrardan sonra yüzeyden küçük parçalar kopar. | $S_{H}$ | {{param SH_min}} |
| Diş dibi kırılması | Diş, kökünden eğilen bir konsol gibi çalışır. Dipteki çatlak büyür ve diş kopar. | $S_{F}$ | {{param SF_min}} |

İki katsayı yüke aynı biçimde bağlı değildir. Temas gerilmesi yükün kareköküyle büyür: $S_{H}$ = 1,2 olan bir dişli, yük 1,2 × 1,2 = 1,44 katına çıkınca sınıra gelir. Diş dibi gerilmesi yükle doğru orantılıdır: $S_{F}$ = 1,5 yükte 1,5 kat pay demektir.

Emniyet katsayısı bir ömür ya da olasılık değildir. Yalnız hesaba katılan yükler ve hasar türleri için geçerlidir.

## Temas gerilmesi ve çukurlaşma

Bir dişin taşıdığı teğetsel kuvvet, torkun bölüm dairesi yarıçapına bölümüdür:

{{formula study.stage1 1}}

Temas gerilmesi bu kuvvetten, dişlinin ölçülerinden ve bir dizi katsayıdan bulunur (ISO 6336-2:2019):

{{formula study.stage1 3}}

Katsayıların ilk grubu dişin geometrisini ve malzemesini, ikinci grubu yükün hesaptakinden ne kadar büyük olabileceğini anlatır:

| Sembol | Neyi anlatır |
| --- | --- |
| $Z_{H}$ | Diş yanağının temas noktasındaki eğriliği |
| $Z_{E}$ | İki malzemenin esnekliği |
| $Z_{\varepsilon}$ | Aynı anda kaç diş çiftinin yük taşıdığı |
| $Z_{\beta}$ | Dişlerin eğikliği (helis açısı) |
| $K_{A}$ | Motordan ve pervaneden gelen yük dalgalanması |
| $K_{\gamma}$ | Yükün planetlere ya da güç yollarına eşit bölünmemesi |
| $K_{v}$ | Dönerken doğan titreşimin eklediği yük |
| $K_{H\beta}$ | Yükün diş genişliği boyunca eşit yayılmaması |
| $K_{H\alpha}$ | Yükün aynı anda kavrayan dişlere eşit bölünmemesi |

Emniyet katsayısı, malzemenin yorulma sınırının bu gerilmeye oranıdır:

{{formula study.stage1 4}}

$\sigma_{Hlim}$ seçilen dişli çeliğinin temas yorulma sınırı, $Z_{NT}$ ömür katsayısı, $Z_{LvR}$ yağın, hızın ve yüzey pürüzlülüğünün ortak etkisi, $Z_{B}$ ile $Z_{D}$ yükü tek diş çiftinin taşıdığı anın katsayılarıdır.

## Diş dibi gerilmesi ve kırılma

Diş dibi, yükün dişin ucuna geldiği en kötü an için hesaplanır:

{{formula study.stage1 5}}

{{formula study.stage1 6}}

$Y_{FS}$ dişin biçimini ve dibindeki kavisin gerilmeyi nasıl büyüttüğünü tek sayıda toplar; diş sayısı azaldıkça büyür. $Y_{\varepsilon}$ ve $Y_{\beta}$, temas hesabındaki katsayıların eğilme için karşılığıdır. $\sigma_{Flim}$ çeliğin eğilme yorulma sınırıdır. Bu yol DIN 3990-3'ün C yöntemi türündendir; katsayıların bir bölümü ISO 6336-3:2019'dan alınır.

## Planet kademesinde fark eden üç şey

**Yük paylaşımı.** Tork planetlere bölünür, ama tam eşit bölünmez. En çok yüklenen planetin payı $K_{\gamma}$ ile hesaba girer (AGMA 6123-C16, Tablo 7).

**Planet iki yönde eğilir.** Planetin bir yanağı güneşle, öbür yanağı çemberle çalışır. Dişi her turda bir sağa bir sola eğilir ve bu daha yorucudur. Bu yüzden planetin eğilme sınırı $Y_{M}$ katsayısıyla düşürülür (ISO 6336-3:2019, Ek B).

**Planetlerin arasına taşıyıcı girer.** Komşu planetler arasında, taşıyıcının iki plakasını birleştiren direklere yer kalmalıdır. Modül çok küçükse bu boşluk da küçük kalır ve modül atlanır:

{{formula study.stage2 8}}

Planet yatağı da planetin içine sığmak zorundadır. Bir modül ancak planet yatağı da koşullarını sağlarsa geçer: {{ref method_bearings}}.

## Kısa süreli tork

Aynı hesap bir kez de kısa süreli tork için yapılır. Bu tork az sayıda tekrarlandığından malzemenin sınırı yükselir: ömür katsayıları $Z_{NT}$ ve $Y_{NT}$ statik değerlerini alır. İstenen en düşük emniyet katsayıları aynı kalır.

## Çevre hızı

Dişlerin çevre hızı, uçak dişlileri için yayımlanmış bir sınırla karşılaştırılır: helisel kademede 200 m/s, düz kademede 100 m/s (NASA RP-1152, Tablo 1, PDF s. 9, dipnot a). Bu sınır seçimden önce uygulanır. Bir yağlama ya da yenme (kazıma) denetimi değildir.

## Sonucu yorumlamak

T700 çalışmasının seçilen tasarımında birinci kademenin modülü {{value study.stage1.m_n}}, temas emniyeti {{value study.stage1.S_H}} olur; istenen değer {{value study.stage1.S_H,min}}. Planet kademesinde modül {{value study.stage2.m}}, güneş ile planet arasındaki temas emniyeti {{value study.stage2.S_H,sp}} çıkar. İki kademede de sınırına en yakın kontrol çukurlaşmadır, diş dibinde daha çok pay vardır.

Belirleyici katsayıyı artırmak için:

- **Çukurlaşma** belirleyiciyse daha yüksek dayanımlı bir dişli çeliği seçin ya da istenen emniyeti gözden geçirin. Modülü uygulama kendisi büyütür.
- **Diş dibi** belirleyiciyse aynı çare geçerlidir; diş sayısı az, modülü büyük takımlar diş dibinde daha dayanıklıdır.

Dişlilerin hesabında kabul edilen değerler: {{ref app_assumptions}}. Hesaplanmayan hasar türleri: {{ref method_limits}}. Tek bir dişli çiftini ayrıntılı katsayılarla incelemek için {{tool calc.gearpair}} aracını kullanın.
