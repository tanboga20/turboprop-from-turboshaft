# {{tool calc.lube}}

## Ne işe yarar

Dişli kutusunda oluşan ısıyı dışarı taşıyacak yağ sistemini boyutlandırır: ne kadar yağ dolaşacak, hangi çapta kaç meme
gerekecek, borular, pompalar, soğutucu ve tank ne büyüklükte olacak.

Yağın iki görevi vardır. Yüzeylerin arasına girip onları ayırır; bunun için çok az yağ yeter. Isıyı taşır; debiyi asıl bu
belirler. Bu yüzden hesap ısıdan başlar.

## Ne zaman kullanılır

- {{tool calc.efficiency}} aracında kayıplar bulunduktan sonra.
- Yağın giriş sıcaklığını ve ısınmasını seçerken: bu iki sayı debiyi, memeleri, soğutucuyu ve rulman ömrünü birlikte
  belirler.
- Soğutucu üreticisine sormadan önce gereken ısıl geçirgenliği bulmak için.

## Girdiler

{{inputs calc.lube}}

### Isı kalemleri tablosu

Her satır, aynı işi yapan parçaların bir grubudur. Isı, gruptaki bütün parçaların toplamıdır; adet, kaç parça olduğudur.
Tür sayısı memelerin nasıl yerleşeceğini belirler:

| Tür | Kullanıldığı yer |
| --- | --- |
| 1 | Kavrama; her birine giriş ve çıkış tarafında iki meme |
| 2 | Tek memeli kavrama |
| 3 | Rulman ya da kaymalı yatak |
| 4 | Frezeli mil; debisi ısıdan değil, girilen değerden gelir |
| 5 | Kendi memesi olmayan ısı, örneğin savrulan yağla yağlanan bir parça |

Dişlinin rüzgâr kaybını, onu soğutan kavramanın satırına ekleyin. Halka kavramasının ısısını güneş kavramasının satırına
ekleyin: halka, oradan ve planet yataklarından savrulan yağla yağlanır.

### Giriş sıcaklığı ve ısınma

Isınma arttıkça debi hemen hemen ters orantıyla azalır; pompa, borular ve memeler küçülür. Bedeli, dişlerden çıkan yağın daha sıcak ve
ince olmasıdır. Giriş sıcaklığı yükselince soğutucu küçülür, çünkü yağ ile hava arasındaki fark büyür; rulman ömrü ise
kısalır.

### Tasarımdan gelen değerler

Tasarımdan yalnız ısı kalemleri tablosu gelir. Kaymalı planet yataklı bir tasarımda yağın giriş sıcaklığı da gelir. Memelerin
basıncı, borular, pompalar, hava ve tank sizin seçiminizdir: onlara dokunmazsanız sonuç, varsayılan bir yağ sistemi içindir.

## Adım adım

1. {{ui page_from_design}} düğmesiyle tasarımın ısı kalemlerini alın ya da tabloyu elle doldurun.
2. Yağın giriş sıcaklığını ve ısınmasını girin.
3. {{ui page_compute}} düğmesine basın.
4. Birinci çizimde her kalemin aldığı debiyi gereken debiyle karşılaştırın. Çok fazla yağ alan bir kalemde meme en küçük
   çapa dayanmıştır.
5. İkinci çizimde üç hattın hızına bakın ve boru çaplarını önerilen aralığa getirin.
6. En sıcak gün ve en az hava için soğutucuyu denetleyin.
7. Pompaların gücünü {{tool calc.efficiency}} aracındaki {{ui efficiency_in_Pextra_W}} alanına ekleyin.

{{shot calc_lube_page}}

## Sonucu okumak

{{results calc.lube}}

### Memeler

En küçük meme çapı bir üretim ve kirlilik sınırıdır: daha ince bir delik, süzgeçten geçen bir parçacıkla tıkanabilir. Küçük
ısılı kalemlerde meme bu çapta kalır ve gerekenden çok yağ akıtır. Fazlalık çoksa meme sayısını ya da basıncı azaltmak
mantıklıdır.

### Hatlar

Emiş hattı en geniş olandır. Orada hızı düşük tutmak gerekir, yoksa pompa girişinde basınç düşer ve yağ köpürür. Aralığın
altındaki bir hız zararsızdır; boru yalnız gereğinden ağırdır.

### Pompalar

Kutunun dibinde yağ havayla karışır. Geri dönüş pompası bu köpüğü de taşıdığı için besleme pompasından büyük seçilir;
{{ui lube_in_kscav}} bu oranı verir.

### Soğutucu

Isı iletkenliği (W/K), soğutucu kataloğunda arayacağınız sayıdır. Etkinlik 1'e yaklaştıkça gereken yüzey hızla büyür. Sınır
aşılırsa ilk çare daha çok havadır; ikincisi daha yüksek yağ sıcaklığıdır.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui lube_check_v_suction}} | Emiş borusunu uyarıdaki çapa büyütün |
| {{ui lube_check_v_pressure}} | Basınç borusunu büyütün; basınç kaybı da azalır |
| {{ui lube_check_v_return}} | Dönüş borusunu bol seçin, içindeki yağ köpüklüdür |
| {{ui lube_check_cooler}} | Havayı artırın ya da yağı daha sıcak çalıştırın |

### Formüller

{{panel calc.lube formulas}}

## Örnek

Örnek dişli kutusunun kayıpları {{tool calc.efficiency}} bölümünde bulundu. Onları ısı kalemlerine toplayalım. Birinci satır
ilk kademenin kavraması ile iki dişlisinin rüzgâr kaybıdır. İkinci satır güneş ve halka kavramaları ile kademenin rüzgâr
kaybıdır; üç planet için üç adettir. Sonraki satırlar rulmanlardır.

{{given gearbox}}

Her satırdaki sayılar sırayla tür, toplam ısı, adet ve birinin en az debisidir.

{{results calc.lube gearbox headline}}

Gereken debi {{value gearbox.headline}} kadardır. Pompa, payıyla birlikte {{value gearbox.row.Q_pump}} basar ve
{{value gearbox.row.dp_pump}} basınç üretir. İki pompa {{value gearbox.row.P_pumps}} güç harcar; bu güç de ısıya
dönüşür ve soğutucunun atacağı ısı {{value gearbox.row.Q_cool}} olur. Tankın hacmi {{value gearbox.row.V_tank}}.

{{drawing calc.lube gearbox 1}}

### İnce bir basınç hattı

Yerden kazanmak için basınç borusunun iç çapını {{value gearbox.in.dp_mm}} yerine {{value narrowline.in.dp_mm}} yapalım.

{{results calc.lube narrowline warnings}}

Hız sınırı aşar. Pompanın basıncı da {{value gearbox.row.dp_pump}} yerine {{value narrowline.row.dp_pump}} olur. İnce boru
hafiftir, ama farkı pompa öder.

### Sıcak günde yerde

Yerde soğutucudan az hava geçer. Hava debisini {{value gearbox.in.mair_kgs}} yerine {{value lessair.in.mair_kgs}} yapalım.

{{results calc.lube lessair warnings}}

Bu havayla hiçbir soğutucu ısıyı atamaz: hava, ısının tamamını alsa bile yağdan sıcak çıkardı. Soğutucuyu büyütmek burada
işe yaramaz; ya hava artmalı ya yağ daha sıcak çalışmalıdır. Yerde uzun beklemenin yağı neden ısıttığı buradan
görülür.

## Sınırlar ve sık sorunlar

{{coverage calc.lube}}

{{panel calc.lube scope}}

### Sık sorulanlar

- **Memelerden geçen debi neden gerekenden çok?** Bazı memeler en küçük çapa yuvarlanmıştır.
- **Pompanın ısısını tabloya da ekleyeyim mi?** Hayır. Araç onu soğutucuya kendisi ekler; tabloya yazarsanız iki kez
  sayılır.
- **Gövdenin attığı ısı neden 0?** Yüzey alanı 0 verilmiştir; bu güvenli taraftır. Gövdenin yüzeyini biliyorsanız
  girin, soğutucu küçülür.
