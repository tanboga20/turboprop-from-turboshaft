# {{tool production.cutplan}}

## Ne işe yarar

Atölye çelik çubukları uzun boylarda satın alır ve testereyle keser. Bu sayfa istediğin boyların en az kaç çubuktan çıkacağını bulur. Her çubuktan hangi boyların kesileceğini de çizer.

Kesilen, daha işlenmemiş parçaya taslak denir. Çubuktan kullanılamadan kalan bölüme fire denir.

## Ne zaman kullanılır

Çubuktan yapılacak parçaların listesi belli olunca kullan. Dövülen ya da dökülen parçaları bu listeye yazma. Aynı parçadan çok sayıda yapılacaksa bu hesap daha çok işe yarar.

## Girdiler

{{inputs production.cutplan}}

{{ui cutplan_in_trim_mm}} ve {{ui cutplan_in_kerf_mm}} testereye bağlıdır. Atölyeden bu iki değeri iste. {{ui cutplan_in_blanks}} tablosunda her satır bir ölçüdür: çap, boy ve adet.

Taslağın boyu bitmiş parçanın boyundan büyük olmalıdır. Fazlalık, uçları düzeltirken kaldırılır.

{{ui page_from_design}} düğmesi tasarımda çubuktan yapılan parçaların taslaklarını tabloya yazar. Adetler bir dişli kutusu içindir. Birden çok kutu yapacaksan adetleri kutu sayısıyla çarp.

## Adım adım

1. Çubuğun boyunu (1) yaz. Satıcının verdiği boyu kullan.
2. Testerenin iki değerini gir.
3. Tabloya (2) taslakları yaz ya da {{ui page_from_design}} düğmesini kullan.
4. {{ui page_compute}} düğmesine (3) bas.
5. Çubuk sayısını (4) ve çizimi oku.
6. Listeyi kaydet ve atölyeye ver.

{{shot production_cutplan_page}}

## Sonucu okumak

{{results production.cutplan}}

{{drawing production.cutplan stock 1}}

Çizimde her şerit bir çubuktur. Aynı biçimde kesilen çubuklar tek şeritte durur ve sayıları solda yazar.

### Alt sınır ne demek?

Alt sınır, bütün taslakların toplam boyundan ayrı bir yolla hesaplanır. Bundan az çubuk kesinlikle yetmez. Plandaki çubuk sayısı alt sınıra eşitse daha iyi bir plan yoktur.

İki sayı eşit değilse planı yine kullanabilirsin. Uygulama yalnız daha iyisinin olmadığını kanıtlayamamıştır.

### Formüller

{{panel production.cutplan formulas}}

## Örnek

Bir atölye iki farklı çapta çubuktan taslak kesecek.

{{given stock}}

{{results production.cutplan stock headline}}

{{results production.cutplan stock rows}}

En az {{value stock.row.lower}} gerekir ve plan {{value stock.row.bars}} kullanır. Çeliğin {{value stock.row.scrap}} kadarı fire olur.

Satıcıda daha kısa çubuklar da var. Aynı taslakları onlardan keselim.

{{given short}}

{{results production.cutplan short headline}}

Fire şimdi {{value short.row.scrap}} olur. Kısa çubuk her zaman daha az fire vermez. Bu yüzden satıcının bütün boylarını sırayla dene ve firesi en az olanı seç.

## Sınırlar ve sık sorunlar

{{coverage production.cutplan}}

{{panel production.cutplan scope}}

### Sık sorulanlar

- **Plan neden yapılmadı?** Büyük olasılıkla en uzun taslak çubuğa sığmıyor. Daha uzun bir çubuk seç ya da taslağı kısalt.
- **Artan boyları ne yapmalıyım?** Onları çapıyla etiketle ve sakla. Bir sonraki işte kısa taslaklar için kullanabilirsin.
- **Farklı çelikleri aynı tabloya yazabilir miyim?** Yazma. Uygulama yalnız çapa bakar ve iki çeliği aynı çubuktan keser. Her çelik için ayrı bir hesap yap.
