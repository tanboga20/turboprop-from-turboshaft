# {{tool reports.script}}

## Ne işe yarar

Bu sayfa, tasarımını MATLAB’de yeniden hesaplayan bir dosya yazar. Böyle bir dosyaya betik denir. MATLAB betiğin satırlarını sırayla çalıştırır.

Betikte her girdi bir satırdır. Satırın yanında girdinin adı, birimi ve kaynağı yazar. Sonuçta uygulamadaki sayıları elde edersin.

## Ne zaman kullanılır

- Hesabı kendi MATLAB çalışmanda kullanacaksan.
- Bir girdiyi birçok değerle denemek istiyorsan. Betikte bir döngü kurman yeter.
- Biri sonucunu kendi bilgisayarında yinelemek istiyorsa.

Yalnız tek bir girdinin etkisini görmek için betik gerekmez. {{tool design.sensitivity}} sayfası bunu hazır olarak yapar.

## Girdiler

Bu sayfanın sayısal girdisi yoktur. Betik son hesabın girdilerini alır.

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui ui_out_folder}} | Betiğin yazılacağı klasörü gösterir. Rapor ve Excel sayfaları da aynı klasörü kullanır. |
| {{ui ui_out_choose}} | Bu klasörü seçtirir. |
| {{ui ui_out_script}} | Betiği yazar. |

{{shot reports_script_page}}

## Adım adım

1. {{tool design.engine}} sayfasında tasarımı hesapla.
2. Bu sayfada {{ui ui_out_choose}} düğmesiyle (1) klasörü seç.
3. {{ui ui_out_script}} düğmesine (2) bas. Klasörde `gearbox_design.m` dosyası oluşur.
4. Uygulamayı MATLAB’e kurduysan bu adımı geç. Kaynak kodunu klasör olarak indirdiysen MATLAB’de o klasörü aç.
5. Betiği MATLAB’de aç ve Run düğmesine bas.

Betik hesabı uygulamanın kaynak koduyla yapar. Kaynak kodunu almanın yolunu {{ref start_install}} bölümü anlatır.

## Sonucu okumak

Betik bitince MATLAB’in komut penceresinde tasarımın özeti görünür. Aynı özet raporda da vardır.

Hesabın bütün sonuçları `res` adlı değişkende durur. Girdiler `S` adlı değişkendedir. Bir girdiyi değiştirmek için onun satırındaki sayıyı değiştir ve betiği yeniden çalıştır.

Betikte ondalık ayırıcı noktadır, çünkü MATLAB virgülü böyle okumaz. Hesaplanan değerler yalnız açıklama olarak yazar. Onları değiştirmek sonucu değiştirmez.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve betiği yaz. Betiği MATLAB’de değiştirmeden çalıştır. Özetteki kütle {{value ct7.mass}} olmalıdır. Böylece MATLAB’deki hesabın uygulamadakiyle aynı olduğunu görürsün. Sonra bir girdiyi değiştir ve kütlenin nasıl değiştiğine bak.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Düğme basılmıyor | Daha hesap yapılmamıştır ya da girdiler hesaptan sonra değişmiştir. | {{tool design.engine}} sayfasında yeniden hesapla. |
| MATLAB `gbd_setup` adını tanımıyor | Uygulamanın klasörü MATLAB’in aradığı yerlerde değildir. | MATLAB’de o klasörü aç, sonra betiği yeniden çalıştır. |

- Betik yalnız tasarımı hesaplar. Hesap sayfalarındaki ayrı hesaplar içinde yoktur.
- Açıklamaları Türkçedir. Uygulamayı İngilizce kullansan da değişmez.
- Hazır program betiği yazar ama çalıştırmaz. Çalıştırmak için MATLAB gerekir.
