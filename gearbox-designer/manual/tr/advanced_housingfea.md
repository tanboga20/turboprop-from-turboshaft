# {{tool advanced.housingfea}}

## Ne işe yarar

Gövde yalnız yağı içeride tutan bir kapak değildir. Pervanenin itkisi, ağırlığı ve sarsıntısı motora gövdenin içinden geçer. Rulmanlar da dişlerin kuvvetini gövdeye verir.

Gövde bu yüklerin altında biraz esner. Rulman yuvaları yer değiştirirse miller eğilir ve dişler tek uçlarıyla çalışır. Bu sayfa gövdenin ne kadar esnediğini, dayanıp dayanmadığını ve hangi frekanslarda titrediğini hesaplar.

## Ne zaman kullanılır

- Düzeni ve dişlileri seçtikten sonra, gövdeyi bitmiş saymadan önce kullan.
- Duvarı inceltmek ya da kaburga eklemek istediğinde kullan.
- Gövdenin titreşimini pervanenin ve dişlerin frekanslarıyla karşılaştırmak için kullan.

Sıcaklık farkının etkisi bu sayfada yoktur. Onu {{tool advanced.housingtherm}} sayfası hesaplar.

## Girdiler

{{inputs advanced.housingfea}}

### Tasarımdan gelen değerler

Bu sayfayı elle doldurmak uzun sürer. {{ui page_from_design}} düğmesi gövdenin ölçülerini, rulman yuvalarını ve her yuvaya gelen kuvveti getirir. Listede iki yük vardır, her biri iki yönde:

- Yüzde yüz yük, uzun süreli çalışmadır. Dişlerin eğikliğini bununla değerlendir.
- Limit yük, uçağın hizmette görmesi beklenen en büyük yüktür. Gövdenin dayanımını bununla değerlendir.

Pervanenin momenti iki yönde de gelebilir. Bu yüzden ters yönlü satırları da hesapla.

### Karar vermen gereken girdi

{{ui housingfea_in_housingfea_support}} gövdenin motora nasıl bağlandığını anlatır. Motorun gerçek bağlantısına en yakın seçeneği seç. Bağlantı ön tasarımda çoğu zaman belli değildir. O zaman iki seçeneği de hesapla ve daha kötü olanı kullan.

## Adım adım

1. {{tool design.engine}} sayfasında tasarımı hesapla.
2. Bu sayfada {{ui page_from_design}} düğmesine bas ve yüzde yüz yük satırını seç.
3. Motor tarafındaki bağlantıyı seç.
4. {{ui page_compute}} düğmesine bas. İlk hesap birkaç dakika sürebilir. Yalnız yükleri değiştirirsen sonuç hemen gelir.
5. Dişlerin eğikliğini ve doğal frekansları oku.
6. Limit yük satırını seç, yeniden hesapla ve akma emniyetini oku.
7. Bir kontrol uygun değilse önce kaburgaları, sonra duvarı değiştir.

{{shot advanced_housingfea_page}}

## Sonucu okumak

Her kontrol başka bir soruyu yanıtlar:

| Kontrol | Uygun değilse ne olur? | Ne yapmalısın? |
| --- | --- | --- |
| {{ui housingfea_check_mesh_tilt}} | Dişler eğik çalışır ve yük bir uçta toplanır. | Dişlere uyarıda yazan düzeltmeyi ver ya da gövdeyi sertleştir. |
| {{ui housingfea_check_coupling_tilt}} | Taşıyıcıyı mile bağlayan kama çabuk aşınır. | Pervane tarafındaki burna kaburga ekle. |
| {{ui housingfea_check_yield}} | Gövde kalıcı olarak eğilir. | Gerilmenin en büyük olduğu yeri resimde bul ve orayı güçlendir. |
| {{ui housingfea_check_resonance}} | Gövde pervaneyle ya da dişlerle birlikte titrer. | Titreşen duvarı kaburgayla sertleştir. |
| {{ui housingfea_check_mesh_convergence}} | Sayılar daha kesin değildir. | {{ui housingfea_in_h_mm}} değerini küçült. |

Kaburga çoğu zaman kalın duvardan iyidir. Duvarı kalınlaştırırsan kütle her yerde artar. Kaburga ise malzemeyi yalnız gereken yere koyar. Kaburgada okunan gerilme 1,04 ile çarpılır, çünkü yuvarlatmalı ve delikli gerçek gövdede biraz daha yüksek çıkabilir.

Doğal frekanslara dikkatle yaklaş. Hesap motoru hiç esnemeyen bir parça sayar. Gerçekte motor da esner ve frekanslar biraz düşer. Sınıra yakın bir frekansı bu yüzden geçmiş sayma.

{{tool design.audit}} sayfasındaki ayrıntılı kontrol bu yüzden frekansa değil, titreşimin gerilmesine bakar:

- **En büyük titreşim.** Her motorun titreşimi teslimden önce ölçülür. Geçmişte izin verilen sınır 0,15 mm gidiş geliş ve 20 g olmuştur (MIL-HDBK-1783B, A.4.13.1).
- **Gerilmesi.** Titreşen bir duvardaki gerilme titreşimin hızıyla orantılıdır. Frekans, sönüm ve bağlantının rijitliği bu oranı değiştirmez (NASA-HDBK-7005, 8.2.1.1).
- **Dayanım.** Dökümün dayanımı 10 milyon yük değişimi için ölçülmüştür. Titreşim daha çok kez tekrarlar. Uygulama bu yüzden dayanımı her on katta %10 düşürür. Bu oran uygulamanın varsayımıdır.
- **Sonuç.** Gövde sürekli gerilmeye ve bu titreşime birlikte dayanıyorsa koşul sağlanır. Dayanmıyorsa sonuç belirsizdir, çünkü motor izin verilenden az titreşebilir. O zaman satırda, motor testinde ölçülen titreşimin en çok ne kadar olabileceği yazar. Teslim testinin sınırı da yanındadır. Bu sonuç tasarımın kullanılmasını engellemez.

> Dikkat: Koşulun sağlanması motorun az titreyeceği anlamına gelmez. Uygulama gerçek titreşimi ve uçağa giden kuvveti hesaplamaz. Bunları ancak motor testi gösterir.

### Formüller

{{panel advanced.housingfea formulas}}

## Örnek

Örnek dişli kutusunun gövdesini limit yükle hesaplayalım. Gövdenin ölçüleri ve yatak yükleri tasarımdan gelir.

{{results advanced.housingfea limit headline}}

{{results advanced.housingfea limit checks}}

{{drawing advanced.housingfea limit 1}}

Resimdeki biçim değişimi görülebilsin diye büyütülmüştür. Gerilme sarı yerlerde en büyüktür. Gövdeyi güçlendirmen gerekirse önce oralara bak.

Uygun olmayan bir satır varsa uyarıda hangi değerin ne kadar değişeceği yazar. O değeri girip yeniden hesapla. Kararını ve nedenini raporuna yaz.

## Sınırlar ve sık sorunlar

{{panel advanced.housingfea scope}}

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Hesap çok uzun sürüyor | Eleman boyu gövdeye göre küçüktür. | {{ui housingfea_in_h_mm}} alanını boş bırak. |
| Bir hücrenin boş olduğu yazıyor | Motorun ya da pervanenin bir değeri bilinmiyor. | Uyarıda adı geçen satırı doldur. |
| Gövde modeli kurulamadı | Bir yuva dış hattan taşar ya da iki yuva birbirine girer. | {{ui page_from_design}} düğmesiyle değerleri yeniden al. |
