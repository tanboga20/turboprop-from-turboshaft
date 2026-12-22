# Hesap izini okumak

Hesap izi, sonucun nereden geldiğini gösterir. Seçilen tasarımın her sayısı {{tool design.trace}} aracında formülü, girdileri ve kaynağıyla bulunur. Aynı iz, {{tool reports.report}} aracının yazdığı raporda da vardır. İz salt okunurdur: bir değeri değiştirmek için {{tool design.engine}} aracına dönmek gerekir.

{{shot method_trace_page}}

## Adımların listesi

Solda koşunun adımları sırasıyla durur. Her adımın başındaki işaret, o adımın kontrollerini özetler:

| İşaret | Anlamı |
| --- | --- |
| ✓ | Adımdaki bütün kontroller geçti. |
| ✗ | En az bir kontrol kaldı. Adım kırmızı yazılır. |
| · | Bu adımda kontrol yok. |

Hesap bir tasarıma ulaşamadıysa sayfa, kalan ilk adımda açılır. Neyin eksik olduğunu orada arayın.

## Bir adımın bölümleri

Sağda seçilen adım görünür. En üstte formülün kendisi, altında açıklaması vardır:

| Bölüm | Ne anlatır |
| --- | --- |
| {{ui html_guide_purpose}} | Adımın neyi bulduğu ve neden gerekli olduğu |
| {{ui html_guide_method}} | Kullanılan bağıntılar, sembollerin anlamı ve kaynağı |
| {{ui html_guide_design}} | Aynı bağıntılar bu tasarımın sayılarıyla |
| {{ui html_guide_meaning}} | Her kontrolün payı, hangisinin belirleyici olduğu ve onu neyin değiştireceği |
| {{ui html_guide_next}} | Bu adımın sonucunu kullanan sonraki adımlar |
| {{ui html_guide_assumptions}} | Adımın dayandığı kabuller |

Zamanınız azsa yalnız iki bölümü okuyun: {{ui html_guide_meaning}} ve {{ui html_guide_assumptions}}.

Açıklamanın altında üç tablo vardır: {{ui html_inputs}}, {{ui html_outputs}} ve {{ui html_checks}}. En altta yöntemin kaynağı yazar.

## Bir değerin kaynağı

Girdi tablosunun {{ui html_source}} sütunu, her sayının nereden geldiğini söyler:

| Kaynağın başı | Anlamı |
| --- | --- |
| {{ui prefix_parameter}} | Sizin girdiğiniz ya da varsayılanı bırakılmış bir girdi |
| {{ui prefix_trace}} | Önceki bir adımın sonucu |
| {{ui prefix_app}} | Bir belgeden gelmeyen, uygulamanın seçtiği değer; nedeni yanında yazar |
| {{ui prefix_earlier}} | Önceki T700 çalışmasında kabul edilen değer |
| bir belge adı | O belgenin yazılı tablosu, denklemi ya da sayfası |

Bir sonuca itirazınız varsa önce bu sütuna bakın. Varsayım yazan bir değer, kendi bilginizle değiştirmek isteyeceğiniz ilk değerdir.

## Pay ne demektir

Kontrol tablosu değeri sınırıyla karşılaştırır. Pay, değerin sınırdan yüzde kaç uzakta olduğudur. T700 çalışmasının birinci kademesinde temas emniyeti {{value study.stage1.S_H}}, istenen en küçük değer {{value study.stage1.S_H,min}} olduğundan pay küçüktür. Bu kademede sınırına en yakın kontrol budur.

Payları yan yana koyarken dikkatli olun. Rulman ömründe yüzde 50 pay, yükte yalnız yüzde 13 dolayında bir paydır, çünkü ömür yükün 10/3'üncü kuvvetiyle değişir.

## Sayılar

Tablolardaki sayılar altı anlamlı basamağa yuvarlanır, hesap ise yuvarlamadan yapılır. Tablodaki sayılarla elle hesap yaparsanız son basamakta küçük farklar görebilirsiniz.
