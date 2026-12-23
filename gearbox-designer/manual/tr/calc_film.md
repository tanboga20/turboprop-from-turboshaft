# {{tool calc.film}}

## Ne işe yarar

İki soruyu yanıtlar. Dişlerin arası, yüzeyleri kaynayacak kadar ısınır mı? Yağ filmi dişleri ayıracak kadar kalın mı?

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

## Adım adım

1. {{ui page_from_design}} listesinden bir kavrama seç. Dişli çiftinin ölçüleri, torku ve yağın sıcaklığı dolar.
2. Diş yanağının pürüzlülüğünü ve diş ucu inceltmesini kontrol et.
3. {{ui page_compute}} düğmesine bas. Ana sonuç yenme endeksidir.
4. Birinci çizimde en sıcak yeri gör. Dişlerin kaymadığı ortada ısınma yoktur.
5. İkinci çizimde hangi değişikliğin endeksi en çok düşürdüğüne bak.
6. Aynı adımları diğer kavramalar için yinele.

## Sonucu okumak

{{results calc.film headline}}

{{results calc.film checks}}

### Risk sınıfları

| Yenme endeksi | Risk | Eski uçak dişlilerinde yenme |
| --- | --- | --- |
| 136 °C’ye kadar | düşük | en çok yüzde 5 |
| 136 ile 170 °C arası | orta | yüzde 5 ile 30 arası |
| 170 °C’nin üstü | yüksek | yüzde 30’dan çok |

Orta risk kontrolden geçer ama sayfa bir not yazar. İlk çalıştırmadan sonra dişlere bakmak gerekir.

### Neden iki yöntem var

Endeks hızla birlikte durmadan büyür. Deneyler ise hızlı dişlilerin yeniden daha çok yük taşıdığını gösterir. Bu yüzden
sayfa ikinci bir ölçüye de bakar ve onu deneylerde yenen dişlilerle karşılaştırır.

### Formüller

{{panel calc.film formulas}}

## Örnek

Örnek, bu yöntemi anlatan makalenin dişli çiftidir. Pinyon {{value default.in.n1_rpm}} ile döner.

{{drawing calc.film default 1}}

Endeks {{value default.headline}} çıkar. Risk düşüktür.

### İnceltilmemiş diş ucu

Aynı dişliyi hızlı bir ilk kademe gibi yükleyelim ve diş ucunu inceltmeyelim.

{{given sharp}}

{{results calc.film sharp warnings}}

Uyarı, hangi değişikliğin yettiğini ve endeksin kaça ineceğini söyler.

## Sınırlar ve sık sorunlar

{{coverage calc.film}}

{{panel calc.film scope}}

### Sık sorulanlar

- **Film oranı 1’den küçük, bu kötü mü?** Uçak dişlilerinin çoğu böyle çalışır. Yüzey pürüzsüzleştikçe oran büyür.
- **Neden dişin gerçek sıcaklığı kullanılmıyor?** Endeksin sınırları yağın ortalama sıcaklığıyla bulunmuştur. Dişin
  sıcaklığını koyarsan endeks bu sınırlarla karşılaştırılamaz.
- **Yağı soğutmak neden en son çare?** Isı aynı kalır. Uçağın yağ soğutucusu büyür ve ağırlaşır.
