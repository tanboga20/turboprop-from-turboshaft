# İlk tasarımın

Bu bölümde ilk dişli kutunu tasarlarsın. Motoru seçmekten raporu yazmaya kadar her adım sırayla anlatılır. Önceden bir şey hesaplaman gerekmez.

Örnekteki motor, kütüphanedeki CT7-9 turboprop motorudur. Çıkış mili {{value ct7.in.n_out_rpm}} hızla döner. Pervane ise yalnız {{value ct7.in.n_prop_rpm}} hızla dönmelidir, çünkü pal uçları ses hızına yaklaşırsa pervanenin verimi düşer. Dişli kutusu devri düşürür ve torku aynı oranda büyütür.

## Motoru seç

{{shot start_first_inputs}}

1. Uygulamayı aç. {{tool design.engine}} sayfası karşına gelir.
2. {{ui ui_example}} listesinden (1) CT7-9 satırını seç. Üç adımdaki bütün alanlar dolar.
3. Değerlere bir göz at. Bir alanın ne olduğunu bilmiyorsan yanındaki “?” işaretine bas.

Yayımlanmış değerler motorun belgelerinden gelir. Yayımlanmamış değerler varsayımdır. Bir varsayım, kanıtı olmayan ama makul bir seçimdir. Uygulama hangisinin hangisi olduğunu alanın kaynağında yazar.

## Düzeni serbest bırak

Düzen, dişlilerin ve millerin kutu içindeki yerleşimidir. Örnekte pervane ekseninin yeri gerçek motordaki gibi seçilidir. Bu, bazı düzenleri baştan dışarıda bırakır. İlk denemende uygulama bütün düzenleri karşılaştırsın:

- {{param axis_layout}} alanında {{ui choice_axis_layout_any}} seç.
- {{param architecture}} alanı {{ui choice_architecture_auto}} olarak kalsın.

Gerçek bir uçakta bu kararı çoğu zaman uçak verir. Pervanenin yeri belliyse o yeri seç, çünkü diğer düzenler o uçağa takılamaz.

## Hesapla

{{ui ui_compute}} düğmesine (2) bas. Bir pencere hangi düzenin denendiğini gösterir. Hesap yaklaşık 1–9 dakika sürer. Süre motora, seçtiğin düzenlere ve bilgisayarına bağlıdır. Uygulama her düzende binlerce tasarımı dener. Sonra seçtiği tasarımı sıcaklıklarına göre ayarlar.

Uygulama bu sürede şunları yapar:

1. Motora uymayan düzenleri çıkarır.
2. Kalan her düzen için çok sayıda diş sayısı ve ölçü dener.
3. Dayanım ve ölçü kontrollerinin hepsini geçen tasarımları saklar. Böyle bir tasarıma geçerli tasarım denir.
4. Geçerli tasarımların arasından en hafifini seçer.

## Sonucu oku

{{shot start_first_result}}

Hesap bitince {{tool design.result}} sayfası kendiliğinden açılır. Yukarıdan aşağıya oku:

- **Kart:** Seçilen tasarımın düzenini, diş sayılarını ve kütlesini yazar. Bu örnekte kütle {{value ct7.mass}} çıkar. Uygulama onu {{value ct7.designs}} geçerli tasarım arasından seçmiştir.
- {{ui ui_table_title}} (1): Her planet sayısının en iyi tasarımını yan yana koyar. Yeşil satır seçilen tasarımdır.
- {{ui design_result_warnings}} (2): Elle bakman gereken noktaları sayar. Her birini oku. Bir uyarıya tıkladığında ilgili girdiye gidersin.
- {{ui design_result_coverage}} başlığı hesabın neyi saydığını ve neyi saymadığını yazar.

> Dikkat: Kütle bir tahmindir. {{ui page_state_not_evaluated}} yazan bir kontrol de geçilmiş sayılmaz. O kontrol için bir bilgi eksiktir.

## Neden bu düzen seçildi?

{{shot start_first_arch}}

{{tool design.arch}} sayfasını aç. Motora uyan düzenler hafiften ağıra sıralanır. Uymayanların nedeni {{ui ui_arch_col_reason}} sütununda yazar.

En hafif düzen her zaman en doğru düzen değildir. Şu iki soruyu da sor:

- **Uçağa sığar mı?** Eş eksenli bir düzende pervane, motorla aynı eksendedir. Kaçık bir düzende onun üstünde ya da altında durur.
- **Kütle farkı büyük mü?** Uygulama en hafif düzeni ilk sıraya koyar. Fark küçükse daha az parçalı ya da daha kolay bakım yapılan düzeni seçebilirsin.

Başka bir düzeni istiyorsan onu {{param architecture}} alanında seç ve yeniden hesapla.

Buradaki seçim kütleye bakar. Verim, ömür ya da maliyet senin için daha önemliyse {{tool design.goals}} sayfası başka tasarımlar önerir.

## Dişli kutusuna bak

{{shot start_first_view}}

{{tool design.view}} sayfası tasarımını üç boyutlu gösterir. {{ui design_view_play}} düğmesine bastığında dişliler gerçek oranlarıyla döner. Hızlı dönen giriş dişlisini ve yavaş dönen pervane milini bul. Aradaki fark, kutunun yaptığı iştir.

## Bir hesabı baştan sona izle

{{tool design.trace}} sayfasını aç ve soldaki listeden bir adım seç. Sağda o adımın formülü, girdileri, sonucu ve kaynağı durur. Bir sonuca güvenmeden önce onun nereden geldiğini burada görebilirsin.

## Bütün koşulları gör

{{tool design.audit}} sayfası tasarımını havacılıkta aranan koşullarla tek tek karşılaştırır. Hızlı kontrol hesaptan sonra kendiliğinden çalışır. {{ui auditpage_run_final}} düğmesi önce gövdenin duvarlarını ve planet taşıyıcıyı boyutlandırır, sonra gerilmeleri ve sıcaklıkları hesaplar. Bu, motora ve bilgisayara göre 10–35 dakika sürer. Uygun olmayan bir koşul ilk tasarımda olağandır. Nedenini oku ve hangi girdiyi değiştireceğine karar ver.

## Bir değeri değiştir

Bir tasarımı anlamanın en iyi yolu bir değeri değiştirip sonuca bakmaktır.

1. {{tool design.engine}} sayfasına dön.
2. Üçüncü adımda {{param SH_min}} değerini 0,1 artır. Bu sayı, diş yüzeyi için istediğin en küçük emniyet katsayısıdır. Emniyet katsayısı, dayanımın yüke oranıdır.
3. {{ui ui_compute}} düğmesine bas.
4. Sonuç sayfasında, kartın üstünde yeni bir satır çıkar. Bu satır önceki hesaptan kütle farkını yazar. Yanındaki {{ui comparepage_line_button}} düğmesine bas.

{{tool design.compare}} sayfası farkın nedenini adım adım anlatır. Daha yüksek bir sınırı daha az tasarım geçer. Bu yüzden kutu genellikle ağırlaşır.

İlk tasarımına dönmek için {{tool design.history}} sayfasını aç. Orada ilk hesabın girdilerini geri yükleyebilirsin.

## Raporu yaz ve çalışmanı kaydet

1. {{tool reports.report}} sayfasını aç ve bir klasör seç.
2. PDF raporunu yaz. Raporda girdiler, seçilen tasarım ve bütün hesap adımları yer alır.
3. {{tool reports.project}} sayfasında projeyi kaydet. Dosyayı açtığında bütün girdilerin geri gelir.

## Bundan sonra

İlk tasarımın hazır. Kendi motorunla çalışırken her aşamada bir karar vermen gerekir. Bu kararları ikinci kısımdaki bölümler anlatır. {{ref flow_engine}} ile başla.
