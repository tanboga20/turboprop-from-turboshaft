# Rulmanlar ve kaymalı yatak

Dişli kutusunda iki tür yatak vardır. **Ana rulmanlar** milleri gövdede taşır. **Planet yatakları** her planeti taşıyıcının pimi üstünde döndürür. Tasarımın en zor yeri çoğu zaman planet yatağıdır, çünkü planetin içinde az yer vardır.

## Rulman ömrü nedir?

Bir rulmanın bilyaları ya da makaraları her turda bileziklere bastırır. Çok sayıda turdan sonra yüzey yorulur ve küçük parçalar kopar. Aynı yükte çalışan aynı rulmanlar aynı anda bozulmaz. Ömür bu yüzden istatistikle verilir. **L10 ömrü**, rulmanların yüzde 90'ının hasarsız ulaştığı çalışma süresidir (ISO 281:2007).

Yük arttıkça ömür hızla kısalır. Makaralı rulmanda ömür, yükün 10/3'üncü kuvvetiyle azalır:

{{formula study.layout.bearings 2}}

$C$ rulmanın dinamik yük sayısı, $P_{100}$ tam torktaki yüktür. Yük iki katına çıkarsa ömür yaklaşık onda bire iner.

Bir uçak hep tam güçte uçmaz. Uygulama bu yüzden ömrü bir görev profiliyle hesaplar. Her uçuş bölümünün bir süre payı ve bir tork payı vardır. Her bölüm rulmanı biraz yorar ve bu yorulmalar toplanır:

{{formula study.layout.bearings 3}}

{{formula study.layout.bearings 4}}

Rulmanın ulaşması gereken ömrü sen girersin: {{param L10_req_h}}.

## Makaralı planet rulmanı

{{param planet_bearing}} girdisinde {{ui choice_planet_bearing_roller}} seçiliyse planet makaraların üstünde döner. Planetin deliği dış bilezik, taşıyıcının pimi iç bilezik olur. Uygulama planetin içine sığan makaraların çapını, boyunu ve sayısını bulur. Yük sayıları bu ölçülerden hesaplanır (ISO 281:2007 ve ISO 76:2006):

{{formula study.layout.bearings 5}}

{{formula study.layout.bearings 6}}

Pime iki yük gelir. Birincisi güneşin ve halkanın diş kuvvetleridir, ikisi aynı yöndedir ve toplanır. İkincisi merkezkaç kuvvetidir. Planet taşıyıcıyla birlikte döner ve dışa doğru savrulur. Bu iki yük birbirine diktir:

{{formula study.layout.bearings 1}}

Uygulama üç koşula bakar. Birincisi görev profilindeki ömürdür. İkincisi eğiklik, boşluk ve yağ da hesaba katılınca kalan ömürdür. Üçüncüsü kısa süreli yükteki statik emniyet katsayısıdır. Bu katsayı, büyük bir yükün bileziklerde kalıcı iz bırakıp bırakmayacağını gösterir:

{{formula study.layout.bearings 7}}

T700 örneğinde planet rulmanının ömrü şöyledir:

| Ömür | Değer |
| --- | --: |
| Görev profiliyle | {{value study.layout.bearings.L_10,mis}} |
| Uçak hep tam torkta uçsaydı | {{value study.layout.bearings.L_10,100}} |
| İstenen ömür | {{value study.layout.bearings.L_10,req}} |

Bu rulman, uçak çoğu zaman tam torkun altında uçtuğu için yeter. Senin görevinin payları farklıysa sonuç da değişir.

### Eğiklik, boşluk ve yağ

Bu ömür, yükün makaranın boyuna eşit yayıldığını varsayar. Gerçekte taşıyıcı tork altında burulur ve pim biraz eğilir. O zaman makaranın bir ucu daha çok yüklenir. Boşluk varsa yükü daha az makara taşır. Sıcak yağ incelir, içindeki kir de bileziklerde iz bırakır.

Uygulama bu etkileri ISO 16281:2025 ile hesaplar. Yükü her makaraya ve makaranın 40 dilimine tek tek dağıtır, sonra dilimlerin ömürlerini birleştirir. T700 çalışmasında geriye {{value study.layout.bearings.L_nm}} kalır. İstenen ömre bu ömrün de ulaşması gerekir.

Gövdeden gelen eğiklik bir varsayımdır: {{param case_tilt_mrad}} girdisi. Bu rulman en çok {{value study.layout.bearings.ψ_h,max}} kaldırır. Gövde tasarlanınca gerçek eğikliği hesapla ve bu sınırla karşılaştır.

## Kaymalı planet yatağı

{{param planet_bearing}} girdisinde {{ui choice_planet_bearing_plain}} seçiliyse makara yoktur. Planet, piminin üstünde ince bir yağ filmiyle taşınır. Metal metale değmediği sürece aşınma olmaz. Bu yüzden bu yatak için bir ömür hesaplanmaz. Uygulama onun yerine filmin gerçekten oluşup oluşmadığını kontrol eder (ISO 7902-1:2026).

Önce ortalama basınç bulunur. Bu, yükün yatağın çapı ile genişliğinin çarpımına bölümüdür:

{{formula pt6a.layout.bearings 2}}

Yük filmi inceltir. Devir ve yağın viskozitesi filmi kalınlaştırır. Sommerfeld sayısı bu üç etkiyi birleştirir. Pimin yatak içinde merkezden ne kadar kaydığı ($\varepsilon$), Reynolds denkleminin önceden çözülmüş bir tablosundan okunur. En ince film ondan hesaplanır:

{{formula pt6a.layout.bearings 3}}

{{formula pt6a.layout.bearings 4}}

Filmdeki sürtünme yağı ısıtır. Isınan yağ incelir ve film zayıflar. Uygulama bu yüzden yağın çıkış sıcaklığını sonuç değişmeyene kadar yeniden hesaplar:

{{formula pt6a.layout.bearings 5}}

{{formula pt6a.layout.bearings 6}}

Uygulama şu koşullara bakar:

| Koşul | Neyi kontrol eder? | Sağlanmazsa ne olur? |
| --- | --- | --- |
| Film kalınlığı $h_{min}$ | Film, yüzeylerin pürüzünden kalın mı (sınır: ISO 7902-3:1998, Tablo 1)? | Metal metale değer ve yatak aşınır. |
| Ortalama basınç $p_{m}$ | Yatak alaşımı yükü taşıyor mu? Sınır {{param p_plain_MPa}} girdisidir. | Alaşım ezilir ya da yorulur. |
| Yağın çıkış sıcaklığı $T_{ex}$ | Yağ fazla ısınıyor mu? Sınır {{param T_oil_out_C}} girdisidir (varsayılan değer: ISO 7902-3:2026, Tablo 4). | Yağ bozulur ve film incelir. |
| Reynolds sayısı $Re$ | Yağ düzgün katmanlar halinde mi akıyor (laminer akış)? | Bu formüller geçerli olmaz. |

Uygulama filmi ve basıncı kısa süreli tork için de kontrol eder.

> Dikkat: Motor çalışmaya başlarken ve dururken film yoktur. Yatak o anlarda aşınır. Uygulama bu aşınmayı hesaplamaz.

## Hangisini seçmeli?

Önce makaralı yatağı dene. Az yağ ister ve kalkışta sorun çıkarmaz. Varsayılan seçim de odur. Ama devir ve merkezkaç kuvveti arttıkça ömrü hızla kısalır. En zor durum M2'nin birinci kademesidir, çünkü o kademe motorun devrinde çalışır. PT6A'nın güç ve devirleriyle hiçbir makaralı planet rulmanı istenen ömre ulaşmaz.

Böyle bir durumda kaymalı yatağı seç ve yeniden hesapla. PT6A'nın planetleri de kaymalı yatakta döner (SAE 710433, PDF s. 2–3). Tek bir kaymalı yatağı kendi yağın ve boşluğunla hesaplamak için {{tool calc.plainbearing}} sayfasını kullan.

## Ana rulmanlar

Bir milde üç rulman vardır. İki silindirik makaralı rulman radyal yükü taşır. Dört noktalı bir bilyalı rulman eksenel kuvveti taşır. Bu rulmanın yuvasında radyal yönde boşluk vardır, bu yüzden radyal yük almaz. M2 ve M4 düzenlerinde güneşi döndüren milin rulmanı yoktur. Bu mil yüzer ve planetlerin arasında kendi yerini bulur.

Tasarım hesabı bir rulman seçmez, rulmanın ne kadar yük taşıması gerektiğini bulur. Önce görev profilindeki değişen yükü tek bir eşdeğer yüke çevirir. Eşdeğer yük, değişen yükle aynı ömrü verir. Sonra istenen ömür için gereken dinamik yük sayısını hesaplar:

{{formula study.layout.bearings 8}}

{{formula study.layout.bearings 9}}

Seçeceğin rulmanın dinamik yük sayısı $C$ ve statik yük sayısı $C_{0}$ bu değerlerden küçük olmamalıdır.

Devrin de bir sınırı vardır. Ölçüsü DN değeridir, yani delik çapı ile devrin çarpımıdır:

{{formula study.layout.bearings 10}}

Tasarımın DN sınırı, yağı bir memeden püskürtülen uçak rulmanları içindir. Aynı ölçüdeki standart bir rulman çok daha düşük bir devirde sınırına gelebilir. {{tool design.result}} sayfası böyle bir rulman için uyarı verir. Uyarı, sipariş edeceğin havacılık rulmanını ve kafesini yazar. Hazır bir karşılığı yoksa üreticiye hangi ölçüyü soracağını yazar.

Katalogdan rulman seçmek için {{tool calc.bearing}} sayfasını kullan. O sayfa yağ filminin kalınlığını ve yağın kirliliğini de ömre katar.
