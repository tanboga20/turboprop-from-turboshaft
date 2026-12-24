[Belgeler](../README.md) · [English](../en/results.md) · **Türkçe**

# Sonuçlar ve doğrulama

## Örnek motorlar hangi tasarımı verir?

<!-- sayi:engines_table -->
<!-- /sayi -->

Kütle, bu örneklerin **Hesapla** düğmesinden sonra görünen kütlesidir. Gövdenin duvarları o sırada henüz boyutlandırılmamıştır. **Gövde ve planetler** sayfasında duvarları boyutlandırınca kütle değişir ve çoğu zaman artar.

M0–M4 kısaltmalarının anlamı aşağıda, etiketler tablosundadır. Uygulama en hafif tasarımı seçer. Bu, gerçek dişli kutusunun düzeni olmayabilir.

![Düzen karşılaştırma](../screenshots/tr/5_arrangements.png)

## Sonuçlar gerçek dişli kutularına ne kadar yakın?

Üç gerçek dişli kutusunun yayımlanmış değerleri uygulamanın sonuçlarıyla karşılaştırıldı. Bu hesaplarda gerçek düzen ve gerçek planet sayısı uygulamaya verildi:

<!-- sayi:compare_table -->

| Motor | Değer | Yayımlanan | Uygulama | Uygulamanın farkı |
| --- | --- | --- | --- | --- |
| PT6A (1971 üretim standardı, SAE 710433) | Kademe oranı (1. kademe) | 5,33 | 4,76 | %10,7 küçük |
| PT6A (1971 üretim standardı, SAE 710433) | Planet sayısı (1. kademe) | 3 | 3 | aynı |
| PT6A (1971 üretim standardı, SAE 710433) | Kademe oranı (2. kademe) | 2,83 | 3,16 | %11,7 büyük |
| PT6A (1971 üretim standardı, SAE 710433) | Planet sayısı (2. kademe) | 5 | 5 | aynı |
| T56-A-1 (SAE 550075) | Kademe oranı (1. kademe) | 3,12 | 3,11 | %0,3 küçük |
| T56-A-1 (SAE 550075) | Kademe oranı (2. kademe) | 4,00 | 4,00 | aynı |
| T56-A-1 (SAE 550075) | Planet sayısı (2. kademe) | 5 | 5 | aynı |
| T56-A-1 (SAE 550075) | Pervane milinin dış çapı | 125 mm | 130 mm | %4,0 büyük |
| T56-A-1 (SAE 550075) | Dişli kutusunun kütlesi (yayımlanan değer aynı aileden başka bir kutunundur) | 254,9 kg | 274,8 kg | %7,8 büyük |
| CT7-9B/-9C (TCDS) | Güç yolu sayısı | 2 | 2 | aynı |
| CT7-9B/-9C (TCDS) | Dişli kutusunun kütlesi (yayımlanan değer yalnız üst sınır) | 170,5 kg | 126,3 kg | yalnız üst sınır |

<!-- /sayi -->

Bu tabloyu okurken şunları bil:

- T56'nın kütlesi ve mil çapı kendisinin değildir. İkisi de aynı ailenin başka dişli kutularından gelir (NASA CR-168115 ve NASA TM-87014).
- CT7-9'un değeri yalnız bir üst sınırdır. İki motorun kütle farkıdır ve dişli kutusundan başka parçaları da içerir.
- T56'nın kütlesi yukarıdaki tabloda farklıdır. Orada miller ve rulmanlar çalışma sıcaklığına göre yeniden boyutlandırılmıştır. Doğrulama hesabında bu adım yoktur.
- Toplam oran bu tabloda yoktur, çünkü bir sonuç değildir. Motorun ve pervanenin devrinden gelir.

Uygulama her düzene bu karşılaştırmaya göre bir etiket verir:

<!-- sayi:arrangements_table -->

| Düzen | Nedir? | Etiketi |
| --- | --- | --- |
| M0 | kaçık helisel kademe | deneysel |
| M1 | kaçık birinci kademe + planet | doğrulanmış |
| M2 | iki planet kademesi | deneysel |
| M3 | iki yollu bileşik dişli | deneysel |
| M4 | tek planet kademesi | deneysel |

<!-- /sayi -->

"Doğrulanmış" yazısı "sonuç doğrudur" demek değildir. O düzenin kademe oranları bir gerçek örnekle tuttu demektir. Hiçbir motorun dişli kutusu kütlesi henüz doğrulanmadı. Kaynaklar **Doğrulama** sayfasında satır satır yazar.
