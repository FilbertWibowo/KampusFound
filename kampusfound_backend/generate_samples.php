<?php
// Generate crisp sample item photos (PNG 640x400) for KampusFound seeded items
$dir = __DIR__ . '/uploads';
if (!is_dir($dir)) mkdir($dir, 0777, true);

$samples = [
    'sample_dompet.png'   => ['bg' => [30, 58, 138],  'accent' => [217, 119, 6],  'label' => 'DOMPET KULIT HITAM + KTM',    'sub' => 'Ditemukan di Gedung FT-03 Lt.4'],
    'sample_kunci.png'    => ['bg' => [180, 83, 9],   'accent' => [254, 243, 199],'label' => 'KUNCI MOTOR HONDA + PITA',    'sub' => 'Ditemukan di Parkir Belakang Tuguran'],
    'sample_charger.png'  => ['bg' => [37, 99, 235],  'accent' => [219, 234, 254],'label' => 'CHARGER LAPTOP USB-C 65W',    'sub' => 'Ditemukan di Perpustakaan Pusat Lt.2'],
    'sample_tumbler.png'  => ['bg' => [5, 150, 105],  'accent' => [209, 250, 229],'label' => 'TUMBLER CORKCICLE NAVY',      'sub' => 'Ditemukan di Gedung Terpadu Sidotopo'],
    'sample_tws.png'      => ['bg' => [79, 70, 229],  'accent' => [224, 231, 255],'label' => 'EARPHONE TWS + CASE BIRU',    'sub' => 'Ditemukan di GKB Ruang 2.04'],
    'sample_pouch.png'    => ['bg' => [71, 85, 105],  'accent' => [241, 245, 249],'label' => 'POUCH + KALKULATOR CASIO',    'sub' => 'Ditemukan di Lab Terpadu Sidotopo'],
    'sample_flashdisk.png'=> ['bg' => [220, 38, 38],  'accent' => [254, 226, 226],'label' => 'FLASHDISK SANDISK 64GB',      'sub' => 'Hilang di Lab Komputer FT-03 Lt.4'],
    'sample_ktm.png'      => ['bg' => [190, 24, 93],  'accent' => [252, 231, 243],'label' => 'KTM & KARTU PERPUSTAKAAN',    'sub' => 'Hilang di Tangga GKB Tuguran'],
];

foreach ($samples as $file => $cfg) {
    $img = imagecreatetruecolor(640, 400);
    $bg = imagecolorallocate($img, $cfg['bg'][0], $cfg['bg'][1], $cfg['bg'][2]);
    $accent = imagecolorallocate($img, $cfg['accent'][0], $cfg['accent'][1], $cfg['accent'][2]);
    $white = imagecolorallocate($img, 255, 255, 255);
    $cardBg = imagecolorallocate($img, min(255, $cfg['bg'][0] + 22), min(255, $cfg['bg'][1] + 22), min(255, $cfg['bg'][2] + 22));

    imagefilledrectangle($img, 0, 0, 640, 400, $bg);
    // Decorative rounded-like inner frame
    imagefilledrectangle($img, 36, 36, 604, 364, $cardBg);
    imagerectangle($img, 36, 36, 604, 364, $accent);

    // Camera / photo badge top-left
    imagefilledrectangle($img, 60, 60, 245, 92, $accent);
    $badgeTextCol = ($cfg['accent'][0] > 180 && $cfg['accent'][1] > 180)
        ? imagecolorallocate($img, 15, 23, 42)
        : $white;
    imagestring($img, 3, 72, 69, 'FOTO BARANG TEMUAN', $badgeTextCol);

    // Center visual icon box
    imagefilledellipse($img, 320, 175, 110, 110, $bg);
    imageellipse($img, 320, 175, 110, 110, $accent);
    imagestring($img, 5, 290, 167, 'UNTIDAR', $white);

    // Label & subtitle
    $lw = imagefontwidth(5) * strlen($cfg['label']);
    imagestring($img, 5, (int)((640 - $lw) / 2), 255, $cfg['label'], $white);

    $sw = imagefontwidth(3) * strlen($cfg['sub']);
    imagestring($img, 3, (int)((640 - $sw) / 2), 290, $cfg['sub'], $accent);

    imagepng($img, $dir . '/' . $file);
    imagedestroy($img);
}
echo "GENERATED_" . count($samples) . "_SAMPLES\n";
