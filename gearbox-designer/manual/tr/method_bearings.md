# Rulmanlar ve kaymalı yatak

Kutuda iki tür yatak vardır. **Ana rulmanlar** milleri gövdeye bağlar. **Planet yatakları** her planeti taşıyıcının pimi üstünde döndürür. İkincisi çoğu zaman bütün tasarımın en zor yeridir, çünkü planetin içindeki küçük bir boşluğa sığmak zorundadır.

## Rulman ömrü nedir

Bir rulmanın bilyaları ya da makaraları bileziklere her turda yeniden bastırır. Yeterince çok turdan sonra yüzey yorulur ve parça atar. Aynı yükte çalışan aynı rulmanlar aynı anda bozulmaz; bu yüzden ömür istatistikle verilir. **L10 ömrü**, rulmanların yüzde 90'ının hasarsız ulaştığı çalışma süresidir (ISO 281:2007).

Ömür yüke çok duyarlıdır. Makaralı rulmanda yükün 10/3'üncü kuvvetiyle azalır:

{{formula study.layout.bearings 2}}

$C$ rulmanın dinamik yük sayısı, $P_{100}$ tam torktaki yüktür. Yük iki katına çıkarsa ömür yaklaşık onda bire iner.

Bir uçak hep tam güçte uçmaz. Uygulama ömrü bir görev profiliyle hesaplar: her uçuş bölümünün süre payı ve tork payı vardır, her bölümün yorduğu miktar toplanır:

{{formula study.layout.bearings 3}}

{{formula study.layout.bearings 4}}

İstenen ömür bir girdidir: {{param L10_req_h}}.

## Makaralı planet rulmanı

{{param planet_bearing}} girdisi {{ui choice_planet_bearing_roller}} iken planetin deliği rulmanın dış bileziği, taşıyıcının pimi iç bileziğidir. Makaraların çapı, boyu ve sayısı planetin içine sığan ölçülerden çıkar. Yük sayıları bu ölçülerden bulunur (ISO 281:2007 ve ISO 76:2006):

{{formula study.layout.bearings 5}}

{{formula study.layout.bearings 6}}

Pime iki yük gelir. Güneşin ve çemberin diş kuvvetleri aynı yönde toplanır. Ayrıca planet taşıyıcıyla birlikte döndüğü için merkezkaç kuvvetiyle dışa savrulur. İki yük birbirine diktir:

{{formula study.layout.bearings 1}}

İki koşul denetlenir: görev profilindeki ömür ve kısa süreli yükte statik emniyet. Statik emniyet, ağır bir yükün bileziklerde kalıcı bir ezik bırakıp bırakmayacağını sınar:

{{formula study.layout.bearings 7}}

T700 çalışmasında planet rulmanının ömrü {{value study.layout.bearings.L_10,mis}}, istenen ömür {{value study.layout.bearings.L_10,req}} olur. Uçak hep tam torkta uçsaydı ömür {{value study.layout.bearings.L_10,100}} olurdu. Yani rulman görev profili sayesinde geçer; kendi görevinizin payları farklıysa sonuç da değişir.

## Kaymalı planet yatağı

{{param planet_bearing}} girdisi {{ui choice_planet_bearing_plain}} iken makara yoktur. Planet, piminin üstünde basınçlı bir yağ filminin taşıdığı bir burç gibi döner. Metal metale değmediği sürece aşınma olmaz, bu yüzden bir ömür de hesaplanmaz. Onun yerine filmin gerçekten oluştuğu gösterilir (ISO 7902-1:2026).

Yatak en önce yükün izdüşüm alanına yaydığı ortalama basınçla sınanır:

{{formula pt6a.layout.bearings 2}}

Film kalınlığı üç şeyin dengesidir: yük filmi inceltir; hız ve yağın kalınlığı (viskozitesi) onu besler. Bu denge Sommerfeld sayısında toplanır. Pimin yatak içinde ne kadar kaçık durduğu ($\varepsilon$), Reynolds denkleminin önceden çözülmüş bir tablosundan okunur ve en ince film buradan bulunur:

{{formula pt6a.layout.bearings 3}}

{{formula pt6a.layout.bearings 4}}

Film içindeki sürtünme yağı ısıtır, ısınan yağ incelir, incelen yağ filmi zayıflatır. Uygulama yağın çıkış sıcaklığını bu yüzden art arda hesaplayarak bulur:

{{formula pt6a.layout.bearings 5}}

{{formula pt6a.layout.bearings 6}}

Denetlenen koşullar:

| Koşul | Neyi sınar | Sağlanmazsa |
| --- | --- | --- |
| Film kalınlığı $h_{min}$ | Film yüzeylerin pürüzünden kalın mı (sınır: ISO 7902-3:1998, Tablo 1) | Metal metale değer, yatak aşınır. |
| Ortalama basınç $p_{m}$ | Yatak alaşımı yükü taşıyor mu | Alaşım ezilir ya da yorulur. Sınır {{param p_plain_MPa}} girdisidir. |
| Yağ çıkış sıcaklığı $T_{ex}$ | Yağ fazla ısınıyor mu (sınır: ISO 7902-3:2026, Tablo 4) | Yağ bozulur, film incelir. |
| Reynolds sayısı $Re$ | Akış düzgün (laminer) mü | Bağıntılar geçerli olmaz. |

Film ve basınç kısa süreli tork altında da denetlenir.

> Dikkat: Motor çalışmaya başlarken ve dururken film yoktur. Yatak o anlarda aşınır. Uygulama bunu hesaplamaz.

## Hangisini seçmeli

Makaralı yatak varsayılandır, az yağ ister ve kalkışta sorun çıkarmaz. Ömrü hızla ve merkezkaç kuvvetiyle azalır; motorun yüksek devrinde çalışan bir planet kademesinde, yani M2'nin birinci kademesinde yetmeyebilir. T700 çalışmasının girdileriyle M2 bu yüzden tasarım vermez. Böyle bir durumda yatağı kaymalı yapıp yeniden hesaplayın. PT6A'nın planetleri de kaymalı yataklarda döner (SAE 710433, PDF s. 2–3).

Tek bir kaymalı yatağı kendi yağınız ve boşluğunuzla incelemek için {{tool calc.plainbearing}} aracını kullanın.

## Ana rulmanlar

Bir milde üç rulman bulunur. İki silindirik makaralı rulman mili dik yönde taşır. Eksenel kuvveti, yuvasında radyal yönde serbest bırakılan dört noktalı bir bilyalı rulman (QJ) karşılar. M2 ve M4'te güneşi döndüren mil yüzer: planetlerin arasında kendi yerini bulur ve kutuda rulmanı yoktur.

Bu adım bir rulman seçmez, seçilecek rulmanın ne kadar güçlü olması gerektiğini söyler. Görev profilindeki değişken yük, aynı ömrü veren tek bir eşdeğer yüke çevrilir ve istenen ömür için gereken dinamik yük sayısı bulunur:

{{formula study.layout.bearings 8}}

{{formula study.layout.bearings 9}}

Katalogdan seçtiğiniz rulmanın dinamik yük sayısı $C$ ile statik yük sayısı $C_{0}$ bu değerlerden küçük olmamalıdır.

Hız için de bir sınır vardır. Rulmanın hızı, delik çapı ile devrin çarpımıyla (DN) ölçülür:

{{formula study.layout.bearings 10}}

DN sınırı jet yağlamalı uçak rulmanları içindir. Aynı ölçüdeki bir katalog rulmanı çok daha düşük bir devirde sınırına gelebilir. {{tool design.result}} sayfası böyle rulmanları uyarı olarak yazar. Uyarı, sipariş edilecek havacılık rulmanını ve kafesini söyler; hazır bir karşılığı yoksa üreticiye sorulacak ölçüyü verir.

Katalogdan rulman aramak ve kirlilik, yağ kalınlığı gibi etkilerle ömrü yeniden bulmak için {{tool calc.bearing}} aracını kullanın.
