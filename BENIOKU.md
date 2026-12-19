# MotoCall · 0.2 (gerçek çalışan sürüm)

Motorcular için konvoy intercom uygulaması. Tek kod hem Android hem iPhone için (Flutter).
APK her değişiklikte GitHub'da kendiliğinden derlenir: **Releases → MotoCall 0.2 (…) → MotoCall.apk**.

## Neler gerçek

| Özellik | Nasıl çalışıyor |
|---|---|
| Profil | İlk açılışta adını (ve istersen telefonunu) yazarsın. Ekipte bu adla görünürsün. |
| Konvoy | "Konvoy kur" 6 haneli bir kod üretir. Başka telefonda "Konvoya katıl" + kod → aynı konvoya girer, listede canlı görünür. |
| Sesli konuşma | Telefonlar internet üzerinden birbirine bağlanır (WebRTC). Ses, telefona Bluetooth ile bağlı intercoma gider. Sustur gerçek. Kim konuşuyorsa sarı yanar. |
| Harita ve rota | Lider adres arar ya da haritaya basılı tutup nokta seçer. Durakları değiştirir, siler, sürükleyip sıralar. Otoyol, gişe ve feribottan kaçınma seçenekleri var. "Rotayı konvoya gönder" → herkeste aynı rota. |
| Navigasyon | Canlı konum, "300 metre sonra sağa dön" gibi Türkçe sesli tarif, kalan km, varış saati. Rotadan çıkınca yeni rota hesaplanır. Ekipteki herkes haritada ve "1,7 km geride" gibi görünür. |
| Ortak müzik | Lider bir radyo kanalı seçer, katılanların telefonunda aynı yayın çalar. Herkes kendi sesini ayarlar, biri konuşunca müzik kısılır. |
| Mola | Ekipteki herkesin ekranına sesli uyarı gelir, 5 saniyede kapanır. |
| Acil | 2 saniye basılı tut. Herkeste siren, kimin olduğu, uzaklığı ve "Ara · İsim" / 112 butonları çıkar. 15 saniye sonra üstte kırmızı şerit olarak kalır. |

## Kullanılan ücretsiz servisler

Hesap ya da ücret gerektirmeyen açık servisler: konvoy kanalı için EMQX'in herkese açık MQTT sunucusu (mesajlar konvoy koduyla şifreli), harita için OpenStreetMap ve CARTO, adres için Photon ve Nominatim, rota için OSRM, radyo için Radio Browser.
Deneme için yeterliler. Mağazaya çıkmadan önce ücretli ya da kendi sunucularımıza geçmeliyiz.

## Bilinen sınırlar

- **Ses bazı mobil hatlarda bağlanmayabilir.** Telefonlar doğrudan birbirine bağlanıyor; bazı operatörler buna izin vermiyor. Listede "BAĞLANAMADI" görürseniz bir aktarma (TURN) sunucusu eklememiz gerekir. Aynı Wi-Fi'da ve çoğu mobil hatta çalışır.
- **Ekran açık kalmalı.** Sürüşte ekran kapanmaz (telefon motor tutucusunda). Uygulamadan çıkarsan ses kesilebilir.
- **Müzik ve konuşma aynı anda** bazı intercomlarda tek kanaldan (telefon görüşmesi kalitesinde) gelir.
- **Spotify** için her dinleyicinin Premium üyeliği ve bir Spotify geliştirici hesabı gerekiyor; şimdilik radyo var.
- **iPhone** sürümü için Apple geliştirici hesabı gerekiyor.

## Kod

```
lib/core/      profil, şifreli konvoy kanalı (bus), ses (voice), rota (routing), müzik, konvoy durumu
lib/screens/   ekranlar
lib/widgets/   ortak parçalar, harita katmanları, alt butonlar
test/          birim testleri, gerçek servis testleri, ekran görüntüsü testi
tool/          Android ayarları (izinler, uygulama adı)
```
