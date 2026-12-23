# Üretime ve bakıma hazırlamak

Bu aşamada çizilen parçaları üreten atölyenin sorularına yanıt verirsin. Parça hangi malzemeden yapılır? Hangi adımlardan geçer? Nasıl ölçülür, kaça mal olur? Son sayfa da biten kutunun bakımını planlar.

Bu grubun sayfaları birlikte bir üretim planı oluşturur. Plan son tasarımdan kendiliğinden çıkar. Sen onu okur, düzeltir ve belge olarak yazarsın.

## Hangi sayfalar?

| Sıra | Sayfa | Hangi soruya yanıt verir? |
| --: | --- | --- |
| 1 | {{tool production.materials}} | Parça hangi malzemeden yapılır? |
| 2 | {{tool production.heat}} | Diş yüzeyi ne derinliğe kadar sertleştirilir? |
| 3 | {{tool production.dfm}} | Parça bu ölçülerle üretilebilir mi? |
| 4 | {{tool production.route}} | Hangi işlem hangi sırayla yapılır? |
| 5 | {{tool production.inspection}} | Neyi, ne zaman ve nasıl ölçersin? |
| 6 | {{tool production.cost}} | Ne kadar sürer, kaça mal olur? |
| 7 | {{tool production.cutplan}} | Miller ve pimler kaç çubuktan çıkar? |
| 8 | {{tool production.sheet}} | Atölyeye hangi belge gider? |
| 9 | {{tool production.maintenance}} | Kutunun bakımı ne zaman ve nasıl yapılır? |

## Hangi sırayla?

### 1. Malzemeyi seç

{{tool production.materials}} sayfasında her parçanın baştan bir malzemesi vardır. Bu seçim uygulamanın varsayımıdır, tasarımının sonucu değildir. Başka bir malzeme seçersen ısıl işlem, rota ve muayene de yenilenir.

> Dikkat: Dayanım hesabı bu seçimle değişmez. Tasarım kendi dişli çeliğiyle hesaplanır. Daha zayıf bir malzeme seçersen parçayı hesap sayfasında o malzemeyle yeniden kontrol et.

### 2. Isıl işlemi gör

Dişin yüzeyi sert, içi tok olmalıdır. Sert yüzey aşınmaya, tok iç bölüm kırılmaya dayanır. {{tool production.heat}} sayfası sert tabakanın ne kadar derin olacağını hesaplar. Taşlama bu tabakanın bir bölümünü alır, sayfa bunu da hesaba katar.

### 3. Üretilebildiğini kontrol et

{{tool production.dfm}} sayfası her ölçüyü bir üretim kuralıyla karşılaştırır. {{ui prodpage_all}} satırını seçersen bütün uyarıları bir arada görürsün. Uyarıya tıkladığında düzeltebileceğin sayfa açılır.

Bir ölçüyü {{tool cad.partedit}} sayfasında değiştirebilirsin. Dönüp buraya baktığında kontrol yeni ölçüyle yapılmıştır.

### 4. Rotayı oku

{{shot flow_production_route}}

Rota, bir parçanın ham malzemeden bitmiş hâline kadar geçtiği adımların sırasıdır. Her adımın (1) altında nedeni yazar. {{ui prodviews_tab_blank}} sekmesi işe başlanan parçayı ve üstünden alınacak talaşı gösterir.

Atölyen başka bir sıra kullanıyorsa bir adımı taşıyabilir, çıkarabilir ya da ekleyebilirsin. Uygulama yeni sıranın yapılabilir olup olmadığını kontrol eder.

### 5. Ölçülecekleri belirle

{{tool production.inspection}} sayfası her ölçünün sınırını ve ölçme yöntemini yazar. Dişlerin doğruluk sınıfını orada seçersin. Numara küçüldükçe diş daha hassas olur, üretmesi de zorlaşır.

### 6. Süreyi ve maliyeti hesapla

{{tool production.cost}} sayfası süreleri kendisi tahmin eder. Malzemenin, dövmenin ve rulmanların fiyatını ise sen girersin, çünkü bunlar yayımlanmaz. Bir fiyat eksikse sayfa toplam göstermez. Eksik bir toplam gerçek maliyet sanılabilirdi.

### 7. Belgeleri yaz

{{tool production.sheet}} sayfası her parça için bir PDF yazar. {{ui prodpage_excel}} düğmesi (2) bütün planı tek bir Excel dosyasına koyar. Belgeleri en son yaz. Tasarım değişirse eski belgeler ona uymaz.

### 8. Bakımı planla

{{tool production.maintenance}} sayfasında önce güvenilirliği seçersin. Güvenilirlik, kutunun bakıma kadar arızalanmadan çalışma olasılığıdır. Kutunun kaç saatte bir açılacağı bu seçimden ve rulmanların ömründen çıkar. Sayfa bakım el kitabını PDF ve Excel olarak yazar.

## Vereceğin kararlar

| Karar | Nasıl düşünmelisin? |
| --- | --- |
| Malzeme | Baştaki seçimle başla. Yalnız atölyen onu bulamıyorsa ya da bir kontrol istiyorsa değiştir. |
| Doğruluk sınıfı | Teknik resim kurallarının sınıfını koru. Daha hassas bir sınıf daha çok taşlama ve ölçme ister. |
| Birlikte yapılan kutu sayısı | Bir kutu ile on kutunun fiyatı aynı değildir. Tezgâh bir kez hazırlanır, bu süre parçalara bölünür. |
| Fiyatların kaynağı | Genel model yalnız karşılaştırma içindir. Bir teklif için atölyenin kendi fiyat tablosunu kullan. |
| Bakımın güvenilirliği | Yüksek bir güvenilirlik kutuyu daha sık açtırır. Düşük bir güvenilirlik arıza olasılığını artırır. |

## Devam etmeden önce

- {{tool production.dfm}} sayfasında {{ui production_state_finding}} yazan bir satır kalmamalıdır.
- {{tool production.route}} sayfasında hiçbir adım kırmızı bir uyarı taşımamalıdır.
- {{ui prodpage_tab_sources}} sekmesini oku. Orada hangi sayının bir belgeden, hangisinin varsayımdan geldiği yazar. Varsayıma dayanan sayıları üretimden önce atölyeyle konuş.
- Sınırı bilinmeyen ölçümleri not et. Onları sen ya da atölye tamamlamalıdır.

## Sonraki aşamaya ne geçer?

Bu sayfalardaki değişikliklerin proje dosyasına kaydedilir. Üretim föyleri, üretim planı ve bakım el kitabı üretim paketine de girer. Paketi {{ref flow_reports}} bölümü anlatır.
