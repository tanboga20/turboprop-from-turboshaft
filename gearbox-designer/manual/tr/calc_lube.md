# {{tool calc.lube}}

## Ne işe yarar

Bu sayfa, dişli kutusunun ısısını dışarı taşıyan yağ sistemini boyutlandırır. Ne kadar yağ dolaşacağını, kaç meme gerektiğini ve memelerin çapını bulur. Boruların, pompaların, soğutucunun ve tankın büyüklüğünü de hesaplar.

Yağın iki görevi vardır. Birincisi yüzeylerin arasına girip onları ayırmaktır. Bunun için çok az yağ yeter. İkincisi ısıyı taşımaktır. Yağ debisini bu ikinci görev belirler. Hesap bu yüzden ısıyla başlar.

## Ne zaman kullanılır

- {{tool calc.efficiency}} sayfasında kayıpları bulduktan sonra kullan.
- Yağın giriş sıcaklığını ve ısınmasını seçerken kullan. Bu iki değer debiyi, memeleri, soğutucuyu ve rulman ömrünü birlikte belirler.
- Soğutucu üreticisine sormadan önce kullan. Sayfa sana gereken ısıl geçirgenliği verir.

## Girdiler

{{inputs calc.lube}}

### Isı kalemleri tablosu

Her satır, aynı işi yapan parçaların bir grubudur. Isı, gruptaki bütün parçaların toplamıdır. Adet, grupta kaç parça olduğudur. Tür, memelerin nasıl yerleşeceğini belirler:

| Tür | Nerede kullanılır? |
| --- | --- |
| 1 | Kavrama. Her kavramada giriş ve çıkış tarafında birer meme vardır. |
| 2 | Tek memeli kavrama. |
| 3 | Rulman ya da kaymalı yatak. |
| 4 | Kamalı mil. Debisi ısıdan hesaplanmaz, sen girersin. |
| 5 | Kendi memesi olmayan ısı. Savrulan yağla yağlanan bir parça buna örnektir. |

Bir dişlinin hava sürtünmesini, onu soğutan kavramanın satırına ekle. Halka kavramasının ısısını da güneş kavramasının satırına ekle. Halkanın kendi memesi yoktur. Onu güneş kavramalarından ve planet yataklarından savrulan yağ yağlar.

### Giriş sıcaklığı ve ısınma

Yağın daha çok ısınmasına izin verirsen daha az yağ gerekir. Pompa, borular ve memeler küçülür. Ama dişlerden çıkan yağ daha sıcak ve daha ince olur. Giriş sıcaklığını yükseltirsen soğutucu küçülür, çünkü yağ ile hava arasındaki fark büyür. Ama rulman ömrü kısalır.

### Tasarımdan gelen değerler

Tasarımdan yalnız ısı kalemleri tablosu gelir. Planetleri kaymalı yatakla dönen bir tasarımda yağın giriş sıcaklığı da gelir. Meme basıncını, boruları, pompaları, havayı ve tankı sen seçersin. Onlara dokunmazsan sonuç sayfanın varsayılan yağ sistemi içindir.

## Adım adım

1. {{ui page_from_design}} düğmesiyle tasarımın ısı kalemlerini al. Tasarımın yoksa tabloyu elle doldur.
2. Yağın giriş sıcaklığını ve ısınmasını gir.
3. {{ui page_compute}} düğmesine bas.
4. Birinci çizimde her kalemin aldığı debiyi gereken debiyle karşılaştır. Bir kalem çok fazla yağ alıyorsa memesi en küçük çaptadır.
5. İkinci çizimde üç borudaki hıza bak. Bir hız önerilen aralığın üstündeyse o borunun iç çapını artır.
6. Soğutucuyu en sıcak gün ve en az hava için kontrol et.
7. Pompaların gücünü {{tool calc.efficiency}} sayfasındaki {{ui efficiency_in_Pextra_W}} alanına ekle.

{{shot calc_lube_page}}

## Sonucu okumak

{{results calc.lube}}

### Memeler

Çok ince bir meme, filtreden geçen küçük bir parçacıkla tıkanabilir. Bu yüzden bir en küçük meme çapı vardır. Isısı az olan bir kalemde meme bu çapta kalır ve gerekenden çok yağ verir. Fazla yağ çoksa meme sayısını ya da basıncı azalt.

### Borular

En geniş boru emiş hattıdır. Orada yağ yavaş akmalıdır. Yoksa pompanın girişinde basınç düşer ve yağda kabarcıklar oluşur. Hız önerilen aralığın altındaysa zararı yoktur. Boru yalnız gereğinden ağırdır.

### Pompalar

Dişli kutusunun dibinde yağ havayla karışır. Geri dönüş pompası bu köpüğü de taşır. Bu yüzden besleme pompasından büyük seçilir. {{ui lube_in_kscav}} bu oranı verir.

### Soğutucu

Soğutucu kataloğunda arayacağın değer ısıl geçirgenliktir (W/K). Etkinlik 1'e yaklaştıkça gereken soğutucu hızla büyür. Etkinlik sınırı aşarsa önce havayı artır. Yetmezse yağı daha sıcak çalıştır.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui lube_check_v_suction}} | Emiş hattının iç çapını uyarıdaki değere büyüt. |
| {{ui lube_check_v_pressure}} | Basınç hattının iç çapını büyüt. Basınç kaybı da azalır. |
| {{ui lube_check_v_return}} | Dönüş hattını geniş seç, çünkü içindeki yağ köpüklüdür. |
| {{ui lube_check_cooler}} | Havayı artır ya da yağı daha sıcak çalıştır. |

### Formüller

{{panel calc.lube formulas}}

## Örnek

Örnek dişli kutusunun kayıplarını {{tool calc.efficiency}} bölümünde bulmuştuk. Şimdi onları ısı kalemlerine toplayalım:

- Birinci satır ilk kademenin kavraması ile iki dişlisinin hava sürtünmesidir.
- İkinci satır güneş ve halka kavramaları ile bu kademenin hava sürtünmesidir. Üç planet olduğu için adet üçtür.
- Sonraki satırlar rulmanlardır.

{{given gearbox}}

Her satırdaki sayılar sırayla tür, toplam ısı, adet ve bir parçanın en az debisidir.

{{results calc.lube gearbox headline}}

Gereken debi {{value gearbox.headline}} olur. Pompa biraz fazlasını, {{value gearbox.row.Q_pump}} yağı {{value gearbox.row.dp_pump}} basınçla basar. İki pompa birlikte {{value gearbox.row.P_pumps}} güç harcar. Bu güç de ısıya dönüşür. Soğutucunun atacağı ısı {{value gearbox.row.Q_cool}}, tankın hacmi {{value gearbox.row.V_tank}} olur.

{{drawing calc.lube gearbox 1}}

### İnce bir basınç hattı

Yer kazanmak için basınç hattını inceltelim. İç çapı {{value gearbox.in.dp_mm}} yerine {{value narrowline.in.dp_mm}} olsun.

{{results calc.lube narrowline warnings}}

Hız sınırı aşar. Pompanın basıncı da {{value gearbox.row.dp_pump}} yerine {{value narrowline.row.dp_pump}} olur. İnce boru hafiftir, ama pompa daha çok güç harcar.

### Sıcak günde yerde

Uçak yerdeyken soğutucudan az hava geçer. Hava debisi {{value gearbox.in.mair_kgs}} yerine {{value lessair.in.mair_kgs}} olsun.

{{results calc.lube lessair warnings}}

Bu havayla hiçbir soğutucu ısıyı atamaz. Hava bütün ısıyı alsaydı yağdan daha sıcak olurdu, bu ise mümkün değildir. Soğutucuyu büyütmek burada işe yaramaz. Ya hava artmalı ya da yağ daha sıcak çalışmalıdır. Uçak yerde uzun beklerse yağ bu yüzden ısınır.

## Sınırlar ve sık sorunlar

{{coverage calc.lube}}

{{panel calc.lube scope}}

### Sık sorulanlar

- **Memelerden geçen debi neden gerekenden çok?** Bazı memeler en küçük çapa büyütülmüştür.
- **Pompanın ısısını tabloya da yazmalı mıyım?** Hayır. Uygulama onu soğutucunun hesabına kendisi ekler. Tabloya yazarsan iki kez sayılır.
- **Gövdenin attığı ısı neden 0?** Gövdenin soğuma yüzeyi 0 girilmiştir. Bu güvenli taraftadır, çünkü soğutucu bütün ısıyı atacak gibi hesaplanır. Yüzeyi biliyorsan gir, soğutucu küçülür.
