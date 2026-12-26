# {{tool design.trace}}

## Ne işe yarar

Bu sayfa “bu sayı nereden geldi?” sorusunu yanıtlar. Tasarımın bütün hesabını adım adım açar. Her adımda formül, formüle giren sayılar, sonuç, kontroller ve kaynak vardır.

Bir sonuca güvenmek için onu yapanın sözü yetmez. Sen de aynı formülle hesaplayabilmelisin. Bu sayfa bunun için gereken her şeyi verir.

## Ne zaman kullanılır

- Bir sonuç beklediğinden büyük ya da küçük çıktığında kullan. Hangi adımda başladığını bulursun.
- Bir kontrol uygun çıkmadığında kullan. Değeri sınırına neyin yaklaştırdığını okursun.
- Raporunu birine anlatmadan önce kullan. Soruların çoğunun yanıtı buradadır.

Sayfa hesap yapmaz. Bir değeri değiştirmek için {{tool design.engine}} sayfasına dön.

## Girdiler

Bu sayfada değer girmezsin. Solda adımların listesi durur, bir adıma tıklarsın. Adımın kendisi sağda açılır.

## Adım adım

1. Tasarımı hesapla ve bu sayfayı aç. Uygun çıkmayan bir adım varsa sayfa onunla açılır, yoksa ilk adımla.
2. Listeyi yukarıdan aşağıya tara. Kırmızı adımlarda en az bir kontrol uygun değildir.
3. Merak ettiğin adıma tıkla. Önce formüle ve altındaki açıklamaya bak.
4. {{ui html_guide_design}} başlığına in. Aynı formül orada bu tasarımın sayılarıyla yazılıdır. İstersen hesap makinesiyle kendin yap.
5. Bir girdinin nereden geldiğini merak ediyorsan tablodaki {{ui html_source}} sütununu oku. Önceki bir adımdan geldiyse o adıma git.

{{shot design_trace_page}}

## Sonucu okumak

Listedeki işaretleri, adımın bölümlerini ve kaynakların yazılışını {{ref method_trace}} bölümü anlatır. Burada üç alışkanlık yeter:

- **Önce sınıra yakın olanı bul.** Tasarımın boyunu çoğu zaman tek bir kontrol belirler. Payı en küçük olan odur.
- **Sonra girdisine bak.** O kontrolü hangi girdinin değiştirdiğini {{ui html_guide_meaning}} bölümü yazar.
- **Varsayımları ayır.** Kaynağında varsayım yazan bir girdi değişirse sonuç da değişir. Gerçek değeri bulduğunda önce onu gir.

Kontrolü değerlendirilemeyen bir adım uygun sayılmaz. O adımda eksik olan bilgi yazılıdır.

## Örnek

Örnek dişli kutusunun ikinci kademesini açalım. Bu, planet kademesidir. Güneş ile planet arasındaki dişlerde çukurlaşma emniyet katsayısı {{value study.stage2.S_H,sp}} çıkar. İstenen en küçük değer {{value study.in.SH_min}} olur. Aradaki fark kademenin payıdır.

Bu payı büyütmek istersen formüle bak. Diş genişliği ve dişlinin çapı büyüdükçe yüzeydeki gerilme düşer. Uygulama ise en hafif tasarımı arar. Sınırı yükseltirsen bu ölçüleri kendisi büyütür.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Sayfa boş, yalnız bir cümle yazıyor | Henüz bir hesap yapılmamıştır. | Önce tasarımı hesapla. |
| Elle yaptığın hesap son basamakta tutmuyor | Tablo sayıları yuvarlar, hesap yuvarlamaz. | Küçük fark normaldir. |
| Aradığın düzenin adımları yok | Sayfa seçilen tasarımın adımlarını gösterir. | O düzeni {{param architecture}} alanında seç ve yeniden hesapla. |

- Hesap sayfalarının adımları burada yoktur. Her hesap sayfasının kendi {{ui page_panel_formulas}} bölümü vardır.
- Aynı adımlar tasarım raporunda da yazılıdır. Birine vermek için {{tool reports.report}} sayfasını kullan.
