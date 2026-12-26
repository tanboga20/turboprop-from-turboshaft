# {{tool calc.film}}

## Ne işe yarar

Dört soruyu yanıtlar:

- Dişlerin arası, yüzeyleri kaynayacak kadar ısınır mı?
- Yağ filmi dişleri ayıracak kadar kalın mı?
- Bu film mikro çukurlaşmayı önler mi?
- Diş, sert tabakasının altından kırılabilir mi?

Dişler birbirini iterken aynı anda birbirinin üstünde kayar. Kayma, değdikleri yeri bir an için çok ısıtır. Yağ filmi
yırtılırsa dişler bir an birbirine kaynar ve hemen kopar. Buna yenme (scuffing) denir.

## Ne zaman kullanılır

- {{tool calc.gearpair}} dişlerin dayanımını gösterdikten sonra, her kavrama için bir kez.
- Hızlı bir ilk kademenin modülünü ve yüzeyini seçerken.
- Diş ucu inceltmesinin gerekip gerekmediğini anlamak için.

Dişin kendi sıcaklığını bu sayfa hesaplamaz. Onun için {{tool calc.thermal}} sayfasını kullan. İki sayfa yenmeyi aynı
yöntemle yargılar.

## Girdiler

{{inputs calc.film}}

### Diş ucu inceltmesi

Dişin ucu birkaç mikrometre inceltilir. Yük o zaman uçta sıfırdan başlar. Dişler en çok uçta kaydığı için bu, sonucu en
çok değiştiren girdidir. İnceltme yapılacaksa dişlinin çiziminde de yazmalıdır.

### Film oranı için sınır

{{ui film_in_lambda_min}} alanı boş gelir, çünkü herkesin kabul ettiği bir sınır yoktur. Boş bırakırsan sayfa oranı yazar
ama yargılamaz.

### Yağın deney sınıfı

Mikro çukurlaşmanın sınırı, yağın deneyde ne kadar iyi çıktığına bağlıdır. Uygulama en zayıf sınıfı varsayar, çünkü uçak
yağları için yayımlanmış bir deney sonucu bilmez. Yağının deney sonucu elindeyse {{ui film_in_mp_class}} alanını değiştir.

### Sert tabaka

Sertleşme derinliği ile sertlikler tasarımdan gelir ve çizimdeki değerlerle aynıdır. Diş sertleştirilirken yüzeyi sert,
çekirdeği yumuşak kalır. Tabaka inceyse yük, yumuşak çekirdeğe zarar verecek kadar derine iner.

## Adım adım

1. {{ui page_from_design}} listesinden bir kavrama seç. Dişli çiftinin ölçüleri, torku, dişlerin ve yağın sıcaklığı dolar.
2. Diş yanağının pürüzlülüğünü, diş ucu inceltmesini ve yağın türünü kontrol et.
3. {{ui page_compute}} düğmesine bas. Ana sonuç dişlerin arasındaki sıcaklıktır.
4. Birinci çizimde en sıcak yeri gör. Dişlerin kaymadığı ortada ani ısınma yoktur.
5. İkinci çizimde hangi değişikliğin sıcaklığı en çok düşürdüğüne bak.
6. Beşinci çizimde yükün, çeliğin taşıyabildiği sınırın altında kalıp kalmadığına bak.
7. Altıncı çizimde filmin en ince olduğu yeri gör.
8. Aynı adımları diğer kavramalar için yinele.

## Sonucu okumak

{{results calc.film headline}}

{{results calc.film checks}}

### Üç sonuç

Dişlerin arasındaki sıcaklık, dişin kendi sıcaklığı ile ani ısınmanın toplamıdır. Sayfa onu iki sınırla karşılaştırır.

| Sonuç | Ne zaman | Ne yapmalı |
| --- | --- | --- |
| Uygun | En kötü hesap bile yağın alt sınırının altında | Bir şey yapmana gerek yok |
| Kesin değil | En iyi tahmin uygun, en kötü hesap alt sınırın üstünde | Uyarıdaki değişikliği yap ya da dişlilerin sıcaklığını denemede ölç |
| Uygun değil | En iyi tahmin yağın ortalama yenme sıcaklığının üstünde | Tasarımı değiştir |

Yağ her deneyde aynı sıcaklıkta yırtılmaz. Ortalama yenme sıcaklığında dişlilerin yarısı yenmeye uğrar. Alt sınırda onda
biri uğrar. En kötü hesap, dişin kendi sıcaklığındaki belirsizliği de içerir.

### Bu yönteme neden güvenilir

Uygulama aynı hesabı, sonu bilinen dişlilerle de yapar. Çoğu NASA’nın deney dişlisidir. Yenmeye uğrayan dişliler
sınırın üstünde, sağlam kalanlar altında çıkmalıdır. Üçüncü çizim bunu gösterir.

{{drawing calc.film default 3}}

Eski yöntemin endeksi de sonuç tablosundadır ama karar için kullanılmaz. Bu endeks sağlam kalan dişlilerin çoğuna da
tehlikeli der.

### Mikro çukurlaşma ve sert tabakanın altından kırılma

İki hesabın da yöntemi birer ISO belgesinden gelir. İkisi de sementasyonlu ve dıştan değen dişliler içindir. Nitrürlü
halka dişli bu yüzden değerlendirilmez.

Kırılmada sınır 0,8’dir. Deneylerde dişler bu değerden sonra kırıldı. Bu hesap bir belgelendirme kanıtı değildir.

Hesap, yüzeye en yakın ince bölgeyi yargılamaz. O bölgeye yüzey yorulması hesabı bakar.

### Formüller

{{panel calc.film formulas}}

## Örnek

Örnek, bu yöntemi anlatan makalenin dişli çiftidir. Pinyon {{value default.in.n1_rpm}} ile döner.

{{drawing calc.film default 1}}

Dişlerin arası {{value default.headline}} olur. Sonuç uygundur.

### İnceltilmemiş diş ucu

Aynı dişliyi hızlı bir ilk kademe gibi yükleyelim ve diş ucunu inceltmeyelim.

{{given sharp}}

{{results calc.film sharp warnings}}

Uyarı, hangi değişikliğin yettiğini ve sıcaklığın kaça ineceğini söyler.

## Sınırlar ve sık sorunlar

{{coverage calc.film}}

{{panel calc.film scope}}

### Sık sorulanlar

- **Film oranı 1’den küçük, bu kötü mü?** Uçak dişlilerinin çoğu böyle çalışır. Yüzey pürüzsüzleştikçe oran büyür.
- **Dişin sıcaklığını nereden bulurum?** Bir tasarım seçersen sayfa onu {{tool calc.thermal}} hesabından alır. Kendi
  dişlin için ölçülen sıcaklığı yaz. Yağın giriş sıcaklığını yazma, diş her zaman daha sıcaktır.
- **Dişli kutusu yağı ne zaman gerekir?** Başka hiçbir değişiklik yetmezse uyarı DOD-PRF-85734 sınıfını önerir. Bu yağı
  motorla paylaşamazsın. Kutunun kendi yağ devresi olmalıdır.
- **Yağı soğutmak neden en son çare?** Isı aynı kalır. Uçağın yağ soğutucusu büyür ve ağırlaşır.
