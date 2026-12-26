# Hesabın akışı

{{ui ui_compute}} düğmesine basınca uygulama girdilerden başlar ve tek bir dişli kutusu tasarımına varır. Bu bölüm bütün yolu gösterir. Sonraki bölümler adımları tek tek anlatır.

## Ön tasarım nedir?

Bir dişli kutusu birkaç aşamada tasarlanır. Ön tasarım ilk aşamadır ve üç soruyu yanıtlar:

- Hangi dişli düzeni uygundur?
- Dişliler, miller ve rulmanlar yaklaşık ne büyüklükte olur?
- Dişli kutusu yaklaşık kaç kilogram gelir?

Bu aşamada binlerce seçenek karşılaştırılır. Hesaplar bu yüzden hızlı ve sade olmalıdır. Henüz bilinmeyen bazı değerler için varsayım yapılır. Uygulama her varsayımı kaynağıyla yazar.

Ön tasarım imalata hazır bir dişli kutusu vermez. Ondan sonra ayrıntılı tasarım, sonlu eleman analizi, deneyler ve sertifikasyon gelir. Uygulamanın neyi hesaplamadığını {{ref method_limits}} bölümünde bulursun.

## Adımlar

Her hesap aynı sırayla ilerler. {{tool design.trace}} sayfası her adımın formülünü, girdilerini ve sonucunu gösterir.

1. **Girdilerin kontrolü.** Bir girdi eksikse ya da başka bir girdiyle çelişiyorsa hesap başlamaz. Uygulama hangi girdiyi ne yönde değiştirmen gerektiğini yazar: {{ref app_messages}}.
2. **Tork, oran ve pervane ucu.** Motorun gücü ve devri, dişli kutusunun taşıyacağı torku verir. Motorun ve pervanenin devri de hedef oranı verir. Uygulama pervane ucunun hızını sınırıyla karşılaştırır.
3. **Düzenlerin seçimi.** Uygulama beş dişli düzeni bilir. Ekseni, dönüş yönü ya da oranı uymayanları ayırır: {{ref method_screening}}.
4. **Diş sayıları.** Kalan her düzen için kurallara uyan bütün diş sayılarını arar: {{ref method_teeth}}.
5. **Dişliler.** Her diş sayısı seçeneği için dayanım koşullarını sağlayan en küçük modülü bulur: {{ref method_gears}}.
6. **Miller ve rulmanlar.** Dişli kuvvetlerinden mil çaplarını, kritik devirleri ve rulman yüklerini bulur: {{ref method_shafts}}, {{ref method_bearings}}.
7. **Kütle.** Parçaların kütlelerini toplar: {{ref method_mass}}.
8. **Seçim.** Bütün koşulları sağlayan tasarımlardan birini seçer. Birden çok düzende tasarım bulursa onları da sıralar: {{ref method_selection}}.

Uygulama 4. adımdan 8. adıma kadar her düzeni ayrı ayrı hesaplar.

Seçenekler her adımda azalır. T700 örneğinde arama {{value study.teeth.rules.n_space}} diş sayısı seçeneğiyle başlar. Bunların {{value study.teeth.rules.n_gap}} tanesi diş sayısı kurallarına uyar. Uygulama bunların yalnız en hafif olabilecek olanlarını hesaplar, çünkü ötekilerin daha ağır olacağı önceden bellidir. Bütün dayanım koşullarını sağlayan {{value study.designs}} tasarım bulur ve en hafifini seçer. Seçilen tasarımın kütlesi {{value study.mass}} olur.

## Tasarım torku

Dişli kutusunu güçten çok tork zorlar. Devir düşükse aynı güç daha büyük bir tork demektir:

{{formula study.derived.torque 1}}

{{formula study.derived.torque 3}}

{{formula study.derived.torque 4}}

Burada $\omega_{out}$ motor çıkış milinin açısal hızı, $T_{TO}$ kalkış torkudur. Motorun sertifikasında bir tork sınırı ($T_{lim}$) olabilir. Bu sınırı girdiysen ve kalkış torkundan büyükse uygulama tasarım torku olarak onu alır. Dişli kutusu böylece sertifikanın izin verdiği torku da taşır.

Pervane mili daha yavaş döner, bu yüzden torku daha büyüktür. T700 örneğinde motor milinde {{value study.derived.torque.T_design}} vardır. Pervane milinde {{value study.derived.torque.T_prop,design}} olur. Bu hesap kayıpları düşmez, yani pervane milinin torku biraz büyük çıkar. Gerçek kayıpları {{tool calc.efficiency}} sayfası hesaplar.

Motor kısa bir süre anma torkunun üstüne çıkabilir. Buna kısa süreli tork denir:

{{formula study.derived.torque 7}}

$K_{tr}$ bir girdidir: {{param K_transient}}. Kısa süreli tork yalnız statik kontrollerde kullanılır. Yorulma ve ömür hesapları tasarım torkuyla yapılır.

## Hedef oran

Oran, motor çıkış devrinin pervane devrine bölümüdür:

{{formula study.derived.ratio 1}}

Diş sayıları tam sayıdır, bu yüzden hedef oran çoğu zaman tam tutmaz. Uygulama hedeften farkı en çok {{value study.derived.ratio.i_tol}} olan oranları kabul eder:

{{formula study.derived.ratio 2}}

{{formula study.derived.ratio 3}}

T700 örneğinde hedef oran {{value study.derived.ratio.i_target}} olur. Uygulama {{value study.derived.ratio.i_low}} ile {{value study.derived.ratio.i_high}} arasındaki oranları arar.

## Pervane ucunun hızı

Pervane ucu hem döner hem uçakla birlikte ilerler. İki hız birlikte ses hızına yaklaşırsa pervanenin verimi düşer ve gürültüsü artar. Uç hızının ses hızına oranına uç Mach sayısı denir:

{{formula study.derived.tip 1}}

Bu koşul pervane devrine bir üst sınır koyar. Oran da bu yüzden belli bir değerin altına inemez:

{{formula study.derived.tip 4}}

{{formula study.derived.tip 5}}

Uçak yerdeyken yalnız dönme hızı vardır. Pervane ucu o durumda da ses hızının altında kalmalıdır:

{{formula study.derived.tip 2}}

Uygulama pervaneyle ilgili yalnız bunları hesaplar. Pervanenin itkisini ve verimini hesaplamaz. İtkiyi sen girersin.

## Flat rating

Motorun kalkış gücü bilerek kısılabilir. Buna flat rating denir. Motor bu düşük gücü sıcak günlerde de verebilir. Dişli kutusu da daha küçük bir torka göre boyutlandırılır:

$P_{rated} = P_{TO}\,(1 - r_{flat}/100)$

Burada $r_{flat}$ gücü kısma oranıdır. Hesap iki soruyu yanıtlar. En sıcak günde de aynı gücü verebilmek için güç en az ne kadar kısılmalıdır? Uçağın istediği gücün altına inmeden en çok ne kadar kısılabilir? Seçtiğin oran bu iki değerin arasında olmalıdır.

Sıcak günde gücün nasıl düştüğü bir varsayımdır. Güç, köşe sıcaklığı denen bir sıcaklığa kadar sabit kalır. Daha sıcak havada sıcaklıkla doğru orantılı düşer. Düşüşün eğimi PT6A-66 ve -67 ailesinin on bir modelinden bulunmuştur. Bunun için kalkış güçleri ve köşe sıcaklıkları kullanılmıştır (EASA TCDS IM.E.008, PDF s. 8, 10, 15). Yüksek bir pistte güç, hava basıncıyla aynı oranda azalır (W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF s. 32–34).

> Dikkat: Bu eğim tek bir motor ailesinden gelir. Motorunun sıcak gün verisi varsa sonucu onunla karşılaştır.
