# {{tool calc.shaft}}

## Ne işe yarar

Bu sayfa milin tek bir kesitinin dayanımını hesaplar. Milin bütün olarak ne kadar eğildiğini ve kritik devrini de bulur. Şu beş soruyu yanıtlar:

- Mil dönerken eğilme gerilmesi sürekli yön değiştirir. Bu, mili yorulmayla kırar mı?
- Mil en büyük yükte kalıcı olarak eğilir ya da kırılır mı?
- Çalışma devri kritik devirden yeterince uzak mı? Kritik devirde mil titreşerek gittikçe daha çok eğilir.
- Mil, dişlinin altında kavramayı bozacak kadar eğilir mi? Bu eğilmeye sehim denir.
- Milin rulmanlardaki eğimi ne kadardır?

## Ne zaman kullanılır

- Diş kuvvetleri belli olunca kullan. Rulmanı ve göbek bağlantısını daha sonra seç, çünkü ikisi de milin çapına bağlıdır.
- Tasarımdaki bir milin çapını, malzemesini ya da rulmanlar arası mesafesini değiştirip sonucu görmek için kullan.
- Kademeli bir milin en zayıf kesitini bulmak için kullan. Her kesiti ayrı ayrı hesapla ve en küçük emniyet katsayısını al.

## Girdiler

{{inputs calc.shaft}}

### Kesitteki yükler nasıl bulunur?

Kesitteki tork, eğilme momenti ve eksenel kuvvet birer girdidir. Uygulama bunları milin yerleşiminden hesaplamaz. Bir mil, iki rulmanın ortasında tek bir dişli taşısın. Ortadaki kesitin yükleri şöyle bulunur:

- Tork, milin ilettiği torktur.
- Eğilme momenti $M = F \cdot L/4$ olur. $F$ teğetsel ve radyal kuvvetin bileşkesidir, $L$ rulmanlar arası mesafedir.
- Eksenel kuvvet, helisel dişlinin eksenel kuvvetidir.

Pervane son rulmanın dışında durur. Oradaki eğilme momenti pervanenin ağırlığından ve jiroskopik momentinden gelir. Moment pervaneye en yakın rulmanda en büyüktür. Limit yük alanlarına kısa süreli en büyük değerleri yaz.

### Değişken ve sabit gerilme

Diş kuvvetinin yönü değişmez, ama mil döner. Milin yüzeyindeki bir nokta bu yüzden bir turda bir kez çekilir, bir kez basılır. Eğilme gerilmesi böylece sürekli değişir ve yorulmayı en çok o yapar. Tork sabit kalır, onun gerilmesi de sabittir.

### Çentik katsayıları

Kanal, omuz, kamalı mil ve sıkı geçme gerilmeyi bulundukları yerde büyütür. {{ui shaft_in_Kf}} ve {{ui shaft_in_Kfs}} girdileri bu artışı gösterir. Varsayılan değerler tasarımın değerleridir, belli bir yuvarlatma için hesaplanmamıştır. Düz bir kesitte ikisini de 1 yap. Yuvarlatması küçük bir omuzda değeri bir çentik çizelgesinden oku.

### Tasarımdan gelen değerler

Listede tasarımın milleri vardır. Yükler, çaplar, rulmanlar arası mesafe ve malzeme {{tool design.trace}} sayfasındaki değerlerdir. Sonuçlar da bu yüzden o sayfadakilerle aynı çıkar. Bazı miller iki parça taşır, örneğin bir dişli ve pervaneyi. O zaman gelen disk kütlesi gerçek bir parçanın kütlesi değildir. İki kütlenin yerini tutan eşdeğer bir kütledir.

## Adım adım

1. {{ui shaft_in_shaft_model}} listesinden dişlinin ya da pervanenin yerini seç. Disk iki rulmanın arasında ya da son rulmanın dışında olabilir.
2. Çapları ve rulmanlar arası mesafeyi gir. En zayıf kesit rulmanın oturduğu yerse oradaki çapı kullan.
3. {{ui shaft_in_md_kg}} alanına dişlinin ya da pervanenin kütlesini gir. Bu değer yalnız kritik devri etkiler.
4. {{ui shaft_in_Fr_N}} alanına dişliyi iten bileşke kuvveti gir. Bu değer yalnız sehimi ve eğimi etkiler.
5. Kesitin sürekli yüklerini ve limit yüklerini gir.
6. {{ui page_compute}} düğmesine bas ve çizimdeki sehim eğrisine bak.
7. Dayanım yetiyorsa sehime ve kritik devre bak.

{{shot calc_shaft_page}}

## Sonucu okumak

{{results calc.shaft}}

### Dayanım payı

Ana sonuç dayanım payıdır. Üç emniyet katsayısı, istenen en küçük değerlerine bölünür. Dayanım payı bunların en küçüğüdür. Sehim ve kritik devir bu sayıya girmez. Dayanım payı büyükken bir kontrol uygun değilse kontroller tablosuna bak.

### Çap ne kadar etkilidir?

Gerilme çapın küpüyle, sehim dördüncü kuvvetiyle azalır. Çap onda bir büyürse gerilme yaklaşık dörtte bir, sehim yaklaşık üçte bir düşer. Milin içini boşaltmak da kütleyi ucuza azaltır. Delik çapı milin çapının yarısıysa kütle dörtte bir azalır. Eğilme dayanımı ise yalnız yaklaşık yüzde altı düşer.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui shaft_check_n_f}} | Çapı artır ya da çentiği yumuşat. Uyarı yaklaşık olarak yeten çapı verir. |
| {{ui shaft_check_n_y}} | Çapı artır ya da akma dayanımı daha yüksek bir çelik seç. |
| {{ui shaft_check_critical}} | Rulmanları yaklaştır, çapı artır ya da diskin kütlesini azalt. |
| {{ui shaft_check_deflection}} | Rulmanları yaklaştır. Aralarındaki mesafe yarıya inerse sehim sekizde bire düşer. |

### Formüller

{{panel calc.shaft formulas}}

## Örnek

Örnek dişli kutusunun ara milini boyutlandıralım. Mil, ilk kademenin çarkını iki rulmanın ortasında taşır. Gücü ikinci kademenin güneşine iletir. Torku {{value thin.in.T_Nm}}, devri {{value thin.in.n_rpm}} olsun.

Enine yük, çarktaki teğetsel ve radyal kuvvetin bileşkesidir. Eğilme momenti yukarıdaki bağıntıyla bulunur ve {{value thin.in.Malt_Nm}} çıkar. Limit yükler, kısa süreli tork katsayısıyla büyütülmüştür. Milin içinden yağ geçer, mil bu yüzden deliklidir.

{{given thin}}

{{results calc.shaft thin headline}}

{{results calc.shaft thin warnings}}

Limit yükte iki emniyet katsayısı yeterlidir: {{value thin.check.n_y}} ve {{value thin.check.n_u}}. Yorulma emniyet katsayısı ise sınırın altındadır: {{value thin.check.n_f}}. Kısa süren büyük bir yük bu mili eğmez, ama milyonlarca tur onu kırar. Dönen millerde bu sık görülür.

Uyarının verdiği çap dayanıma yeter. Biz yine de daha büyük bir çap seçelim. Güneş, milin kamalı ucuna bağlanır. Rulmanın oturduğu çap da katalogda olmalıdır. Dış çap {{value seat50.in.do_mm}} olsun, diğer girdiler aynı kalsın.

{{results calc.shaft seat50 headline}}

{{results calc.shaft seat50 checks}}

Yorulma emniyet katsayısı {{value seat50.check.n_f}} olur. Dişlinin altındaki sehim {{value seat50.check.deflection}}, sınır ise {{value seat50.limit.deflection}} çıkar. Kritik devir çalışma devrinin çok üstündedir. Kısa ve kalın millerde bu beklenir.

{{drawing calc.shaft seat50 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.shaft}}

{{panel calc.shaft scope}}

### Sık sorulanlar

- **Dayanım yeterli ama sehim sınırı aşıyor, bu önemli mi?** Evet, önemlidir. Mil eğilince dişler birbirine paralel değmez ve yük dişin bir ucunda toplanır. Dişli hesabındaki $K_{H\beta}$ katsayısı bu etkiyi gösterir.
- **İki dişli taşıyan bir mili nasıl girerim?** Dayanım için her kesitin toplam momentini elle bul ve gir. Sehim tek bir yükle hesaplanır. Büyük kuvveti gir ve sonucu bir ön değer say.
- **Pervane milinin kritik devri çok yüksek çıktı, bu değere güvenebilir miyim?** Uygulama rulmanları ve gövdeyi hiç esnemez sayar. Gerçek kritik devir bu yüzden daha düşüktür. Aradaki farkın büyük olması iyidir, ama tek başına kanıt değildir.
