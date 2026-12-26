# {{tool production.maintenance}}

## Ne işe yarar

Bu sayfa tasarladığın dişli kutusunun bakım planını hazırlar. Planda ne yapılacağı, ne zaman yapılacağı, gereken aletler ve her işin nedeni yazar.

Büyük bakımda kutu sökülür ve bütün parçalarına bakılır. Uygulama bunun kaç saatte bir gerektiğini hesaplar.

## Ne zaman kullanılır

Rulmanları seçtikten sonra kullan. Büyük bakımın süresi en çok rulmanlara bağlıdır. Rulman seçmediysen uygulama kendi seçtiği rulmanlarla hesaplar.

Tasarım değişince plana yeniden bak.

## Girdiler

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui maintpage_reliability}} | Kutuların yüzde kaçının büyük bakıma rulman hasarı olmadan ulaşacağını seçer. |
| {{ui maintpage_pdf}} | Bütün planı bakım el kitabı olarak kaydeder. |
| {{ui maintpage_xlsx}} | Planın tablolarını bir Excel dosyasına yazar. |
| {{ui maintpage_filter_place}} | Yalnız uçak üzerinde ya da atölyede yapılan işleri gösterir. |
| {{ui maintpage_filter_wait}} | İşleri neyi beklediklerine göre süzer. |
| {{ui maintpage_own}} | Seçili işin aralığını kendin yazarsın. |
| {{ui maintpage_limit}} | Uygulamanın hesaplamadığı bir ölçü sınırını kendin yazarsın. |
| {{ui maintpage_own_keep}}, {{ui maintpage_own_clear}} | Yazdığın değeri kullanır ya da siler. |

Sekmeler şunları gösterir:

| Sekme | Ne gösterir? |
| --- | --- |
| {{ui maintpage_tab_jobs}} | Yapılacak bütün işleri gösterir. |
| {{ui maintpage_tab_period}} | Büyük bakım süresinin nasıl çıktığını bir grafikle gösterir. |
| {{ui maintpage_tab_events}} | Aşırı tork ya da ani duruş gibi bir olaydan sonra ne yapılacağını gösterir. |
| {{ui maintpage_tab_limits}} | Yeni parçanın ölçüsünü ve değişmesi gereken sınırı gösterir. |
| {{ui maintpage_tab_settings}} | Cıvataların sıkma torkunu ve titreşimde aranacak frekansları gösterir. |
| {{ui maintpage_tab_open}} | Planın bilmediği konuları ve onları nereden öğreneceğini gösterir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösterir. |

{{shot production_maintenance_page}}

## Adım adım

1. Güvenilirliği (1) seç. Emin değilsen baştaki değeri bırak.
2. Büyük bakımın süresini (2) oku.
3. İşler tablosunda (3) bir satır seç. Altında ne yapılacağı, nedeni ve aletler yazar.
4. {{ui maintpage_tab_period}} sekmesinde sürenin hangi rulmanlardan geldiğine bak.
5. Üreticinin verdiği bir aralığı biliyorsan işi seç ve {{ui maintpage_own}} alanına yaz.
6. {{ui maintpage_tab_open}} sekmesindeki konuları sırayla araştır.
7. {{ui maintpage_pdf}} düğmesiyle el kitabını kaydet.

## Sonucu okumak

Güvenilirlik arttıkça büyük bakımın süresi kısalır. Daha güvenli olmak için kutuyu daha sık açman gerekir.

Kutudaki rulmanların her biri tek başına uzun süre dayanabilir. Ama kutu, ilk bozulan rulmanda açılır. Rulman sayısı arttıkça içlerinden birinin erken bozulma olasılığı da artar. Bu yüzden kutunun süresi tek bir rulmanınkinden kısadır.

Tablonun {{ui maintpage_col_no}} ve {{ui maintpage_col_title}} sütunları, işin el kitabındaki sırasını ve adını yazar. {{ui maintpage_col_basis}} sütunu aralığın nereden geldiğini yazar. Aralığı bilinmeyen işler koyu sarı yazılır. Uygulama kaynağı olmayan bir sayı yazmaz. Kendi yazdığın değer tabloda “{{ui maintdoc_basis_input}}” olarak görünür ve projeyle kaydedilir.

{{ui maintpage_tab_limits}} sekmesinde her satır bir ölçüdür. {{ui maintpage_col_kind}} ve {{ui maintpage_col_part}} sütunları neyi ölçeceğini söyler. {{ui maintpage_col_new}} sütunu parça yeniyken olması gereken değerdir. Ölçtüğün değer {{ui maintpage_col_limit}} sütununu geçtiyse parçayı değiştir.

{{ui maintpage_tab_period}} sekmesindeki grafiği üstündeki listeden seçersin. {{ui maintdoc_fig_share}} grafiği, hangi rulmanı büyütmen gerektiğini gösterir. {{ui maintdoc_fig_chance}} grafiği, bütün kutunun neden tek bir rulmandan önce bozulduğunu gösterir.

{{ui maintpage_tab_settings}} sekmesindeki frekanslar arızayı bulmaya yarar. Titreşim ölçümünde bir frekans zamanla büyüyorsa satırı o dişliyi ya da rulmanı gösterir.

> Dikkat: Bu plan onaylı bir bakım belgesi değildir. Gerçek bir uçakta yalnız üreticinin bakım el kitabını kullan.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Büyük bakımın süresini not et. Sonra {{ui maintpage_reliability}} listesinde daha büyük bir yüzde seç. Süre kısalır, çünkü artık daha az kutunun erken bozulmasına izin verirsin.

{{ui maintpage_tab_events}} sekmesinde aşırı tork satırını bul. Yanında bu tasarımın kendi hesabından gelen sınır ve yapılacak işler yazar.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Büyük bakımın süresi belli değil | Rulmanların ömrü hesaplanamamıştır. | {{tool cad.parts}} sayfasında rulmanları seç. |
| Süre çok kısa | Bir rulman çok zorlanıyordur. | {{ui maintpage_tab_period}} sekmesinde onu bul ve daha büyük bir rulman dene. |
| Bir işin aralığı yok | Açık bir kaynakta bu aralık yayımlanmamıştır. | Üreticiye ya da işletmeye sor ve değeri kendin yaz. |
| PDF yerine web sayfası yazıldı | Bilgisayarda Microsoft Edge yoktur ya da süre dolmuştur. | Web sayfasını tarayıcıda aç ve oradan yazdır. |

- Plan bir tasarım için ilk kez hazırlanırken biraz beklemen gerekebilir.
- Cıvata torkları {{tool calc.bolt}} sayfasındaki son hesaptan gelir. Orada hesap yoksa varsayılan değerler kullanılır.
- Kutuyu ve pervaneyi taşıyan cıvatalar tasarımda yoktur. Onların yanında “{{ui maintdoc_torque_open}}” yazar.
