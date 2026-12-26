# {{tool calc.efficiency}}

## Ne işe yarar

Bu sayfa, dişli kutusuna giren gücün ne kadarının ısıya dönüştüğünü hesaplar. Isının nerede oluştuğunu da gösterir. Üç kaynağı ayrı ayrı toplar:

- **Kavrama:** Diş yanakları birbirinin üstünde kayar. Bu kayıp yükle artar.
- **Rulman:** Kaybın bir bölümü yükle artar. Diğer bölümü devirle ve yağın kalınlığıyla artar.
- **Hava sürtünmesi:** Hızlı dönen dişliler yağlı havayı karıştırır. Bu kayıp yalnız devre ve çapa bağlıdır.

Verim yüzde yüze yakındır ve iki iyi tasarım arasında az değişir. Tasarımda asıl önemli olan ısıdır. Kaybın hepsi yağa geçer ve yağı bir soğutucu soğutmalıdır. Buradaki ısıyı {{tool calc.lube}} sayfası girdi olarak alır.

## Ne zaman kullanılır

- Yağlama sistemini boyutlandırmadan önce kullan.
- İki düzeni ya da iki tasarımı verimleriyle karşılaştırmak için kullan. {{ui page_from_design}} düğmesi bütün kavramaları, rulmanları ve dönen dişlileri tablolara yazar.
- Seyirdeki küçük yükte verimin ne kadar düştüğünü görmek için kullan.

## Girdiler

{{inputs calc.efficiency}}

### Üç tablo

Tabloları elle dolduruyorsan her satıra bir parça yaz. Sütunların sırası sayfadaki gibidir.

- {{ui efficiency_in_eff_mesh}}: Bir planet kademesi iki satır ister. Biri güneşle, diğeri halkayla olan kavramadır. İkisinde de dişli 1 planettir ve devri taşıyıcıya göredir. Adet, planet sayısıdır. Tork, planetin o kavramada taşıdığı torktur.
- {{ui efficiency_in_eff_brg}}: Torkla değişen yük ile değişmeyen yük ayrı sütunlardadır. Planet rulmanında değişmeyen yük merkezkaç kuvvetidir. Yük payı onu azaltmaz.
- {{ui efficiency_in_eff_disc}}: Burada bütün devirler gövdeye göredir. Taşıyıcı da döner, onu da yaz. Halka durur, onu yazma.

Kullanmadığın örnek satırların adedini 0 yap.

### Yük payı

{{ui efficiency_in_fT_pct}} yalnız torku değiştirir, devri değiştirmez. Turboprop da böyle çalışır. Pervanenin devri sabit kalır, güç pal açısıyla değişir.

### Tasarımdan gelen değerler

Listede tek bir satır vardır. O satır tasarımın tamamını azami sürekli güçte getirir. Üç tablo bütün parçalarla dolar. Tasarım hesabı rulmanları ad olarak seçmez. Ana rulmanların ortalama çapını uygulama bu yüzden katalogdan tahmin eder. Rulmanı {{tool calc.bearing}} sayfasında seçtiysen tabloya onun değerini yaz. Yağ, yağın sıcaklığı ve pürüzlülük tasarımdan gelmez.

## Adım adım

1. Bir tasarımın varsa {{ui page_from_design}} düğmesine bas. Yoksa üç tabloyu doldur.
2. Giriş gücünü ve yağın sıcaklığını gir. Bu sıcaklık, giriş ve çıkış sıcaklıklarının ortalamasıdır.
3. {{ui page_compute}} düğmesine bas.
4. Birinci çizimde en büyük kaybı bul. İkinci çizim verimin yük payıyla nasıl değiştiğini gösterir.
5. Yağa geçen ısıyı {{tool calc.lube}} sayfasına yaz.
6. O sayfada bulduğun pompa gücünü {{ui efficiency_in_Pextra_W}} alanındaki değere ekle ve yeniden hesapla.

{{shot calc_efficiency_page}}

## Sonucu okumak

{{results calc.efficiency}}

### Sonuç doğru mu?

Tek bir kavrama, taşıdığı gücün çok küçük bir bölümünü kaybeder. Bir kayıp diğerlerinden çok büyükse önce tablodaki torku ve devri kontrol et. Bir satır giriş gücüyle uyuşmuyorsa uygulama da bir uyarı verir.

### Kısmi yük

Güç yarıya inince kayıp yarıya inmez. Hava sürtünmesi hiç değişmez. Rulman kaybının devirden gelen bölümü de kalır. Verim bu yüzden seyirde kalkıştakinden biraz düşüktür. Ama ısı da seyirde daha azdır. Soğutucunun büyüklüğünü kalkış ve tırmanış belirler.

### Kayıp nasıl azalır?

| Kaynak | Ne işe yarar? |
| --- | --- |
| Kavrama | Küçük modül ve çok diş kaymayı azaltır. Düzgün bir diş yanağı ve uygun bir yağ sürtünmeyi azaltır. |
| Rulman | Daha küçük çaplı bir rulman kaybı azaltır. Gereğinden kalın bir yağ kaybı artırır. |
| Hava sürtünmesi | Daha küçük çaplı ve daha dar bir dişli kaybı azaltır. Çap çok etkilidir, çünkü çevre hızı da çapla büyür. |

Sıcak yağ daha incedir. Rulmanın ve havanın kaybı azalır, ama yağ filmi de incelir. Yağın sıcaklığını verim için seçme. Rulmanın ömrüne ve yağın sıcaklık sınırına göre seç.

> Dikkat: Sürtünme bağıntısı çok daha yavaş dişlilerde ölçülmüştür. Bu yüzden uçak dişlilerinde deney aralığıyla ilgili bir not çıkar. Soğutucuyu seçerken sonuca biraz pay ekle.

### Formüller

{{panel calc.efficiency formulas}}

## Örnek

Örnek dişli kutusunun bütün kayıplarını toplayalım. Dişliler {{tool calc.gearpair}} ve {{tool calc.planetary}} bölümlerindendir. Rulmanlar {{tool calc.bearing}} bölümündendir. Dört noktalı rulmanın yükü tabloya eksenel kuvvetin bir buçuk katı olarak yazılır. Girdinin “?” düğmesi bunun kaynağını verir. Giriş milinin rulmanları için ortalama çap bir varsayımdır. Örnek kısa kalsın diye pervane milinin rulmanları yazılmamıştır.

{{given gearbox}}

Tablolardaki sayılar sayfadaki sütunların sırasındadır:

- Kavramalarda sıra şöyledir: iki diş sayısı, modül, helis açısı, genişlik, halka (1 evet, 0 hayır), dişli 1'in torku ve devri, adet.
- Rulmanlarda sıra şöyledir: ortalama çap, devir, torkla değişen yük, değişmeyen yük, iki kayıp katsayısı, adet.
- Dönen dişlilerde sıra şöyledir: çap, genişlik, devir, adet.

{{results calc.efficiency gearbox headline}}

{{drawing calc.efficiency gearbox 1}}

Giren güç {{value gearbox.in.P_kW}}, ısıya dönüşen güç {{value gearbox.row.P_loss}} olur. Isının kaynakları şunlardır:

- kavramalar {{value gearbox.row.P_mesh}},
- rulmanlar {{value gearbox.row.P_brg}},
- hava sürtünmesi {{value gearbox.row.P_wind}}.

En çok kaybeden parça güneş–planet kavramalarıdır. Hava sürtünmesinin çoğu ilk kademenin büyük çarkından gelir. Bu çarkın çapı büyüktür ve hızlı döner.

### Yarı yükte

Yük payını {{value half.in.fT_pct}} yapalım.

{{results calc.efficiency half headline}}

Kayıp {{value half.row.P_loss}} olur. Güç yarıya inmiştir, ama kayıp yarıdan az azalmıştır. Hava sürtünmesi aynı kalır.

### Pompalar eklenince

{{tool calc.lube}} bölümündeki örnek iki yağ pompasının gücünü verir. Yuvarlanmış değer {{value pumps.in.Pextra_W}} olur. Bu değeri {{ui efficiency_in_Pextra_W}} alanına yazalım.

{{results calc.efficiency pumps headline}}

Pompalar tek başına bütün hava sürtünmesinden daha çok güç harcar. Verimi yalnız dişlilerden hesaplayan bir rapor bu payı unutur.

## Sınırlar ve sık sorunlar

{{coverage calc.efficiency}}

{{panel calc.efficiency scope}}

### Sık sorulanlar

- **Verimi, kademelerin verimini çarparak bulabilir miyim?** Evet, aynı sonuca yaklaşırsın. Uygulama ise kayıpları toplar. Böylece ısının nereden geldiği de görünür.
- **Kavrama satırı güçle uyuşmuyor diye bir uyarı çıktı, ne yapmalıyım?** Torkun kavrama başına yazılıp yazılmadığına bak. Üç planette güneşin torku üçe bölünür.
- **Yağı değiştirdim, verim neden çok az değişti?** Bu beklenir. Yağ en çok rulmanın ömrünü ve soğukta çalıştırmayı etkiler.
