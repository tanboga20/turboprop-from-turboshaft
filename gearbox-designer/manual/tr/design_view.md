# {{tool design.view}}

## Ne işe yarar

Bu sayfa seçilen tasarımı üç boyutlu gösterir ve dişlileri döndürür. Diş sayılarını okumak, dişlilerin nasıl durduğunu göstermez. Burada hangi parçanın hangisini çevirdiğini görürsün.

Çizim tasarımın kendi ölçüleriyle yapılır. Dişlilerin çapı, genişliği ve aralarındaki uzaklıklar sonuçtaki değerlerdir.

## Ne zaman kullanılır

- Hesaptan hemen sonra kullan. Beklemediğin bir yerleşimi en çabuk burada fark edersin.
- Düzeni birine anlatırken kullan. Dönen bir çizim, bir tablodan daha çok şey söyler.
- Pervane milinin motor ekseninden ne kadar kaydığını görmek için kullan.

Bu çizim bir teknik resim değildir. Üretilecek parçaları {{tool cad.parts}} sayfası, resimlerini {{tool cad.drawings}} sayfası hazırlar.

## Girdiler

Bu sayfada değer girmezsin. Çizimi fareyle çevirirsin:

| Hareket | Ne olur? |
| --- | --- |
| Sol tuşla sürüklemek | Dişli kutusu döner. |
| Tekerlek | İmlecin olduğu yere yaklaşır ya da uzaklaşırsın. |
| Sağ tuşla sürüklemek | Çizim fareyle birlikte kayar. |
| Çift tıklamak | Görünüm başlangıçtaki hâline döner. |

{{ui ui_view_reset}} düğmesi de aynı işi yapar. {{ui design_view_play}} düğmesi hareketi başlatır. Yanındaki listeden hızı seçersin.

## Adım adım

1. Tasarımı hesapla ve bu sayfayı aç. Üstte düzenin özeti ve toplam kütle yazar.
2. Sağdaki renk listesinden parçaları tanı. Çizimdeki yazılar gücün girdiği ve çıktığı yeri gösterir.
3. Çizimi çevirip yandan bak. Kutunun boyunu ve millerin arasındaki kaçıklığı en iyi buradan görürsün.
4. {{ui design_view_play}} düğmesine bas. Düğme {{ui design_view_pause}} olur ve dişliler döner.
5. Hızlı dönen giriş dişlisini ve yavaş dönen pervane milini karşılaştır. Aradaki fark dişli oranıdır.
6. Dönüş yönlerine bak. Dıştan çalışan her dişli çifti dönüş yönünü ters çevirir.

{{shot design_view_page}}

## Sonucu okumak

Dişliler gerçek oranlarıyla döner, yalnız hareket yavaşlatılmıştır. Planet kademesinde üç şeyi izle:

- Güneş dişlisi ortada en hızlı döner.
- Planetler hem kendi ekseninde hem güneşin çevresinde döner.
- Halka dişli durur. Pervaneyi, planetleri taşıyan parça çevirir.

Bir düzende planet yoksa bunların yerine yan yana duran büyük ve küçük dişlileri görürsün. Düzenleri {{ref method_screening}} bölümü anlatır.

## Örnek

Örnek dişli kutusunda motor mili {{value study.in.n_out_rpm}} ile döner. Pervane mili ise {{value study.in.n_prop_rpm}} ile döner. Hareketi en yavaş hızda başlat ve pervane flanşındaki bir noktayı izle. O bir tur dönene kadar giriş dişlisi yaklaşık {{value study.in.i_total}} tur atar.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Çizim yerine bir cümle yazıyor | Hesap yapılmamış ya da tasarım bulunamamıştır. | Tasarımı hesapla ya da {{tool design.result}} sayfasındaki nedeni oku. |
| Başlıkta eski sonuç işareti var | Bir girdi değişti, çizim eski tasarımındır. | Yeniden hesapla. |
| Kutu ekrandan çıktı | Çok yaklaştın ya da çizimi kaydırdın. | {{ui ui_view_reset}} düğmesine bas. |
| Hareket takılıyor | Çizim bilgisayarını zorluyordur. | Başka programları kapat ya da hızı azalt. |

- Çizim dişlerin birbirine nasıl değdiğini göstermez. Diş temasını {{tool calc.gearpair}} sayfası hesaplar.
- Parçaların birbirine çarpıp çarpmadığını bu çizimden anlama. Bunu {{tool cad.assembly}} sayfası kontrol eder.
