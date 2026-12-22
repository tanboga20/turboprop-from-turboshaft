# Hesabın akışı

{{ui ui_compute}} düğmesine basınca uygulama, girdilerden başlayıp tek bir dişli kutusu tasarımında biten bir hesap zinciri çalıştırır. Bu bölüm zincirin bütününü gösterir. Sonraki bölümler halkaları tek tek anlatır.

## Ön tasarım nedir

Bir dişli kutusu birkaç aşamada tasarlanır. Ön tasarım ilk aşamadır ve üç soruya yanıt arar:

- Hangi mimari uygundur?
- Dişliler, miller ve rulmanlar yaklaşık ne büyüklükte olur?
- Kutu yaklaşık kaç kilogram gelir?

Bu aşamada binlerce seçenek karşılaştırılır. Bunun için hesapların hızlı ve sade olması gerekir; henüz bilinmeyen bazı değerler de kabul edilir. Uygulama her kabulü kaynağıyla yazar.

Ön tasarımın sonucu imalata hazır bir kutu değildir. Ayrıntılı tasarım, sonlu eleman hesapları, yağlama ve ısı hesapları, deneyler ve sertifikasyon ondan sonra gelir. Neyin hesaplanmadığı tek yerde toplanmıştır: {{ref method_limits}}.

## Adımlar

Her hesap aynı sırayı izler. Adımların hepsi formülü, girdileri ve sonucuyla {{tool design.trace}} aracında görünür.

1. **Girdilerin denetimi.** Bir girdi eksikse ya da başka bir girdiyle çelişiyorsa hesap başlamaz. Uygulama hangi girdinin ne yönde değişmesi gerektiğini yazar: {{ref app_messages}}.
2. **Tork, oran ve pervane ucu.** Motorun gücünden ve devrinden dişli kutusunun taşıyacağı tork, iki devirden hedef oran bulunur. Pervane ucunun hızı sınırıyla karşılaştırılır.
3. **Mimari elemesi.** Beş mimariden ekseni, dönüş yönü ve oranı uymayanlar elenir: {{ref method_screening}}.
4. **Diş sayısı araması.** Kalan her mimari için kurallara uyan bütün diş sayısı takımları bulunur: {{ref method_teeth}}.
5. **Dişliler.** Her takıma, dayanım koşullarını sağlayan en küçük modül aranır: {{ref method_gears}}.
6. **Miller ve rulmanlar.** Dişli kuvvetlerinden mil çapları, kritik hızlar ve rulman yükleri bulunur: {{ref method_shafts}}, {{ref method_bearings}}.
7. **Kütle.** Parçaların kütleleri toplanır: {{ref method_mass}}.
8. **Seçim.** Bütün koşulları sağlayan tasarımların arasından biri seçilir. Birden çok mimari tasarım verdiyse onlar da sıralanır: {{ref method_selection}}.

4–8. adımlar her mimari için ayrı ayrı yapılır.

Zincir bir huniye benzer. T700 çalışmasında arama {{value study.teeth.rules.n_space}} diş sayısı takımıyla başlar. Diş sayısı kurallarından {{value study.teeth.rules.n_gap}} takım geçer, bunların {{value study.designs}} tanesi bütün dayanım koşullarını sağlayan bir tasarım verir. Seçilen tasarım tektir ve kütlesi {{value study.mass}} olur.

## Tasarım torku

Dişli kutusunu zorlayan büyüklük güçten çok torktur. Aynı güç, düşük devirde daha büyük bir tork demektir:

{{formula study.derived.torque 1}}

{{formula study.derived.torque 3}}

{{formula study.derived.torque 4}}

Burada $\omega_{out}$ motor çıkış milinin açısal hızı, $T_{TO}$ kalkış torkudur. Motorun sertifikalı bir tork sınırı ($T_{lim}$) girilmişse ve kalkış torkundan büyükse, kutu o sınıra göre boyutlandırılır. Böylece kutu, motorun sertifikasının izin verdiği torku da taşır.

Pervane mili daha yavaş döndüğü için torku daha büyüktür. T700 çalışmasında motor milindeki {{value study.derived.torque.T_design}}, pervane milinde {{value study.derived.torque.T_prop,design}} olur. Hesap bu geçişte kaybı yok sayar, yani pervane milinin torkunu biraz büyük alır. Gerçek kayıplar {{tool calc.efficiency}} aracında hesaplanır.

Motor kısa bir süre anma torkunun üstüne de çıkabilir. Bu kısa süreli tork şöyle bulunur:

{{formula study.derived.torque 7}}

$K_{tr}$ bir girdidir ({{param K_transient}}). Kısa süreli tork yalnız statik kontrollere girer; yorulma ve ömür hesapları tasarım torkuyla yapılır.

## Hedef oran

Oran, motor çıkış devrinin pervane devrine bölümüdür:

{{formula study.derived.ratio 1}}

Diş sayıları tam sayıdır, bu yüzden hedef oran çoğu zaman tam tutmaz. Uygulama, hedeften bağıl farkı en çok {{value study.derived.ratio.i_tol}} olan takımları kabul eder:

{{formula study.derived.ratio 2}}

{{formula study.derived.ratio 3}}

T700 çalışmasında hedef oran {{value study.derived.ratio.i_target}} olur; aranan oranlar {{value study.derived.ratio.i_low}} ile {{value study.derived.ratio.i_high}} arasındadır.

## Pervane ucunun hızı

Pervane ucu hem döner hem uçakla ilerler. İki hızın bileşkesi ses hızına yaklaşınca pervanenin verimi düşer ve gürültüsü artar. Uç hızının ses hızına oranına uç Mach sayısı denir:

{{formula study.derived.tip 1}}

Bu koşul pervane devrine bir üst sınır, oran için de bir alt sınır koyar:

{{formula study.derived.tip 4}}

{{formula study.derived.tip 5}}

Uçak yerdeyken yalnız dönme hızı kalır. Bu durumda uç her zaman ses hızının altında kalmalıdır:

{{formula study.derived.tip 2}}

Pervane hesabı bu kadardır. Pervanenin itkisi ve verimi hesaplanmaz; itki bir girdidir.

## Flat rating

Bir motorun kalkış gücü, verebileceğinden düşük bir değerde sabitlenebilir. Buna flat rating denir. Motor sabitlenen gücü daha sıcak günlerde de koruyabilir, dişli kutusu da daha küçük bir torkla boyutlandırılır:

$P_{rated} = P_{TO}\,(1 - r_{flat}/100)$

Hesap iki soruya yanıt verir. En sıcak günde gücü korumak için en az ne kadar indirim gerekir? Uçağın istediği gücün altına düşmeden en çok ne kadar indirim yapılabilir? Seçilen indirim bu ikisinin arasında olmalıdır.

Sıcak günde gücün nasıl düştüğü bir varsayımla bulunur. Belirli bir sıcaklığa (köşe) kadar güç sabittir, köşenin üstünde sıcaklıkla doğrusal düşer. Düşüşün eğimi PT6A-66 ve -67 serisinin on bir modelinin kalkış gücü ve köşe sıcaklığından çıkarılmıştır (EASA TCDS IM.E.008, PDF s. 8, 10, 15). Deniz seviyesinin üstündeki bir pistte güç, hava basıncıyla aynı oranda azalır (W. Johnson, NDARC Theoretical Basis and Architecture, NASA, PDF s. 32–34).

> Dikkat: Eğim tek bir motor ailesinden gelir. Kendi motorunuzun sıcak gün verisi varsa sonucu onunla karşılaştırın.
