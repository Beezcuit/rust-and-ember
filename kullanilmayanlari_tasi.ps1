# Kullanılmayan görselleri SİLMEZ, "_kullanilmayan" klasörüne TAŞIR (geri alınabilir).
# Kullanım: bu dosyayı proje klasörüne (project.godot'un yanına) koy, Godot'u KAPAT,
# PowerShell'de proje klasöründeyken:  .\kullanilmayanlari_tasi.ps1
# Sonra oyunu aç ve çalıştır. Sorun yoksa klasörü silebilirsin; sorun varsa dosyaları geri taşı.

$hedef = "_kullanilmayan"
$dosyalar = @(
  "ash_stalker_gidonlu.png",
  "bone_chopper_old.png",
  "exhaust_ash.png",
  "hell_cycle_gidonlu.png",
  "skull_head.png",
  "rider_parts\apprentice\body_old.png",
  "rider_parts\apprentice\head_n_alt3.png",
  "rider_parts\apprentice\forearm.png",
  "rider_parts\apprentice\shin.png",
  "rider_parts\apprentice\thigh.png",
  "rider_parts\apprentice\torso.png",
  "rider_parts\apprentice\uarm.png"
)
New-Item -ItemType Directory -Force -Path $hedef | Out-Null
foreach ($f in $dosyalar) {
  foreach ($ek in @("", ".import")) {
    $kaynak = "$f$ek"
    if (Test-Path $kaynak) {
      $yol = Join-Path $hedef (Split-Path $kaynak -Parent)
      New-Item -ItemType Directory -Force -Path $yol | Out-Null
      Move-Item -Path $kaynak -Destination $yol
      Write-Host "Taşındı: $kaynak"
    }
  }
}
Write-Host "Bitti. Godot'u açıp oyunu bir kez çalıştırarak kontrol et."
