# Hesap adımlarını okumak

{{tool design.trace}} sayfası sonucun nereden geldiğini gösterir. Seçilen tasarımın her sayısını burada formülü, girdileri ve kaynağıyla bulursun. Aynı adımlar {{tool reports.report}} sayfasının yazdığı raporda da vardır.

Bu sayfada bir değeri değiştiremezsin. Bir girdiyi değiştirmek için {{tool design.engine}} sayfasına dön.

{{shot method_trace_page}}

## Adımların listesi

Solda hesabın adımları sırasıyla durur. Her adımın başındaki işaret, o adımın kontrollerini özetler:

| İşaret | Anlamı |
| --- | --- |
| ✓ | Bütün kontroller uygun. |
| ✗ | En az bir kontrol uygun değil. |
| – | Bir kontrol değerlendirilemedi. |
| · | Bu adımda kontrol yok. |

Hesap bir tasarım bulamadıysa sayfa, uygun çıkmayan ilk adımda açılır. Neyin eksik olduğuna orada bak.

## Bir adımın bölümleri

Sağda seçtiğin adım görünür. En üstte formül, altında açıklaması vardır:

| Bölüm | Ne anlatır? |
| --- | --- |
| {{ui html_guide_purpose}} | Adımın neyi bulduğunu ve buna neden ihtiyaç olduğunu anlatır. |
| {{ui html_guide_method}} | Kullanılan formülleri, sembollerin anlamını ve kaynağını verir. |
| {{ui html_guide_design}} | Aynı formülleri bu tasarımın sayılarıyla yazar. |
| {{ui html_guide_meaning}} | Her kontrolün payını ve sınırına en yakın olanı söyler. O payı neyin değiştireceğini de anlatır. |
| {{ui html_guide_next}} | Bu adımın sonucunu hangi adımların kullandığını yazar. |
| {{ui html_guide_assumptions}} | Adımın dayandığı varsayımları sayar. |

Zamanın azsa iki bölüm yeter: {{ui html_guide_meaning}} ve {{ui html_guide_assumptions}}.

Açıklamanın altında üç tablo vardır: {{ui html_inputs}}, {{ui html_outputs}} ve {{ui html_checks}}. En altta yöntemin kaynağı yazar.

## Bir değer nereden geliyor?

Girdi tablosundaki {{ui html_source}} sütunu her sayının nereden geldiğini söyler:

| Kaynağın başındaki yazı | Anlamı |
| --- | --- |
| {{ui prefix_parameter}} | Senin girdiğin ya da varsayılanını bıraktığın bir girdidir. |
| {{ui prefix_trace}} | Önceki bir adımın sonucudur. |
| {{ui prefix_app}} | Uygulamanın seçtiği bir değerdir ve bir belgeden gelmez. Nedeni yanında yazar. |
| {{ui prefix_earlier}} | Bu uygulamadan önce yapılmış bir dişli kutusu tasarımından alınan varsayımdır. |
| bir belgenin adı | O belgenin tablosundan, denkleminden ya da sayfasından alınmıştır. |

Bir sonuç sana yanlış geliyorsa önce bu sütuna bak. Yanında varsayım yazan bir değerin yerine bildiğin bir değer varsa ilk onu değiştir.

## Pay ne demektir?

Kontrol tablosu her değeri sınırıyla karşılaştırır. Pay, değerin sınırından yüzde kaç uzakta olduğudur. T700 örneğinin birinci kademesinde çukurlaşma emniyet katsayısı {{value study.stage1.S_H}} çıkar. İstenen en küçük değer {{value study.stage1.S_H,min}} olduğundan pay küçüktür. Bu kademede sınırına en yakın kontrol budur.

Payları birbiriyle karşılaştırırken dikkat et. Rulman ömründe yüzde 50 pay, yükte yalnız yaklaşık yüzde 13 pay demektir. Çünkü ömür, yükün 10/3'üncü kuvvetiyle değişir.

## Sayılar

Tablolar sayıları altı anlamlı basamağa yuvarlar. Hesap ise yuvarlamadan yapılır. Tablodaki sayılarla elle hesap yaparsan son basamakta küçük farklar görebilirsin.
