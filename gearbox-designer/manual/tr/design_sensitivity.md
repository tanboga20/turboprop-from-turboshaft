# {{tool design.sensitivity}}

## Ne işe yarar

Bu sayfa hangi girdinin tasarımı ne kadar değiştirdiğini gösterir. Uygulama seçtiğin girdileri sırayla biraz azaltır ve biraz artırır. Her seferinde en hafif tasarımı yeniden arar.

Bir ön tasarımda girdilerin bir kısmı tahmindir. Hepsini kesinleştirmeye zamanın yetmez. Burada hangisinin araştırılmaya değer olduğunu görürsün.

## Ne zaman kullanılır

- Bir girdinin değerinden emin değilsen kullan. Sonucu az değiştiriyorsa tahminin yeterlidir.
- Kütleyi düşürmek istiyorsan kullan. Hangi koşulun en çok kütle eklediğini görürsün.
- Raporunda sonucun ne kadar sağlam olduğunu göstermek için kullan.

Sayfa bir tasarım ister. Önce {{tool design.engine}} sayfasında hesabını yap.

## Girdiler

**Girdilerin kutuları.** Değiştirilecek girdileri işaretle. Üstteki yazı en çok kaç tane seçebileceğini söyler. Emin olmadıklarını seç, belgesini okuduğun bir değeri değiştirmenin anlamı yoktur.

| Kutular | Ne zaman seçersin? |
| --- | --- |
| {{ui sensitivity_var_P_TO_kW}}, {{ui sensitivity_var_n_prop_rpm}} | Motor ya da pervane henüz kesin değilse. |
| {{ui sensitivity_var_K_transient}} | Motorun kısa süreli torkunu üretici vermediyse. |
| {{ui sensitivity_var_SH_min}}, {{ui sensitivity_var_SF_min}} | Emniyet payının kaç kilogram ettiğini görmek için. |
| {{ui sensitivity_var_L10_req_h}} | Bakım aralığı tartışılıyorsa. |
| {{ui sensitivity_var_prop_mass_kg}}, {{ui sensitivity_var_thrust_N}} | Pervanenin yükleri yalnız bir tahminse. |
| {{ui sensitivity_var_M_tip_max}} | Gürültü için daha yavaş bir pervane düşünülüyorsa. |
| {{ui sensitivity_var_gear_steel}}, {{ui sensitivity_var_planet_bearing}} | Çeliğin ya da yatağın seçimi açıksa. |

**{{ui sensitivity_delta}}.** Her girdinin ne kadar azaltılıp artırılacağıdır. Girdindeki belirsizlik kadar yaz. Çok küçük bir yüzde tasarımı hiç değiştirmeyebilir, çok büyük bir yüzde gerçek dışı bir motor anlatır.

Bazı girdiler sayı değil seçimdir, örneğin {{ui sensitivity_var_gear_steel}}. Onlarda yüzde kullanılmaz. Uygulama öteki seçeneği dener.

## Adım adım

1. Emin olmadığın girdileri işaretle. İlk seferde işaretli gelenlerle başlayabilirsin.
2. {{ui sensitivity_delta}} alanına belirsizliğini yaz.
3. Düğmenin yanındaki yazıyı oku. Kaç hesap yapılacağını ve ne kadar süreceğini söyler. Süre uzunsa girdilerin sayısını azalt.
4. {{ui sensitivity_run}} düğmesine bas. Hesap sürerken {{ui sensitivity_cancel}} düğmesiyle durdurabilirsin. O ana kadar biten satırlar kalır.
5. Çizimde en uzun çubuğu bul. Tasarımını en çok o girdi değiştirir.
6. Tablodan o girdinin satırlarını oku ve {{ui sensitivity_col_outcome}} sütununda neyin değiştiğine bak.

{{shot design_sensitivity_page}}

## Sonucu okumak

Çubuk, toplam kütlenin değiştirilmemiş tasarıma göre yüzde kaç değiştiğini gösterir. Bir renk girdinin azaltıldığını, öteki artırıldığını anlatır.

| Çubuk nasıl? | Ne demek? | Ne yapmalısın? |
| --- | --- | --- |
| Uzun | Tasarım bu girdiye çok bağlıdır. | Girdinin gerçek değerini bul. Bulamıyorsan raporunda varsayım olduğunu yaz. |
| Kısa | Girdi sonucu az etkiler. | Tahminin yeterlidir, zamanını ötekilere ayır. |
| Sıfır | Tasarımı bu aralıkta başka bir koşul belirler. | Aralığı büyütüp bir kez daha dene. |
| Yalnız bir yanda | Girdi bir yönde sınıra dayanır. | Güvenli yanda kalan değeri seç. |

Kütlenin birden sıçraması bir hata değildir. Diş sayıları tam sayıdır, modül ve rulman da bir listeden seçilir. Küçük bir değişiklik uygulamayı başka bir diş sayısına geçirebilir. {{ui sensitivity_col_outcome}} sütunu bunu yazar.

Tabloda kütlenin yanında verim, kademe oranları ve planet sayısı da vardır. Kütle aynı kalırken bunlar değişmiş olabilir.

## Örnek

Örnek dişli kutusunun kütlesi {{value study.mass}}. Uygulama motorun gücünü, kısa süreli tork katsayısını ve iki emniyet sınırını değiştirir. Resimde bu dört girdinin çubukları durur.

Önce motorun gücüne bak, çünkü tork ona bağlıdır. Sonra iki emniyet sınırını karşılaştır. Uzun çubuklu sınır tasarımı belirler, kısa çubuklu sınırın ise zaten payı vardır. Kütleyi azaltmak istiyorsan önce uzun olanın dayanağını kontrol et.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Düğme kapalı | Tasarım yoktur ya da bir girdi değişmiştir. | Tasarımı yeniden hesapla. |
| Bir kutu işaretlenmiyor | En çok sayıda girdi seçilidir. | Önce başka bir işareti kaldır. |
| Satırda {{ui sensitivity_word_no_design}} yazıyor | O değerle bütün koşulları sağlayan bir tasarım yoktur. | Satırın sonundaki nedeni oku. Bu girdide sınıra yakınsın. |
| Satırda {{ui sensitivity_word_conflict}} yazıyor | Değişen değer başka bir girdiyle çelişir. | Yüzdeyi küçült. |

- Girdiler tek tek değişir. İki belirsizlik birlikte daha büyük bir fark yapabilir ve bunu bu sayfada göremezsin.
- Aramalar hep aynı düzende yapılır. Başka bir düzenin daha iyi olup olmadığını {{tool design.arch}} sayfası gösterir.
