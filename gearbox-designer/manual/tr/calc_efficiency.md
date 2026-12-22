# {{tool calc.efficiency}}

## Ne işe yarar

Dişli kutusuna giren gücün ne kadarının ısıya dönüştüğünü ve bu ısının nerede oluştuğunu hesaplar. Üç kaynağı ayrı ayrı
toplar:

- **kavrama:** diş yanakları birbirinin üstünde kayar; kayıp yükle artar,
- **rulman:** bir bölümü yükle, bir bölümü devirle ve yağla artar,
- **rüzgâr:** hızlı dönen dişliler yağlı havayı karıştırır; yalnız devre ve çapa bağlıdır.

Verim yüzde yüze yakın çıkar ve iki iyi tasarım arasında az değişir. Tasarımcının asıl aradığı ısıdır: kaybın hepsi yağa
geçer ve bir soğutucu ister. Bu aracın sonucu {{tool calc.lube}} aracının girdisidir.

## Ne zaman kullanılır

- Yağlama sistemini boyutlandırmadan önce.
- İki mimariyi ya da iki tasarımı verimleriyle karşılaştırmak için. {{ui page_from_design}} düğmesi bütün kavramaları,
  rulmanları ve dönen dişlileri tabloya yazar.
- Seyirdeki kısmi yükte verimin ne kadar düştüğünü görmek için.

## Girdiler

{{inputs calc.efficiency}}

### Üç tablo

Elle doldururken her satır bir parçadır ve sütun sırası sayfadaki gibidir.

- {{ui efficiency_in_eff_mesh}}: planet kademesi iki satır ister, güneşle ve halkayla. İkisinde de dişli 1 planettir,
  devri taşıyıcıya göredir, adet planet sayısıdır. Tork, planetin o kavramada taşıdığı torktur.
- {{ui efficiency_in_eff_brg}}: torkla değişen yükle torktan bağımsız yük ayrı sütundadır. Planet rulmanında ikincisi
  merkezkaç kuvvetidir; yük payı onu azaltmaz.
- {{ui efficiency_in_eff_disc}}: burada devir gövdeye göredir. Taşıyıcı da dönen bir parça olarak yazılır, duran halka
  yazılmaz.

Kullanmadığınız örnek satırların adedini 0 yapın.

### Yük payı

{{ui efficiency_in_fT_pct}} torku ölçekler, devri değiştirmez. Turboprop böyle çalışır: pervane devri sabit kalır, güç
kanat açısıyla değişir.

### Tasarımdan gelen değerler

Tek seçenek vardır: tasarımın tamamı, azami sürekli güçte. Üç tablo bütün parçalarla dolar. Tasarım rulmanları ad olarak
seçmediği için ana rulmanların ortalama çapı katalogdan tahmin edilir; rulmanı {{tool calc.bearing}} aracında seçtiyseniz
tabloya onun değerini yazın. Yağ, yağ sıcaklığı ve pürüzlülük tasarımdan gelmez.

## Adım adım

1. Bir tasarımınız varsa {{ui page_from_design}} düğmesine basın; yoksa üç tabloyu doldurun.
2. Giriş gücünü ve yağ sıcaklığını girin. Sıcaklık, yağın girişi ile çıkışının ortalamasıdır.
3. {{ui page_compute}} düğmesine basın.
4. Birinci çizimde en büyük kayıp kalemini bulun. İkinci çizim verimin yük payıyla değişimidir.
5. Yağa geçen ısıyı {{tool calc.lube}} aracına taşıyın.
6. O araçta bulduğunuz pompa gücünü {{ui efficiency_in_Pextra_W}} alanındaki değere ekleyin ve bir kez daha hesaplayın.

{{shot calc_efficiency_page}}

## Sonucu okumak

{{results calc.efficiency}}

### Ne kadar iyi

Tek bir kavramanın kaybı, taşıdığı gücün çok küçük bir bölümüdür. Bir kalem ötekilerden çok büyükse önce tablodaki torku
ve devri denetleyin; giriş gücüyle uyuşmayan bir satırı araç da uyarıyla bildirir.

### Kısmi yük

Güç yarıya inince kayıp yarıya inmez. Rüzgâr kaybı hiç değişmez, rulman kaybının devirden gelen bölümü kalır. Bu yüzden
verim seyirde kalkıştakinden biraz düşüktür, ama ısı azaldığı için soğutucuyu kalkış ve tırmanış belirler.

### Kaybı azaltmak

| Kaynak | Ne işe yarar |
| --- | --- |
| Kavrama | Daha küçük modül ve daha çok diş kaymayı azaltır; daha düzgün yanak ve uygun yağ sürtünmeyi azaltır |
| Rulman | Daha küçük çaplı rulman; gereğinden kalın yağdan kaçınmak |
| Rüzgâr | Daha küçük çap ve dar dişli; hız çapla birlikte büyüdüğü için etkisi yüksektir |

Yağı ısıtmak onu inceltir. Rulman ve rüzgâr kaybı azalır, ama yağ filmi de incelir. Yağ sıcaklığını verim için değil,
rulman ömrü ve yağın sınırı için seçin.

> Dikkat: Sayfadaki deney aralığı notu her uçak dişlisinde çıkar, çünkü sürtünme bağıntısı çok daha yavaş dişlilerde
> ölçülmüştür. Sonucu soğutucu seçerken bir payla kullanın.

### Formüller

{{panel calc.efficiency formulas}}

## Örnek

Örnek dişli kutusunun bütün kayıplarını toplayalım. Dişliler {{tool calc.gearpair}} ve {{tool calc.planetary}},
rulmanlar {{tool calc.bearing}} bölümündekilerdir. Dört noktalı rulmanın yükü tabloya
eksenel kuvvetin bir buçuk katı olarak yazılır; girdinin kaynağı bunu söyler. Giriş milinin rulmanları için bir ortalama
çap varsayılmış, pervane milinin rulmanları örneği kısa tutmak için bırakılmıştır.

{{given gearbox}}

Tablolardaki sayılar sayfadaki sütun sırasıyladır. Kavramada: iki diş sayısı, modül, helis açısı, genişlik, dişli 2 halka mı
(1 evet, 0 hayır), dişli 1'in torku ve devri, adet. Rulmanda: ortalama çap, devir, torkla değişen yük, sabit yük, iki kayıp
çarpanı, adet. Dönen dişlide: çap, genişlik, devir, adet.

{{results calc.efficiency gearbox headline}}

{{drawing calc.efficiency gearbox 1}}

{{value gearbox.in.P_kW}} gücün {{value gearbox.row.P_loss}} kadarı ısıya dönüşür:

- kavramalar {{value gearbox.row.P_mesh}},
- rulmanlar {{value gearbox.row.P_brg}},
- rüzgâr {{value gearbox.row.P_wind}}.

En büyük tek kalem güneş–planet kavramalarıdır. Rüzgâr kaybının çoğu ise ilk kademenin büyük çarkından gelir: hem geniş
çaplıdır hem hızlı döner.

### Yarı yükte

Yük payını {{value half.in.fT_pct}} yapalım.

{{results calc.efficiency half headline}}

Kayıp {{value half.row.P_loss}} olur; güç yarıya inmiş, kayıp ise yarıdan az azalmıştır. Rüzgâr kaybı aynı kalır.

### Pompalar eklenince

{{tool calc.lube}} bölümündeki örnek, iki yağ pompasının gücünü verir. Yuvarlanmış değeri,
{{value pumps.in.Pextra_W}}, {{ui efficiency_in_Pextra_W}} alanına yazalım.

{{results calc.efficiency pumps headline}}

Pompalar tek başına bütün rüzgâr kaybından çok güç harcar. Verimi yalnız dişlilerden hesaplayan bir rapor bu payı unutur.

## Sınırlar ve sık sorunlar

{{coverage calc.efficiency}}

{{panel calc.efficiency scope}}

### Sık sorulanlar

- **Verimi kademelerin verimini çarparak bulsam?** Aynı sonuca yaklaşırsınız. Araç kayıpları toplar; böylece ısının
  nereden geldiği görünür.
- **Kavrama satırı güçle uyuşmuyor uyarısı çıktı.** Tork, kavrama başına mı yazılmış, bakın. Üç planette güneşin torku
  üçe bölünür.
- **Yağı değiştirince verim çok az değişti.** Beklenen budur. Yağın asıl etkisi rulman ömründe ve soğukta çalıştırmadadır.
